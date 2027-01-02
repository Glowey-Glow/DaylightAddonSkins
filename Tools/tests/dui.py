"""Addon Skins on Daylight UI's REAL code, for a test whose first line is "-- dui: Mod1,Mod2"
(run.py hands those here). As Glowey's Essentials' Tools/tests/run.py: a fresh Lua 5.1 state
(lupa), the standalone harness's wow.lua (a permissive stand-in for the client:
E:/daylight/standalone-harness, or GLOWEY_HARNESS), stand_in.lua here, then the installed Daylight UI
exactly as the client loads it (each .toc in order, every file given its addon name and namespace;
DAYLIGHTUI_ADDONS, else the Forever AddOns folder): the core and the modules the first line names,
then this addon's own .toc. Daylight UI is All Rights Reserved: it is only read from where it is
installed, never copied here. Without it the test is skipped and passes.
A "-- polestar: real" line loads the installed Polestar too (its folder and Polestar_Skins, read
where they are, before this addon as its OptionalDeps has it), with text that has a size
(text_metrics.lua) and frames where their anchors put them (REAL_GEOMETRY).
A "-- rxp: real" line does the same with the installed RestedXP Guides, on the files its .toc gives
this client but its guides (a test brings a guide of its own). It is looked for beside Daylight UI,
then in the other profiles' AddOns folders (RXP_ADDONS names another).
"""
import csv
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


# (Left out: its guides, and the parts beside the guide window.)
RXP_SKIP = r"(?i)(guides|lang)/|DB/forever/db\.lua|(HSBatching|Talents|ItemUpgrades|CptStadicsVendorTreasures|Tips)\.lua"


def rxp_folder():
    """The AddOns folder RestedXP Guides is installed in, or None."""
    profiles = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(ADDONS.rstrip("/\\"))))), "_forever_profiles")
    root = os.path.dirname(os.path.dirname(os.path.dirname(ADDONS.rstrip("/\\"))))
    looks = [os.environ.get("RXP_ADDONS"), ADDONS]
    for base in (profiles, root, os.path.join(root, "_forever_profiles")):
        if os.path.isdir(base):
            looks += [os.path.join(base, d, "Interface", "AddOns") for d in sorted(os.listdir(base))]
    for p in looks:
        if p and os.path.exists(os.path.join(p, "RXPGuides", "RXPGuides.toc")):
            return p
    return None


def strings_file():
    """The client's own strings (E:/daylight/gamedata, the newest build exported), or None."""
    base = os.environ.get("GLOWEY_GAMEDATA", r"E:/daylight/gamedata")
    found = [os.path.join(base, d, "dbfilesclient", "globalstrings.csv") for d in sorted(os.listdir(base))] if os.path.isdir(base) else []
    found = [p for p in found if os.path.exists(p)]
    return found[-1] if found else None


def game_strings():
    with io.open(strings_file(), encoding="utf-8-sig", newline="") as fh:
        return {r["BaseTag"]: r["TagText_lang"] for r in csv.DictReader(fh)}


def available():
    return os.path.exists(os.path.join(ADDONS, "DaylightUI", "DaylightUI.toc"))


def mods_of(src):
    m = re.match(r"--\s*dui:\s*([\w,]*)", src)
    return None if m is None else tuple(x for x in m.group(1).split(",") if x)


def xml_files(folder, rel):
    out, d = [], os.path.dirname(rel)
    for m in re.finditer(r'<(?:Script|Include)\s+file="([^"]+)"', re.sub(r"(?s)<!--.*?-->", "", text(os.path.join(folder, rel)))):
        p = (d + "/" + m.group(1).replace("\\", "/")).lstrip("/")
        if not os.path.exists(os.path.join(folder, p)):   # named from the addon's own folder
            p = m.group(1).replace("\\", "/")
        out.extend(xml_files(folder, p) if p.lower().endswith(".xml") else [p])
    return out


def toc_files(folder, name, skip=None):
    out = []
    for line in text(os.path.join(folder, name + ".toc")).splitlines():
        line = line.strip().replace("\\", "/")
        # ("file [AllowLoadGameType a,b]": only for the clients it names; Forever's is camelot.)
        m = re.match(r"(.*?)\s*\[AllowLoadGameType\s+([^\]]+)\]$", line)
        if m:
            if "camelot" not in m.group(2):
                continue
            line = m.group(1)
        if not line or line.startswith("#") or (skip and re.match(skip, line)):
            continue
        if line.lower().endswith(".xml"):
            out.extend(xml_files(folder, line))
        elif line.lower().endswith(".lua"):
            out.append(line)
    return out


