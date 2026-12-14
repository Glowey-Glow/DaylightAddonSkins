-- Questie 12.20 and later: My Journey (QuestieJourneyFrame) and its note window
-- (QuestieJourneyNoteFrame). Before 12.20 both were AceGUI windows, which Daylight UI's own Questie
-- skin dresses (QuestieJourneyFrame.frame); now they're windows of the settings window's kind
-- (QuestieOptionsWindow.Create, PortraitFrameTemplate), which nothing dressed. Read from Questie
-- 12.20.0: Modules/Journey/Window, tabs and Details. An older Questie has none of the modules
-- below and is left to Daylight UI.
-- Dressed here:
--   * Both windows: the window shell, title, X and size grip; the side tabs and the link to the
--     settings as clean tiles (shared with the settings window: Packs/Questie.lua); the gold rules
--     under the header, beside headings and over the footer faint lines.
--   * The toolbar: the search box, the filter dropdown, the back and forward buttons, the progress
--     bar; the two boxes' gold border a quiet well and the Add Note buttons (QuestieOptionsControls,
--     in Packs/Questie.lua); the line between the boxes in the accent under the mouse.
--   * The tabs over the quests (JourneyTabBar) and the plus at their end: Daylight UI's tab look,
--     the picked one's edge in the accent.
--   * The lists (JourneyList): the picked row the accent wash, the hover a white one; headings in
--     the label ink, names in the text ink (a quest's own color codes stay), counts in the off ink.
--   * The overview and details rows (JourneyDetails, JourneyOverviewRows), each as its list fills
--     it: tiles' brown ground, gold edges and glow; the banner's parchment; the sections' gold
--     ornament; bars; hover bars; gold titles. Zone and faction colors stay, as do a section's own
--     color, portraits, icons and quest marks.
--   * Every list's scroll bar.
-- Its pages keep the game's font (only the windows' titles, boxes and buttons take Daylight UI's):
-- Questie measures every row's height in the game's font before it's made (JourneyDetails
-- _MeasureText, on a string of its own), so a wider face would run out of its row.
-- Left as they are: the item tooltip inside an item's page and the hover tooltips (the game's
-- tooltip, Daylight UI's look), the menus (the game's).
local _, ns = ...
if not ns.ok then return end

local KEY = "Questie"
local P = ns.QuestieParts
if type(P) ~= "table" then return end
local Module, Ink, Hairlines, SideTab = P.Module, P.Ink, P.Hairlines, P.SideTab

local Window, ScrollBox = Module("JourneyWindow"), Module("JourneyScrollBox")
if not (Window and type(Window.Show) == "function" and ScrollBox and type(ScrollBox.Create) == "function") then return end

local Usable, Once, IsTexture = ns.Usable, ns.Once, ns.IsTexture

local function On() return ns.Enabled(KEY) end

local function Is(obj, kind) return Usable(obj) and obj:GetObjectType() == kind end

-- A flat color on a texture that had an atlas, art or a gradient (a plain vertex color clears one).
local function Flat(tex, r, g, b, a)
	if not IsTexture(tex) then return end
	tex:SetColorTexture(r, g, b, a)
	tex:SetVertexColor(1, 1, 1, 1)
end
local function AccentWash(tex, alpha)
	local r, g, b = ns.AccentOf(KEY)
	Flat(tex, r, g, b, alpha)
end

-- A button's hover art (the gold list bar, the square glow): a faint white wash.
local function HoverWash(btn)
	if not Usable(btn) or not btn.GetHighlightTexture then return end
	local hl = btn:GetHighlightTexture()
	if IsTexture(hl) and Once(hl) then Flat(hl, 1, 1, 1, 0.06) end
end
-- The same for a glow it made itself, on the HIGHLIGHT layer.
local function GlowWash(btn)
	if not Usable(btn) then return end
	for _, r in ipairs({ btn:GetRegions() }) do
		if IsTexture(r) and r:GetDrawLayer() == "HIGHLIGHT" and Once(r) then Flat(r, 1, 1, 1, 0.08) end
	end
end

-- A small bar: its brown or gold outline (color lines over the bar) neutral; its fill keeps its color.
local function Bar(bar)
	if not Is(bar, "StatusBar") or not Once(bar) then return end
	for _, r in ipairs({ bar:GetRegions() }) do
		if IsTexture(r) and r:GetDrawLayer() == "OVERLAY" then Flat(r, 1, 1, 1, 0.12) end
	end
end

-- ---------------------------------------------------------------------------------------------
-- Rows
-- ---------------------------------------------------------------------------------------------

