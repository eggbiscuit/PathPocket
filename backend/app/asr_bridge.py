"""Bridges Aliyun DashScope's callback-based ASR into an asyncio world.

The `dashscope` SDK's `Recognition` delivers results through a synchronous
callback invoked on the SDK's own receive thread. FastAPI's WebSocket route
lives on the event loop, so we hop every callback onto the loop via
`loop.call_soon_threadsafe` and hand results to the route through an
`asyncio.Queue`. Blocking SDK calls (`start`/`send_audio_frame`/`stop`) run via
`run_in_threadpool` internally, so callers just `await` them like any other
async method — this keeps the route generic across ASR engines (see
`asr_engines.py`), even though Volcengine's client is natively asyncio.

The SDK also enforces its own `SILENCE_TIMEOUT_S` (23s) watchdog: if no frame
is pushed to the underlying `Recognition` for that long, it force-closes the
session and fires `on_complete()` — independent of whether the user asked to
stop. Since the user's mic can legitimately go quiet for a while without
them wanting to stop listening, `AliyunAsrSession` treats any `on_complete()`
that wasn't preceded by our own `stop()` as a signal to transparently open a
fresh `Recognition` and keep going, so the WebSocket client never sees a
session end unless it (or the human) asked for one.
"""

import asyncio
import threading
from typing import Any

import dashscope
from dashscope.audio.asr import Recognition, RecognitionCallback, RecognitionResult
from starlette.concurrency import run_in_threadpool

from .config import get_settings

_settings = get_settings()


class AliyunAsrSession:
    """One live recognition session, tied to a single WebSocket connection.

    Events pushed onto the queue (consumed via `events()`):
        {"type": "partial", "text": str}  — interim transcript
        {"type": "final",   "text": str}  — a finalized sentence
        {"type": "error",   "message": str}
        {"type": "closed"}                — session ended for good (user stop,
                                             or a restart attempt itself failed)
    """

    def __init__(self, loop: asyncio.AbstractEventLoop) -> None:
        self._loop = loop
        self._queue: asyncio.Queue[dict[str, Any]] = asyncio.Queue()
        self._recognition: Recognition | None = None
        self._started = False
        self._stopping = False
        self._lock = threading.Lock()

    def _emit(self, event: dict[str, Any]) -> None:
        # Runs on the SDK receive thread — hand off to the event-loop thread.
        self._loop.call_soon_threadsafe(self._queue.put_nowait, event)

    def _make_recognition(self) -> Recognition:
        session = self

        class _Callback(RecognitionCallback):
            def on_event(self, result: RecognitionResult) -> None:
                sentence = result.get_sentence()
                if not sentence:
                    return
                text = sentence.get("text", "")
                if not text:
                    return
                is_end = RecognitionResult.is_sentence_end(sentence)
                session._emit(
                    {"type": "final" if is_end else "partial", "text": text}
                )

            def on_error(self, result: RecognitionResult) -> None:
                message = getattr(result, "message", None) or str(result)
                session._emit({"type": "error", "message": str(message)})

            def on_complete(self) -> None:
                session._on_complete()

        kwargs: dict[str, Any] = {
            "model": _settings.asr_model,
            "format": "pcm",
            "sample_rate": 16000,
            "callback": _Callback(),
        }
        if _settings.asr_vocabulary_id:
            kwargs["vocabulary_id"] = _settings.asr_vocabulary_id
        return Recognition(**kwargs)

    async def start(self) -> None:
        """Opens the recognition session."""
        await run_in_threadpool(self._start_blocking)

    def _start_blocking(self) -> None:
        if not _settings.dashscope_api_key:
            raise RuntimeError("DASHSCOPE_API_KEY 未配置")
        dashscope.api_key = _settings.dashscope_api_key
        with self._lock:
            self._recognition = self._make_recognition()
            self._recognition.start()
            self._started = True

    def _on_complete(self) -> None:
        # Runs on the SDK's receive thread. `stop()` sets `_stopping` before
        # calling the SDK's stop(), so this only restarts when the SDK ended
        # the session on its own (its silence watchdog, a transient server
        # hiccup, etc.) rather than because the user asked to stop.
        if self._stopping:
            self._emit({"type": "closed"})
            return
        try:
            with self._lock:
                self._recognition = self._make_recognition()
                self._recognition.start()
        except Exception as exc:
            self._emit({"type": "error", "message": f"语音识别重连失败: {exc}"})
            self._emit({"type": "closed"})

    async def send_audio_frame(self, data: bytes) -> None:
        """Forwards one PCM frame."""
        await run_in_threadpool(self._send_audio_frame_blocking, data)

    def _send_audio_frame_blocking(self, data: bytes) -> None:
        with self._lock:
            recognition = self._recognition
        if recognition is None or not self._started:
            return
        try:
            recognition.send_audio_frame(data)
        except Exception:
            # A restart may be swapping in a new session concurrently — the
            # frame is dropped, the next one lands on the fresh session.
            pass

    async def stop(self) -> None:
        """Closes the session. Idempotent."""
        await run_in_threadpool(self._stop_blocking)

    def _stop_blocking(self) -> None:
        if self._recognition is not None and self._started:
            self._started = False
            self._stopping = True
            with self._lock:
                recognition = self._recognition
            try:
                recognition.stop()
            except Exception:
                pass

    async def events(self):
        while True:
            event = await self._queue.get()
            yield event
            if event["type"] == "closed":
                break
