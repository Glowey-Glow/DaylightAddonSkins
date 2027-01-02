-- "Glowey's Docker": a skin of our own in Polestar's Theme page (Polestar.Theme.RegisterSkin, its
-- public Skin API 2; checked against Polestar 0.5.1). Polestar's guide window laid out as Daylight
-- UI's quest tracker is: the tracker's text sizes, its margins, its header with the accent line, the
-- counts at the right, its progress bar. Polestar still draws and runs the window, so its clicks,
-- its item buttons and its controller support are the ones it always has. Our own code: nothing
-- of Polestar's layouts (GPL-3) or Daylight UI's tracker (all rights reserved) is copied.
--   * Colors, font and shell: Packs/Polestar.lua (what it does for the house look, for this too).
--   * On the tracker: Packs/PolestarDock.lua gives it the tracker's own scale and width, so its text
--     is the tracker's at any UI scale and minimap size; a longer line wraps, nothing shrinks.
--   * The sizes come from Daylight UI's tracker settings (Quests sizes.*) and follow them.
-- Polestar's layouts (Atlas) set the window out themselves and stand over a skin's own arrangement
-- (Theme/SkinApi.lua runHooks): picking this skin puts the layout in use away (Theme.SetLayout,
-- as Polestar's own cards do) and keeps its name in our saved data; picking another skin brings it
-- back, unless another layout was picked meanwhile.
local _, ns = ...
if not ns.ok then return end
local L = ns.L

local P = _G.Polestar
local T = type(P) == "table" and P.Theme
if type(T) ~= "table" or type(T.RegisterSkin) ~= "function" or type(T.SkinId) ~= "function"
	or type(T.HasCapability) ~= "function" or not T.HasCapability("surfaces.guidePerson")
	or type(T.Metric) ~= "function" or type(T.FontSpec) ~= "function" or type(P.UI) ~= "table" then
	return
end

local KEY, ID = "Polestar", "gloweys-docker"
local WHITE = "Interface\\Buttons\\WHITE8X8"

local function Ours()
	if not ns.Enabled(KEY) then return false end
	local ok, id = pcall(T.SkinId)
	return ok and id == ID
end
ns.PolestarDocker = Ours

-- ---------------------------------------------------------------------------------------------
-- Sizes: the tracker's
-- ---------------------------------------------------------------------------------------------

local PAD, ICON_GAP, BUTTON, GLYPH = 8, 3, 18, 11
local BAR_H, LINE_H = 7, 2

local function Size(which, default)
	local ok, v = pcall(ns.API.GetSetting, "Quests", "sizes." .. which)
	return ok and type(v) == "number" and v > 0 and v or default
end

-- Polestar's text roles, each at the size of the tracker's line it stands for.
local function RoleSize(role)
	if role == "heading" or role == "display" or role == "title" then return Size("header", 12) end
	if role == "name" then return Size("title", 12) end
	if role == "caption" then return Size("zone", 10) end
	if role == "small" then return math.max(8, Size("objective", 11) - 1) end
	return Size("objective", 11)
end

-- Only the guide window's text: it asks its size with its own setting (Theme.TextScope
-- "ui.guideTextSize": Theme.FontSpec(role, Theme.TextScale(key))). The tracker's sizes stand in for
-- that one; the sizes Polestar has by part (guideWindow.titleSize and the like) still count.
local guide, painted = false, 0
if type(T.TextScale) == "function" then
	local origScale = T.TextScale
	T.TextScale = function(key, ...)
		guide = key == "ui.guideTextSize" and Ours()
		local v = origScale(key, ...)
		if guide and type(v) == "number" then
			-- (Polestar paints its text again when this number moved: a change too small to see says
			-- that the tracker's sizes did.)
			v = v + (Size("header", 12) * 1e4 + Size("title", 12) * 1e2 + Size("objective", 11) + Size("zone", 10) / 1e2) * 1e-10 + painted * 1e-4
		end
		return v
	end
	local origSpec = T.FontSpec
	T.FontSpec = function(role, scale, ...)
		local path, size, flags = origSpec(role, scale, ...)
		if scale and guide then
			guide = false
			size = RoleSize(role)
		end
		return path, size, flags
	end
end

local METRIC = {
	guidePad = PAD, guideIconGap = ICON_GAP, guideTabs = 22, guideNav = 24, guideFoot = 18,
	guideNavBtn = BUTTON, guideNavIcon = GLYPH, guideIconBtnW = BUTTON, guideIconBtnH = BUTTON, guideIcon = GLYPH,
	guideRow = 18, guideRowPad = -2, guideCheck = 10, guideCheckIn = 3, guideUpRow = 17, guideUpToggle = 24,
}
local origMetric = T.Metric
T.Metric = function(key, default)
	local v = METRIC[key]
	if v and Ours() then return v end
	return origMetric(key, default)
end

-- ---------------------------------------------------------------------------------------------
-- The window's parts. Every hook runs for the live window and for the settings' previews, each with
-- its own parts: what is kept is kept by part.
-- ---------------------------------------------------------------------------------------------

local navOf = setmetatable({}, { __mode = "k" })     -- window -> its navigator
local store = setmetatable({}, { __mode = "k" })     -- part -> what we made on it
local wish = setmetatable({}, { __mode = "k" })      -- header button -> shown, as Polestar last set it
local busy = false

local function Store(f)
	local s = store[f]
	if not s then
		s = {}
		store[f] = s
	end
	return s
end

local function Upper(text)
	local Style = _G.DaylightUI and _G.DaylightUI.Style
	if type(text) == "string" and type(Style) == "table" and type(Style.Upper) == "function" then return Style.Upper(text) end
	return text
end

-- The tracker's line under a header, in the accent.
local function Line(f)
	local s = Store(f)
	local t = s.line
	if not t then
		t = f:CreateTexture(nil, "ARTWORK")
		t:SetTexture(WHITE)
		t:SetHeight(LINE_H)
		s.line = t
	end
	t:ClearAllPoints()
	t:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", PAD, 0)
	t:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -PAD, 0)
	ns.API.PaintAccent(t, 0.9, "HORIZONTAL")
	t:Show()
