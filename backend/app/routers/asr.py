"""Streaming speech-to-text over WebSocket.

The client opens ws://.../asr/stream?token=<access_token>&engine=<aliyun|
volcengine>, sends raw 16 kHz PCM16 audio frames as binary messages, and
receives JSON transcript events ({"type": "partial"/"final"/"error", ...}).
Sending the text frame "__stop__" (or disconnecting) ends the session.
`engine` defaults to `settings.asr_default_engine`; an unrecognized value
closes the handshake with code 1008 (policy violation).

WebSocket routes can't use `Depends(oauth2_scheme)` — Starlette doesn't run the
header-based security scheme on the handshake — so we pull the token from the
query string and validate it manually. This is the repo's first WS endpoint;
the query-param auth pattern is established here.
"""

import asyncio
import logging

from fastapi import APIRouter, WebSocket, WebSocketDisconnect

from .. import security
from ..asr_engines import UnknownAsrEngine, create_asr_session
from ..config import get_settings

logger = logging.getLogger("pathpocket")

router = APIRouter(prefix="/asr", tags=["asr"])

_STOP = "__stop__"


@router.websocket("/stream")
async def stream(websocket: WebSocket) -> None:
    token = websocket.query_params.get("token")
    if not token:
        await websocket.close(code=4401)
        return
    try:
        security.decode_token(token, security.ACCESS)
    except Exception:
        # decode_token raises HTTPException (401) on bad/expired tokens; any
        # failure here means the handshake is unauthenticated.
        await websocket.close(code=4401)
        return

    engine = websocket.query_params.get("engine") or get_settings().asr_default_engine

    # Validate the engine *before* accepting the handshake: once we've
    # accepted, a client-side WebSocketDisconnect is only raised on an actual
    # close, so an unknown engine must be rejected pre-accept (same pattern as
    # the token check above) rather than accept-then-close.
    loop = asyncio.get_running_loop()
    try:
        session = create_asr_session(engine, loop)
    except UnknownAsrEngine:
        await websocket.close(code=1008)
        return

    await websocket.accept()

    try:
        await session.start()
    except Exception as exc:  # missing credentials / connect failure
        logger.warning("ASR session start failed (engine=%s): %s", engine, exc)
        await websocket.send_json({"type": "error", "message": "语音识别服务不可用"})
        await websocket.close(code=1011)
        return

    async def pump_events() -> None:
        try:
            async for event in session.events():
                await websocket.send_json(event)
        except (WebSocketDisconnect, RuntimeError):
            pass

    events_task = asyncio.create_task(pump_events())
    try:
        while True:
            message = await websocket.receive()
            if message.get("type") == "websocket.disconnect":
                break
            if (text := message.get("text")) is not None:
                if text == _STOP:
                    break
                continue
            if (data := message.get("bytes")) is not None:
                await session.send_audio_frame(data)
    except WebSocketDisconnect:
        pass
    finally:
        await session.stop()
        await events_task
        try:
            await websocket.close()
        except RuntimeError:
            pass
