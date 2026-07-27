"""Volcengine (火山引擎/豆包语音) streaming ASR over its custom binary
WebSocket protocol.

Unlike DashScope, Volcengine has no official lightweight Python SDK — clients
speak a raw binary frame format over a plain WebSocket: a 4-byte header
(protocol version + header size, message type + flags, serialization +
compression, one reserved byte) optionally followed by a sequence number,
followed by a 4-byte payload size and the payload itself (JSON for control
messages, raw bytes for audio, both optionally gzip-compressed).

The encode/decode functions below are pure and have no network dependency, so
they're covered by unit tests without touching a live socket. Everything that
actually opens a connection lives in `VolcengineAsrSession`, which mirrors
`AliyunAsrSession`'s async interface (`start`/`send_audio_frame`/`stop`/
`events`) and the same "transparently restart on an unexpected server close"
resilience contract, so the WebSocket route in `routers/asr.py` can drive
either engine identically.

Protocol fields below (header layout, auth headers, response `definite` flag)
are reconstructed from Volcengine's published streaming ASR docs and a
third-party open-source client; the exact WebSocket URL, resource id, and
request JSON shape should be re-verified against the console/docs once real
`VOLCENGINE_*` credentials are available — see backend/README.md.
"""

import asyncio
import gzip
import json
import logging
import struct
import uuid
from typing import Any

import websockets

from .config import get_settings

logger = logging.getLogger("pathpocket")

_settings = get_settings()

# --- Protocol byte-1 / byte-2 / byte-3 constants -----------------------------

_PROTOCOL_VERSION = 0b0001
_HEADER_SIZE_WORDS = 0b0001  # header is 1 * 4 = 4 bytes (no extra fields packed in)

MSG_TYPE_FULL_CLIENT_REQUEST = 0b0001
MSG_TYPE_AUDIO_ONLY_REQUEST = 0b0010
MSG_TYPE_FULL_SERVER_RESPONSE = 0b1001
MSG_TYPE_SERVER_ERROR_RESPONSE = 0b1111

FLAG_NO_SEQUENCE = 0b0000
FLAG_POS_SEQUENCE = 0b0001  # payload preceded by a positive sequence number
FLAG_LAST_AUDIO = 0b0010  # this is the final audio-only packet

SERIALIZATION_JSON = 0b0001
SERIALIZATION_NONE = 0b0000
COMPRESSION_GZIP = 0b0001
COMPRESSION_NONE = 0b0000


class VolcengineProtocolError(Exception):
    """Raised when a server frame can't be parsed as a valid response."""


def encode_full_client_request(params: dict[str, Any], sequence: int = 1) -> bytes:
    """Encodes the JSON request that opens a recognition task."""
    return _encode(
        MSG_TYPE_FULL_CLIENT_REQUEST,
        FLAG_POS_SEQUENCE,
        _gzip(json.dumps(params).encode("utf-8")),
        sequence=sequence,
    )


def encode_audio_only_request(
    audio: bytes, sequence: int, *, is_last: bool = False
) -> bytes:
    """Encodes one chunk of raw PCM audio."""
    flags = FLAG_LAST_AUDIO if is_last else FLAG_POS_SEQUENCE
    return _encode(
        MSG_TYPE_AUDIO_ONLY_REQUEST,
        flags,
        _gzip(audio),
        sequence=sequence,
    )


def _encode(
    message_type: int, flags: int, compressed_payload: bytes, *, sequence: int
) -> bytes:
    header = bytes(
        [
            (_PROTOCOL_VERSION << 4) | _HEADER_SIZE_WORDS,
            (message_type << 4) | flags,
            (SERIALIZATION_JSON << 4) | COMPRESSION_GZIP,
            0x00,
        ]
    )
    body = b""
    if flags & FLAG_POS_SEQUENCE or flags & FLAG_LAST_AUDIO:
        body += struct.pack(">i", sequence)
    body += struct.pack(">I", len(compressed_payload)) + compressed_payload
    return header + body


def parse_response(data: bytes) -> dict[str, Any]:
    """Decodes one server frame into `{"type": ..., ...}`.

    Returns `{"type": "result", "sequence": int|None, "payload": dict}` for a
    full server response, or `{"type": "server_error", "code": int,
    "message": str}` for an error response.
    """
    if len(data) < 4:
        raise VolcengineProtocolError("frame shorter than the 4-byte header")

    byte0, byte1, byte2, _ = data[0], data[1], data[2], data[3]
    message_type = (byte1 >> 4) & 0x0F
    flags = byte1 & 0x0F
    serialization = (byte2 >> 4) & 0x0F
    compression = byte2 & 0x0F

    offset = 4
    sequence: int | None = None
    error_code: int | None = None

    if message_type == MSG_TYPE_SERVER_ERROR_RESPONSE:
        error_code = struct.unpack(">i", data[offset : offset + 4])[0]
        offset += 4
    elif flags & FLAG_POS_SEQUENCE or flags & FLAG_LAST_AUDIO:
        sequence = struct.unpack(">i", data[offset : offset + 4])[0]
        offset += 4

    payload_size = struct.unpack(">I", data[offset : offset + 4])[0]
    offset += 4
    raw_payload = data[offset : offset + payload_size]

    if compression == COMPRESSION_GZIP:
        raw_payload = gzip.decompress(raw_payload)

    if serialization == SERIALIZATION_JSON and raw_payload:
        payload: dict[str, Any] | None = json.loads(raw_payload.decode("utf-8"))
    else:
        payload = None

    if message_type == MSG_TYPE_SERVER_ERROR_RESPONSE:
        return {
            "type": "server_error",
            "code": error_code,
            "message": (payload or {}).get("message", ""),
        }
    return {"type": "result", "sequence": sequence, "payload": payload or {}}