end

-- What Polestar last asked of a header button, told apart from our own hiding of it.
local function Wish(b)
	if wish[b] == nil then
		wish[b] = b:IsShown() and true or false
		local function note(self) if not busy then wish[self] = self:IsShown() and true or false end end
		for _, m in ipairs({ "Show", "Hide", "SetShown" }) do hooksecurefunc(b, m, note) end
	end
	return wish[b]
end

local function Put(b, on)
	busy = true
	b:SetShown(on)
	busy = false
end

local function RoomLeft(nav, width)
	local steps = nav.Steps:IsShown()
	local count = steps and math.ceil(nav.Steps.Count:GetUnboundedStringWidth()) + 4 or 0
	local left = width - PAD * 2 - BUTTON
	local arrows = steps and left >= count + BUTTON * 2
	return left - (steps and count + (arrows and BUTTON * 2 or 0) + 2 or 0), count, arrows
end

-- The guide's name, as Polestar asks for it (GuideFrameLayout.lua:930: a tab that names it takes it off).
-- Whether the guide's name fits whole in the header; else it goes over the step, as the tracker's
-- zone names do (Person below).
local function TitleFits(nav, width)
	local text = nav.Title:GetText()
	if not Wish(nav.Title) or type(text) ~= "string" or text == "" then return false, "" end
	text = Upper(text)
	local s = Store(nav)
	if not s.measure then
		s.measure = nav:CreateFontString(nil, "ARTWORK")
		s.measure:Hide()
	end
	T.Font(s.measure, "heading")
	s.measure:SetText(text)
	local w = math.ceil(s.measure:GetUnboundedStringWidth())
	return w + 6 <= RoomLeft(nav, width), text, w
end

-- The name of the guide in use where its tab has no room for all of it (GuideFrameTabs.lua layoutTab), or "".
local function CutTab(win)
	for _, strip in ipairs({ win:GetChildren() }) do
		if strip.psCount and strip:IsShown() then
			for _, tab in ipairs({ strip:GetChildren() }) do
				if tab.psActive and tab:IsShown() and type(tab.psTitle) == "string" and (tab.psTitleW or 0) > tab.Label:GetWidth() + 0.5 then
					return Upper(tab.psTitle)
				end
			end
		end
	end
	return ""
end

