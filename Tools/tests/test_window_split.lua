-- dui: Skins
-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- The old "Game windows" switch (key "Blizzard") turned into one switch per window (Windows.lua),
-- once in EACH Daylight UI profile (ruling 14, 2026-12-26), on Daylight UI's REAL core and saved
-- profiles. Before, one account-wide mark (blizzSplit) said it was done: a second profile with the
-- old switch off was never converted, and every game window was dressed in it although the player had
-- turned them all off.
-- 1. The first profile with the old switch off: every window's switch off, the old switch back on.
-- 2. A second profile with it off, at its own login later: the same.
-- 3. A profile converted before isn't converted again: a window the player turned on since stays on.
-- 4. A profile where the old switch was never off is left alone.
-- A login in another profile is another session: the profile is made the active one (DB.activeName,
-- DB.Repoint, as Daylight UI's own login does), and Windows.lua's login step runs again.
-- Must fail with the old form of Windows.lua's login step (`if db.blizzSplit then return end` before
-- `db.blizzSplit = true`).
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

local ADDON = "DaylightAddonSkins"
Login()
Advance(1)
local D, ns = DaylightUI, NSOF[ADDON]
local DB = D.DB

-- Windows.lua's own login step, taken from the real file (the rest of Daylight UI's login isn't
-- played a second time): the file run again on the real ns, only its me.On listened to.
local login
do
	local fh = assert(io.open(ADDON_ROOT .. "/Windows.lua", "rb"))
	local src = fh:read("*a"):gsub("^\239\187\191", "")
	fh:close()
	local me = setmetatable({ On = function(event, fn) if event == "Login" then login = fn end end }, { __index = ns.me })
	local proxy = setmetatable({}, { __index = function(_, k) if k == "me" then return me end return ns[k] end,
		__newindex = function(_, k, v) ns[k] = v end })
	assert(loadstring(src, "@" .. ADDON .. "/Windows.lua"))(ADDON, proxy)
end
check("Windows.lua's login step found, and Daylight UI's profiles", type(login) == "function" and type(DB) == "table"
	and type(DB.Repoint) == "function" and type(DB.sv) == "table" and type(DB.sv.profileData) == "table")
if #fails > 0 then return finish() end

local windows, total = {}, 0
for _, w in ipairs(ns.BLIZZ) do
	if w.id then
		windows[#windows + 1] = w
		total = total + 1
	end
end
check("the game windows' switches are there", total > 10, total)

local function Session(name)
	DB.activeName = name
	DB.Repoint()
	login()
	Advance(0.5)
	check("(session in profile " .. name .. ")", DB.ActiveName() == name, DB.ActiveName())
end
local function OffCount()
	local n = 0
	for _, w in ipairs(windows) do
		if D:Get(ADDON, w.key) == false then n = n + 1 end
	end
	return n
end
local function Old() return D:Get(ADDON, "Blizzard") end

local data = DB.sv.profileData
data["Split A"] = { general = {}, positions = {}, modules = { [ADDON] = { Blizzard = false } } }
data["Split B"] = { general = {}, positions = {}, modules = { [ADDON] = { Blizzard = false } } }
data["Split C"] = { general = {}, positions = {}, modules = { [ADDON] = {} } }
DaylightAddonSkinsDB = type(DaylightAddonSkinsDB) == "table" and DaylightAddonSkinsDB or {}
DaylightAddonSkinsDB.blizzSplit = nil   -- (never ran: the player updates now)

-- 1.
Session("Split A")
check("1. first profile: every window's own switch off", OffCount() == total, OffCount() .. " of " .. total)
check("1. first profile: the old switch back on", Old() ~= false, Old())
check("the sign of an existing player is kept (SkinsGuide.lua reads blizzSplit)", DaylightAddonSkinsDB.blizzSplit == true)

-- The player turns one window on again there.
local pick = windows[1]
D:Set(ADDON, pick.key, true)
check("one window turned on by hand in it", ns.BlizzOn(pick.id) == true and OffCount() == total - 1, OffCount())

-- 2.
Session("Split B")
check("2. second profile: every window's own switch off", OffCount() == total, OffCount() .. " of " .. total)
check("2. second profile: the old switch back on", Old() ~= false, Old())

-- 3.
Session("Split A")
check("3. back in the first: the window turned on by hand stays on", D:Get(ADDON, pick.key) == true, D:Get(ADDON, pick.key))
check("3. ... and the others stay off", OffCount() == total - 1, OffCount())
D:Set(ADDON, pick.key, false)
D:Set(ADDON, windows[2].key, true)
Session("Split A")
check("3. a third login there: still the player's own picks", D:Get(ADDON, pick.key) == false
	and D:Get(ADDON, windows[2].key) == true and OffCount() == total - 1, OffCount())

-- 4.
Session("Split C")
check("4. the old switch never off: every window stays on", OffCount() == 0, OffCount())
check("4. ... and the old switch as it was", Old() ~= false, Old())

return finish()
