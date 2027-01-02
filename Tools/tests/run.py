"""Addon Skins' offline tests: each Tools/tests/test_*.lua runs in a fresh Lua 5.1 state (lupa) with
ADDON_ROOT set to the repo, and returns its report; its last line is "PASS: n checks, 0 failed".

    python -I Tools/tests/run.py                every test
    python -I Tools/tests/run.py test_rxp_meter one test (name with or without .lua)

A test whose first line is "-- dui: Mod1,Mod2" runs on Daylight UI's real files instead (dui.py:
the installed core and those modules, then this addon's .toc); without Daylight UI it is skipped.

Left out of the zip players download (.pkgmeta ignores Tools). Needs `pip install lupa`.
"""
import glob
import io
import os
import sys

import lupa.lua51 as l51

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True   # (no __pycache__ beside the tests)
import dui  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(HERE))


def main():
    names = [a if a.endswith(".lua") else a + ".lua" for a in sys.argv[1:]]
    tests = [os.path.join(HERE, n) for n in names] if names else sorted(glob.glob(os.path.join(HERE, "test_*.lua")))
    failed = 0
    for path in tests:
        L = l51.LuaRuntime(unpack_returned_tuples=True)
        L.globals().ADDON_ROOT = ROOT.replace("\\", "/")
        with io.open(path, encoding="utf-8-sig") as fh:
            src = fh.read()
        comp = L.eval("function(src, n) local f, e = loadstring(src, n) if not f then error(e, 0) end return f end")
        mods = dui.mods_of(src)
        if not dui.needs(src):
            print("=== %s SKIP (the addon it runs on isn't installed)" % os.path.basename(path))
            continue
        if mods is not None and not dui.available():
            print("=== %s SKIP (no Daylight UI at %s)" % (os.path.basename(path), dui.ADDONS))
            continue
        try:
            if mods is not None:
                report = dui.run(path, mods)
            else:
                report = str(comp(src, "@" + os.path.basename(path))())
        except Exception as e:  # a Lua error is a failure
            report = "FAIL: " + str(e)
        ok = report.strip().splitlines()[-1].startswith("PASS")
        failed += 0 if ok else 1
        print("=== %s %s" % (os.path.basename(path), "PASS" if ok else "FAIL"))
        print(report)
    print("%d tests, %d failed" % (len(tests), failed))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
