-- dui: Skins
-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Daylight UI's REAL Window Skins (the installed 2.8.3 build of 2026-12-10: one switch per window,
-- windows.<key>, DaylightUI_Skins/Defaults.lua ns.SWITCHES; its upgrade deletes the old group
-- switches packs.*). Addon Skins asked packs.system to leave Daylight UI's windows to it, which
-- answered "off" there, and drew a second box inside Daylight UI's own (the owner's layering
-- notice, 2026-12-10). ns.DaylightDressesGame must read the window's own switch:
-- 1. Every window on by default: the layering notice, Battle.net toast, character window, mail
--    and the System / NPC / Social / Collections groups are Daylight UI's.
-- 2. The layering notice's switch off: that window only is ours again; the group stays Daylight
--    UI's while another of its windows is on.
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
local ns = NSOF.DaylightAddonSkins
check("Addon Skins' namespace reachable", type(ns) == "table" and type(ns.DaylightDressesGame) == "function")
if type(ns) ~= "table" or type(ns.DaylightDressesGame) ~= "function" then return finish() end
local API = DaylightUI.API

check("Daylight UI 2.8.3 has per-window switches (windows.layering)", API.GetSetting("Skins", "windows.layering") == true,
	tostring(API.GetSetting("Skins", "windows.layering")))
check("and no group switch any more (packs.system)", API.GetSetting("Skins", "packs.system") == nil)

-- 1.
for _, w in ipairs({ "layering", "bntoast", "character", "spellbook", "professions", "loot", "rolecheck", "popups" }) do
	check("1. " .. w .. ": Daylight UI's", ns.DaylightDressesGame("system", w) == true)
end
check("1. mail: Daylight UI's", ns.DaylightDressesGame("social", "mail") == true)
check("1. gossip: Daylight UI's", ns.DaylightDressesGame("npc", "gossip") == true)
for _, g in ipairs({ "system", "npc", "social", "collections" }) do
	check("1. the " .. g .. " group: Daylight UI's", ns.DaylightDressesGame(g) == true)
end

-- 2.
DaylightUI:Set("Skins", "windows.layering", false)
check("2. layering off: ours", ns.DaylightDressesGame("system", "layering") == false)
check("2. the Battle.net toast still Daylight UI's", ns.DaylightDressesGame("system", "bntoast") == true)
check("2. the System group still Daylight UI's", ns.DaylightDressesGame("system") == true)
DaylightUI:Set("Skins", "windows.layering", true)

return finish()