-- A list row (JourneyList _CreateRow): its bar's art is set again on every fill, enter and leave.
local function PaintListRow(row)
	if row.isSelected then AccentWash(row.Background, 0.25) else Flat(row.Background, 1, 1, 1, 0.06) end
end
local function ListRow(row)
	if Once(row) then
		if IsTexture(row.Toggle) then
			local c = ns.Colors().TEXT
			row.Toggle:SetDesaturated(true)
			if c then row.Toggle:SetVertexColor(c[1], c[2], c[3]) end
		end
		ns.HookOnce(row.Background, "SetAtlas", function() PaintListRow(row) end, KEY)
	end
	PaintListRow(row)
	-- (A heading is a row that folds: its arrow is shown.)
	local heading = Usable(row.Toggle) and row.Toggle:IsShown()
	Ink(row.Label, heading and "LABEL" or row.isSelected and "VALUE" or "TEXT")
	Ink(row.Note, heading and "LABEL" or "OFF")
end

-- A tile of the overview: its edges, glow and title are colored again on every fill, enter and leave.
local function PaintTile(tile)
	local picked = type(tile.data) == "table" and tile.data.isSelected
	local hover = tile.isHovered
	local r, g, b = 1, 1, 1
	if picked then r, g, b = ns.AccentOf(KEY) end
	for _, edge in ipairs(type(tile.Edges) == "table" and tile.Edges or {}) do
		edge:SetVertexColor(r, g, b, picked and 0.9 or hover and 0.25 or 0.1)
	end
	if picked then AccentWash(tile.Glow, 0.14) else Flat(tile.Glow, 1, 1, 1, hover and 0.05 or 0) end
	Ink(tile.Title, "VALUE")
end
local function Tile(tile)
	if not Usable(tile) then return end
	if Once(tile) then
		Flat(tile.Background, 1, 1, 1, 0.04)
		Bar(tile.Bar)
		ns.ScriptOnce(tile, "OnEnter", PaintTile, KEY)
		ns.ScriptOnce(tile, "OnLeave", PaintTile, KEY)
	end
	PaintTile(tile)
	Ink(tile.Note, "TEXT")
end

-- A section's gold (its own default, JourneyOverviewRows GOLD), not a color that means something.
local function IsGold(c)
	return type(c) == "table" and type(c.r) == "number" and c.r > 0.95 and c.g > 0.7 and c.g < 0.9 and c.b < 0.3
end

-- What a details row draws, by its type (row.parts[type], JourneyDetails _InitializeRow). make:
-- once per part; fill: on every fill, after Questie's own.
local PARTS = {
	heading = { fill = function(p) Ink(p.Title, "LABEL") end },
	page = { fill = function(p) Ink(p.Title, "VALUE") Ink(p.Tag, "LABEL") end },
	caption = { fill = function(p) Ink(p.Title, "LABEL") end },
	label = { fill = function(p) Ink(p.Title, "LABEL") end },
	status = { make = function(p) GlowWash(p.ShowMap) end },
	step = {
		make = function(p)
			AccentWash(p.Background, 0.25)
			HoverWash(p.Button)
			HoverWash(p.Action)
		end,
	},
	entity = {
		make = function(p)
			HoverWash(p.Button)
			HoverWash(p.Action)
			GlowWash(p.ShowMap)
		end,
		fill = function(p) Ink(p.Title, "VALUE") end,
	},
	itemTooltip = { make = function(p) GlowWash(p.IconButton) end },
	standing = { make = function(p) HoverWash(p.Button) Bar(p.Bar) end },
	zone = {
		make = function(p)
			HoverWash(Usable(p.Background) and p.Background:GetParent())
			Bar(p.Bar)
		end,
		fill = function(p) Ink(p.Suited, "LABEL") Ink(p.Log, "LABEL") end,
	},
	faction = {
		make = function(p)
			HoverWash(Usable(p.Background) and p.Background:GetParent())
			Bar(p.Bar)
		end,
	},
	tiles = {
		fill = function(p)
			for _, tile in ipairs(type(p.Tiles) == "table" and p.Tiles or {}) do Tile(tile) end
		end,
	},
	banner = {
		make = function(p)
			for _, r in ipairs({ p:GetRegions() }) do
				if IsTexture(r) and r:GetDrawLayer() == "BACKGROUND" then Flat(r, 1, 1, 1, 0.05) end
			end
		end,
		fill = function(p) Ink(p.Title, "VALUE") Ink(p.Note, "TEXT") end,
	},
	section = {
		make = function(p) if Usable(p.Ornament) then p.Ornament:SetAlpha(0) end end,
		fill = function(p)
			if type(p.data) == "table" and not IsGold(p.data.color) then return end
			Flat(p.Fade, 1, 1, 1, 0.05)
			Ink(p.Title, "LABEL")
		end,
	},
}

