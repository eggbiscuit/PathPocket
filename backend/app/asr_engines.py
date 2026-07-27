"""Dispatches an ASR WebSocket session to the requested engine.

Both session classes (`AliyunAsrSession`, `VolcengineAsrSession`) share the
same async interface — `start`/`send_audio_frame`/`stop`/`events` — and emit
the same event shape, so `routers/asr.py` can drive either one identically
without knowing which engine is behind it.
"""

import asyncio
from typing import Union

from .asr_bridge import AliyunAsrSession
from .asr_volcengine import VolcengineAsrSession

SUPPORTED_ASR_ENGINES = {"aliyun", "volcengine"}

AsrSession = Union[AliyunAsrSession, VolcengineAsrSession]


class UnknownAsrEngine(Exception):
    pass


def create_asr_session(engine: str, loop: asyncio.AbstractEventLoop) -> AsrSession:
    if engine == "aliyun":
        return AliyunAsrSession(loop)
    if engine == "volcengine":
        return VolcengineAsrSession(loop)
    raise UnknownAsrEngine(engine)
