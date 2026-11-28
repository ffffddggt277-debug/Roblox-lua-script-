#!/usr/bin/env python3
"""Check the game-specific guard with a fresh Luau global environment."""
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def main():
    if len(sys.argv) != 2:
        raise SystemExit("Usage: python3 tests/run_wrong_game.py /path/to/luau")
    source = (ROOT / "tests" / "smoke.lua").read_text(encoding="utf-8")
    source = source[:source.index('local chunk=assert(loadfile("StealAnEggHub.lua")); chunk()')]
    source = source.replace('GameId=10563114921', 'GameId=1')
    source = source.replace('table.clear = function(t) for k in pairs(t) do t[k] = nil end end',
                            'local sharedEnv = {}\ngetgenv = function() return sharedEnv end')
    bundle = (ROOT / "StealAnEggHub.lua").read_text(encoding="utf-8")
    source += '''
local chunk = assert(loadstring([====[''' + bundle + ''']====]))
setfenv(chunk, getfenv()); chunk()
local gui = assert(playerGui:FindFirstChild("StealAnEggHub"))
local function click(text)
    for _, obj in ipairs(gui:GetDescendants()) do
        if obj:IsA("TextButton") and obj.Text == text then obj.MouseButton1Click:Fire(); return end
    end
    error("Missing button: "..text)
end
click("English language")
click("Scan field eggs")
assert(gui:FindFirstChild("Status", true).Text:find("Open Steal An Egg", 1, true))
click("Auto pick up nearby egg (once): OFF")
assert(gui:FindFirstChild("Status", true).Text:find("Open Steal An Egg", 1, true))
assert(calls.carry == nil and calls.sync == nil)
run.Heartbeat:Fire(10)
assert(calls.carry == nil and calls.sync == nil)
print("Wrong universe guard: OK")
'''
    with tempfile.TemporaryDirectory(prefix="egg-wrong-game-") as temp:
        fixture = Path(temp) / "guard.luau"
        fixture.write_text(source, encoding="utf-8")
        raise SystemExit(subprocess.run([sys.argv[1], str(fixture)], cwd=ROOT, check=False).returncode)


if __name__ == "__main__":
    main()