local function DetailsRow(row)
	for kind, part in pairs(row.parts) do
		local look = PARTS[kind]
		if Usable(part) then
			if Once(part) then
				Hairlines(part:GetRegions())
				if look and look.make then look.make(part) end
			end
			if look and look.fill and part:IsShown() then look.fill(part) end
		end
	end
end

local function Row(row)
	if not On() or not Usable(row) then return end
	if type(row.parts) == "table" then
		DetailsRow(row)
	elseif row.Label and row.Background then
		ListRow(row)
	end
end

-- Every list is made by one call: its rows dressed in the frame each is filled (the list's
-- OnInitializedFrame callback, after Questie's own initializer), and its bar.
local function List(box, parent)
	if not Usable(box) or type(box.RegisterCallback) ~= "function" or not Once(box) then return end
	local mixin = _G.ScrollBoxListMixin
	local event = type(mixin) == "table" and type(mixin.Event) == "table" and mixin.Event.OnInitializedFrame
	if event then
		box:RegisterCallback(event, function(_, row) ns.RunFor(KEY, Row, row) end, {})
	end
	if ns.Controls(KEY) and Usable(parent) then
		ns.WithKit(function(Kit)
			for _, child in ipairs({ parent:GetChildren() }) do
				if Usable(child) and child.Track and child.Back then Kit.ScrollBar(child) end
			end
		end)
	end
end

local origBox = ScrollBox.Create
ScrollBox.Create = function(parent, ...)
	local box = origBox(parent, ...)
	ns.RunFor(KEY, List, box, parent)
	return box
end

-- The footer under a page's rows (its buttons are made as they're needed).
local Details = Module("JourneyDetails")
if Details and type(Details.SetRows) == "function" then
	ns.HookOnce(Details, "SetRows", function(details)
		local footer = type(details) == "table" and details.footer
		if not Usable(footer) then return end
		Hairlines(footer:GetRegions())
		for _, b in ipairs(type(footer.buttons) == "table" and footer.buttons or {}) do HoverWash(b) end
	end, KEY)
end

-- ---------------------------------------------------------------------------------------------
-- The tabs over the quests
-- ---------------------------------------------------------------------------------------------

local tabShell = setmetatable({}, { __mode = "k" })   -- tab -> its shell

local function PaintTab(tab, picked, hover)
	local s, Kit = tabShell[tab], ns.Kit
	if not s or not Kit then return end
	if picked then
		ns.LightShell(s, { ns.AccentOf(KEY) }, KEY)
	else
		Kit.Paint(s, hover and Kit.ROW_HOVER or Kit.TAB_BORDER)
	end
	Ink(tab.Text, (picked or hover) and "VALUE" or "LABEL")
	Ink(tab.Label, picked and "TEXT" or "OFF")
end

local function TabOff(tab, Kit)
	if tabShell[tab] then return false end
	for _, k in ipairs({ "Left", "Right", "Middle" }) do Kit.Erase(tab[k]) end
	tabShell[tab] = Kit.Shell(tab, "tab")
	return tabShell[tab] ~= nil
end