def _gzip(data: bytes) -> bytes:
    return gzip.compress(data)


# --- Session ------------------------------------------------------------------


class VolcengineAsrSession:
    """One live recognition session, tied to a single WebSocket connection.

    Mirrors `AliyunAsrSession`'s interface and event shape so `routers/asr.py`
    can drive either engine the same way. Unlike Aliyun's SDK, this client is
    natively asyncio — no thread bridging needed.
    """

    def __init__(self, loop: asyncio.AbstractEventLoop) -> None:
        self._loop = loop
        self._queue: asyncio.Queue[dict[str, Any]] = asyncio.Queue()
        self._ws: websockets.ClientConnection | None = None
        self._recv_task: asyncio.Task | None = None
        self._sequence = 1
        self._stopping = False

    async def start(self) -> None:
        if not (
            _settings.volcengine_app_id
            and _settings.volcengine_access_token
            and _settings.volcengine_asr_resource_id
        ):
            raise RuntimeError("VOLCENGINE_* 未配置")
        await self._connect()

    async def _connect(self) -> None:
        headers = {
            "X-Api-App-Key": _settings.volcengine_app_id,
            "X-Api-Access-Key": _settings.volcengine_access_token,
            "X-Api-Resource-Id": _settings.volcengine_asr_resource_id,
            "X-Api-Connect-Id": uuid.uuid4().hex,
        }
        self._ws = await websockets.connect(
            _settings.volcengine_asr_ws_url, additional_headers=headers
        )
        self._sequence = 1
        request = {
            "audio": {"format": "pcm", "rate": 16000, "channel": 1, "bits": 16},
            "request": {"model_name": "bigmodel"},
        }
        await self._ws.send(encode_full_client_request(request, sequence=self._sequence))
        self._recv_task = asyncio.create_task(self._receive_loop())

    async def _receive_loop(self) -> None:
        assert self._ws is not None
        try:
            async for raw in self._ws:
                if isinstance(raw, str):
                    continue
                try:
                    frame = parse_response(raw)
                except VolcengineProtocolError as exc:
                    logger.warning("volcengine: unparseable frame: %s", exc)
                    continue
                self._handle_frame(frame)
        except websockets.ConnectionClosed:
            pass
        await self._on_connection_ended()

    def _handle_frame(self, frame: dict[str, Any]) -> None:
        if frame["type"] == "server_error":
            self._queue.put_nowait(
                {"type": "error", "message": frame.get("message") or "语音识别出错"}
            )
            return

        payload = frame["payload"]
        for utterance in payload.get("utterances") or []:
            text = utterance.get("text", "")
            if not text:
                continue
            is_final = bool(utterance.get("definite"))
            self._queue.put_nowait(
                {"type": "final" if is_final else "partial", "text": text}
            )

    async def _on_connection_ended(self) -> None:
        # The server closed the socket. If the user didn't ask us to stop,
        # treat this the same way AliyunAsrSession treats an unexpected
        # on_complete(): transparently reconnect so listening never appears
        # to end on its own.
        if self._stopping:
            self._queue.put_nowait({"type": "closed"})
            return
        try:
            await self._connect()
        except Exception as exc:
            self._queue.put_nowait(
                {"type": "error", "message": f"语音识别重连失败: {exc}"}
            )
            self._queue.put_nowait({"type": "closed"})

    async def send_audio_frame(self, data: bytes) -> None:
        if self._ws is None:
            return
        self._sequence += 1
        try:
            await self._ws.send(encode_audio_only_request(data, self._sequence))
        except websockets.ConnectionClosed:
            # A reconnect may be racing in on _on_connection_ended — drop this
            # frame, the next one lands on the fresh connection.
            pass

    async def stop(self) -> None:
        if self._ws is None:
            return
        self._stopping = True
        try:
            await self._ws.close()
        except Exception:
            pass
        if self._recv_task is not None:
            try:
                await self._recv_task
            except Exception:
                pass

    async def events(self):
        while True:
            event = await self._queue.get()
            yield event
            if event["type"] == "closed":
                break
