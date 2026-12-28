-- This plugin's pages in DaylightUI's options, under the Plugins heading in the list on the left.
-- "All windows": the skin switches (Grid.lua), Addons and Blizzard. "Look and Feel": the switch that
-- keeps every window on DaylightUI's own settings, a picker, and the picked addon's settings (what
-- can be set for its windows alone, ns.Target's caps: its text, its window shell, its controls).
-- Each addon's settings open with its own switch, "Custom Settings": off, its rows are set
-- aside and the addon follows DaylightUI (or the switch for all windows); on, the rows are its look.
local _, ns = ...
if not ns.ok then return end

local L = ns.L
local FOLLOW = "followDaylight"

-- Whether an addon's page is set aside: its own switch is off and the all-windows switch is on.
local function followingFor(addon)
	local own = "look." .. addon .. ".own"
	return function(get)
		if get(own) == true then return false end
		return get(FOLLOW) ~= false
	end
end

-- Fonts: DaylightUI's, the addon's own, and every font shared through LibSharedMedia. Fonts that
-- other addons share after this file has run are added at login, into the same table.
local fonts = { daylight = L["Daylight UI Font"], addon = L["Addon's Font"] }
local function gatherFonts()
	local LSM = ns.LSM
	if not LSM then return end
	local ok, list = pcall(LSM.List, LSM, "font")
	if not ok or type(list) ~= "table" then return end
	for _, name in ipairs(list) do
		if type(name) == "string" and fonts[name] == nil then fonts[name] = name end
	end
end
gatherFonts()
local late = CreateFrame("Frame")
late:RegisterEvent("PLAYER_LOGIN")
late:SetScript("OnEvent", gatherFonts)

-- The accents an addon's page can pick: DaylightUI's own Accent choices, its gradients included.
local ACCENTS = { daylight = L["Daylight UI Accent"], gradient = L["Daylight Gradient"], class = L["Class Color"],
	classGradient = L["Class Gradient"], custom = L["Custom Color"], customGradient = L["Custom Gradient"] }
local ACCENT_ORDER = { "daylight", "gradient", "class", "classGradient", "custom", "customGradient" }
-- (DaylightUI's custom gradient, its colors set on General: only on a DaylightUI that has it.)
do
	local Style = type(_G.DaylightUI) == "table" and _G.DaylightUI.Style
	if not (type(Style) == "table" and type(Style.CustomAccentStops) == "function") then
		ACCENTS.customGradient = nil
		ACCENT_ORDER[#ACCENT_ORDER] = nil
	end
end

local OUTLINES = { keep = L["As the Addon Has It"], none = L["None"], thin = L["Thin"], thick = L["Thick"] }

-- The switch at the top of each tab of an addon's page: the addon's own settings, or DaylightUI's.
local function hintFor(addon)
	return function()
		return { type = "toggle", key = "look." .. addon .. ".own", label = string.format(L["Custom Settings for %s"], ns.targets[addon]),
			desc = string.format(L["On: this page's settings for %s. Off: follows %s on %s (choices here are kept)."],
				ns.targets[addon], ns.Pop(L["Use Daylight UI's Settings for All Windows"]), L["Look and Feel"]) }
	end
end

local function textGroups(addon, caps, tab)
	local at = "look." .. addon .. "."
	local following, hint = followingFor(addon), hintFor(addon)
	local items = {
		hint(),
		{ type = "dropdown", key = at .. "font", label = L["Font"], values = fonts,
		  desc = L["The font of this addon's text."], disabled = following },
		{ type = "dropdown", key = at .. "outline", label = L["Text Outline"], values = OUTLINES,
		  desc = L["The outline round this addon's text."], disabled = following },
	}
	if caps.shadow then
		items[#items + 1] = { type = "toggle", key = at .. "shadow", label = L["Text Shadow"],
			desc = L["A soft shadow under this addon's text."], disabled = following }
	end
	items[#items + 1] = { type = "slider", key = at .. "size", label = L["Text Size"], min = 0.8, max = 1.4, step = 0.05, unit = "%",
		desc = L["This addon's text size, relative to its own."], disabled = following }
	local groups = { { label = L["Font"], tab = tab, items = items } }
	if caps.colors then
		groups[#groups + 1] = { label = L["Text Colors"], tab = tab, items = {
			{ type = "toggle", key = at .. "daylightColors", label = L["Use Daylight UI's Text Colors"],
			  desc = L["Off: the addon's own text colors."], disabled = following },
		} }
		groups[#groups + 1] = { label = L["Accent"], tab = tab, items = {
			{ type = "dropdown", key = at .. "accentMode", label = L["Accent"], values = ACCENTS, order = ACCENT_ORDER,
			  desc = L["Daylight UI's accent (gradients included) or one for this addon only."],
			  disabled = following },
			{ type = "color", key = at .. "accent", label = L["Accent Color"],
			  desc = L["This addon's accent: its highlights, marks and arrow."],
			  disabled = function(get) return following(get) or get(at .. "accentMode") ~= "custom" end },
		} }
	end
	return groups
end

local function lookGroups(addon, caps, tab, lead)
	local at = "look." .. addon .. "."
	local following, hint = followingFor(addon), hintFor(addon)
	local groups = {}
	if caps.window then
		local items = {}
		if lead then items[#items + 1] = hint() end
		lead = false
		items[#items + 1] = { type = "toggle", key = at .. "ownOpacity", label = L["Custom Background Opacity"],
			desc = L["Off: Daylight UI's background opacity."], disabled = following }
		items[#items + 1] = { type = "slider", key = at .. "opacity", label = L["Background Opacity"], min = 0, max = 1, step = 0.05, unit = "%",
			desc = L["How solid this addon's window backgrounds are."],
			disabled = function(get) return following(get) or get(at .. "ownOpacity") ~= true end }
		-- (A pack's own note on what it covers, Polestar's: its house skin only.)
		groups[#groups + 1] = { label = L["Window Background"], tab = tab, items = items,
			desc = type(caps.note) == "string" and caps.note or nil }
		groups[#groups + 1] = { label = L["Window Border"], tab = tab, items = {
			{ type = "toggle", key = at .. "border", label = L["Border"],
			  desc = L["The border round this addon's windows."], disabled = following },
			{ type = "toggle", key = at .. "ownBorder", label = L["Custom Border Size"],
			  desc = L["Off: Daylight UI's border size."],
			  disabled = function(get) return following(get) or get(at .. "border") == false end },
			{ type = "slider", key = at .. "borderPx", label = L["Border Size"], min = 1, max = 16, step = 1, unit = "px",
			  desc = L["How thick the border is."],
			  disabled = function(get) return following(get) or get(at .. "border") == false or get(at .. "ownBorder") ~= true end },
			{ type = "toggle", key = at .. "gradientBorder", label = L["Gradient Window Borders"],
			  desc = L["Window borders follow this addon's accent when it's a gradient."],
			  disabled = function(get) return following(get) or get(at .. "border") == false end },
			{ type = "toggle", key = at .. "bevel", label = L["Bevel"],
			  desc = L["The soft light along the top of this addon's windows."], disabled = following },
		} }
	end
	if caps.controls then
		local items = {}
		if lead then items[#items + 1] = hint() end
		items[#items + 1] = { type = "toggle", key = at .. "controls", label = L["Dress Buttons, Boxes and Scroll Bars"],
			desc = L["Off: windows only; controls keep the addon's look. Applies after a reload."],
			disabled = following }
		groups[#groups + 1] = { label = L["Controls"], tab = tab, items = items }
	end
	return groups
end

local function addonPage(addon)
	local caps = ns.caps[addon] or {}
	local label = ns.targets[addon]
	local hasText, hasLook = caps.text, caps.window or caps.controls
	-- (A pack with only settings of its own, such as RestedXP's dock, still gets its cards.)
	if not hasText and not hasLook and type(caps.extra) ~= "function" then return nil end
	local tabs = hasText and hasLook
	local groups = {}
	if hasText then
		for _, g in ipairs(textGroups(addon, caps, tabs and L["Text Styling"] or nil)) do groups[#groups + 1] = g end
	end
	if hasLook then
		for _, g in ipairs(lookGroups(addon, caps, tabs and L["Appearance"] or nil, tabs or not hasText)) do groups[#groups + 1] = g end
	end
	-- The pack's own settings, on a tab of their own.
	if type(caps.extra) == "function" then
		local ok, extra = pcall(caps.extra, "look." .. addon .. ".", followingFor(addon), hintFor(addon))
		if ok and type(extra) == "table" then
			local tab = tabs and (caps.extraTab or label) or nil
			for _, g in ipairs(extra) do
				g.tab = tab
				groups[#groups + 1] = g
			end
		end
	end
	return { id = addon, label = label,
		desc = string.format(L["%s's look. Windows change at once; text and controls after a reload."], label),
		groups = groups }
end

-- All Windows: the switches only. The line at the top shows only while a skin is off after an
-- error or waits for a reload (Grid.lua, ns.BrokenLine); one Reload Interface, on the Addons card.
local pages = {
	{ id = "addons", label = L["All Windows"],
	  desc = L["Which windows get the Daylight UI look. Reload to apply."],
	  groups = {
		{ label = "", bare = true, items = { ns.BrokenLine() } },
		-- The switches: one grid per section (Grid.lua), each card the page's full width.
		{ label = L["Addons"], wide = true,
		  desc = L["Addons this plugin dresses. Not installed: click for a link."],
		  items = { ns.SkinGrid("addons") } },
		{ label = L["Blizzard"], wide = true,
		  desc = L["The game's own windows, one switch each."],
		  items = { ns.SkinGrid("blizzard") } },
		-- Addons with no pack, found on their own (Auto.lua): off until turned on. (Hidden while it
		-- found nothing: the grid row's own hidden, Grid.lua.)
		{ label = ns.AutoTitle(), wide = true,
		  desc = L["Addons with no skin get a basic Daylight UI look. Off until switched on."] .. " "
			.. L["In testing: some windows may look wrong."],
		  items = { ns.SkinGrid("auto") } },
	  } },
}

-- (Retail: the game's windows are Daylight UI's alone, Core.lua ns.RETAIL.)
if ns.RETAIL then table.remove(pages[1].groups, 3) end

-- Look and Feel: every addon's look on one page, in DaylightUI's page tabs (only the open tab's
-- cards are drawn, under the tab row). General: the switch for all windows and DaylightUI's own
-- look (its font, accent and window rows, on its own settings: Grid.lua, ns.DaylightLookGroups).
-- Text, Window, Controls and Extras: every addon's cards, each row hidden unless its addon is the
-- one picked ("lookPick"), so a tab shows only the picked one's cards (a card with no row to show
-- isn't drawn), then "Applies to": the addons the tab reaches, where one is picked.
local TAB_GENERAL, TAB_TEXT, TAB_WINDOW, TAB_CONTROLS, TAB_EXTRAS =
	L["General"], L["Text"], L["Window"], L["Controls"], L["Extras"]
local TAB_OF = { [L["Font"]] = TAB_TEXT, [L["Text Colors"]] = TAB_TEXT, [L["Accent"]] = TAB_TEXT,
	[L["Window Background"]] = TAB_WINDOW, [L["Window Border"]] = TAB_WINDOW, [L["Controls"]] = TAB_CONTROLS }
local TAB_ORDER = { TAB_TEXT, TAB_WINDOW, TAB_CONTROLS, TAB_EXTRAS }

local byTab = { [TAB_TEXT] = {}, [TAB_WINDOW] = {}, [TAB_CONTROLS] = {}, [TAB_EXTRAS] = {} }
local picks = {}
for _, addon in ipairs(ns.order) do
	local page = ns.Listed(addon) and addonPage(addon)
	if page then
		picks[#picks + 1] = addon
		for _, g in ipairs(page.groups) do
			local tab = TAB_OF[g.label] or TAB_EXTRAS
			g.tab = tab
			g.addon = addon
			for _, item in ipairs(g.items or {}) do
				local own = item.hidden
				item.hidden = function(get)
					if get(ns.LOOK_PICK) ~= addon then return true end
					return own ~= nil and own(get) or false
				end
			end
			local list = byTab[tab]
			list[#list + 1] = g
		end
	end
end
local looks = {
	{ label = L["Daylight UI's Look"], tab = TAB_GENERAL, items = {
		{ type = "toggle", key = FOLLOW, label = L["Use Daylight UI's Settings for All Windows"],
		  desc = string.format(L["On: every addon follows the Daylight UI font, colors, accent and opacity, except those with %s on."], ns.Pop(L["Custom Settings"])) },
	} },
}
for _, g in ipairs(ns.DaylightLookGroups(TAB_GENERAL)) do looks[#looks + 1] = g end

-- The addon the other tabs show until one is clicked in a tab's "Applies to" list: the first
-- addon from A to Z.
table.sort(picks, function(a, b) return ns.targets[a]:lower() < ns.targets[b]:lower() end)
ns.lookPickDefault = picks[1]
-- Under each tab's cards, the addons that tab's settings reach: a Custom Settings switch each, and
-- a click on a name shows that addon's settings above (Grid.lua, ns.LookList).
for _, tab in ipairs(TAB_ORDER) do
	local reach, seen = {}, {}
	for _, g in ipairs(byTab[tab]) do
		looks[#looks + 1] = g
		if g.addon and not seen[g.addon] then
			seen[g.addon] = true
			reach[#reach + 1] = g.addon
		end
	end
	if #reach > 0 then
		looks[#looks + 1] = { label = L["Applies To"], tab = tab, wide = true,
			desc = string.format(L["Switch on %s per addon; click a name to show its settings above."], ns.Pop(L["Custom Settings"])),
			items = { ns.LookList(reach) } }
	end
end
pages[#pages + 1] = { id = "look", label = L["Look and Feel"],
	desc = L["Font, text, accent and window look per addon."],
	groups = looks }

-- Guide Docks: RestedXP's guide (Packs/RXPGuides.lua), OpenXP's guide card (Packs/OpenXP.lua) and
-- Polestar's guide window (Packs/PolestarDock.lua), each card shown while its addon is loaded (its
-- rows' own hidden); the page itself is hidden while none of the three is (a page's hidden: Daylight
-- UI's Options/Registry.lua pageShown, passed on by RegisterModule and by GloweyLib's Hub.lua).
local GUIDES = { "RXPGuides", "OpenXP", "Polestar" }
local function NoGuide()
	local A = C_AddOns
	if not (A and A.IsAddOnLoaded) then return true end
	for _, folder in ipairs(GUIDES) do
		if A.IsAddOnLoaded(folder) then return false end
	end
	return true
end
local docks = {}
if ns.RXPGroup then docks[#docks + 1] = ns.RXPGroup() end
if ns.OpenXPGroup then docks[#docks + 1] = ns.OpenXPGroup() end
if ns.PolestarGroup then docks[#docks + 1] = ns.PolestarGroup() end
if #docks > 0 then
	table.insert(pages, 2, { id = "docks", label = L["Guide Docks"],
		desc = L["Dock a guide window under the quest tracker or in its place."],
		hidden = NoGuide, groups = docks })
end

-- Help: where each addon stands, the report to copy and the way to retry broken skins (Status.lua)
-- first, then the "Overlaps With Other Addons" window of every Glowey addon (GloweyLib Clash.lua;
-- rows: Clashes.lua), the Newer Version Alert switch (GloweyLib Update.lua) with What's New
-- (SkinsGuide.lua) and the choice window again (Choices.lua).
local help = {}
if ns.StatusGroup then help[#help + 1] = ns.StatusGroup() end
if ns.ClashGroup then help[#help + 1] = ns.ClashGroup() end
if ns.UpdateGroup then
	local updates = ns.UpdateGroup()
	-- (What's New, from the guide (GloweyLib Guide.lua, SkinsGuide.lua): the latest notes and their
	-- tour. Retake Tour is left out: Addon Skins has no tour besides What's New's.)
	if ns.Guide and ns.Guide.HelpGroup and type(updates.items) == "table" then
		for _, item in ipairs(ns.Guide.HelpGroup().items or {}) do
			if item.label == L["What's New"] then updates.items[#updates.items + 1] = item end
		end
	end
	help[#help + 1] = updates
end
help[#help + 1] = { label = L["Daylight UI Override"],
	desc = string.format(L["Features an addon shares with Daylight UI go to Daylight UI unless the addon is picked. Switch each one, or give all back, on %s."], ns.Pop(L["Look and Feel"])),
	items = {
		-- The button alone, centered under the text: no name of its own (it would only say the
		-- button's words again); the button's words are its text.
		{ type = "button", label = "", text = L["Show the Choices Again"],
		  desc = L["The first-login window, with every feature and current pick."],
		  func = function() if ns.ShowChoices then ns.ShowChoices(true) end end,
		  built = function(b, row)
			local function centre()
				b:ClearAllPoints()
				b:SetPoint("CENTER", row, "CENTER", 0, 0)
			end
			-- (After the row has put its control on the right.)
			C_Timer.After(0, centre)
			row:HookScript("OnShow", function() C_Timer.After(0, centre) end)
		  end },
	} }
pages[#pages + 1] = { id = "help", label = L["Help"],
	desc = L["Fix broken skins, copy a report, pick which addon does what."],
	groups = help }

ns.RegisterSettings(pages)
