-- dui: Skins
-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Auto Skinner (BETA, Auto.lua): its walk over every frame of the client (EnumerateFrames, about
-- 28,000 frames, each kept in a table all session) runs only while it's wanted: one of its addon
-- switches on (read at login), or the list of the addons it found opened (ns.AutoAddons: the All
-- Windows grid, Status, /skinsauto). Audit OPT-B-3, 2026-12-17: it walked at every login.
-- Every switch off (a fresh profile):
-- 1. The world up and a few seconds on: no walk (EnumerateFrames never called).
-- 2. A click, an addon loading, a top-level frame made: still none.
-- 3. The list opened (ns.AutoAddons): the walk runs.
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

Login()
RunTimers(3)
local ns = NSOF.DaylightAddonSkins
check("Addon Skins loaded", type(ns) == "table" and type(ns.AutoAddons) == "function")
if type(ns) ~= "table" or type(ns.AutoAddons) ~= "function" then return finish() end
check("1. every switch off, the world up: no walk over the client's frames", calls == 0, calls)
Fire("ADDON_LOADED", "SomeAddon")
Fire("GLOBAL_MOUSE_UP", "LeftButton")
CreateFrame("Frame", "SomeAddonWindow", UIParent)
RunTimers(2)
check("2. an addon loading, a click, a window made: still no walk", calls == 0, calls)
ns.AutoAddons()
RunTimers(1)
check("3. the list opened: the walk runs", calls > 0, calls)
-- 4. An addon found in an earlier session, loaded, no window of it seen yet: /skinsauto names it.
local auto = ns.AutoAddons
ns.AutoAddons = function()
	local list = auto()
	list[#list + 1] = { folder = "KnownFromBefore", label = "Known From Before", windows = 0 }
	return list
end
local ran, err = pcall(SlashCmdList.DAYLIGHTSKINSAUTO)
ns.AutoAddons = auto
check("4. /skinsauto with an addon known from before: no error", ran, err)
return finish()
