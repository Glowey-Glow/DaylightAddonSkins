-- LFG Forever: its window in the DaylightUI look (built on its first open; dressed in the same
-- frame it opens, from /lfg, its key, the minimap button and the addon compartment).
-- Dressed here:
--   * The window (a PortraitFrameTemplate copy): its portrait, gold frame and stone ground give way
--     to the window shell (its own opacity, border and bevel when it has a look of its own); its X,
--     its size grip without the gold.
--   * Its four side tabs on the window's right edge (the game's Group Finder three and its own,
--     always picked) as DaylightUI's side tabs.
--   * The two wells (results, filters) as DaylightUI's insets; the filters' two top tabs (Filters,
--     Whispers) as DaylightUI's tabs; its dropdowns, buttons, level boxes and scroll bars
--     DaylightUI's (by its walk); every role and group filter checkbox as a switch (their role
--     icons kept). Its class filters are dropdowns since 3.4.0 (Player class, Has class, No groups
--     with...); Player class, sized once to its longest choice in the game's font, is widened
--     (never narrowed) to that choice in the player's font after the walk (FitClassDropdown).
--   * Section headings: gold titles in the label ink (value ink under the mouse), their plus /
--     minus in the text ink, the 4 px gold divider a faint 1 px line. The warning icon stays.
--   * Its text links (Reset, Save filter, Clear, and each whisper's Remove /
--     Location / Invite) in the label ink, white under the mouse, gray when off; "My filters" (a
--     plain caret and label, left as it is drawn) and the report-a-bug link the same.
--   * Result rows (the game's Group Finder row templates in its own list): the blue bars (ground,
--     hover) a faint white wash; group / player dividers a quiet heading with a light label and
--     plus / minus; the invite, ask-to-join and delist buttons (silver menu buttons) DaylightUI's
--     buttons, their icons kept. Leader class colors, gray details, the delisted dimming, role
--     icons and the asked check stay; a name the game left gold (class unknown) in the value ink.
--     A Quests & Zones listing's details line (2.2.0, after a note icon) stays gray like the
--     activity line above it, in the window's text look.
--   * Whisper log rows: the blue hover a faint white wash; class-colored names stay.
--   * The Player ratings tab (1.5.0): its Recent allies heading and Clear link as the others; its
--     rows (the blue band and hover) a faint white wash. The stars (the rating itself) and the
--     red / silver / green rated names stay.
--   * The searching spinner and its label in the label ink; the settings cog without its brown.
-- Not here: the right-click menus (the game's menus, DaylightUI's), the listing tooltip and the
-- popups (Game windows), its settings page rows (they're built inside the game's protected
-- settings list; the Game settings window pack's pass covers the page), the minimap button
-- (DaylightUI's addon button drawer), the tab it adds to the game's Group Finder (DaylightUI's
-- Group Finder hides that window; with it off the tab stays as the game draws its neighbors).
-- The new-whisper flash on the Whispers tab stays.
-- 2.11.0: the Raid manager tab's sections (Raid controls, Raid settings, Raid groups) take the
-- filter sections' headings and rule, its Reset raid / Save new template links and "My templates"
-- the filter links' and "My filters"' inks; its buttons, boxes and checkboxes are the walk's.
-- 2.6.0: Compact mode's toggle (the spellbook's page arrows) as DaylightUI's page button, its
-- chevron turned the way it acts; its warning triangle stays. Every listing's details line (no
-- longer only Quests & Zones) takes the text look as before; a whisper's Location link now shows
-- the player's zone in place, in the same link inks.
-- 4.8.0: the invite details box (core/invitepopup.lua) under the game's party invite: a flat ground
-- and line of its own beside an invite a skin has dressed (Daylight UI's are), here the window
-- shell; its Edit Mode sample the shell too, in place of the game's dialog border. Beside an invite
-- left as the game draws it the box keeps the game's border, to match. Its title in the value ink,
-- its labels and Location link in the label ink, its gold rules faint lines. Class colors, icons,
-- stars, the red warnings and the Edit Mode highlight stay.
-- 4.8.0: its dropdown rows on the game's Settings page (core/settings.lua, art of its own rather than
-- the game's dropdown template, which the Game settings window pack goes by): Daylight UI's dropdown
-- and arrows, while that pack is on.
local _, ns = ...
if not ns.ok then return end

local KEY = "LFGForever"
-- (Its words are the game's serif font objects: the player's font goes on all of them.)
local CAPS = { window = true, controls = true, text = true, shadow = true, font = "daylight" }
ns.Target(KEY, "LFG Forever", CAPS)

local Usable = ns.Usable

local On = ns.PackKit(KEY).On
local Controls = ns.PackKit(KEY).Controls

local Kind = ns.Kind
local IsTexture = ns.IsTexture

local Ink = ns.PackKit(KEY).Ink

-- A blue (or gold) game bar: a faint white wash, plain blending.
local Wash = ns.PackKit(KEY).Wash

-- Gold art kept for its shape (+ / -, the spinner), in an ink.
local Tint = ns.PackKit(KEY).Tint

-- The game's gold, left on a name whose class it doesn't know.
local function IsGold(fs)
	if Kind(fs) ~= "FontString" then return false end
	local r, g, b = fs:GetTextColor()
	return math.abs(r - 1) < 0.05 and math.abs(g - 0.82) < 0.06 and b < 0.2
end

-- Its text look (font, size, outline, shadow from its page) on the strings there are now.
local TEXT_OPTS = { checks = false, scrollBars = false, fonts = true }
local function TextLook(f)
	if not ns.PlainText(KEY) then ns.Dress(f, TEXT_OPTS, 0, KEY) end
end

-- ---------------------------------------------------------------------------------------------
-- Text in font objects (links, section titles, report a bug): a button's font object sets its color
-- on every state change, so its words get font objects of ours in DaylightUI's inks (and its own
-- text look when it has one).
-- ---------------------------------------------------------------------------------------------