def needs(src):
    """Whether what the test asks for is installed (the real Polestar or RestedXP Guides)."""
    if re.search(r"^--\s*rxp:\s*real", src, re.M) and not (rxp_folder() and strings_file()):
        return False
    return not re.search(r"^--\s*polestar:\s*real", src, re.M) or os.path.exists(os.path.join(ADDONS, "Polestar", "Polestar.toc"))


def run(test_path, mods, setup=None):
    src = text(test_path)
    polestar = re.search(r"^--\s*polestar:\s*real", src, re.M) is not None
    rxp = re.search(r"^--\s*rxp:\s*real", src, re.M) is not None
    # A "-- client: retail" line plays the retail client (DaylightUI/Core.lua:15 reads the toc number).
    retail = re.search(r"^--\s*client:\s*retail", src, re.M) is not None
    L = l51.LuaRuntime(unpack_returned_tuples=True)
    comp = L.eval("function(src, n) local f, e = loadstring(src, n) if not f then error(e, 0) end return f end")
    g = L.globals()
    g.ADDON_ROOT = ROOT.replace("\\", "/")
    version = re.search(r"^## Version:\s*(\S+)", text(os.path.join(ADDONS, "DaylightUI", "DaylightUI.toc")), re.M)
    g.DUI_VERSION = version.group(1) if version else None
    comp(text(os.path.join(HARNESS, "wow.lua")), "@wow.lua")()
    comp(text(os.path.join(HERE, "stand_in.lua")), "@stand_in.lua")()
    if polestar or rxp:
        comp(text(os.path.join(HERE, "text_metrics.lua")), "@text_metrics.lua")()
        L.execute("REAL_GEOMETRY = true")
        g.READ = text
    if polestar:
        # (Saved settings are there before the addon loads: a player's, on the Atlas layout.)
        L.execute('''PolestarDB = { settings = { ui = { scale = 0.8, notesOpen = true, textSize = 0.9, compact = true,
            skin = "polestar", layout = "atlas", width = 338, upcomingOpen = true, upcoming = 2, pos = { 1200, 800 } } }, welcomeSeen = 1 }''')
    if setup:
        setup(L)
    if retail:
        L.execute('function GetBuildInfo() return "12.1.7", "71586", "Dec 22 2026", 120107 end')
    call = L.eval("function(f, a, ns, rel) local ok, e = pcall(f, a, ns) if not ok then LOADERR[#LOADERR+1] = rel .. ': ' .. tostring(e) end end")
    L.execute("LOADERR = {} NSOF = {}")

    def addon(folder, name, skip=None):
        ns = L.eval("{}")
        g.NSOF[name] = ns
        for rel in toc_files(folder, name, skip):
            call(comp(text(os.path.join(folder, rel)), "@" + name + "/" + rel), name, ns, name + "/" + rel)
        L.execute("FireAddonLoaded('%s')" % name)

    addon(os.path.join(ADDONS, "DaylightUI"), "DaylightUI")
    for mod in mods:
        addon(os.path.join(ADDONS, "DaylightUI_" + mod), "DaylightUI_" + mod)
    if polestar:
        # (Polestar_Skins loads on demand: LOAD_SKINS() runs it, as C_AddOns.LoadAddOn does.)
        addon(os.path.join(ADDONS, "Polestar"), "Polestar")
        g.LOAD_SKINS = lambda: addon(os.path.join(ADDONS, "Polestar_Skins"), "Polestar_Skins")
    if rxp:
        g.STRINGS = L.table_from(game_strings())
        comp(text(os.path.join(HERE, "rxp_stand_in.lua")), "@rxp_stand_in.lua")()
        addon(os.path.join(rxp_folder(), "RXPGuides"), "RXPGuides", RXP_SKIP)
    addon(ROOT, ADDON)
    loaderr = list(g.LOADERR.values())
    if loaderr:
        raise RuntimeError("files failed to load: " + "; ".join(loaderr))
    return str(comp(src, "@" + os.path.basename(test_path))())
