#!/usr/bin/env python3
"""Run simulated lifecycle checks through the Luau loadstring entrypoint."""
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def main():
    if len(sys.argv) != 2:
        raise SystemExit("Usage: python3 tests/run_luau_smoke.py /path/to/luau")
    source = (ROOT / "tests" / "smoke.lua").read_text(encoding="utf-8")
    clear_polyfill = "table.clear = function(t) for k in pairs(t) do t[k] = nil end end"
    entry = 'local chunk=assert(loadfile("StealAnEggHub.lua")); chunk()'
    if source.count(clear_polyfill) != 1 or source.count(entry) != 1:
        raise SystemExit("Smoke fixture structure changed; update this runner")
    source = source.replace(
        clear_polyfill,
        "local sharedEnv = {}\ngetgenv = function() return sharedEnv end",
    )
    bundle = (ROOT / "StealAnEggHub.lua").read_text(encoding="utf-8")
    source = source.replace(entry, "local chunk = assert(loadstring([====[" + bundle + "]====]))\nsetfenv(chunk, getfenv())\nchunk()")
    with tempfile.TemporaryDirectory(prefix="steal-egg-luau-test-") as temp:
        fixture = Path(temp) / "smoke.luau"
        fixture.write_text(source, encoding="utf-8")
        result = subprocess.run([sys.argv[1], str(fixture)], cwd=ROOT, check=False)
        raise SystemExit(result.returncode)


if __name__ == "__main__":
    main()
