"""Addon Skins on Daylight UI's REAL code, for a test whose first line is "-- dui: Mod1,Mod2"
(run.py hands those here). As Glowey's Essentials' Tools/tests/run.py: a fresh Lua 5.1 state
(lupa), the standalone harness's wow.lua (a permissive stand-in for the client:
E:/daylight/standalone-harness, or GLOWEY_HARNESS), stand_in.lua here, then the installed Daylight UI
exactly as the client loads it (each .toc in order, every file given its addon name and namespace;
DAYLIGHTUI_ADDONS, else the Forever AddOns folder): the core and the modules the first line names,
then this addon's own .toc. Daylight UI is All Rights Reserved: it is only read from where it is
installed, never copied here. Without it the test is skipped and passes.
"""
import io
import os
import re

import lupa.lua51 as l51

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
ADDON = "DaylightAddonSkins"
ADDONS = os.environ.get("DAYLIGHTUI_ADDONS", r"D:/World of Warcraft/_forever_/Interface/AddOns")
HARNESS = os.environ.get("GLOWEY_HARNESS", r"E:/daylight/standalone-harness")


def text(p):
    with io.open(p, encoding="utf-8-sig") as fh:
        return fh.read()


def available():
    return os.path.exists(os.path.join(ADDONS, "DaylightUI", "DaylightUI.toc"))


def mods_of(src):
    m = re.match(r"--\s*dui:\s*([\w,]*)", src)
    return None if m is None else tuple(x for x in m.group(1).split(",") if x)


def toc_files(folder, name):
    out = []
    for line in text(os.path.join(folder, name + ".toc")).splitlines():
        line = line.strip().replace("\\", "/")
        if not line or line.startswith("#"):
            continue
        if line.lower().endswith(".xml"):
            x, d = text(os.path.join(folder, line)), os.path.dirname(line)
            for m in re.finditer(r'<Script\s+file="([^"]+)"', x):
                out.append((d + "/" + m.group(1)).lstrip("/"))
        elif line.lower().endswith(".lua"):
            out.append(line)
    return out


def run(test_path, mods):
    src = text(test_path)
    # A "-- client: retail" line plays the retail client (DaylightUI/Core.lua:15 reads the toc number).
    retail = re.search(r"^--\s*client:\s*retail", src, re.M) is not None
    L = l51.LuaRuntime(unpack_returned_tuples=True)
    comp = L.eval("function(src, n) local f, e = loadstring(src, n) if not f then error(e, 0) end return f end")
    g = L.globals()
    g.ADDON_ROOT = ROOT.replace("\\", "/")
    comp(text(os.path.join(HARNESS, "wow.lua")), "@wow.lua")()
    comp(text(os.path.join(HERE, "stand_in.lua")), "@stand_in.lua")()
    if retail:
        L.execute('function GetBuildInfo() return "12.1.7", "71586", "Dec 22 2026", 120107 end')
    call = L.eval("function(f, a, ns, rel) local ok, e = pcall(f, a, ns) if not ok then LOADERR[#LOADERR+1] = rel .. ': ' .. tostring(e) end end")
    L.execute("LOADERR = {} NSOF = {}")

    def addon(folder, name):
        ns = L.eval("{}")
        g.NSOF[name] = ns
        for rel in toc_files(folder, name):
            call(comp(text(os.path.join(folder, rel)), "@" + name + "/" + rel), name, ns, name + "/" + rel)
        L.execute("FireAddonLoaded('%s')" % name)

    addon(os.path.join(ADDONS, "DaylightUI"), "DaylightUI")
    for mod in mods:
        addon(os.path.join(ADDONS, "DaylightUI_" + mod), "DaylightUI_" + mod)
    addon(ROOT, ADDON)
    loaderr = list(g.LOADERR.values())
    if loaderr:
        raise RuntimeError("files failed to load: " + "; ".join(loaderr))
    return str(comp(src, "@" + os.path.basename(test_path))())
