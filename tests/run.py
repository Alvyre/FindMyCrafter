# Runs FindMyCrafter outside the game, on a mock WoW client (tests/mock.lua), with Lua 5.1.
# Needs: pip install lupa
#
#   python3 tests/run.py tests/tests.lua     targeted tests, prints PASS/FAIL
#
# Optional second argument: the addon folder (default: the folder above tests/).
# Exit code 1 when a test fails.
import os, sys
import lupa.lua51 as L51

here = os.path.dirname(os.path.abspath(__file__))
script = sys.argv[1]
addon = sys.argv[2] if len(sys.argv) > 2 else os.path.dirname(here)
lua = L51.LuaRuntime(unpack_returned_tuples=True)
compile_chunk = lua.eval("function(src, name) local f, err = loadstring(src, name); if not f then error(err) end; return f end")

def read(path):
    with open(path, encoding="utf-8") as f:
        return f.read()

compile_chunk(read(os.path.join(here, "mock.lua")), "mock.lua")()
lua.execute("ADDON_NS = {}")
toc = read(os.path.join(addon, "FindMyCrafter.toc")).splitlines()
files = [l.strip().replace("\\", "/") for l in toc if l.strip() and not l.startswith("#")]
load_file = lua.eval("function(fn) fn('FindMyCrafter', ADDON_NS) end")
for name in files:
    load_file(compile_chunk(read(os.path.join(addon, name)), name))
out = compile_chunk(read(script), os.path.basename(script))()
sys.stdout.write(out)
sys.exit(1 if "FAIL " in out else 0)
