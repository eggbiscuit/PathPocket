"""Volcengine streaming ASR verification — run once real credentials exist.

Run from backend/:  .venv/bin/python scripts/asr_volc_demo.py [path-to-16k-pcm]

This exercises `VolcengineAsrSession` end-to-end against the real service and
prints every event it emits. Unlike scripts/asr_demo.py (Aliyun), there's no
official SDK to cross-check against, so this script is also the first real
check of whether `asr_volcengine.py`'s protocol assumptions (WebSocket URL,
auth headers, request JSON shape, response `utterances`/`definite` fields)
actually match the live service — see the module docstring in asr_volcengine.py
for what's still unverified. Expect to need small field/URL corrections here
after reading the actual error responses the console/docs turn up.

If no PCM file is given, generates 2s of silence so the connection + protocol
wiring can be exercised even without real speech (expect no transcript — the
point is to observe whether the handshake and framing are accepted at all).
"""

import asyncio
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from app.asr_volcengine import VolcengineAsrSession  # noqa: E402
from app.config import get_settings  # noqa: E402


async def main() -> None:
    settings = get_settings()
    if not (
        settings.volcengine_app_id
        and settings.volcengine_access_token
        and settings.volcengine_asr_resource_id
    ):
        print(
            "VOLCENGINE_APP_ID / VOLCENGINE_ACCESS_TOKEN / "
            "VOLCENGINE_ASR_RESOURCE_ID 未全部设置 — 无法连真实服务。"
        )
        return

    if len(sys.argv) > 1:
        with open(sys.argv[1], "rb") as f:
            audio = f.read()
        print(f"loaded {len(audio)} bytes PCM from {sys.argv[1]}")
    else:
        audio = b"\x00\x00" * 16000 * 2  # 2s silence @ 16kHz PCM16
        print("no PCM file given — using 2s silence")

    loop = asyncio.get_running_loop()
    session = VolcengineAsrSession(loop)

    print("connecting...")
    try:
        await session.start()
    except Exception as exc:
        print(f"start() failed: {exc!r}")
        return
    print("connected, sending audio")

    async def pump_events() -> None:
        async for event in session.events():
            print(f"event: {event}")

    events_task = asyncio.create_task(pump_events())

    frame = 3200  # 100ms @ 16kHz PCM16
    for i in range(0, len(audio), frame):
        await session.send_audio_frame(audio[i : i + frame])
        await asyncio.sleep(0.1)

    await session.stop()
    try:
        await asyncio.wait_for(events_task, timeout=5)
    except asyncio.TimeoutError:
        events_task.cancel()
    print("done")


if __name__ == "__main__":
    asyncio.run(main())
