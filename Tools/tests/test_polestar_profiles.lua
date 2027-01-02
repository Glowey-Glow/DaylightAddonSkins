-- dui: Skins
-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Settings handed over from Polestar to Daylight UI, one record per Polestar profile (rulings 13, 13a
-- and 13b, 2026-12-26), on Daylight UI's REAL core, this addon's real Core.lua and Packs/Polestar.lua
-- and GloweyLib's real Handover.lua. Before, one record served the whole account: what one profile
-- had was given back in another, and the other's own setting was lost.
-- 1. An old account-wide record, two profiles: each gets its own copy (value and time) at once, one
--    that has its own record keeps it, and the old one is gone. Given back in each.
-- 2. Taken in each profile with that profile's own value, and given back there.
-- 3. Renamed (13a): the records move on PROFILES_CHANGED, the profile in use or not, a name with an
--    "@" in it and two renames in a row included.
-- 4. A new profile made from another has the other's records (under the cleaned name), an empty one
--    none; a deleted profile's are not a new one's of the same name.
-- 5. A profile replaced by a copy (in use or not): its records are exactly the other's, none where
--    that has none, with no setting read. A copy that didn't go through changes nothing.
-- 6. A pack whose scopes() is missing, empty or without the one in use isn't ready: nothing moves.
-- 7. A pack without a scope: exactly as before (key "<addon>/<key>", value and time).
-- Must fail with the old Core.lua: Key(addon, key) without its scope and Hand.Migrate without its
-- copy to every scope (1-5); Settle(...) not called in Migrate (3 and the deleted profile);
-- ns.HandoverScopeCopied / Hand.Copied left out (4, 5); Hand.Scope() without its Scopes() look (6);
-- and with the old Packs/Polestar.lua without its scope and scopes (1-5) and its wrapped New and Copy
-- (4, 5).
-- Polestar's profiles are a stand-in that does what its Core/Profiles.lua does with PolestarDB
-- (settings, profiles, profileActive, profileRenamed) and its messages.
local out, fails, checks = {}, {}, 0
local function check(tag, ok, detail)
	checks = checks + 1
	out[#out + 1] = (ok and "ok   " or "FAIL ") .. tag .. (detail ~= nil and ("  [" .. tostring(detail) .. "]") or "")
	if not ok then fails[#fails + 1] = tag end
end
local function finish()
	local errs = {}
	for i = 1, #ERRORS do errs[#errs + 1] = ERRORS[i]:sub(1, 400) end
	check("no Lua errors", #errs == 0, #errs)
	return table.concat(out, "\n") .. string.format("\n%s: %d checks, %d failed%s\n%s",
		#fails == 0 and "PASS" or "FAIL", checks, #fails, #fails > 0 and (" (" .. table.concat(fails, "; ") .. ")") or "",
		table.concat(errs, "\n--\n"))
end

Login()
Advance(3)
local ns = NSOF["DaylightAddonSkins"]
local JUNK, REPAIR = "qol.sellJunk", "qol.autoRepair"

-- ---- Polestar ----
PolestarDB = {
	profileActive = "Default",
	settings = { [JUNK] = false, [REPAIR] = false },
	profiles = { Raid = { [JUNK] = false, [REPAIR] = false } },
}
local listeners, gets = {}, 0
local PS, PR = {}, {}
_G.Polestar = PS
PS.Profiles = PR
function PS.On(msg, fn)
	listeners[msg] = listeners[msg] or {}
	table.insert(listeners[msg], fn)
end
local function Send(msg, ...) for _, fn in ipairs(listeners[msg] or {}) do fn(...) end end
function PS.Get(path)
	gets = gets + 1
	return PolestarDB.settings[path]
end
function PS.Set(path, v)
	PolestarDB.settings[path] = v
	Send("SETTING_CHANGED", path, v)
end
local function Changed(moved)
	if moved then Send("SETTING_CHANGED", "", nil) end
	Send("PROFILES_CHANGED")
end
local function Data(name)
	if name == PolestarDB.profileActive then return PolestarDB.settings end
	return PolestarDB.profiles[name]
end
local function Clone(t) local c = {} for k, v in pairs(t) do c[k] = v end return c end
local function Forget(name)
	local r = PolestarDB.profileRenamed
	if not r then return end
	r[name] = nil
	for from, to in pairs(r) do if to == name then r[from] = nil end end
end
function PR.Active() return PolestarDB.profileActive end
function PR.Exists(name) return type(name) == "string" and Data(name) ~= nil end
function PR.List()
	local list = {}
	if PolestarDB.profileActive ~= "Default" then list[1] = PolestarDB.profileActive end
	for name in pairs(PolestarDB.profiles) do if name ~= "Default" then list[#list + 1] = name end end
	table.sort(list)
	table.insert(list, 1, "Default")
	return list
end
function PR.Switch(name)
	if not PR.Exists(name) then return nil, "missing" end
	local moved = name ~= PolestarDB.profileActive
	if moved then
		local t = PolestarDB.profiles[name]
		PolestarDB.profiles[name] = nil
		PolestarDB.profiles[PolestarDB.profileActive] = PolestarDB.settings
		PolestarDB.settings, PolestarDB.profileActive = t, name
	end
	Changed(moved)
	return true
end
function PR.New(name, copyFrom)
	name = name:match("^%s*(.-)%s*$")
	if PR.Exists(name) then return nil, "taken" end
	local t = {}
	if copyFrom ~= nil then
		if not Data(copyFrom) then return nil, "missing" end
		t = Clone(Data(copyFrom))
	end
	Forget(name)
	PolestarDB.profiles[name] = t
	Changed(false)
	return name
end
function PR.Copy(from, to)
	if not Data(from) then return nil, "missing" end
	if not PR.Exists(to) then
		local made, why = PR.New(to, from)
		if not made then return nil, why end
		return true
	end
	if from == to then return true end
	local t = Clone(Data(from))
	if to == PolestarDB.profileActive then
		PolestarDB.settings = t
		Changed(true)
	else
		PolestarDB.profiles[to] = t
		Changed(false)
	end
	return true
end
function PR.Rename(old, new)
	if old == "Default" or not PR.Exists(old) or PR.Exists(new) then return nil end
	if old == PolestarDB.profileActive then
		PolestarDB.profileActive = new
	else
		PolestarDB.profiles[new], PolestarDB.profiles[old] = PolestarDB.profiles[old], nil
	end
	Forget(new)
	local r = PolestarDB.profileRenamed or {}
	for from, to in pairs(r) do if to == old then r[from] = new end end
	r[old] = new
	PolestarDB.profileRenamed = r
	Changed(false)
	return true
end
function PR.Delete(name)
	if name == "Default" or name == PolestarDB.profileActive then return nil end
	PolestarDB.profiles[name] = nil
	Forget(name)
	Changed(false)
	return true
end
PS.Theme = {
	Palette = function() return { skinId = "polestar" } end,
	Refresh = function() end,
	SkinKey = function() return "polestar" end,
	SkinId = function() return "polestar" end,
	SKIN_PAINT = {},
	Paint = { house = { window = function() end } },
}

-- ---- the records ----
DaylightAddonSkinsDB = type(DaylightAddonSkinsDB) == "table" and DaylightAddonSkinsDB or {}
local db = DaylightAddonSkinsDB
db.handover = type(db.handover) == "table" and db.handover or {}
db.handover.took = {}
db.asked = type(db.asked) == "table" and db.asked or {}
db.repaired = type(db.repaired) == "table" and db.repaired or {}
db.asked.Polestar = { sellJunk = true, autoRepair = true }
db.repaired.Polestar, db.repaired.ScopeTest, db.repaired.PlainTest = true, true, true
local function Took() return db.handover.took end
local function Rec(key, scope) return Took()["Polestar/" .. key .. (scope and ("@" .. scope) or "")] end
local function Is(rec, v, at) return type(rec) == "table" and rec.v == v and (at == nil or rec.at == at) end
local function Say(rec)
	if type(rec) ~= "table" then return tostring(rec) end
	return tostring(rec.v) .. " at " .. tostring(rec.at)
end
local function Held(prefix)
	local n, names = 0, {}
	for k in pairs(Took()) do
		if k:sub(1, #prefix) == prefix then
			n = n + 1
			names[n] = k
		end
	end
	table.sort(names)
	return n, table.concat(names, ", ")
end
local function Pass() Advance(1) end   -- (the pass a change asks for runs 0.3 s later)
local function Choose(daylight)
	ns.Choose("Polestar", "sellJunk", daylight)
	ns.Choose("Polestar", "autoRepair", daylight)
	Pass()
end

-- The account-wide records of before; the repair one already has one of its own in Raid.
Took()["Polestar/sellJunk"] = { v = "old", at = 111 }
Took()["Polestar/autoRepair"] = { v = "all", at = 222 }
Took()["Polestar/autoRepair@Raid"] = { v = "own", at = 5 }

-- The pack read now that Polestar is there; Daylight UI does its two bag switches, none of the others.
do
	local daylightHas, daylightRepairs = ns.DaylightHas, ns.DaylightRepairs
	ns.DaylightHas = function(scope, path) return scope == "Bags" and (path == "sellJunk" or path == "autoRepair") end
	ns.DaylightRepairs = function() return true end
	local fh = assert(io.open(ADDON_ROOT .. "/Packs/Polestar.lua", "rb"))
	local src = fh:read("*a"):gsub("^\239\187\191", "")
	fh:close()
	assert(loadstring(src, "@DaylightAddonSkins/Packs/Polestar.lua"))("DaylightAddonSkins", ns)
	ns.DaylightHas, ns.DaylightRepairs = daylightHas, daylightRepairs
end
check("Polestar's settings are registered for the hand-over", ns.handovers.Polestar ~= nil)
if not ns.handovers.Polestar then return finish() end
Pass()

-- ---- 1. The old account-wide record ----
check("1. the profile in use has its copy", Is(Rec("sellJunk", "Default"), "old", 111), Say(Rec("sellJunk", "Default")))
check("1. the other profile has its copy too, never opened", Is(Rec("sellJunk", "Raid"), "old", 111), Say(Rec("sellJunk", "Raid")))
check("1. ... each a record of its own", Rec("sellJunk", "Default") ~= nil and Rec("sellJunk", "Default") ~= Rec("sellJunk", "Raid"))
check("1. a profile with its own record keeps it", Is(Rec("autoRepair", "Raid"), "own", 5), Say(Rec("autoRepair", "Raid")))
check("1. ... the one without gets the copy", Is(Rec("autoRepair", "Default"), "all", 222), Say(Rec("autoRepair", "Default")))
check("1. the account-wide records are gone", Rec("sellJunk") == nil and Rec("autoRepair") == nil)
check("1. the settings stay off", PS.Get(JUNK) == false and PolestarDB.profiles.Raid[JUNK] == false)
Choose(false)
check("1. given back in the profile in use", PS.Get(JUNK) == "old" and PS.Get(REPAIR) == "all", tostring(PS.Get(JUNK)))
check("1. ... its records gone, the other profile's kept", Rec("sellJunk", "Default") == nil
	and Is(Rec("sellJunk", "Raid"), "old", 111) and PolestarDB.profiles.Raid[JUNK] == false)
PR.Switch("Raid")
Pass()
check("1. ... and in the other one as it comes into use, its own value", PS.Get(JUNK) == "old" and PS.Get(REPAIR) == "own",
	tostring(PS.Get(JUNK)) .. ", " .. tostring(PS.Get(REPAIR)))
check("1. nothing is held any more", Held("Polestar/") == 0, select(2, Held("Polestar/")))

-- ---- 2. Each profile's own value ----
PS.Set(JUNK, "r")
PR.Switch("Default")
PS.Set(JUNK, "d")
Choose(true)
check("2. taken in Default with its value", Is(Rec("sellJunk", "Default"), "d") and PS.Get(JUNK) == false, Say(Rec("sellJunk", "Default")))
check("2. ... nothing taken in the one not in use", Rec("sellJunk", "Raid") == nil and PolestarDB.profiles.Raid[JUNK] == "r")
PR.Switch("Raid")
Pass()
check("2. taken in Raid with its own value", Is(Rec("sellJunk", "Raid"), "r") and PS.Get(JUNK) == false, Say(Rec("sellJunk", "Raid")))
check("2. ... Default's record as it was", Is(Rec("sellJunk", "Default"), "d"), Say(Rec("sellJunk", "Default")))
check("2. no record without a profile", Rec("sellJunk") == nil and Rec("autoRepair") == nil)
Choose(false)
check("2. given back in Raid: Raid's own", PS.Get(JUNK) == "r" and PS.Get(REPAIR) == "own", tostring(PS.Get(JUNK)))
PR.Switch("Default")
Pass()
check("2. given back in Default: Default's own", PS.Get(JUNK) == "d" and PS.Get(REPAIR) == "all", tostring(PS.Get(JUNK)))
Choose(true)
PR.Switch("Raid")
Pass()
PR.Switch("Default")
Pass()
check("(taken again in both)", Is(Rec("sellJunk", "Default"), "d") and Is(Rec("sellJunk", "Raid"), "r"), select(2, Held("Polestar/")))

-- ---- 3. Renamed ----
local at = type(Rec("sellJunk", "Raid")) == "table" and Rec("sellJunk", "Raid").at or -1
PR.Rename("Raid", "Raid Two")
Pass()
check("3. a profile not in use renamed: its records moved at once", Is(Rec("sellJunk", "Raid Two"), "r", at)
	and Is(Rec("autoRepair", "Raid Two"), "own") and Rec("sellJunk", "Raid") == nil and Rec("autoRepair", "Raid") == nil,
	select(2, Held("Polestar/")))
check("3. ... the others' untouched", Is(Rec("sellJunk", "Default"), "d"), Say(Rec("sellJunk", "Default")))
PR.Switch("Raid Two")
Pass()
check("3. ... in use under its new name: the same record, not taken anew", Is(Rec("sellJunk", "Raid Two"), "r", at),
	Say(Rec("sellJunk", "Raid Two")))
PR.Rename("Raid Two", "Team@Home")
Pass()
check("3. the profile in use renamed, an \"@\" in its name", Is(Rec("sellJunk", "Team@Home"), "r", at)
	and Rec("sellJunk", "Raid Two") == nil, select(2, Held("Polestar/")))
PR.Rename("Team@Home", "Between")
PR.Rename("Between", "Raid")
Pass()
check("3. renamed twice in a row, back to its first name", Is(Rec("sellJunk", "Raid"), "r", at)
	and Rec("sellJunk", "Team@Home") == nil and Rec("sellJunk", "Between") == nil, select(2, Held("Polestar/")))
Choose(false)
check("3. given back after the renames: its own value", PS.Get(JUNK) == "r" and PS.Get(REPAIR) == "own", tostring(PS.Get(JUNK)))
Choose(true)

-- ---- 4. A new profile ----
local dAt = type(Rec("sellJunk", "Default")) == "table" and Rec("sellJunk", "Default").at or -1
local made = PR.New("  Second  ", "Default")
check("4. made from Default, its name cleaned: Polestar's answer passed on", made == "Second", made)
check("4. ... Default's records under the new name, before anything else runs", Is(Rec("sellJunk", "Second"), "d", dAt)
	and Is(Rec("autoRepair", "Second"), "all"), Say(Rec("sellJunk", "Second")))
PR.New("Empty")
Pass()
check("4. an empty new profile: no records", Rec("sellJunk", "Empty") == nil and Rec("autoRepair", "Empty") == nil)
PR.Switch("Second")
Pass()
Choose(false)
check("4. given back in the new profile: what Default had", PS.Get(JUNK) == "d" and PS.Get(REPAIR) == "all", tostring(PS.Get(JUNK)))
check("4. ... Default's and Raid's records kept", Is(Rec("sellJunk", "Default"), "d", dAt) and Is(Rec("sellJunk", "Raid"), "r"))
PS.Set(JUNK, "s")
Choose(true)
check("(taken again in Second, its value changed)", Is(Rec("sellJunk", "Second"), "s"), Say(Rec("sellJunk", "Second")))

-- ---- 5. A profile replaced by a copy ----
gets = 0
local ok = PR.Copy("Default", "Raid")
check("5. copied over one not in use: its records are exactly Default's, its own gone", ok == true
	and Is(Rec("sellJunk", "Raid"), "d", dAt) and Is(Rec("autoRepair", "Raid"), "all"),
	Say(Rec("sellJunk", "Raid")) .. "; " .. Say(Rec("autoRepair", "Raid")))
check("5. ... with no setting read for it", gets == 0, gets)
Pass()
PR.Switch("Raid")
Pass()
Choose(false)
check("5. given back there: Default's value, not the replaced one", PS.Get(JUNK) == "d" and PS.Get(REPAIR) == "all", tostring(PS.Get(JUNK)))
Choose(true)
PR.Copy("Second", "Raid")
Pass()
check("5. copied over the one in use: Second's record", Is(Rec("sellJunk", "Raid"), "s") and PS.Get(JUNK) == false, Say(Rec("sellJunk", "Raid")))
local before = Say(Rec("sellJunk", "Second"))
local none = PR.Copy("Nowhere", "Second")
check("5. a copy that didn't go through: nothing changed", none == nil and Say(Rec("sellJunk", "Second")) == before, Say(Rec("sellJunk", "Second")))
PR.Copy("Empty", "Raid")
check("5. copied from one without records: none left", Rec("sellJunk", "Raid") == nil and Rec("autoRepair", "Raid") == nil,
	Say(Rec("sellJunk", "Raid")))
Pass()
Choose(false)
check("5. ... and nothing given back over its settings", PS.Get(JUNK) == nil and PS.Get(REPAIR) == nil, tostring(PS.Get(JUNK)))
Choose(true)
PR.Copy("Second", "Third")
check("5. copied to a new name: made with Second's records", PR.Exists("Third") and Is(Rec("sellJunk", "Third"), "s"), Say(Rec("sellJunk", "Third")))
Pass()
PR.Delete("Third")
Pass()
PR.New("Third")
Pass()
check("4. a deleted profile's records aren't a new one's of that name", Rec("sellJunk", "Third") == nil, Say(Rec("sellJunk", "Third")))

-- ---- 6. scopes() that can't say ----
local value = { k = "cur" }
local scopesNow
local def = {
	scope = function() return "S1" end,
	get = function(key) return value[key] end,
	set = function(key, v) value[key] = v end,
	list = { { key = "k", label = "k", ours = function() return true end } },
}
db.asked.ScopeTest, db.asked.PlainTest = { k = true }, { k = true }
Took()["ScopeTest/k"] = { v = "old", at = 7 }
for _, case in ipairs({
	{ "missing" },
	{ "empty", function() return {} end },
	{ "no list", function() return nil end },
	{ "without the one in use", function() return { "S2", "S3" } end },
}) do
	scopesNow = case[2]
	def.scopes = scopesNow
	ns.Handover("ScopeTest", def)
	Pass()
	ns.HandoverScopeCopied("ScopeTest", "S1", "S2")
	Pass()
	local n, names = Held("ScopeTest/")
	check("6. scopes() " .. case[1] .. ": nothing taken, given or moved", n == 1 and Is(Took()["ScopeTest/k"], "old", 7)
		and value.k == "cur", names .. "; " .. tostring(value.k))
end
def.scopes = function() return { "S1", "S2" } end
ns.HandoverScopeChanged()
Pass()
check("6. scopes() there at last: a copy to each, the old one gone", Is(Took()["ScopeTest/k@S1"], "old", 7)
	and Is(Took()["ScopeTest/k@S2"], "old", 7) and Took()["ScopeTest/k"] == nil, select(2, Held("ScopeTest/")))

-- ---- 7. A pack without a scope ----
local plain = { k = "on", kept = false }
db.asked.PlainTest.kept = true
Took()["PlainTest/kept"] = { v = "was", at = 9 }
ns.Handover("PlainTest", {
	get = function(key) return plain[key] end,
	set = function(key, v) plain[key] = v end,
	list = { { key = "k", label = "k", ours = function() return true end },
		{ key = "kept", label = "kept", ours = function() return true end } },
})
Pass()
check("7. taken under its plain key", Is(Took()["PlainTest/k"], "on") and type(Took()["PlainTest/k"].at) == "number"
	and plain.k == false, Say(Took()["PlainTest/k"]))
ns.HandoverScopeChanged()
ns.HandoverScopeCopied("PlainTest", "A", "B")
Pass()
local n, names = Held("PlainTest/")
check("7. a record from before unchanged, no key with a scope", n == 2 and Is(Took()["PlainTest/kept"], "was", 9)
	and not names:find("@", 1, true), names)
ns.GiveBack("PlainTest")
Pass()
check("7. given back: the values from before, no record left", plain.k == "on" and plain.kept == "was"
	and Held("PlainTest/") == 0, tostring(plain.k) .. ", " .. tostring(plain.kept))

return finish()
