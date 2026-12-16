-- dui: QoL,InfoPanel,Skins,Tooltip,Bags,Chat,ActionBars,Nameplates,Buffs,Quests,UnitFrames
-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Daylight UI 3.0 regrouped its options window (DaylightUI\Options\Groups.lua). The hints that say
-- where Daylight UI does a feature ("fast loot (Automations › Quality of Life)", Locales.lua
-- ns.In / ns.Where) must read exactly as Daylight UI's own path for that page: its
-- Options.Where(pageId) (Options\Groups.lua:106, Options.Path, Registry.lua:997), on its REAL code
-- with every module our packs point at. Then once more with Daylight UI's language table holding a
-- translation for each word, to show both sides take the same translation.
Login()
Advance(3)
if _G.DaylightUIInstaller then _G.DaylightUIInstaller:Hide() end
Advance(0.5)
if _G.DaylightUIInstaller then _G.DaylightUIInstaller:Hide() end

local out, fails, checks = {}, {}, 0
local function check(tag, ok, detail)
	checks = checks + 1
	out[#out + 1] = (ok and "ok   " or "FAIL ") .. tag .. (detail ~= nil and ("  [" .. tostring(detail) .. "]") or "")
	if not ok then fails[#fails + 1] = tag end
end

local ns = NSOF.DaylightAddonSkins
local O = DaylightUI.Options
check("Addon Skins and Daylight UI's options registry loaded", type(ns.Where) == "function" and type(O) == "table"
	and type(O.Where) == "function")
if not (type(ns.Where) == "function" and type(O) == "table" and type(O.Where) == "function") then
	return table.concat(out, "\n") .. "\nFAIL: " .. #fails
end

-- Every page id a pack passes to ns.In / ns.Where (Packs/*.lua).
local PAGES = { "QoL.qol", "QoL.loot", "QoL.flight", "QoL.scenes", "InfoPanel.map", "InfoPanel.xp", "InfoPanel.data",
	"InfoPanel.meter", "Skins.skins", "NPC.window", "Tooltip.tooltip", "Bags.bags", "Bags.bags_viewer", "Chat.chat",
	"ActionBars.bars", "ActionBars.menus", "Nameplates.bars", "Buffs.buffs", "Quests.navigation", "appearance" }
-- Whole-module hints name only the module's group (Groups.lua).
local GROUPS = { UnitFrames = "unitframes", Quests = "quests" }
local function groupLabel(id)
	for _, g in ipairs(O.GROUPS) do if g.id == id then return O.Text(g.label) end end
end

local function sweep(tag)
	for _, id in ipairs(PAGES) do
		local dui = O.Where(id)
		check(tag .. id .. " reads as Daylight UI's own path", dui ~= nil and ns.Where(id) == dui,
			tostring(ns.Where(id)) .. " / " .. tostring(dui))
	end
	for key, gid in pairs(GROUPS) do
		local want = groupLabel(gid)
		check(tag .. key .. " names its group", want ~= nil and ns.Where(key) == want, tostring(ns.Where(key)) .. " / " .. tostring(want))
	end
end
sweep("")

-- What the player reads in a hint (Packs/LeatrixPlus.lua FasterLooting).
check("fast loot hint", ns.In(ns.L["fast loot"], "QoL.qol") == "fast loot (Automations › Quality of Life)",
	ns.In(ns.L["fast loot"], "QoL.qol"))
check("two pages in one hint", ns.In(ns.L["its NPC window and skip-gossip"], "NPC.window", "QoL.qol")
	== "its NPC window and skip-gossip (Game windows › NPC window, Automations › Quality of Life)",
	ns.In(ns.L["its NPC window and skip-gossip"], "NPC.window", "QoL.qol"))

-- The same with a translation for every word (Daylight UI's table; Locales.lua reads it with rawget).
local L = DaylightUI.L
local words = { "Automations", "Quality of Life", "Scenes", "Minimap and info", "Loot feed", "Flight timer", "Minimap",
	"Experience bar", "Data texts", "Meters", "Game windows", "Game window skins", "NPC window", "Tooltips", "Bags",
	"Bank and alts", "Chat", "Action bars", "Button look", "Bag bar and menu", "Nameplates", "Health & Names",
	"Buffs and alerts", "Buffs", "Quests", "Navigation", "Look", "Appearance", "Unit frames" }
local saved = {}
for _, w in ipairs(words) do saved[w] = rawget(L, w) rawset(L, w, "<" .. w .. ">") end
sweep("translated: ")
for _, w in ipairs(words) do rawset(L, w, saved[w]) end

-- (Daylight UI's action buttons call the game's action API, which the stand-in hasn't got: those
-- errors, from its ActionBars files and the stand-in's timers, are the stand-in's gaps. Any error
-- from Addon Skins or GloweyLib counts.)
local errs = {}
for _, e in ipairs(ERRORS or {}) do
	local s = tostring(e)
	if s:find("DaylightAddonSkins", 1, true) or s:find("GloweyLib", 1, true) then errs[#errs + 1] = s end
end
check("no Lua errors from Addon Skins", #errs == 0, errs[1])
out[#out + 1] = (#fails == 0 and "PASS" or "FAIL") .. ": " .. checks .. " checks, " .. #fails .. " failed"
return table.concat(out, "\n")
