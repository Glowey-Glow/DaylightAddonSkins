-- "Glowey's Docker" for RestedXP Guides: a guide window of our own on the quest tracker, laid out
-- like it (its text sizes, header with the accent line, progress bar, scale and width), a choice on
-- the Guide Docks page. Checked against RestedXP Guides 4.11.45, its classic window (the one it has
-- unless its new interface, a beta setting, is on: that one is docked as it is, Packs/RXPGuides.lua).
--   * What it shows is read from RestedXP's public tables when RestedXP says they changed: the
--     active steps (RXPFrame.activeSteps), the guide (currentGuide) and the step it is on
--     (GetGuideProgress). Nothing is watched over time.
--   * RestedXP's own window stays on (its step rows hold the events that complete a goal, and hiding
--     it turns the guide off: GuideWindow.lua:183-184), but out of sight: Packs/RXPGuides.lua parks it
--     past the screen's edge and puts it back.
--   * Clicks go to RestedXP's own functions: a goal's box to ActiveStepElementPostClick (as its new
--     window's rows do), the arrows to SetStep, the menus to its own menus.
--   * Its arrow, item buttons, targets and tip window are frames of their own and are left alone.
--     The party steps window hangs from its window: beside this one meanwhile (Packs/RXPGuides.lua).
--     Its timer bars sit in its window: they are put at the foot of this one.
-- Our own code: nothing of RestedXP's (CC BY-NC-SA) or Daylight UI's tracker (all rights reserved)
-- is copied.
local _, ns = ...
if not ns.ok then return end
local L = ns.L
local API = ns.API

local KEY = "RXPGuides"
local WHITE = "Interface\\Buttons\\WHITE8X8"
local TICK = "Interface\\RaidFrame\\ReadyCheck-Ready"
local PAD, PAD_T, PAD_B = 8, 8, 8
local TEXT_X, BOX, BOX_W = 18, 10, 16      -- where a goal's words start; its box; the box's column
local LINE_H, BAR_H, NAV = 2, 7, 16
local LINE_GAP, STEP_GAP, HEAD_GAP = 2, 7, 6
local UPCOMING = 2                         -- the steps listed under Up Next
local DONE, DONE_TICK, GOLD = { 0.52, 0.76, 0.52 }, { 0.44, 0.75, 0.45 }, { 1, 0.82, 0 }

local D = { MIN_HEIGHT = 90 }
ns.RXPDocker = D

local win              -- the window, once made
local place = nil      -- { w, room, scale }: what the dock gave it last
local painted = nil    -- what it shows, as one string: the same again isn't drawn again
local Draw

local function Trim(text) return text:match("^%s*(.-)%s*$") end

local function Size(which, default)
	local ok, v = pcall(API.GetSetting, "Quests", "sizes." .. which)
	return ok and type(v) == "number" and v > 0 and v or default
end

-- ---------------------------------------------------------------------------------------------
-- What RestedXP has to say
-- ---------------------------------------------------------------------------------------------

-- RestedXP's own words for a string of its (Locale.lua addon.locale.Get), else the string.
local function Word(rxp, text)
	local get = type(rxp.locale) == "table" and rxp.locale.Get
	local ok, t = pcall(function() return get(text) end)
	return ok and type(t) == "string" and t or text
end

local function Icon(rxp, e)
	local icons = type(rxp.icons) == "table" and rxp.icons
	return e.icon or (e.tag and icons and icons[e.tag]) or ""
end

-- A goal's words as RestedXP's window shows them: an NPC's name in the client's language, or nil
-- while there are none (" ": the game hasn't answered yet; RestedXP says when it has).
local function Words(rxp, text, e)
	if type(text) ~= "string" or Trim(text) == "" then return nil end
	local ok, t = pcall(rxp.ReplaceNpcIds, text, e)
	t = ok and type(t) == "string" and t or text
	return Trim(t)
end

local function Hidden(step) return step.hidewindow or step.hidetip end

local function Read(rxp)
	local frame, guide = rxp.RXPFrame, rxp.currentGuide
	if type(guide) ~= "table" or type(guide.steps) ~= "table" then guide = rxp.emptyGuide end
	if type(guide) ~= "table" then return nil end
	local out = { steps = {}, upcoming = {}, total = #guide.steps, empty = guide.empty == true }
	local ok, name = pcall(rxp.GetGuideName, guide)
	name = guide.title or (ok and name) or guide.name or "RestedXP Guides"
	out.name = tostring(name):gsub("\\n", "\n")
	out.sub = not guide.title and type(guide.subgroup) == "string" and guide.subgroup ~= "" and guide.subgroup or nil
	if out.empty then return out end
	out.index = tonumber((rxp.GetGuideProgress(guide))) or 1
	for _, step in ipairs(type(frame.activeSteps) == "table" and frame.activeSteps or {}) do
		-- (A tip has a window of its own, which RestedXP keeps showing.)
		if not step.tip and not Hidden(step) then
			local s = { title = type(step.title) == "string" and step.title ~= "" and step.title or nil, goals = {} }
			for _, e in ipairs(step.elements or {}) do
				local text = type(e.text) == "string" and Words(rxp, Word(rxp, e.text))
				if text then
					local row = e.frame
					local button = type(row) == "table" and row.button
					s.goals[#s.goals + 1] = { e = e, text = text, icon = Icon(rxp, e), box = not e.textOnly,
						done = (e.completed or e.skip) and true or false,
						-- (RestedXP switches a finished goal's box off: it can't be taken back.)
						locked = ns.Usable(button) and not ns.SafeBool(button:IsEnabled(), true) or false,
						click = type(row) == "table" and row.element == e and row.GetScript and row:GetScript("OnMouseDown") or nil }
				end
			end
			if s.title or #s.goals > 0 then out.steps[#out.steps + 1] = s end
		end
	end
	-- Up Next, unless RestedXP's own step list is switched off.
	local settings = rxp.settings
	local list = type(settings) ~= "table" or type(settings.IsStepListShown) ~= "function" or settings:IsStepListShown()
	local level = UnitLevel("player") or 0
	local i = out.index + 1
	while list and i <= out.total and #out.upcoming < UPCOMING do
		local step = guide.steps[i]
		if not (Hidden(step) or step.optional or step.active or (tonumber(step.level) or 0) > level) then
			local lines = {}
			for _, e in ipairs(step.elements or {}) do
				if not e.hideTooltip then
					local text = Words(rxp, e.tooltipText, e)
					if not text then
						text = Words(rxp, e.text, e)
						text = text and Trim(Icon(rxp, e) .. " " .. text)
					end
					if text then lines[#lines + 1] = text end
				end
			end
			if #lines > 0 then out.upcoming[#out.upcoming + 1] = { index = i, text = table.concat(lines, "\n") } end
		end
		i = i + 1
	end
	return out
end

-- ---------------------------------------------------------------------------------------------
-- What a click does: RestedXP's own functions
-- ---------------------------------------------------------------------------------------------

local function Soon() if ns.RXPDockSoon then ns.RXPDockSoon() end end

-- The step before or after this one. (A step that runs along others is no stop: SetStep goes on
-- from one to the step after it, so going back passes over them.)
local function Neighbour(rxp, dir)
	local guide = rxp.currentGuide
	if type(guide) ~= "table" or guide.empty or type(guide.steps) ~= "table" then return nil end
	local n = (tonumber((rxp.GetGuideProgress(guide))) or 1) + dir
	while dir < 0 and n >= 1 and guide.steps[n].sticky do n = n - 1 end
	return guide.steps[n] and n or nil
end

local function Go(dir)
	local rxp = win and win.rxp
	local n = rxp and Neighbour(rxp, dir)
	if n then rxp.SetStep(n) Soon() end
end

local function GuideMenu()
	local rxp = win and win.rxp
	local open = rxp and rxp.RXPFrame.DropDownMenu
	if type(open) == "function" then open() end
end

-- RestedXP's menu for a step of its list (Go to step, Give Feedback): its entries take the step's
-- number first, as its own list gives it to them (GuideWindow.lua, a list row's OnMouseDown).
local function StepMenu(index)
	local rxp = win.rxp
	local menu = rxp.RXPFrame.bottomMenu
	if type(menu) ~= "table" or type(menu[1]) ~= "table" or type(rxp.ShowMenu) ~= "function" then return end
	menu[1].text, menu[1].arg1 = Word(rxp, "Go to step") .. " " .. index, index
	local feedback = Word(rxp, "Give Feedback for step")
	for _, item in ipairs(menu) do if item.text == feedback then item.arg1 = index end end
	rxp:ShowMenu(menu, rxp.RXPFrame.MenuFrame, "cursor", 0, 0, "MENU")
end

-- ---------------------------------------------------------------------------------------------
-- The window
-- ---------------------------------------------------------------------------------------------

-- A string in the tracker's font at a size of its (Daylight UI's Style.SetTextSize and SetTextSlot,
-- DaylightUI/Style.lua: internal, so asked for each time; without them API.Text's own body size).
local function Sized(fs, size)
	local Style = _G.DaylightUI and _G.DaylightUI.Style
	if type(Style) ~= "table" or type(Style.SetTextSize) ~= "function" then return end
	if not win.slot then
		local ok, slot = pcall(function() return _G.DaylightUI:GetModule("Quests").ns.MEDIA.font end)
		win.slot = ok and type(slot) == "string" and slot or "none"
	end
	if win.slot ~= "none" and type(Style.SetTextSlot) == "function" then pcall(Style.SetTextSlot, fs, win.slot) end
	pcall(Style.SetTextSize, fs, size)
end

local function Upper(text)
	local Style = _G.DaylightUI and _G.DaylightUI.Style
	-- (A color or picture code in it would be spelled wrong.)
	if type(Style) == "table" and type(Style.Upper) == "function" and not text:find("|", 1, true) then return Style.Upper(text) end
	return text
end

local function Text(parent, role)
	local fs = API.Text(parent, "body", "LEFT")
	fs:SetJustifyV("TOP")
	fs:SetWordWrap(true)
	if role then ns.Ink(fs, role) end
	return fs
end

local pools = {}
local function Take(kind, make)
	local p = pools[kind]
	if not p then
		p = { n = 0 }
		pools[kind] = p
	end
	p.n = p.n + 1
	local o = p[p.n]
	if not o then
		o = make(win.body)
		p[p.n] = o
	end
	o:Show()
	return o
end

local function MakeGoal(parent)
	local row = CreateFrame("Button", nil, parent)
	row:SetMotionScriptsWhileDisabled(true)
	row.icon = Text(row)
	row.text = Text(row)
	row.light = row:CreateTexture(nil, "BACKGROUND")
	row.light:SetAllPoints(row)
	row.light:SetColorTexture(1, 1, 1, 0.06)
	row.light:Hide()
	row:SetScript("OnEnter", function(self)
		self.light:SetShown(self:IsEnabled())
		local tip = win.rxp.ActiveStepElementOnEnter
		if tip then tip(self) end
	end)
	row:SetScript("OnLeave", function(self)
		self.light:Hide()
		local tip = win.rxp.ActiveStepElementOnLeave
		if tip then tip(self) end
	end)
	-- (A link or the next guide: what RestedXP put on its own row, run for that row.)
	row:SetScript("OnClick", function(self, button)
		local own = self.element and self.element.frame
		local fn = type(own) == "table" and own.element == self.element and own:GetScript("OnMouseDown")
		if fn then fn(own, button) end
	end)
	local box = CreateFrame("CheckButton", nil, row)
	box:SetSize(BOX, BOX)
	box:SetHitRectInsets(-4, -2, -3, -4)
	box.edge = box:CreateTexture(nil, "BACKGROUND")
	box.edge:SetAllPoints(box)
	box.edge:SetTexture(WHITE)
	box.fill = box:CreateTexture(nil, "BORDER")
	box.fill:SetPoint("TOPLEFT", box, "TOPLEFT", 1, -1)
	box.fill:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -1, 1)
	box.fill:SetTexture(WHITE)
	box.fill:SetVertexColor(0.05, 0.05, 0.05, 1)
	box.tick = box:CreateTexture(nil, "ARTWORK")
	box.tick:SetPoint("CENTER", box, "CENTER", 0, 0)
	box.tick:SetSize(BOX + 1, BOX + 1)
	box.tick:SetTexture(TICK)
	box.tick:SetDesaturated(true)
	box.tick:SetVertexColor(DONE_TICK[1], DONE_TICK[2], DONE_TICK[3])
	function box.Paint(over)
		local c = over and ns.Colors().VALUE or ns.Colors().LABEL
		box.edge:SetVertexColor(c[1], c[2], c[3], over and 1 or 0.7)
	end
	box:SetScript("OnEnter", function(self)
		self.Paint(true)
		local tip = win.rxp.ActiveStepElementOnEnter
		if tip then tip(self) end
	end)
	box:SetScript("OnLeave", function(self)
		self.Paint(false)
		local tip = win.rxp.ActiveStepElementOnLeave
		if tip then tip(self) end
	end)
	box:SetScript("PostClick", function(self)
		local e = self:GetParent().element
		win.rxp.ActiveStepElementPostClick(self)
		-- (RestedXP's own box for this goal follows, for when its window is back.)
		local own = e and type(e.frame) == "table" and e.frame.button
		if ns.Usable(own) then own:SetChecked(e.skip and true or false) end
		painted = nil
		Soon()
	end)
	row.box = box
	return row
end

local function MakeNext(parent)
	local row = CreateFrame("Button", nil, parent)
	row.number = Text(row, "OFF")
	row.text = Text(row, "LABEL")
	row.light = row:CreateTexture(nil, "BACKGROUND")
	row.light:SetAllPoints(row)
	row.light:SetColorTexture(1, 1, 1, 0.06)
	row.light:Hide()
	row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	row:SetScript("OnEnter", function(self) self.light:Show() end)
	row:SetScript("OnLeave", function(self) self.light:Hide() end)
	row:SetScript("OnClick", function(self) StepMenu(self.index) end)
	return row
end

local function MakeRule(parent)
	local t = parent:CreateTexture(nil, "ARTWORK")
	t:SetColorTexture(1, 1, 1, 0.08)
	t:SetHeight(1)
	return t
end

-- The controller: one of the pieces the game's Select steps through, as Daylight UI's own HUD
-- pieces are (DaylightUI/Pad.lua Pad.Follow and Pad.HudAdd, as Craft/Track.lua uses them; internal,
-- so asked for). Its buttons are ordinary ones: the D-pad finds them, A clicks.
local function SetupPad()
	local Pad = _G.DaylightUI and _G.DaylightUI.Pad
	if type(Pad) ~= "table" or type(Pad.Follow) ~= "function" or type(Pad.HudAdd) ~= "function"
		or type(Pad.Leaving) ~= "function" or type(Pad.HudChanged) ~= "function" then return end
	win.padFirst = function() return win.menu end
	Pad.Follow(win, function() Pad.Leaving(win) end, true)
	Pad.HudAdd(win, function() return win:IsVisible() end, 55)
	win:HookScript("OnShow", function() C_Timer.After(0, function() ns.Guard(Pad.HudChanged) end) end)
	win:HookScript("OnHide", function()
		ns.Guard(Pad.Leaving, win)
		C_Timer.After(0, function() ns.Guard(Pad.HudChanged) end)
	end)
end

local function Make()
	win = CreateFrame("Frame", "GloweysDockerRXP", UIParent)
	win:Hide()
	win:SetFrameStrata("LOW")   -- (the tracker's)
	win:EnableMouse(true)
	win:SetScript("OnMouseUp", function(_, button) if button == "RightButton" then GuideMenu() end end)
	ns.Shell(win, { look = "Quests", panel = true }, KEY)
	win.name = Text(win, "VALUE")
	win.sub = Text(win, "LABEL")
	win.line = win:CreateTexture(nil, "ARTWORK")
	win.line:SetTexture(WHITE)
	win.line:SetHeight(LINE_H)
	win.step = Text(win, "LABEL")
	win.menu = API.IconButton(win, "ui-options.png", L["Guide Menu"], GuideMenu, NAV)
	win.back = API.IconButton(win, "ui-chevron.png", L["Previous Step"], function() Go(-1) end, NAV)
	win.ahead = API.IconButton(win, "ui-chevron.png", L["Next Step"], function() Go(1) end, NAV)
	for _, b in ipairs({ win.menu, win.back, win.ahead }) do if b.icon then b.icon:SetSize(11, 11) end end
	-- (The picture points down.)
	if win.back.icon then win.back.icon:SetRotation(-math.pi / 2) end
	if win.ahead.icon then win.ahead.icon:SetRotation(math.pi / 2) end
	win.bar = API.Bar(win)
	win.bar:SetHeight(BAR_H)
	win.bar:SetMinMaxValues(0, 1)
	-- (The bar style picked for the tracker's own progress bars: DaylightUI/Style.lua SetBarSlot, and
	-- the slot of DaylightUI_Quests/Progress.lua. Internal: without them, the general bar style.)
	pcall(function() _G.DaylightUI.Style.SetBarSlot(win.bar, _G.DaylightUI:GetModule("Quests").ns.MEDIA.bars.progress) end)
	win.scroll = CreateFrame("ScrollFrame", nil, win)
	win.body = CreateFrame("Frame", nil, win.scroll)
	win.body:SetSize(1, 1)
	win.scroll:SetScrollChild(win.body)
	-- Daylight UI's thin scroll pill in the window's margin: wheel, thumb drag and track click. Only
	-- there while something is out of view.
	win.pill = API.Scroll(win.scroll, { x = 2 })
	win.pill:Hide()
	win.foot = CreateFrame("Frame", nil, win)
	win.foot:SetHeight(0.001)
	win.foot:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", PAD, PAD_B)
	win.foot:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -PAD, PAD_B)
	ns.Guard(SetupPad)
end

-- ---------------------------------------------------------------------------------------------
-- Drawing
-- ---------------------------------------------------------------------------------------------

local function Signature(data, sizes, foot)
	local s = { data.name, data.sub or "", tostring(data.index), data.total, tostring(data.empty),
		place.w, place.room, sizes.header, sizes.title, sizes.objective, sizes.zone, foot }
	for _, step in ipairs(data.steps) do
		s[#s + 1] = "#" .. (step.title or "")
		for _, g in ipairs(step.goals) do
			s[#s + 1] = tostring(g.e) .. g.icon .. g.text .. (g.box and "b" or "") .. (g.done and "d" or "")
				.. (g.locked and "l" or "") .. (g.click and "c" or "")
		end
	end
	for _, n in ipairs(data.upcoming) do s[#s + 1] = n.index .. n.text end
	return table.concat(s, "\1")
end

-- One string at x, y (down from the top) of its parent, w wide: its height, a line at least.
local function Put(fs, parent, x, y, w, size, text)
	Sized(fs, size)
	fs:ClearAllPoints()
	fs:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
	fs:SetWidth(w)
	fs:SetText(text)
	fs:Show()
	return math.ceil(math.max(ns.SafeNumber(fs:GetStringHeight()) or 0, size))
end

-- RestedXP's timer bars (flights and the like) at the window's foot: how tall they are there. (The
-- bars are frames on UIParent at their own scale, laid out in its bar container: Timers.lua.)
local function Timers(rxp)
	local c = rxp.RXPFrame.BarContainer
	if not (ns.Usable(c) and type(c.bars) == "table") then return 0 end
	local h = 0
	for _, bar in pairs(c.bars) do
		if ns.SafeBool(bar:IsShown()) then h = h + (tonumber(c.height) or 16) * (ns.SafeNumber(bar:GetEffectiveScale()) or 1) end
	end
	return math.ceil(h / place.eff)
end

function Draw(rxp)
	if not (win and place) then return end
	local data = Read(rxp)
	if not data then return end
	local sizes = { header = Size("header", 12), title = Size("title", 12), objective = Size("objective", 11), zone = Size("zone", 10) }
	local foot = Timers(rxp)
	local now = Signature(data, sizes, foot)
	if now == painted then return end
	local step = win.guide ~= rxp.currentGuide or win.index ~= data.index
	win.guide, win.index = rxp.currentGuide, data.index
	painted = now
	local W = place.w - 2 * PAD

	-- The header: the guide's name, its menu, the accent line.
	local y = PAD_T
	win.menu:ClearAllPoints()
	win.menu:SetPoint("TOPRIGHT", win, "TOPRIGHT", -PAD + 2, -(y - 2))
	y = y + Put(win.name, win, PAD, y, W - NAV - 2, sizes.header, Upper(data.name))
	if data.sub then y = y + 1 + Put(win.sub, win, PAD, y + 1, W, sizes.zone, data.sub) else win.sub:Hide() end
	y = math.max(y, PAD_T + NAV - 4) + 3
	win.line:ClearAllPoints()
	win.line:SetPoint("TOPLEFT", win, "TOPLEFT", PAD, -y)
	win.line:SetPoint("TOPRIGHT", win, "TOPRIGHT", -PAD, -y)
	API.PaintAccent(win.line, 0.9, "HORIZONTAL")
	y = y + LINE_H

	-- The step it is on, the arrows and how far that is.
	local on = not data.empty
	for _, o in ipairs({ win.step, win.back, win.ahead, win.bar }) do o:SetShown(on) end
	if on then
		y = y + HEAD_GAP
		local words = Word(rxp, "Step %d")
		words = words:find("%%d") and words:format(data.index) or (words .. " " .. data.index)
		local h = Put(win.step, win, PAD, y, W - 2 * NAV - 4, sizes.objective, words .. "/" .. data.total)
		local mid = y + h / 2
		win.ahead:ClearAllPoints()
		win.ahead:SetPoint("RIGHT", win, "TOPRIGHT", -PAD + 2, -mid)
		win.back:ClearAllPoints()
		win.back:SetPoint("RIGHT", win.ahead, "LEFT", 0, 0)
		win.back.SetOff(Neighbour(rxp, -1) == nil)
		win.ahead.SetOff(Neighbour(rxp, 1) == nil)
		y = y + h + 4
		win.bar:ClearAllPoints()
		win.bar:SetPoint("TOPLEFT", win, "TOPLEFT", PAD, -y)
		win.bar:SetPoint("TOPRIGHT", win, "TOPRIGHT", -PAD, -y)
		win.bar:SetValue(data.total > 0 and math.min(1, data.index / data.total) or 0)
		y = y + BAR_H
	end

	-- The steps, in the part that scrolls when they need more room than there is.
	for _, p in pairs(pools) do p.n = 0 end
	local b = 0
	for i, s in ipairs(data.steps) do
		if i > 1 then
			local rule = Take("rule", MakeRule)
			rule:ClearAllPoints()
			rule:SetPoint("TOPLEFT", win.body, "TOPLEFT", 0, -(b + 4))
			rule:SetWidth(W)
			b = b + 4 + 1 + 5
		end
		if s.title then
			local fs = Take("title", Text)
			fs:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
			b = b + Put(fs, win.body, 0, b, W, sizes.title, s.title) + LINE_GAP
		end
		-- (A step whose goals have no pictures needs no room for them.)
		local x = 0
		for _, g in ipairs(s.goals) do if g.icon ~= "" then x = TEXT_X end end
		for _, g in ipairs(s.goals) do
			local row = Take("goal", MakeGoal)
			row.element = g.e
			row:SetEnabled(g.click ~= nil)
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT", win.body, "TOPLEFT", 0, -b)
			Put(row.icon, row, 0, 0, TEXT_X, sizes.objective, g.icon)
			local h = Put(row.text, row, x, 0, W - x - (g.box and BOX_W or 0), sizes.objective, g.text)
			local c = g.done and g.box and DONE or ns.Colors().TEXT
			row.text:SetTextColor(c[1], c[2], c[3])
			row:SetSize(W, h)
			row.light:Hide()
			local box = row.box
			box:SetShown(g.box)
			box:ClearAllPoints()
			box:SetPoint("TOPRIGHT", row, "TOPRIGHT", 0, -math.max(0, math.floor((sizes.objective * 1.2 - BOX) / 2)))
			box:SetChecked(g.done)
			box:SetEnabled(not g.locked)
			box.tick:SetShown(g.done)
			-- (Done: the tracker's tick alone.)
			box.edge:SetShown(not g.done)
			box.fill:SetShown(not g.done)
			box.Paint(false)
			b = b + h + LINE_GAP
		end
	end
	if #data.upcoming > 0 then
		if b > 0 then b = b + STEP_GAP end
		local head = Take("head", Text)
		ns.Ink(head, "OFF")
		b = b + Put(head, win.body, 0, b, W, sizes.zone, Upper(L["Up Next"])) + LINE_GAP
		for _, n in ipairs(data.upcoming) do
			local row = Take("next", MakeNext)
			row.index = n.index
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT", win.body, "TOPLEFT", 0, -b)
			Sized(row.number, sizes.zone)
			row.number:SetWidth(0)
			row.number:SetText(n.index)
			-- (A guide of a thousand steps: its numbers' room.)
			local x = math.max(TEXT_X, math.ceil(ns.SafeNumber(row.number:GetStringWidth()) or 0) + 5)
			Put(row.number, row, 0, 1, x, sizes.zone, n.index)
			local h = Put(row.text, row, x, 0, W - x, sizes.zone, n.text)
			row:SetSize(W, h)
			row.light:Hide()
			b = b + h + LINE_GAP + 1
		end
	end
	for _, p in pairs(pools) do for i = p.n + 1, #p do p[i]:Hide() end end

	-- As tall as it needs, up to the room there is.
	local top = b > 0 and y + HEAD_GAP or y
	local under = PAD_B + (foot > 0 and foot + 4 or 0)
	local view = math.max(0, math.min(b, place.room - top - under))
	win.body:SetSize(W, math.max(1, b))
	win.scroll:ClearAllPoints()
	win.scroll:SetPoint("TOPLEFT", win, "TOPLEFT", PAD, -top)
	win.scroll:SetSize(W, math.max(1, view))
	win.foot:SetHeight(math.max(0.001, foot))
	win:SetHeight(top + view + under)
	if step then
		win.pill.Stop()
		win.scroll:SetVerticalScroll(0)
	end
	win.pill:SetShown(b > view + 0.5)
	win.pill.Update()
end

-- ---------------------------------------------------------------------------------------------
-- For Packs/RXPGuides.lua, which docks it
-- ---------------------------------------------------------------------------------------------

-- Whether RestedXP is as this was checked against: its classic window, and the calls used here.
function D.Can(rxp)
	local v2 = rxp.v2
	if type(v2) == "table" and type(v2.IsEnabled) == "function" and v2:IsEnabled() then return false end
	local f = rxp.RXPFrame
	return ns.Usable(f) and type(f.activeSteps) == "table" and type(rxp.GetGuideProgress) == "function"
		and type(rxp.SetStep) == "function" and type(rxp.GetGuideName) == "function"
		and type(rxp.ReplaceNpcIds) == "function" and type(rxp.ActiveStepElementPostClick) == "function"
end

function D.Frame() return win end

-- The window w wide with room under its top (both in its own units), at this scale; eff: its
-- effective scale. Drawn; shown by D.Show once it is anchored.
function D.Place(rxp, w, room, scale, eff)
	if not win then Make() end
	win.rxp = rxp
	place = { w = math.floor(w * 100 + 0.5) / 100, room = math.floor(room + 0.5), eff = eff }
	if math.abs((ns.SafeNumber(win:GetScale()) or 0) - scale) > 0.0001 then win:SetScale(scale) end
	Draw(rxp)
	return win
end

-- RestedXP's timer bars where they show: at this window's foot while it is up.
local function Bars(rxp)
	local c = rxp.RXPFrame.BarContainer
	if not (win and win:IsShown() and ns.Usable(c)) then return end
	c:ClearAllPoints()
	c:SetPoint("TOPLEFT", win.foot, "TOPLEFT", 0, 0)
	c:SetPoint("BOTTOMRIGHT", win.foot, "BOTTOMRIGHT", 0, 0)
end

function D.Show(rxp)
	if win and not win:IsShown() then
		win:Show()
		Bars(rxp)
	end
end

function D.Hide(rxp)
	if not (win and win:IsShown()) then return end
	win:Hide()
	-- (Its timers back in its own window, by its own layout.)
	if rxp and type(rxp.SortTimers) == "function" then pcall(rxp.SortTimers, rxp) end
end

function D.Refresh() painted = nil end

-- RestedXP saying that something changed. Every one of these is called through its table
-- (GuideWindow.lua, functions.lua, RXPGuides.lua), so a hook on the table hears it: a step drawn or
-- its words changed (UpdateText, UpdateStepText), a goal done or not (UpdateStepCompletion,
-- UpdateMap: called with every goal's change), a timer started or stopped (SortTimers).
function D.Hook(rxp)
	local function Changed() if win and win:IsShown() then Soon() end end
	local current = rxp.RXPFrame.CurrentStepFrame
	if type(current) == "table" and type(current.UpdateText) == "function" then hooksecurefunc(current, "UpdateText", Changed) end
	for _, name in ipairs({ "UpdateStepText", "UpdateStepCompletion", "UpdateMap" }) do
		if type(rxp[name]) == "function" then hooksecurefunc(rxp, name, Changed) end
	end
	if type(rxp.SortTimers) == "function" then
		hooksecurefunc(rxp, "SortTimers", function()
			ns.Guard(Bars, rxp)
			Changed()
		end)
	end
	-- (RestedXP's step list switched on or off: Up Next goes with it.)
	if type(rxp.settings) == "table" and type(rxp.settings.SetStepListShown) == "function" then
		hooksecurefunc(rxp.settings, "SetStepListShown", Changed)
	end
	ns.me.On("StyleChanged", function()
		painted = nil
		Changed()
	end)
end
