-- dui: Skins
-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Auto Skinner (BETA, Auto.lua): its walk over every frame of the client (EnumerateFrames, about
-- 28,000 frames, each kept in a table all session) runs only while it's wanted: one of its addon
-- switches on (read at login), or the list of the addons it found opened (ns.AutoAddons: the All
-- Windows grid, Status, /skinsauto). Audit OPT-B-3, 2026-12-17: it walked at every login.
-- One addon's switch on (saved before this login, as after the reload a switch asks for):
-- 1. The world up: the walk runs, so that addon's windows are found and dressed.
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

local calls = 0
local enum = EnumerateFrames
EnumerateFrames = function(...) calls = calls + 1 return enum(...) end

-- Found in an earlier session (DaylightAddonSkinsDB.autoKnown) and switched on (its own setting).
DaylightAddonSkinsDB = DaylightAddonSkinsDB or {}
DaylightAddonSkinsDB.autoKnown = { SomeAddon = "Some Addon" }
-- (Saved as the login starts: the walk is decided a second after the world is up.)
Login()
local me = DaylightUI.API.For("DaylightAddonSkins")
local okSet, saved = pcall(me.Set, "DaylightAddonSkins", "auto.SomeAddon", true)
check("the switch saved", okSet and saved == true and DaylightUI.API.GetSetting("DaylightAddonSkins", "auto.SomeAddon") == true,
	tostring(saved))
check("no walk before the world has been up a second", calls == 0, calls)
RunTimers(3)
check("1. a switch on, the world up: the walk runs", calls > 0, calls)
return finish()
