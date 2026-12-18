#!/bin/sh
set -eu
cd "$(dirname "$0")"
ffmpeg -hide_banner -loglevel error -y -f lavfi -i 'sine=frequency=523:duration=4' -c:a libmp3lame -b:a 128k -write_xing 0 clean.mp3
python3 - <<'PY'
import random
from pathlib import Path

clean = Path('clean.mp3').read_bytes()
start, end = len(clean) // 3, len(clean) * 2 // 3
noise = random.Random(1).randbytes(end - start)
fixtures = {
    'truncated': clean[:start],
    'zeros': clean[:start] + bytes(end - start) + clean[end:],
    'noise': clean[:start] + noise + clean[end:],
    'missing-middle': clean[:start] + clean[end:],
}
for name, data in fixtures.items():
    Path(name + '.mp3').write_bytes(data)
PY
