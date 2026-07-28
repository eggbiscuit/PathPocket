"""Tests for the /asr/stream WebSocket endpoint.

httpx.AsyncClient (the `client` fixture in conftest) can't do WebSockets, so
these use starlette's synchronous TestClient. Auth-rejection paths run without
touching DashScope/Volcengine; the channel-logic tests monkeypatch
`create_asr_session` so no real API call is made. The real end-to-end
recognition path needs live credentials and is covered by scripts/asr_demo.py
(Aliyun) / scripts/asr_volc_demo.py (Volcengine), not here.
"""

import asyncio

import pytest
from starlette.testclient import TestClient
from starlette.websockets import WebSocketDisconnect

from app import asr_bridge, asr_volcengine
from app.asr_bridge import AliyunAsrSession
from app.asr_volcengine import VolcengineAsrSession
from app.main import app
from app.security import create_access_token, create_verify_token


def test_stream_requires_token():
    with TestClient(app) as tc:
        with pytest.raises(WebSocketDisconnect) as exc:
            with tc.websocket_connect("/asr/stream"):
                pass
    assert exc.value.code == 4401


def test_stream_rejects_invalid_token():
    with TestClient(app) as tc:
        with pytest.raises(WebSocketDisconnect) as exc:
            with tc.websocket_connect("/asr/stream?token=not-a-jwt"):
                pass
    assert exc.value.code == 4401


def test_stream_rejects_wrong_token_type():
    # A verify token is a valid JWT but wrong `typ` — must be rejected.
    token = create_verify_token("user-123")
    with TestClient(app) as tc:
        with pytest.raises(WebSocketDisconnect) as exc:
            with tc.websocket_connect(f"/asr/stream?token={token}"):
                pass
    assert exc.value.code == 4401


class _FakeSession:
    """Stand-in for an engine session: echoes a partial+final per frame."""

    def __init__(self, loop):
        self._loop = loop
        self._queue: asyncio.Queue = asyncio.Queue()
        self.started = False
        self.stopped = False
        self.frames: list[bytes] = []

    async def start(self):
        self.started = True

    async def send_audio_frame(self, data: bytes):
        self.frames.append(data)
        self._queue.put_nowait({"type": "partial", "text": "识"})
        self._queue.put_nowait({"type": "final", "text": "识别"})

    async def stop(self):
        self.stopped = True
        self._queue.put_nowait({"type": "closed"})

    async def events(self):
        while True:
            event = await self._queue.get()
            yield event
            if event["type"] == "closed":
                break


def test_stream_channel_logic(monkeypatch):
    monkeypatch.setattr(
        "app.routers.asr.create_asr_session", lambda engine, loop: _FakeSession(loop)
    )
    token = create_access_token("user-123")
    with TestClient(app) as tc:
        with tc.websocket_connect(f"/asr/stream?token={token}") as ws:
            ws.send_bytes(b"\x00\x00" * 160)
            assert ws.receive_json() == {"type": "partial", "text": "识"}
            assert ws.receive_json() == {"type": "final", "text": "识别"}
            ws.send_text("__stop__")


def test_stream_rejects_unknown_engine():
    token = create_access_token("user-123")
    with TestClient(app) as tc:
        with pytest.raises(WebSocketDisconnect) as exc:
            with tc.websocket_connect(f"/asr/stream?token={token}&engine=notreal"):
                pass
    assert exc.value.code == 1008


def test_stream_accepts_explicit_volcengine_engine(monkeypatch):
    seen_engines: list[str] = []

    def _factory(engine, loop):
        seen_engines.append(engine)
        return _FakeSession(loop)

    monkeypatch.setattr("app.routers.asr.create_asr_session", _factory)
    token = create_access_token("user-123")
    with TestClient(app) as tc:
        with tc.websocket_connect(f"/asr/stream?token={token}&engine=volcengine") as ws:
            ws.send_bytes(b"\x00\x00" * 160)
            ws.receive_json()
            ws.receive_json()
            ws.send_text("__stop__")
    assert seen_engines == ["volcengine"]


class _FakeRecognition:
    """Stand-in for dashscope's Recognition: records lifecycle, exposes the
    callback so tests can simulate the SDK firing on_complete()."""

    instances: list["_FakeRecognition"] = []

    def __init__(self, **kwargs):
        self.kwargs = kwargs
        self.callback = kwargs["callback"]
        self.started = False
        self.stopped = False
        _FakeRecognition.instances.append(self)

    def start(self):
        self.started = True

    def stop(self):
        self.stopped = True

    def send_audio_frame(self, data: bytes):
        pass