local fonts = {}
local function FontLike(base, ink)
	local name = "DaylightAddonSkinsLFGF" .. ink .. (base and base:GetName() or "")
	local f = fonts[name]
	if f then return f end
	f = CreateFont(name)
	if base then
		f:CopyFontObject(base)
		local path, size, flags = base:GetFont()
		if path and size and not ns.PlainText(KEY) then f:SetFont(ns.FontFor(KEY, path, size, flags)) end
	end
	local c = ns.Colors()[ink]
	if c then f:SetTextColor(c[1], c[2], c[3]) end
	fonts[name] = f
	return f
end

local function LinkFonts(btn, base)
	if Kind(btn) ~= "Button" or not ns.Once(btn) then return end
	local small = base or _G.GameFontNormalSmall
	btn:SetNormalFontObject(FontLike(small, "LABEL"))
	btn:SetHighlightFontObject(FontLike(small, "VALUE"))
	btn:SetDisabledFontObject(FontLike(small, "OFF"))
end

-- ---------------------------------------------------------------------------------------------
-- Rows
-- ---------------------------------------------------------------------------------------------

-- A silver menu button (UIMenuButtonStretchTemplate: nine pieces it swaps on press) as one of
-- DaylightUI's buttons: the pieces out of sight (their alpha outlasts the press swap), the Kit's
-- button look with its hover, press and off states.
local STRETCH = { "TopLeft", "TopRight", "BottomLeft", "BottomRight", "TopMiddle", "MiddleLeft",
	"MiddleRight", "BottomMiddle", "MiddleMiddle" }
local function FlatButton(btn, Kit)
	if not Controls() or Kind(btn) ~= "Button" or not ns.Once(btn) then return end
	for _, k in ipairs(STRETCH) do
		if IsTexture(btn[k]) then btn[k]:SetAlpha(0) end
	end
	Kit.Button(btn)
end

