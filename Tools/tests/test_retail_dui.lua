-- dui: Skins,QoL
-- client: retail
-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Addon Skins on retail (Daylight UI 3.4 runs on both games), on Daylight UI's REAL files with the
-- client's toc number 120107:
-- 1. The .toc lists both clients; it loads and logs in without an error.
-- 2. The game window packs do nothing: off by their switches, and no hook of theirs is made, also
--    once Blizzard addons load (their windows are not even listened to).
-- 3. The lists: the addons with a retail release, none of the Forever-only ones, no Blizzard grid.
-- 4. A pack for another addon still runs, and gets Daylight UI's Kit.
-- 5. Leatrix Plus's flight timer is given to Daylight UI only from 3.5.2, whose own runs on retail.
local out, fails, checks = {}, {}, 0
local function check(tag, ok, detail)
	checks = checks + 1
	out[#out + 1] = (ok and "ok   " or "FAIL ") .. tag .. (detail ~= nil and ("  [" .. tostring(detail) .. "]") or "")
	if not ok then fails[#fails + 1] = tag end
end

local ns = NSOF.DaylightAddonSkins
local toc = io.open(ADDON_ROOT .. "/DaylightAddonSkins.toc"):read("*a")
check("1. the .toc lists Forever and retail", toc:find("## Interface: 16001, 120107", 1, true) ~= nil)
check("1. Daylight UI takes this for retail", DaylightUI.IS_RETAIL == true)

local ran
ns.Pack("RetailTestAddon", "Retail Test Addon", function(Kit) ran = type(Kit) == "table" and type(Kit.Window) == "function" end)
-- (The game's own windows a pack would dress, there on retail too.)
local game = {}
local hooks = {}
for _, name in ipairs({ "ColorPickerFrame", "StopwatchFrame", "PlayerSpellsFrame", "SettingsPanel", "CharacterFrame",
	"GossipFrame", "MailFrame", "MerchantFrame", "ObjectiveTrackerFrame" }) do
	local f = _G[name] or CreateFrame("Frame", name, UIParent)
	_G[name] = f
	game[f] = name
	local hook = f.HookScript
	f.HookScript = function(self, script, fn)
		local src = debug.getinfo(fn, "S").source
		if src:find("DaylightAddonSkins/Packs/Blizzard", 1, true) then hooks[#hooks + 1] = name .. " " .. script end
		return hook(self, script, fn)
	end
end
Login()
FireAddonLoaded("RetailTestAddon")
for _, a in ipairs({ "Blizzard_PlayerSpells", "Blizzard_TimeManager", "Blizzard_Professions", "Blizzard_Settings" }) do FireAddonLoaded(a) end

-- 2.
check("2. Game Windows off", ns.Enabled("Blizzard") == false)
check("2. Game Settings off", ns.Enabled("BlizzardSettings") == false)
check("2. a window's own switch off", ns.BlizzOn("character") == false)
check("2. the game's windows not listened to", #hooks == 0, table.concat(hooks, ", "))
local shells = {}
for f, name in pairs(game) do
	if ns.Kit and ns.Kit.ShellOf and ns.Kit.ShellOf(f) then
		for _, k in ipairs({ f:GetChildren() }) do
			if tostring(MADE_BY[k]):find("DaylightAddonSkins", 1, true) then shells[#shells + 1] = name end
		end
	end
end
check("2. no game window dressed here", #shells == 0, table.concat(shells, ", "))

-- 3.
local n, bad = 0, {}
for _, key in ipairs(ns.order) do
	if type(ns.Listed) == "function" and ns.Listed(key) then n = n + 1 end
end
check("3. 18 addons listed", n == 18, n)
for _, key in ipairs({ "Polestar", "Questie", "Guildy", "Curator", "Blizzard", "BlizzardSettings" }) do
	if type(ns.Listed) ~= "function" or ns.Listed(key) then bad[#bad + 1] = key end
end
check("3. Forever-only addons and the game's windows not listed", #bad == 0, table.concat(bad, ", "))
local page = DaylightUI.Options.GetPage("DaylightAddonSkins.addons")
local titles = {}
for _, g in ipairs(page and page.groups or {}) do titles[#titles + 1] = tostring(g.label) end
check("3. All Windows has the Addons card", table.concat(titles, "|"):find(ns.L["Addons"], 1, true) ~= nil, table.concat(titles, "|"))
local blizz = false
for _, t in ipairs(titles) do if t == ns.L["Blizzard"] then blizz = true end end
check("3. and no Blizzard card", page ~= nil and not blizz)

-- 4.
check("4. another addon's pack ran with the Kit", ran == true)

-- 5.
LeaPlusDB = { ShowFlightTimes = "On", FasterLooting = "On" }
DaylightUI:Set("QoL", "flightTimer", true)
DaylightUI:Set("QoL", "fastLoot", true)
local seen = {}
for _, c in ipairs(ns.Conflicts(true)) do if c.addon == "Leatrix_Plus" then seen[c.item.key] = true end end
check("5. fast loot is Daylight UI's to take", seen.FasterLooting == true)
local own = ns.DaylightAtLeast(3, 5, 2)
check("5. the flight timer is Daylight UI's only where its own runs", (seen.ShowFlightTimes == true) == own, own)

local errs = {}
for i = 1, #ERRORS do errs[#errs + 1] = ERRORS[i]:sub(1, 500) end
check("no Lua errors", #errs == 0, #errs)
return table.concat(out, "\n") .. string.format("\n%s: %d checks, %d failed%s\n%s",
	#fails == 0 and "PASS" or "FAIL", checks, #fails, #fails > 0 and (" (" .. table.concat(fails, "; ") .. ")") or "",
	table.concat(errs, "\n--\n"))