async def test_on_complete_without_stop_restarts_session(monkeypatch):
    monkeypatch.setattr(asr_bridge, "Recognition", _FakeRecognition)
    monkeypatch.setattr(asr_bridge._settings, "dashscope_api_key", "fake-key")
    _FakeRecognition.instances = []

    session = AliyunAsrSession(asyncio.get_running_loop())
    await session.start()
    first = _FakeRecognition.instances[0]
    assert first.started

    # Simulate the SDK's own silence watchdog (or a transient hiccup) firing
    # on_complete() without the user having asked to stop.
    first.callback.on_complete()

    assert len(_FakeRecognition.instances) == 2
    assert _FakeRecognition.instances[1].started
    assert session._recognition is _FakeRecognition.instances[1]
    assert session._queue.empty()  # no "closed" leaked to the client


async def test_on_complete_after_stop_emits_closed(monkeypatch):
    monkeypatch.setattr(asr_bridge, "Recognition", _FakeRecognition)
    monkeypatch.setattr(asr_bridge._settings, "dashscope_api_key", "fake-key")
    _FakeRecognition.instances = []

    session = AliyunAsrSession(asyncio.get_running_loop())
    await session.start()
    first = _FakeRecognition.instances[0]

    await session.stop()
    assert first.stopped

    # The SDK still fires on_complete once its worker drains — since stop()
    # already ran, this should close for good rather than restart.
    first.callback.on_complete()
    event = await session._queue.get()
    assert event == {"type": "closed"}
    assert len(_FakeRecognition.instances) == 1


# --- Volcengine protocol codec ------------------------------------------------


def test_encode_decode_full_client_request_roundtrip():
    params = {"audio": {"format": "pcm", "rate": 16000}, "request": {"model_name": "x"}}
    frame = asr_volcengine.encode_full_client_request(params, sequence=1)
    parsed = asr_volcengine.parse_response(
        _reflect_as_server_response(frame, asr_volcengine.MSG_TYPE_FULL_SERVER_RESPONSE)
    )
    assert parsed["type"] == "result"
    assert parsed["payload"] == params


def test_encode_decode_audio_only_request_roundtrip():
    audio = b"\x01\x02\x03\x04" * 10
    frame = asr_volcengine.encode_audio_only_request(audio, sequence=2)
    header_byte1 = frame[1]
    message_type = (header_byte1 >> 4) & 0x0F
    assert message_type == asr_volcengine.MSG_TYPE_AUDIO_ONLY_REQUEST


def test_parse_response_final_vs_partial_utterance():
    payload = {
        "result": {
            "text": "识别",
            "utterances": [
                {"text": "识别", "definite": True},
                {"text": "识", "definite": False},
            ],
        }
    }
    frame = _make_server_frame(payload)
    parsed = asr_volcengine.parse_response(frame)
    assert parsed["type"] == "result"
    assert parsed["payload"] == payload


def test_last_audio_packet_carries_negative_sequence():
    # Flags bit 1 = "last packet", bit 0 = "a sequence number follows". The
    # final packet must set both and carry a negative sequence.
    frame = asr_volcengine.encode_audio_only_request(b"", 7, is_last=True)
    assert frame[1] & 0x0F == asr_volcengine.FLAG_LAST_NEG_SEQUENCE
    import struct

    assert struct.unpack(">i", frame[4:8])[0] == -7


def test_handle_frame_emits_each_settled_utterance_once():
    # Responses are cumulative, so a settled utterance reappears in every later
    # response — it must only produce one "final".
    session = VolcengineAsrSession.__new__(VolcengineAsrSession)
    session._queue = asyncio.Queue()
    session._definite_sent = 0

    def drain():
        out = []
        while not session._queue.empty():
            out.append(session._queue.get_nowait())
        return out

    session._handle_frame(
        {
            "type": "result",
            "payload": {"result": {"utterances": [{"text": "第一句", "definite": True}]}},
        }
    )
    assert drain() == [{"type": "final", "text": "第一句"}]

    # Same settled utterance again, plus a new in-progress one.
    session._handle_frame(
        {
            "type": "result",
            "payload": {
                "result": {
                    "utterances": [
                        {"text": "第一句", "definite": True},
                        {"text": "第二", "definite": False},
                    ]
                }
            },
        }
    )
    assert drain() == [{"type": "partial", "text": "第二"}]

    # Second sentence settles.
    session._handle_frame(
        {
            "type": "result",
            "payload": {
                "result": {
                    "utterances": [
                        {"text": "第一句", "definite": True},
                        {"text": "第二句", "definite": True},
                    ]
                }
            },
        }
    )
    assert drain() == [{"type": "final", "text": "第二句"}]