local function ResultRow(row, Kit)
	if not Usable(row) or not On() then return end
	local data = row.GetElementData and row:GetElementData()
	local divider = type(data) == "table" and type(data.data) == "table" and data.data.dividerType
	if divider or (IsTexture(row.ExpandIcon) and Kind(row.CategoryLabel) == "FontString") then
		Wash(row.ResultBG, 0.05)
		Wash(row.Highlight, 0.05)
		Tint(row.ExpandIcon)
		Tint(row.CollapseIcon)
		Ink(row.CategoryLabel, "LABEL")
		return
	end
	Wash(row.ResultBG, 0.03)
	Wash(row.Highlight, 0.06)
	Wash(row.Selected, 0.1)
	if IsGold(row.Name) then Ink(row.Name, "VALUE") end
	-- (2.2.0) A Quests & Zones listing's details line, made the first time its row shows one (after
	-- the window's text look went on): that look (left as is once it has it). Its gray stays.
	if Kind(row.LFGFNote) == "FontString" and not ns.PlainText(KEY) then ns.FollowFont(row.LFGFNote, KEY) end
	FlatButton(row.LFGFInvite, Kit)
	FlatButton(row.LFGFAskToJoin, Kit)
	-- (2.5.0) Its own red x on your own listing (listpanel.lua:151, the same row-button template as
	-- Invite); the game's DelistButton below stays hidden on its rows from 2.5.0. The x is kept.
	FlatButton(row.LFGFDelist, Kit)
	if Usable(row.DataDisplay) then FlatButton(row.DataDisplay.DelistButton, Kit) end
end

local function WhisperRow(row)
	if not Usable(row) or not On() then return end
	Wash(row.ResultBG, 0.03)
	Wash(row.Highlight, 0.06)
	if IsGold(row.Name) then Ink(row.Name, "VALUE") end
	LinkFonts(row.RemoveLink)
	LinkFonts(row.LocationLink)
	LinkFonts(row.InviteLink)
end

-- A Player ratings row (its listing row: the Group Finder's blue band and bar, built on its first
-- fill): the band and hover a wash. Its stars are the rating and keep their gold.
local function RatingRow(row)
	if not Usable(row) or not On() then return end
	Wash(row.ResultBG, 0.03)
	Wash(row.Highlight, 0.06)
	if IsGold(row.Name) then Ink(row.Name, "VALUE") end
end

-- ---------------------------------------------------------------------------------------------
-- Filter panel
-- ---------------------------------------------------------------------------------------------

-- Its 4 px gold divider: faded, and a 1 px faint line of ours in its middle (its height is part of
-- the section's layout, so it isn't changed).
local function Rule(tex)
	if not IsTexture(tex) or not ns.Once(tex) then return end
	tex:SetAlpha(0)
	local line = tex:GetParent():CreateTexture(nil, "ARTWORK")
	line:SetColorTexture(1, 1, 1, 0.08)
	line:SetHeight(1)
	line:SetPoint("LEFT", tex, "LEFT", 0, 0)
	line:SetPoint("RIGHT", tex, "RIGHT", 0, 0)
end

local function Section(section, Kit)
	if not Usable(section) or not ns.Once(section) then return end
	Rule(section.Divider)
	local header = section.Header
	if Kind(header) == "Button" then
		Tint(header.Icon)
		if IsTexture(header.Icon) then
			ns.HookOnce(header.Icon, "SetAtlas", function(icon) if On() then Tint(icon) end end, KEY)
		end
		-- Its title is the header's own string: the button's font objects color it per state.
		local large = _G.GameFontNormalLarge
		header:SetNormalFontObject(FontLike(large, "LABEL"))
		header:SetHighlightFontObject(FontLike(large, "VALUE"))
	elseif Kind(section.Title) == "FontString" then
		Ink(section.Title, "LABEL")
	end
	LinkFonts(section.HeaderLink)
	-- Its role / class / group checkboxes carry an icon, which the walk takes for an icon button
	-- and leaves: switched here one by one (the icon is a texture beside it and stays).
	if Controls() and type(section.FilterChecks) == "table" then
		for _, cb in ipairs(section.FilterChecks) do
			if Kind(cb) == "CheckButton" and ns.Once(cb) then Kit.Check(cb) end
		end
	end
end