-- The header: the guide's name at the left, the step and its arrows, Skip, Polestar's other buttons
-- and its menu at the right. What the width can't hold goes, the menu last: it holds them all.
local function Header(nav, width)
	local s = Store(nav)
	if not s.title then
		s.title = true
		T.Font(nav.Title, "heading")
	end
	local fits, text, titleW = TitleFits(nav, width)
	local left, count, arrows = RoomLeft(nav, width)
	if fits then left = left - titleW - 6 end
	nav.Title:SetText(text)
	Put(nav.Title, fits)
	nav.Title:ClearAllPoints()
	nav.Title:SetPoint("LEFT", nav, "LEFT", PAD, 1)
	nav.Title:SetWidth(fits and titleW + 2 or 1)
	nav.Rule:SetAlpha(0)
	nav.Menu:ClearAllPoints()
	nav.Menu:SetPoint("RIGHT", nav, "RIGHT", -PAD + 3, 1)
	local prev = nav.Menu
	local function add(b)
		local on = Wish(b) and left >= BUTTON
		Put(b, on)
		if not on then return end
		left = left - BUTTON
		b:ClearAllPoints()
		b:SetPoint("RIGHT", prev, "LEFT", 0, 0)
		b:SetWidth(BUTTON)
		prev = b
	end
	-- (Skip's label goes, its arrow stays; its tooltip names it.)
	nav.Skip.psGlyphOnly = true
	nav.Skip.Label:Hide()
	add(nav.Skip)
	-- Unskip All, in the step list: whole or not at all, as Polestar has it where the row is tight.
	local all = nav.UnskipAll
	if all then
		local w = all:GetWidth()
		local on = Wish(all) and left >= w + 2
		Put(all, on)
		if on then
			left = left - w - 2
			all:ClearAllPoints()
			all:SetPoint("RIGHT", prev, "LEFT", -2, 0)
			prev = all
		end
	end
	for _, b in ipairs(nav.psButtons) do add(b) end
	Put(nav.Prev, arrows)
	Put(nav.Next, arrows)
	nav.Steps.Count:SetWidth(count)
	nav.Steps:SetWidth(count + BUTTON * 2)
	-- With the guide named by its tab the step takes the name's place. (The arrows' glyphs stand in
	-- from their buttons' edges; without arrows the count does.)
	local off = arrows and (BUTTON - GLYPH) / 2 or BUTTON
	nav.Steps:ClearAllPoints()
	if fits then
		nav.Steps:SetPoint("RIGHT", prev, "LEFT", off - 5, 0)
	else
		nav.Steps:SetPoint("LEFT", nav, "LEFT", PAD - off, 0)
	end
	Line(nav)
end

local hooks = {}

function hooks.guideTitle(nav, title)
	navOf[nav:GetParent()] = nav
	nav.psFitTitle = true
	if type(title) == "table" and title.band then title.band:Hide() end
end

-- A line of Polestar's that ends in "..." past two lines: here it wraps on, whole.
local function Whole(fs, on) fs:SetMaxLines(on and 0 or 2) end

function hooks.guideUpRow(row)
	Store(row).whole = true
	Whole(row.Text, true)
end

-- The step's title, close under the header, the guide's name over it where the header can't hold it.
function hooks.guidePerson(person, width, height)
	local top = 5
	local win, n = person, 0
	while win and not navOf[win] and n < 8 do
		win = win.GetParent and win:GetParent()
		n = n + 1
	end
	local s = Store(person)
	-- (The card's lines, "Then: ..." and the like, laid out right after this: GuideFrameLayout.lua layoutCard.)
	local parts = person:GetParent()
	for _, area in ipairs({ parts:GetChildren() }) do
		local child = rawget(area, "Child")
		for _, line in ipairs(child and { child:GetChildren() } or {}) do
			if line.psLine and line.Text then
				Store(line).whole = true
				Whole(line.Text, true)
			end
		end
	end
	local nav = win and navOf[win]
	local fits, text = true, ""
	if nav then
		fits, text = TitleFits(nav, win:GetWidth())
		if text == "" then text = CutTab(win) end
		fits = fits or text == ""
	end
	if not fits and text ~= "" then
		if not s.zone then
			s.zone = person:CreateFontString(nil, "OVERLAY")
			s.zone:SetJustifyH("LEFT")
		end
		T.Font(s.zone, "caption")
		s.zone:SetTextColor(T.Color("textMuted"))
		s.zone:SetWidth(width)
		s.zone:SetPoint("TOPLEFT", person, "TOPLEFT", PAD, -top)
		s.zone:SetText(text)
		s.zone:Show()
		top = top + math.ceil(s.zone:GetStringHeight()) + 3
	elseif s.zone then
		s.zone:Hide()
	end
	local _, _, _, _, was = person.Name:GetPoint(1)
	was = type(was) == "number" and -was or 10
	person.Name:SetPoint("TOPLEFT", person, "TOPLEFT", PAD + 15 + ICON_GAP, -top)
	person.Icon:SetPoint("TOPLEFT", person, "TOPLEFT", PAD - 1, -(top - 1))
	return height - was + top - 5
end

-- A goal: its count at the right in the tracker's count ink, not in the line.
function hooks.guideRow(row, goal, info)
	local s = Store(row)
	-- (The tick box on the first line's middle, as the tracker's.)
	row.Check:ClearAllPoints()
	row.Check:SetPoint("TOPRIGHT", row, "TOPRIGHT", -PAD, -3)
	local skin = row.Check.psSkin
	if type(skin) == "table" and type(skin.box) == "table" then skin.box:SetSize(10, 10) end
	local count = P.UI.GoalProgress and not row.psCountText and P.UI.GoalProgress(goal) or nil
	if info.skipped or info.done then count = nil end
	local text = row.Text.psCounted
	if count and type(text) == "string" and type(P.UI.SetCounted) == "function" then
		local bare, n = text:gsub("  |c%x%x%x%x%x%x%x%x" .. count .. "|r", "", 1)
		if n == 1 then
			P.UI.SetCounted(row.Text, bare)
			if not s.count then
				s.count = row:CreateFontString(nil, "OVERLAY")
				s.count:SetJustifyH("RIGHT")
			end
			s.count:SetFont(row.Text:GetFont())
			s.count:SetText(count)
			local ink = ns.Colors().VALUE
			s.count:SetTextColor(ink[1], ink[2], ink[3])
			s.count:Show()
			-- (GuideFrame.lua measureRow keeps the line, and its buttons, clear of it.)
			row.psSkinCount, row.psSkinCountInset = s.count, PAD + (row.Check:IsShown() and 10 + 6 or 0)
			return
		end
	end
	if s.count then s.count:Hide() end
	if row.psSkinCount == s.count then row.psSkinCount, row.psSkinCountInset = nil, nil end
end

local function UpHeader(up)
	local label = up.Toggle.Label
	local s = Store(up)
	if not s.font then
		s.font = true
		T.Font(label, "heading")
	end
	label:SetText(Upper(label:GetText()))
	local function ink()
		local c = ns.Colors().VALUE
		label:SetTextColor(c[1], c[2], c[3])
	end
	ink()
	-- (Polestar mutes it again as the mouse leaves.)
	if not s.hooked then
		s.hooked = true
		up.Toggle:HookScript("OnLeave", function() if Ours() then ink() end end)
	end
	Line(up.Toggle)
end

-- After every layout of the window: its header, and its next steps on the tracker's columns.
function hooks.guideLayout(parts, width)
	Header(parts.nav, width)
	local up = parts.upnext
	if up:IsShown() then
		UpHeader(up)
		for _, r in ipairs({ up:GetChildren() }) do
			if r.psSummary and r:IsShown() then
				local _, _, _, _, y = r.Text:GetPoint(1)
				r.Num:SetAlpha(0)
				r.Icon:ClearAllPoints()
				r.Icon:SetPoint("LEFT", r, "TOPLEFT", PAD + 1, (y or 0) - r.Text:GetLineHeight() / 2)
				r.Text:SetPoint("TOPLEFT", r, "TOPLEFT", PAD + 15 + ICON_GAP, y or 0)
			end
		end
	end
	return 0
end

-- The guide's progress on Daylight UI's own bar.
function hooks.guideProgress(foot, frac)
	local s = Store(foot)
	if not s.bar then
		s.bar = ns.API.Bar(foot)
		s.bar:SetHeight(BAR_H)
	end
	s.bar:ClearAllPoints()
	s.bar:SetPoint("LEFT", foot, "LEFT", PAD, 0)
	local pct = foot.Pct:IsShown() and math.ceil(foot.Pct:GetUnboundedStringWidth()) + 6 or 0
	s.bar:SetPoint("RIGHT", foot, "RIGHT", -PAD - pct, 0)
	s.bar:SetValue(frac or 0)
	s.bar:Show()
	foot.Line:SetAlpha(0)
end

-- (Polestar's own washes, sparse here as in the tracker, and its spacing.)
local SPACE = { tipGap = 1, tipPad = 4, upnextFoot = 4, lastRow = 17 }
function hooks.guideSpace(name) return SPACE[name] end

-- ---------------------------------------------------------------------------------------------
-- Leaving: every part as Polestar had it (it sets its sizes and draws again right after)
-- ---------------------------------------------------------------------------------------------

local function Leave()
	for part, s in pairs(store) do
		if s.line then s.line:Hide() end
		if s.bar then
			s.bar:Hide()
			part.Line:SetAlpha(1)
		end
		if s.zone then s.zone:Hide() end
		if s.whole then Whole(part.Text, false) end
		if s.count then
			s.count:Hide()
			if part.psSkinCount == s.count then part.psSkinCount, part.psSkinCountInset = nil, nil end
		end
		if s.font then
			s.font = nil
			T.Font(part.Toggle.Label, "small")
			part.Toggle.Label:SetTextColor(T.Color("textMuted"))
			for _, r in ipairs({ part:GetChildren() }) do
				if r.psSummary then
					r.Num:SetAlpha(1)
					r.Icon:ClearAllPoints()
				end
			end
		end
		if s.title then
			s.title = nil
			part.psFitTitle = nil
			T.Font(part.Title, "small")
			part.Rule:SetAlpha(1)
			part.Steps:ClearAllPoints()
			for b, on in pairs(wish) do
				if b:GetParent() == part then Put(b, on) end
			end
			Put(part.Prev, true)
			Put(part.Next, true)
		end
	end
end

-- ---------------------------------------------------------------------------------------------
-- The skin, and the layout it puts away
-- ---------------------------------------------------------------------------------------------

-- (With this pack switched off the skin is Polestar's house look, as it leaves the hooks.)
for name, fn in pairs(hooks) do
	hooks[name] = function(...) if Ours() then return fn(...) end end
end
ns.me.On("SettingChanged", function(scope, path)
	if scope == "DaylightAddonSkins" and (path == KEY or path == "followDaylight") and not Ours() then Leave() end
end)

local ok, why = T.RegisterSkin(ID, {
	api = 2, name = "Glowey's Docker", addon = "DaylightAddonSkins", author = "Glowey",
	desc = L["The guide window laid out like Daylight UI's quest tracker, at its text size."],
	base = "polestar", hooks = hooks, onLeave = Leave,
})
if not ok then
	ns.PolestarDocker = nil
	T.Metric = origMetric
	geterrorhandler()("Glowey's Docker: " .. tostring(why))
	return
end

if type(T.SetLayout) == "function" and type(P.On) == "function" and type(P.GetStored) == "function" then
	-- By Polestar profile: { [profile] = { on = this skin in use, layout = the one put away } }.
	local function Kept()
		local db = _G.DaylightAddonSkinsDB
		if type(db) ~= "table" then return nil end
		if type(db.docker) ~= "table" then db.docker = {} end
		local pdb = _G.PolestarDB
		local name = type(pdb) == "table" and type(pdb.profileActive) == "string" and pdb.profileActive or "Default"
		return db.docker, name
	end
	-- A layout puts the fonts it noted back as it leaves (Atlas.lua:2561), over this skin's: painted again.
	local queued
	local function Repaint()
		if queued then return end
		queued = true
		C_Timer.After(0, function()
			queued = nil
			if not Ours() then return end
			painted = (painted + 1) % 2
			T.Refresh()
		end)
	end
	local function Follow()
		local all, name = Kept()
		if not all then return end
		local mine, now = all[name], P.GetStored("ui.skin") == ID
		if now and not mine then
			local layout = P.GetStored("ui.layout")
			all[name] = { layout = type(layout) == "string" and layout or nil }
			if layout then
				T.SetLayout(nil)
				Repaint()
			end
		elseif mine and not now then
			all[name] = nil
			if mine.layout and P.GetStored("ui.layout") == nil then T.SetLayout(mine.layout) end
		end
	end
	P.On("SETTING_CHANGED", function(path)
		if path == "ui.layout" and Ours() then Repaint() end
		if path == "ui.skin" or path == "ui" or path == "" then ns.Guard(Follow) end
	end)
	ns.me.On("Login", function() ns.Guard(Follow) end)
end