def test_parse_response_server_error():
    frame = _make_error_frame(code=-1, message="内部错误")
    parsed = asr_volcengine.parse_response(frame)
    assert parsed["type"] == "server_error"
    assert parsed["code"] == -1
    assert parsed["message"] == "内部错误"


def _make_server_frame(payload: dict) -> bytes:
    import gzip
    import json
    import struct

    compressed = gzip.compress(json.dumps(payload).encode("utf-8"))
    header = bytes(
        [
            (asr_volcengine._PROTOCOL_VERSION << 4) | asr_volcengine._HEADER_SIZE_WORDS,
            (asr_volcengine.MSG_TYPE_FULL_SERVER_RESPONSE << 4)
            | asr_volcengine.FLAG_POS_SEQUENCE,
            (asr_volcengine.SERIALIZATION_JSON << 4) | asr_volcengine.COMPRESSION_GZIP,
            0x00,
        ]
    )
    body = struct.pack(">i", 1) + struct.pack(">I", len(compressed)) + compressed
    return header + body


def _make_error_frame(*, code: int, message: str) -> bytes:
    import gzip
    import json
    import struct

    compressed = gzip.compress(json.dumps({"message": message}).encode("utf-8"))
    header = bytes(
        [
            (asr_volcengine._PROTOCOL_VERSION << 4) | asr_volcengine._HEADER_SIZE_WORDS,
            (asr_volcengine.MSG_TYPE_SERVER_ERROR_RESPONSE << 4)
            | asr_volcengine.FLAG_NO_SEQUENCE,
            (asr_volcengine.SERIALIZATION_JSON << 4) | asr_volcengine.COMPRESSION_GZIP,
            0x00,
        ]
    )
    body = struct.pack(">i", code) + struct.pack(">I", len(compressed)) + compressed
    return header + body


def _reflect_as_server_response(client_frame: bytes, server_message_type: int) -> bytes:
    """Rewrites a client-encoded frame's message-type nibble so it can be fed
    back through parse_response — the payload bytes are otherwise identical,
    which is enough to test the shared header/payload codec logic."""
    header_byte1 = client_frame[1]
    flags = header_byte1 & 0x0F
    new_byte1 = (server_message_type << 4) | flags
    return client_frame[0:1] + bytes([new_byte1]) + client_frame[2:]


class _FakeVolcengineWebSocket:
    """Stand-in for a `websockets` connection.

    `immediate_end=True` simulates the server closing the socket right away
    (an unexpected drop); otherwise the fake "stays open" — `__anext__` parks
    on an event that only `close()` releases — until the test explicitly
    closes it.
    """

    def __init__(self, *, immediate_end: bool):
        self.sent: list[bytes] = []
        self.closed = False
        self._immediate_end = immediate_end
        self._close_event = asyncio.Event()

    async def send(self, data: bytes):
        self.sent.append(data)

    def __aiter__(self):
        return self

    async def __anext__(self):
        if self._immediate_end:
            raise StopAsyncIteration
        await self._close_event.wait()
        raise StopAsyncIteration

    async def close(self):
        self.closed = True
        self._close_event.set()


async def test_volcengine_session_start_requires_credentials(monkeypatch):
    monkeypatch.setattr(asr_volcengine._settings, "volcengine_api_key", "")
    monkeypatch.setattr(asr_volcengine._settings, "volcengine_asr_resource_id", "")

    session = VolcengineAsrSession(asyncio.get_running_loop())
    with pytest.raises(RuntimeError):
        await session.start()


async def test_volcengine_session_restarts_on_unexpected_close(monkeypatch):
    settings = asr_volcengine._settings
    monkeypatch.setattr(settings, "volcengine_api_key", "key")
    monkeypatch.setattr(settings, "volcengine_asr_resource_id", "resource")

    sockets: list[_FakeVolcengineWebSocket] = []

    async def _fake_connect(url, **kwargs):
        # First connection ends immediately (simulating an unexpected server
        # close); the second one stays open until the test closes it.
        ws = _FakeVolcengineWebSocket(immediate_end=len(sockets) == 0)
        sockets.append(ws)
        return ws

    monkeypatch.setattr(asr_volcengine.websockets, "connect", _fake_connect)

    session = VolcengineAsrSession(asyncio.get_running_loop())
    await session.start()
    assert len(sockets) == 1

    # Let the receive loop observe the immediate StopAsyncIteration (server
    # closed with no frames) and reconnect.
    await asyncio.sleep(0.05)
    assert len(sockets) == 2
    assert session._queue.empty()  # reconnected silently, nothing surfaced

    await session.stop()