-- "My filters" (and 2.11's "My templates", Shared.BuildSavedNames in core/filterpanel_shared.lua):
-- a bare caret and a label it swaps between two font objects on hover.
local function SavedNames(mine)
	if not Usable(mine) or not ns.Once(mine) then return end
	Ink(mine.Label, "LABEL")
	Tint(mine.Arrow)
	local function paint(over)
		if not On() then return end
		if ns.Kit then ns.Kit.Refont(mine.Label) end
		Ink(mine.Label, over and "VALUE" or "LABEL")
	end
	ns.ScriptOnce(mine, "OnEnter", function() paint(true) end, KEY)
	ns.ScriptOnce(mine, "OnLeave", function() paint(false) end, KEY)
end

local function FilterPanel(fp, Kit)
	if Controls() then Kit.Inset(fp) end
	for _, s in ipairs(fp.FilterSections or {}) do Section(s, Kit) end
	Section(fp.WhispersSection, Kit)
	Section(fp.RatingsSection, Kit)
	-- (3.4.0 made the nine player class boxes one "Player class" dropdown, WowStyle1DropdownTemplate,
	-- core/filterpanel_playerclass.lua: the walk's; its Select all / Unselect all links are gone.)
	for _, k in ipairs({ "ResetFiltersLink", "SaveNewFilterLink", "ClearChatLink" }) do
		LinkFonts(fp[k])
	end
	SavedNames(fp.MyFiltersDropdown)
	-- 2.11's Raid manager tab (fp.RaidManager, core/raidmanager.lua CreateRaidManager, built with
	-- the panel): its three sections are the filter sections' kind (Shared.BuildSection; Reset
	-- raid is the controls section's header link), "My templates" the "My filters" kind
	-- (Shared.BuildSavedNames), Save new template a header link. Its grid cells keep their own
	-- class and role art and red borders (they say who fits).
	local raid = fp.RaidManager
	if Usable(raid) then
		for _, k in ipairs({ "ControlsSection", "SettingsSection", "GroupsSection" }) do Section(raid[k], Kit) end
		LinkFonts(raid.SaveNewTemplateLink)
		SavedNames(raid.TemplatesDropdown)
	end
	local gear = fp.SettingsGear
	if Usable(gear) and IsTexture(gear.Icon) then gear.Icon:SetDesaturated(true) end
	-- The level boxes sit 10 px apart round a dash: the Kit's box padding is put in as text insets
	-- first, so their numbers don't run into each other.
	local range = fp.LevelRange
	if Usable(range) then
		for _, box in ipairs({ range.MinLevel, range.MaxLevel }) do
			if Kind(box) == "EditBox" then box:SetTextInsets(6, 6, 0, 0) end
		end
	end
	local log = fp.WhisperLog
	if Usable(log) and Usable(log.ScrollBox) then
		Kit.EachRow(log.ScrollBox, WhisperRow, "DaylightAddonSkinsLFGFWhispers")
	end
	local ratings = fp.PlayerRatings
	if Usable(ratings) and Usable(ratings.ScrollBox) then
		Kit.EachRow(ratings.ScrollBox, RatingRow, "DaylightAddonSkinsLFGFRatings")
	end
end

-- ---------------------------------------------------------------------------------------------
-- The window
-- ---------------------------------------------------------------------------------------------

local SIDE_TABS = { "ListingTab", "BrowsingTab", "WhoListingTab", "BetterTab" }
local GRIP_ART = { "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture" }

local function Spinner(spinner)
	if not Usable(spinner) then return end
	Ink(spinner.Label, "LABEL")
	if Usable(spinner.BackgroundFrame) then Tint(spinner.BackgroundFrame.Background, "OFF") end
	if Usable(spinner.AnimFrame) then Tint(spinner.AnimFrame.Circle, "LABEL") end
end

-- The filter panel's top tabs (Filters, Whispers, Player ratings) are sized by the game to their
-- words in the game's font, with the words' width then fixed: in the player's (wider) font they're
-- cut short. Each tab is measured again from its words as they are now, and the row laid out anew.
-- A moment after the window shows, once the walk and the text look have put the font on.
local function FitTabs(fp)
	local tabs = Usable(fp) and fp.TabSystem
	if not Usable(tabs) or type(tabs.tabs) ~= "table" then return end
	for _, tab in ipairs(tabs.tabs) do
		local label = tab.Text
		if Kind(label) == "FontString" and tab.UpdateTabWidth then
			label:SetWidth(0)
			pcall(tab.UpdateTabWidth, tab)
			-- (Since 2.1.0 it gives each label 13 px a side, more than the game's 5: kept.)
			local need = (label:GetStringWidth() or 0) + 26
			if (tab:GetWidth() or 0) < need and tab.SetTabWidth then pcall(tab.SetTabWidth, tab, need) end
		end
	end
	if tabs.Layout then pcall(tabs.Layout, tabs) elseif tabs.MarkDirty then pcall(tabs.MarkDirty, tabs) end
end

-- (3.4.0) The Player class dropdown (core/filterpanel_playerclass.lua:214-217): its width is set
-- once, from its longest choice measured in the game's GameFontHighlight (MeasureLayout,
-- core/filterpanel.lua:1108-1111: the choice + its text insets, 34, + 8 more), never again. In the
-- player's font a long choice ("Only Warrior, Paladin or Warlock", longer in German or Russian)
-- can be cut off. Measured again in the font its words have now, and widened to fit (never
-- narrowed). Its longest choice names the three widest class names ("Only A, B or C", its
-- English-only words, core/locale.lua:526-530); the words it shows now are measured too.
local CLASS_ROOM = 42   -- (Shared.DROPDOWN_TEXT_INSETS 34 + the nudges' 8, filterpanel_playerclass.lua:35-36)
local function FitClassDropdown(fp)
	local dd = Usable(fp) and fp.PlayerClassDropdown
	local text = Usable(dd) and dd.Text
	if Kind(text) ~= "FontString" then return end
	local path, size, flags = text:GetFont()
	if not path or not size then return end
	local probe = dd.__dasProbe
	if not probe then
		probe = dd:CreateFontString(nil, "ARTWORK")
		probe:Hide()
		dd.__dasProbe = probe
	end
	if not probe:SetFont(path, size, flags or "") then return end
	local function Width(s)
		probe:SetText(s)
		return ns.SafeNumber(probe:GetStringWidth()) or 0
	end
	-- The three widest class names, in the game's class order.
	local names, order = {}, _G.CLASS_SORT_ORDER
	local loc = _G.LOCALIZED_CLASS_NAMES_MALE
	if type(order) == "table" and type(loc) == "table" then
		for i, token in ipairs(order) do
			local n = loc[token]
			if type(n) == "string" and n ~= "" then names[#names + 1] = { n = n, w = Width(n), i = i } end
		end
	end
	table.sort(names, function(a, b) return a.w > b.w end)
	local widest = {}
	for i = 1, math.min(3, #names) do widest[i] = names[i] end
	table.sort(widest, function(a, b) return a.i < b.i end)
	local list = {}
	for i, e in ipairs(widest) do list[i] = e.n end
	local joined = #list > 1 and (table.concat(list, ", ", 1, #list - 1) .. " or " .. list[#list]) or (list[1] or "")
	local need = math.max(Width("Only " .. joined), Width(text:GetText() or ""))
	-- (Its text room as the dropdown's skin left it, when it can be read: at least LFG Forever's.)
	local have, inner = ns.SafeNumber(dd:GetWidth()), ns.SafeNumber(text:GetWidth())
	if not have or have <= 0 then return end
	local room = CLASS_ROOM
	if inner and inner > 0 and inner < have then room = math.max(room, have - inner + 8) end
	need = math.ceil(need + room)
	if need > have then dd:SetWidth(need) end
end

-- (3.8.0) The dungeon distance dropdown (core/filterpanel.lua:403-438): as wide as its longest choice
-- in the game's GameFontHighlight (+ the same 34), set once. Its choices are private to it, so it is
-- widened by as much as the choice it shows grows in the font its words have now (never narrowed).
local DISTANCE_ROOM = 34
local function FitDistanceDropdown(fp)
	local dd = Usable(fp) and fp.DungeonDistanceDropdown
	local text = Usable(dd) and dd.Text
	local game = _G.GameFontHighlight
	if Kind(text) ~= "FontString" or type(game) ~= "table" then return end
	local base = dd.__dasWidth or ns.SafeNumber(dd:GetWidth())
	local words = text:GetText()
	if not base or base <= DISTANCE_ROOM or type(words) ~= "string" or words == "" then return end
	dd.__dasWidth = base
	local probe = dd.__dasProbe
	if not probe then
		probe = dd:CreateFontString(nil, "ARTWORK")
		probe:Hide()
		dd.__dasProbe = probe
	end
	local function Width(path, size, flags)
		if not path or not size or not probe:SetFont(path, size, flags or "") then return 0 end
		probe:SetText(words)
		return ns.SafeNumber(probe:GetStringWidth()) or 0
	end
	local was, now = Width(game:GetFont()), Width(text:GetFont())
	if was <= 0 or now <= was then return end
	local need = math.ceil((base - DISTANCE_ROOM) * now / was + DISTANCE_ROOM)
	if need > (ns.SafeNumber(dd:GetWidth()) or 0) then dd:SetWidth(need) end
end

local function FitTabsSoon(fp)
	C_Timer.After(0, function()
		C_Timer.After(0, function()
			if On() then
				FitTabs(fp)
				FitClassDropdown(fp)
				FitDistanceDropdown(fp)
			end
		end)
	end)
end

local Toggle

local function Window(f, Kit)
	local content = f.Content
	if not Usable(content) or not ns.Once(f) then return end
	Kit.Window(content)
	ns.Shell(content, { window = true }, KEY)
	if Controls() then
		if Usable(f.CloseButton) then Kit.Close(f.CloseButton) end
		-- (The picked one is the template's own SelectedTexture, shown by SetChecked.)
		for _, k in ipairs(SIDE_TABS) do
			if Usable(f[k]) then Kit.SideTab(f[k]) end
		end
	end
	local grip = f.ResizeButton
	if Usable(grip) then
		for _, get in ipairs(GRIP_ART) do
			local tex = grip[get] and grip[get](grip)
			if IsTexture(tex) then tex:SetDesaturated(true) end
		end
	end
	local bug = content.ReportBug
	if Kind(bug) == "Button" and ns.Once(bug) then
		local small = _G.GameFontNormalSmall
		bug:SetNormalFontObject(FontLike(small, "LABEL"))
		bug:SetHighlightFontObject(FontLike(small, "VALUE"))
	end
	local list, fp = content.ListPanel, content.FilterPanel
	local skip = {}
	if Usable(list) then
		if Controls() then Kit.Inset(list) end
		Spinner(list.SearchingSpinner)
		if Usable(list.ScrollBox) then
			Kit.EachRow(list.ScrollBox, function(row) ResultRow(row, Kit) end, "DaylightAddonSkinsLFGFResults")
		end
	end
	if Usable(fp) then
		FilterPanel(fp, Kit)
		-- (3.8.0) The search box of the dungeon list: kept on UIParent, put in the open menu.
		if Controls() and Usable(fp.DungeonSearchBox) then Kit.EditBox(fp.DungeonSearchBox) end
		if Usable(fp.MyFiltersDropdown) then skip[fp.MyFiltersDropdown] = true end
	end
	-- (2.6.0) Compact mode's toggle: this pack's (Toggle), never the walk's.
	if Usable(f.CompactToggle) then
		skip[f.CompactToggle] = true
		Toggle(f, Kit)
	end
	-- Every control of the game's templates inside, on every show (sections come and go). Its two
	-- lists' rows are this pack's (rows = false): the walk's own row look would fight it.
	if Controls() and ns.Walk then ns.Walk(Kit, f, { rows = false, skip = skip }, nil, nil, KEY) end
	TextLook(f)
	FitTabsSoon(fp)
	ns.ScriptOnce(f, "OnShow", function()
		if not On() then return end
		TextLook(f)
		FitTabsSoon(fp)
	end, KEY)
end

-- (2.6.0) Compact mode's toggle, left of the Filters tab (on the list's right edge in Compact
-- mode): the spellbook's gold page arrows (window.lua:715-720), set again on every switch
-- (LayOutToggle, window.lua:730-745). DaylightUI's page button in their place, its chevron pointing
-- the way the toggle acts: left while the filters show (collapse), right while they're hidden
-- (expand). Its warning triangle in Compact mode stays, as the sections' warnings do.
Toggle = function(f, Kit)
	local t = f.CompactToggle
	local fp = f.Content and f.Content.FilterPanel
	if Kind(t) ~= "Button" or not Usable(fp) or not Controls() then return end
	local function Dir() return fp:IsShown() and "left" or "right" end
	local chevron = Kit.PageButton(t, Dir())
	if not chevron then return end
	local function Follow()
		if not On() then return end
		for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture" }) do
			local tex = t[get] and t[get](t)
			if IsTexture(tex) then Kit.Hide(tex) end
		end
		chevron:SetRotation(Kit.ROTATION[Dir()] or 0)
	end
	ns.HookOnce(t, "SetNormalTexture", Follow, KEY)
	ns.HookOnce(t, "SetPushedTexture", Follow, KEY)
	Follow()
end

-- ---------------------------------------------------------------------------------------------
-- The invite details box (4.8.0, core/invitepopup.lua Build :349-409, Draw :585-630)
-- ---------------------------------------------------------------------------------------------

-- It has no name and is kept to LFG Forever's own table. Each Draw picks the look (its Border or its
-- Flat shown), then sets the box's scale, and only after that measures its words, sizes and shows it:
-- dressed from that SetScale, before it is laid out and before it is drawn.
local INVITE_INSET = 6   -- the room the game's dialog border leaves round its line
local sampleShells = setmetatable({}, { __mode = "k" })

local function InviteLook(box, Kit)
	local lines = box.Lines
	local flat = box.Flat
	for _, r in ipairs({ flat:GetRegions() }) do
		if IsTexture(r) then Kit.Hide(r) end
	end
	ns.Shell(flat, { window = true }, KEY)
	local sample = CreateFrame("Frame", nil, box)
	sample:SetFrameLevel(box.Border:GetFrameLevel())
	sample:SetPoint("TOPLEFT", box, "TOPLEFT", INVITE_INSET, -INVITE_INSET)
	sample:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -INVITE_INSET, INVITE_INSET)
	sample:Hide()
	ns.Shell(sample, { window = true }, KEY)
	sampleShells[box] = sample
	ns.FontsIn(box, KEY)
	Ink(box.Title, "VALUE")
	Rule(box.TopRule)
	for _, line in pairs(lines) do
		if Kind(line.Label) == "FontString" then Ink(line.Label, "LABEL") end
		if line.Link then LinkFonts(line.Link, _G.GameFontNormal) end
		Rule(line.Texture)
	end
end

local function InviteBox(box)
	local Kit = ns.Kit
	if not Kit or not On() or type(box.Lines) ~= "table" then return end
	if not (Usable(box.Flat) and Usable(box.Border) and Usable(box.Sample) and Usable(box.Content)) then return end
	if ns.Once(box) then ns.Guard(InviteLook, box, Kit) end
	local shell = sampleShells[box]
	if not shell then return end
	-- (Its Sample is shown or hidden first thing in Draw.)
	local isSample = box.Sample:IsShown() == true
	shell:SetShown(isSample)
	box.Border:SetAlpha(isSample and 0 or 1)
end

-- Its border is the first frame made on it: that tells the box. (A string compare for every other
-- frame made, and nothing once it's found.)
local inviteFound = false
local function InviteMade(_, name, parent, template)
	if inviteFound or template ~= "DialogBorderDarkTemplate" or name ~= nil then return end
	if not Usable(parent) or parent:GetName() or parent:GetParent() ~= UIParent or not On() then return end
	-- (Filled right after: told apart by its Lines and Sample as it is drawn.)
	ns.HookOnce(parent, "SetScale", function(box)
		if type(box.Lines) == "table" and box.Sample and box.Flat then
			inviteFound = true
			InviteBox(box)
		end
	end, KEY)
end

-- ---------------------------------------------------------------------------------------------
-- Its dropdown rows on the game's Settings page (4.8.0, core/settings.lua :351-510)
-- ---------------------------------------------------------------------------------------------

-- A plain DropdownButton with art and a label of its own, an arrow button on each side. The row is
-- built inside the game's protected settings call and carries no script of its own there, by its
-- author's rule: dressed on the next frame, nothing put on the row itself or on any showing.
local function ArrowInk(arrow, chevron)
	local c = ns.Colors()
	local ink = arrow:IsEnabled() and c.TEXT or c.OFF
	if ink then chevron:SetVertexColor(ink[1], ink[2], ink[3], arrow:IsEnabled() and 1 or 0.5) end
end

local function SettingsRow(row, Kit)
	local dd = row.Dropdown
	if not Usable(dd) or not Usable(row.Previous) or not Usable(row.Next) or not ns.Once(dd) then return end
	local label = dd.Label
	Kit.Strip(dd)
	local s = Kit.Shell(dd, "input")
	ns.ScriptOnce(dd, "OnEnter", function() Kit.Paint(s, Kit.ROW_HOVER) end, KEY)
	ns.ScriptOnce(dd, "OnLeave", function() Kit.Paint(s, nil) end, KEY)
	if Kind(label) == "FontString" then
		ns.FollowFont(label, KEY)
		Ink(label, "VALUE")
	end
	for key, dir in pairs({ Previous = "left", Next = "right" }) do
		local arrow = row[key]
		local chevron = Kit.BareButton(arrow, dir)
		-- (Its icon and ground get their atlas again on every draw: their alpha outlasts that.)
		if IsTexture(arrow.Icon) then arrow.Icon:SetAlpha(0) end
		if IsTexture(arrow.Background) then arrow.Background:SetAlpha(0) end
		if chevron then
			ns.HookOnce(arrow, "SetEnabled", function(b) ArrowInk(b, chevron) end, KEY)
			ns.ScriptOnce(arrow, "OnLeave", function(b) ArrowInk(b, chevron) end, KEY)
			ArrowInk(arrow, chevron)
		end
	end
end

local SETTINGS = "BlizzardSettings"
local function SettingsRows()
	local mixin = _G.LFGForeverSettingsDropdownRowMixin
	if type(mixin) ~= "table" or type(mixin.Init) ~= "function" then return end
	-- (Rows copy the mixin as they're made, on the page's first opening: hooked before that.)
	ns.HookOnce(mixin, "Init", function(row)
		if not On() or not Controls() or not ns.Enabled(SETTINGS) or not ns.Controls(SETTINGS) then return end
		ns.Queue(row, function() if ns.Kit then SettingsRow(row, ns.Kit) end end, KEY)
	end, KEY)
end

-- The window as soon as it's there (built and shown in one call): from each way it opens, then a
-- watch for anything else.
local function Now()
	local f, Kit = _G.LFGForeverFrame, ns.Kit
	if Usable(f) and Usable(f.Content) and Usable(f.Content.FilterPanel) and Kit and On() then
		ns.Guard(Window, f, Kit)
	end
end

ns.Pack(KEY, "LFG Forever", function()
	ns.OnFrameMade(InviteMade)
	SettingsRows()
	for _, name in ipairs({ "LFGForever_ToggleWindow", "LFGForever_OnAddonCompartmentClick" }) do
		if type(_G[name]) == "function" then ns.HookOnce(nil, name, Now, KEY) end
	end
	-- (/lfg isn't hooked: it builds the window on UIParent (core/window.lua Prepare, CreateFrame
	-- "LFGForeverFrame"), whose making starts the looks while the watch below waits, and the
	-- window's own OnShow hooks (Window: the walk, TextLook) follow every later opening.)
	local mini = _G.LFGForeverMinimapButton
	if Usable(mini) then ns.ScriptOnce(mini, "OnClick", Now, KEY) end
	-- Its Search key (2.1.0, a key binding that clicks this button) opens the window too.
	local key = _G.LFGForeverSearchKeyButton
	if Usable(key) and key.HookScript then ns.ScriptOnce(key, "OnClick", Now, KEY) end
	ns.Watch(KEY, function()
		local f = _G.LFGForeverFrame
		return Usable(f) and Usable(f.Content) and Usable(f.Content.FilterPanel) and f or nil
	end, Window)
end, CAPS)