local function TabBar(bar)
	local Kit = ns.Kit
	if not Kit or not ns.Controls(KEY) or not Usable(bar) then return end
	for _, b in ipairs(type(bar.buttons) == "table" and bar.buttons or {}) do
		if Usable(b) then
			local function paint() PaintTab(b, type(b.tab) == "table" and b.tab.isSelected, b.isHovered) end
			if TabOff(b, Kit) then
				ns.ScriptOnce(b, "OnEnter", paint, KEY)
				ns.ScriptOnce(b, "OnLeave", paint, KEY)
			end
			paint()
		end
	end
	-- (The plus: lit while the overview is shown in place of a tab.)
	local find = bar.findTab
	if Usable(find) then
		local function paint()
			PaintTab(find, bar.isOverviewShown, Usable(find.Plus) and find.Plus.isHovered)
		end
		if TabOff(find, Kit) and Usable(find.Plus) then
			ns.ScriptOnce(find.Plus, "OnEnter", paint, KEY)
			ns.ScriptOnce(find.Plus, "OnLeave", paint, KEY)
		end
		paint()
	end
	-- (Laid out again as the window is resized: its names' inks and the tabs it adds then.)
	ns.ScriptOnce(bar, "OnSizeChanged", TabBar, KEY)
end

local Tabs = Module("JourneyTabBar")
if Tabs and type(Tabs.SetTabs) == "function" then ns.HookOnce(Tabs, "SetTabs", TabBar, KEY) end

-- ---------------------------------------------------------------------------------------------
-- The windows
-- ---------------------------------------------------------------------------------------------

-- A tab's page: its toolbar, and the line between its two boxes (JourneyPanes _CreateDivider: a
-- button with no art of its own but that line).
local function Page(canvas, Kit)
	local controls = ns.Controls(KEY)
	local arrows = 0
	for _, c in ipairs({ canvas:GetChildren() }) do
		local kind = Usable(c) and c:GetObjectType()
		if kind == "EditBox" then
			if controls then Kit.EditBox(c) end
		elseif kind == "StatusBar" then
			Bar(c)
		elseif kind == "DropdownButton" or (kind == "Button" and c.intrinsic == "DropdownButton") then
			if controls then Kit.Dropdown(c) end
		elseif kind == "Button" then
			if c.GetNormalTexture and c:GetNormalTexture() and c:GetDisabledTexture() then
				-- Back, then forward (QuestsTab _CreateHistoryButtons).
				arrows = arrows + 1
				if controls and arrows <= 2 then Kit.PageButton(c, arrows == 1 and "left" or "right") end
			elseif not c.itemData then
				for _, r in ipairs({ c:GetRegions() }) do
					if IsTexture(r) and r:GetDrawLayer() == "HIGHLIGHT" and Once(r) then AccentWash(r, 0.5) end
				end
			end
		end
	end
end

local function Shell(frame, Kit)
	ns.Guard(Kit.Window, frame)
	if ns.Controls(KEY) and Usable(frame.resizeGrip) then ns.Grip(frame.resizeGrip) end
end

local function Pages()
	local frame, Kit = _G.QuestieJourneyFrame, ns.Kit
	local holder = Usable(frame) and frame.canvasContainer
	if not Kit or not Usable(holder) then return end
	for _, canvas in ipairs({ holder:GetChildren() }) do
		if Is(canvas, "Frame") then Page(canvas, Kit) end
	end
end

local function Journey(frame, Kit)
	if not Usable(frame) or not Usable(frame.canvasContainer) or not Once(frame) then return end
	Shell(frame, Kit)
	Hairlines(frame.canvasContainer:GetRegions())
	local controls = ns.Controls(KEY)
	for _, child in ipairs({ frame:GetChildren() }) do SideTab(child, controls) end
	Pages()
end

local function Note(frame, Kit)
	local canvas = Usable(frame) and frame.canvasContainer
	if not Usable(canvas) or not Once(frame) then return end
	Shell(frame, Kit)
	for _, r in ipairs({ canvas:GetRegions() }) do
		if Is(r, "FontString") then
			Ink(r, r:GetFontObject() == _G.GameFontNormal and "LABEL" or "TEXT")
		end
	end
	if not ns.Controls(KEY) then return end
	Page(canvas, Kit)
	-- The note's own scroll bar, in its box.
	for _, box in ipairs({ canvas:GetChildren() }) do
		local area = Usable(box) and box.contentArea
		if Usable(area) then
			for _, c in ipairs({ area:GetChildren() }) do
				if Usable(c) and c.Track and c.Back then Kit.ScrollBar(c) end
			end
		end
	end
end

-- Each is made and shown in one call: looked for right after it. A tab's page is made on its first
-- showing (also from a click on the side tab): looked over as its two boxes are made, and once
-- more on the next frame for what follows them.
ns.Watch(KEY, "QuestieJourneyFrame", Journey)
ns.Watch(KEY, "QuestieJourneyNoteFrame", Note)
ns.HookOnce(Window, "Show", function() ns.WatchNow() end, KEY)

local Panes = Module("JourneyPanes")
if Panes and type(Panes.Create) == "function" then
	ns.HookOnce(Panes, "Create", function()
		Pages()
		ns.Queue("Questie:journeyPages", Pages, KEY)
	end, KEY)
end

local Journal = Module("QuestieJourney")
local private = Journal and Journal.private
if type(private) == "table" and type(private.ToggleNoteWindow) == "function" then
	ns.HookOnce(private, "ToggleNoteWindow", function() ns.WatchNow() end, KEY)
end
