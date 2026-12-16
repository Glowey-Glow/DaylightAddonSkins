-- This plugin's own text in the player's language. The English text is the key and the fallback:
-- L["Font"] gives "Font" when the language has no line for it, so a missing line never breaks
-- anything. A line the language file doesn't have is looked up in DaylightUI's own translations
-- (the same phrase in DaylightUI's options reads the same here); nothing is stored on a miss.
--
-- Each language has a file next to this one that returns at once unless the client is in it:
--   local _, ns = ...
--   if ns.LOCALE ~= "deDE" then return end
--   local L = ns.L
--   L["Font"] = "Schrift"
-- Whole sentences with string.format holes, never sentences glued from pieces (word order
-- differs). Saved things stay English: setting keys, dropdown keys, slash words, addon names.
local ADDON, ns = ...

-- The engine is GloweyLib's Locale.lua (Libs\GloweyLib, loaded just before this file): ns.L,
-- ns.LOCALE (Daylight UI's own pick, its Home > Language, on from its ADDON_LOADED, which comes
-- before this plugin loads; its saved pick should it not be on yet; else the game's. enGB reads
-- enUS, esMX esES), a missing line looked up in Daylight UI's own translations (daylight), and
-- ns.Plural(n, one, many, few): the form of a word for a count, one, many and (Russian) few;
-- Korean and Chinese have one form (pick). The game's own words (GAME below) stay in the game's
-- language.

-- DaylightUI's translation of `key`, or nil (its table answers a miss with the key itself; rawget
-- reads only the lines it has).
local function Daylight(key)
	local D = _G.DaylightUI
	local L = type(D) == "table" and D.L
	if type(L) ~= "table" then return nil end
	local v = rawget(L, key)
	if type(v) == "string" then return v end
	return nil
end

-- Keys whose English is word for word one of the game's global strings (same case, punctuation
-- and holes), in the same sense: on a non-English client the game's own translation comes first,
-- before this plugin's line and DaylightUI's; ours stays as the fallback when the client lacks the
-- global. English clients keep ours. Left out on purpose: same words in another sense (Guide,
-- Controls, Border, Appearance, Hostile NPCs), and Friendly NPCs, whose game word would not match
-- its Hostile and Neutral neighbors.
-- (Not on an English game, nor for text picked in another language than the game's.)
local GAME = {
	["%s, %s"] = "LIST_DELIMITER",
	["Always"] = "ALWAYS",
	["Apply"] = "APPLY",
	["Minimap"] = "MINIMAP_LABEL",
	["None"] = "NONE",
	["Off"] = "OFF",
	["Style"] = "UNIT_NAMEPLATES_STYLE",
}

local L = ns.Locale.New(ADDON, ns, GAME, { daylight = true, plural = "pick" })

-- A keyword inside a sentence (a setting, button or command name), in the game's gold, as the
-- tour key-point band shows it. Passed as a %s argument: never a color code inside a line.
function ns.Pop(text)
	return "|cffffd100" .. tostring(text) .. "|r"
end

-- Where a Daylight UI page sits in its options window, as Daylight UI 3.0 words it: "Group › Page",
-- just "Group" when the page has the group's name (DaylightUI\Options\Registry.lua:997 Options.Path,
-- each part through its own translations, Registry.lua:52). Keyed by Daylight UI's page id; the
-- group and page labels are 3.0's (Options\Groups.lua:23-48 and each module's Options.lua). A key
-- naming only a group stands for the whole module (its switch, not one page).
local PAGES = {
	["QoL.qol"] = { "Automations", "Quality of Life" },             -- QoL\Options.lua:119
	["QoL.scenes"] = { "Automations", "Scenes" },                   -- QoL\Options.lua:471
	["QoL.loot"] = { "Minimap and info", "Loot feed" },             -- QoL\Options.lua:301
	["QoL.flight"] = { "Minimap and info", "Flight timer" },        -- QoL\Options.lua:368
	["InfoPanel.map"] = { "Minimap and info", "Minimap" },          -- InfoPanel\Options.lua:277
	["InfoPanel.xp"] = { "Minimap and info", "Experience bar" },    -- InfoPanel\Options.lua:135
	["InfoPanel.data"] = { "Minimap and info", "Data texts" },      -- InfoPanel\Options.lua:395
	["InfoPanel.meter"] = { "Minimap and info", "Meters" },         -- InfoPanel\MeterOptions.lua:551
	["Skins.skins"] = { "Game windows", "Game window skins" },      -- Skins\Options.lua:98
	["NPC.window"] = { "Game windows", "NPC window" },              -- Npc\Options.lua:10
	["Tooltip.tooltip"] = { "Tooltips", "Tooltips" },               -- Tooltip\Options.lua:118
	["Bags.bags"] = { "Bags", "Bags" },                             -- Bags\Options.lua:284
	["Bags.bags_viewer"] = { "Bags", "Bank and alts" },             -- Bags\Options.lua:403
	["Chat.chat"] = { "Chat", "Chat" },                             -- Chat\Options.lua:270
	["ActionBars.bars"] = { "Action bars", "Button look" },         -- ActionBars\Options.lua:1073
	["ActionBars.menus"] = { "Action bars", "Bag bar and menu" },   -- ActionBars\Options.lua:1075
	["Nameplates.bars"] = { "Nameplates", "Health & Names" },       -- Nameplates\Options.lua:294
	["Buffs.buffs"] = { "Buffs and alerts", "Buffs" },              -- Buffs\Options.lua:955
	["Quests.navigation"] = { "Quests", "Navigation" },             -- Quests\Options.lua:156
	["appearance"] = { "Look", "Appearance" },                      -- Options\Registry.lua:1904
	UnitFrames = { "Unit frames" },
	Quests = { "Quests" },
}
function ns.Where(pageId)
	local p = PAGES[pageId]
	if not p then return pageId end
	local group = Daylight(p[1]) or p[1]
	local page = p[2] and (Daylight(p[2]) or p[2])
	if not page or page == group then return group end
	return group .. " › " .. page
end

-- "what (Group › Page)" or "what (Group › Page, Group › Page)": what Daylight UI does, and where it
-- lives in its options. Each extra argument is a page id of PAGES.
function ns.In(what, pageId, other)
	local where = ns.Where(pageId)
	if other then where = string.format(L["%s, %s"], where, ns.Where(other)) end
	return string.format(L["%s (%s)"], what, where)
end
