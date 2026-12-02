-- The choice window: on first load (and whenever a new conflict turns up), the features your other
-- addons do that DaylightUI already does, each row a picker with two named sides, "Daylight UI" and
-- the addon (Daylight UI picked to start with: the addon's own is switched off). Apply sets them
-- (Core.lua, ns.Choose); Ask Me Later closes it and it comes back at the next login. Every choice
-- can be changed again on Look and Feel's Extras tab (the addon picked under Applies To), and "Show
-- the Choices Again" on the Help page opens it with all of them.
-- Built from DaylightUI's own widgets (API.Skin, API.Text, API.Chip, API.Scroll, API.Button, API.Close).
local _, ns = ...
if not ns.ok then return end

local API = ns.API
local L = ns.L
local W, PAD, ROW, HEAD = 560, 18, 42, 30
local MAX_H = 520
local SIDE_H, SIDE_GAP = 24, 4   -- a picker side (Daylight UI's chip height), the gap between the two
local BUTTON_H = 26              -- Apply and Ask Me Later
local BAR_ROOM = 12              -- right of the list: Daylight UI's scroll bar (6 px gap, 4 px wide)

local frame, content, scroll
local rows = {}       -- the rows on show: { addon, key, piece, reload }
local pool = {}       -- made rows and headings, reused

-- ---------------------------------------------------------------------------------------------
-- One thing at a time
-- ---------------------------------------------------------------------------------------------
-- Daylight UI's own first-run and question windows. The choice window opened by itself (at login)
-- waits while one of them is up, so it never lands on top of one:
--   DaylightUIInstaller      the setup guide, the plugins' setup pages, and from 2.0 the "Welcome
--                            to Daylight UI 2.0" slides, which open 2 s after login in this same
--                            window (2.0 Welcome.lua:22, 526-544, 556-561; InstallerUI.lua:243;
--                            1.9.6 InstallerUI.lua:238)
--   DaylightUITour           the tour (2.0 and 1.9.6 Tour.lua:42)
--   DaylightUITourAsk        "Take the tour?" (2.0 and 1.9.6 Tour.lua:43)
--   DaylightUIAsk            every yes / no question of Daylight UI's: from 2.0 the portrait
--                            question 3 s after login (2.0 DaylightUI_UnitFrames\Socket.lua:
--                            399-451), a reload or profile question, the action bar effects
--                            question (2.0 Options\Widgets.lua:4384; 1.9.6 Options\Widgets.lua:4178)
--   DaylightUIQuestieChoice  "Which quest tracker?" with Questie, 3 s after login (2.0 and 1.9.6
--                            DaylightUI_Quests\Choice.lua:14-16)
-- Looked up by name each time (a window not made yet is nil) and counted only while shown and not
-- faded out, as the guides of Glowey's other plugins do (their Guide.lua, DaylightBusy). No gate:
-- the names are the same on 1.9.x.
local DAYLIGHT_DIALOGS = { "DaylightUIInstaller", "DaylightUITour", "DaylightUITourAsk", "DaylightUIAsk",
	"DaylightUIQuestieChoice" }
-- The flag the Daylight plugins' guides share (_G.DaylightGuides: name -> busy): another plugin's
-- welcome, tour or note is up while a key of theirs is set; ours is set while this window shows,
-- so theirs wait for it.
-- (Not "DaylightAddonSkins": that is the key of Addon Skins' own guide, GloweyLib Guide.lua, so the
-- two wait for each other as for any other plugin's.)
local GUIDE_KEY = "DaylightAddonSkins.Choices"

local function SetBusy(on)
	local busy = _G.DaylightGuides
	if type(busy) ~= "table" then
		if not on then return end
		busy = {}
		_G.DaylightGuides = busy
	end
	busy[GUIDE_KEY] = on and true or nil
end

local function DaylightBusy()
	for _, name in ipairs(DAYLIGHT_DIALOGS) do
		local f = _G[name]
		if type(f) == "table" and f.IsShown and f:IsShown() and (f:GetAlpha() or 0) > 0.05 then return true end
	end
	local busy = _G.DaylightGuides
	if type(busy) == "table" then
		for name, on in pairs(busy) do
			if on and name ~= GUIDE_KEY then return true end
		end
	end
	return false
end

-- (Core.lua: painted again whenever the look changes.)
local Ink = ns.Ink

local function Width(fs)
	local w = ns.Text.Width(fs)
	if type(w) ~= "number" or w <= 0 then w = #(fs:GetText() or "") * 7 end
	return math.ceil(w)
end

-- Daylight UI's controller handling (DaylightUI/Pad.lua: Pad.On, Pad.Rescan). Not in API.md: read
-- with type checks, every call pcall'd; without it the window works with the mouse as before.
local function PadOn()
	local D = _G.DaylightUI
	local P = type(D) == "table" and rawget(D, "Pad")
	if type(P) ~= "table" or type(P.On) ~= "function" then return false end
	local ok, on = pcall(P.On)
	return ok and on == true
end

local function PadRescan()
	local D = _G.DaylightUI
	local P = type(D) == "table" and rawget(D, "Pad")
	if type(P) == "table" and type(P.Rescan) == "function" then pcall(P.Rescan, frame) end
end

-- Where the switches can be changed later: Look and Feel's Extras tab (the "Daylight UI or <addon>"
-- cards aren't Text, Window or Controls cards: Options.lua TAB_OF), with the addon picked under
-- Applies To. The rail's word for this plugin is its short name; with another of Glowey's plugins
-- on, its pages are folded under "Glowey's" (GloweyLib Hub.lua, ns.Hub.Active).
local function PathText()
	local parts = {}
	local hub = ns.Hub
	local ok, folded = pcall(function() return hub and hub.Active and hub.Active(_G.DaylightUI) end)
	if ok and folded then parts[#parts + 1] = "Glowey's" end
	parts[#parts + 1] = L["Addons"]
	parts[#parts + 1] = L["Look and Feel"]
	parts[#parts + 1] = L["Extras"]
	return string.format(L["Change later in %s (pick the addon under %s)."],
		ns.Pop(table.concat(parts, " > ")), L["Applies To"])
end

-- The list scrolled so a row shows whole (the controller's D-pad: the focus moves off screen).
local function Reveal(p)
	if not (scroll and p and p.y) or not PadOn() then return end
	local at, view = scroll:GetVerticalScroll() or 0, scroll:GetHeight() or 0
	local top, bottom = p.y, p.y + (p:GetHeight() or 0)
	local to
	if top < at then
		to = top
	elseif bottom > at + view then
		to = bottom - view
	end
	if not to then return end
	local max = math.max(0, (content:GetHeight() or 0) - view)
	scroll:SetVerticalScroll(math.max(0, math.min(max, to)))
	if scroll.bar and scroll.bar.Update then pcall(scroll.bar.Update) end
end

local function Build()
	frame = CreateFrame("Frame", "DaylightAddonSkinsChoices", UIParent)
	frame:SetSize(W, 300)
	frame:SetPoint("CENTER", 0, 60)
	frame:SetFrameStrata("DIALOG")
	frame:SetToplevel(true)
	frame:SetClampedToScreen(true)
	frame:EnableMouse(true)
	frame:SetMovable(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
	frame:Hide()
	API.Skin(frame, { window = true })
	-- (Up: the other Daylight plugins' guides wait.)
	frame:HookScript("OnShow", function() SetBusy(true) end)
	frame:HookScript("OnHide", function() SetBusy(false) end)
	-- Escape, sounds, fade and the controller (Core.lua ns.Window; the name is Escape's fallback),
	-- at Daylight UI's global scale.
	ns.Window(frame, "DaylightAddonSkinsChoices", 6)
	ns.Scaled(frame, 1)

	local title = API.Text(frame, "title", "LEFT")
	title:SetPoint("TOPLEFT", PAD, -PAD)
	title:SetText("Addon Skins")
	Ink(title, "VALUE")
	frame.title = title

	local sub = API.Text(frame, "body", "LEFT")
	sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
	sub:SetWidth(W - PAD * 2)
	sub:SetText(L["These addons overlap Daylight UI. Pick which does each."])
	Ink(sub, "TEXT")
	frame.sub = sub

	local close = API.Close(frame, function() ns.CloseWindow(frame) end)
	close:SetPoint("TOPRIGHT", -10, -10)

	-- Where to change them later: above the buttons, under the list.
	local path = API.Text(frame, "small", "LEFT")
	path:SetPoint("BOTTOMLEFT", PAD, PAD + BUTTON_H + 10)
	path:SetWidth(W - PAD * 2)
	path:SetWordWrap(true)
	Ink(path, "LABEL")
	frame.path = path

	-- The list, with Daylight UI's scroll bar beside it (API.Scroll, API 1.18: drag the thumb, click
	-- the track, the wheel); an older Daylight UI: the wheel alone, a row a notch.
	scroll = CreateFrame("ScrollFrame", nil, frame)
	scroll:SetPoint("TOPLEFT", sub, "BOTTOMLEFT", 0, -14)
	scroll:SetPoint("RIGHT", frame, "RIGHT", -(PAD + BAR_ROOM), 0)
	scroll:SetPoint("BOTTOM", path, "TOP", 0, 10)
	content = CreateFrame("Frame", nil, scroll)
	content:SetSize(W - PAD * 2 - BAR_ROOM, 10)
	scroll:SetScrollChild(content)
	local bar
	if type(API.Scroll) == "function" then
		local ok, b = pcall(API.Scroll, scroll, { step = ROW })
		if ok and type(b) == "table" then bar = b end
	end
	scroll.bar = bar
	if not bar then
		scroll:EnableMouseWheel(true)
		scroll:SetScript("OnMouseWheel", function(self, delta)
			local max = math.max(0, (content:GetHeight() or 0) - (self:GetHeight() or 0))
			self:SetVerticalScroll(math.max(0, math.min(max, self:GetVerticalScroll() - delta * ROW)))
		end)
	end
	-- The controller: the right stick scrolls the list, A on a side says Pick (DaylightUI/Pad.lua
	-- frame.padScroll, frame.padSelect).
	frame.padScroll = scroll
	frame.padSelect = function(stop)
		if type(stop) == "table" and stop.isSide then return L["Pick"] end
		return nil
	end

	-- Apply is the window's main action, as DaylightUI lays out its own (Accept, Send...): in the
	-- left corner with its main-button look (DaylightUI 1.8), Ask me later in the right corner.
	local apply = API.Button(frame, L["Apply"], BUTTON_H)
	apply:SetSize(150, BUTTON_H)
	apply:SetPoint("BOTTOMLEFT", PAD, PAD)
	if type(API.MainButton) == "function" then pcall(API.MainButton, apply, true) end
	apply:SetScript("OnClick", function()
		local reload = false
		for _, r in ipairs(rows) do
			-- (The side picked: true = Daylight UI.)
			ns.Choose(r.addon, r.key, r.piece.pick == true)
			if r.reload then reload = true end
		end
		ns.CloseWindow(frame)
		if reload then ns.Say(string.format(L["Some finish after a reload: type %s when ready."], ns.Pop("/reload"))) end
	end)

	local later = API.Button(frame, L["Ask Me Later"], BUTTON_H)
	later:SetSize(150, BUTTON_H)
	later:SetPoint("BOTTOMRIGHT", -PAD, PAD)
	later:SetScript("OnClick", function() ns.CloseWindow(frame) end)
end

-- One side of a row's picker: Daylight UI's chip (API.Chip, API 1.18: filled with the accent while
-- picked), or on an older Daylight UI a plain button whose words light in the accent.
local function Side(parent)
	local b
	if type(API.Chip) == "function" then
		local ok, chip = pcall(API.Chip, parent, "")
		if ok and type(chip) == "table" and type(chip.SetOn) == "function" then b = chip end
	end
	if not b then
		b = API.Button(parent, "", SIDE_H)
		b:SetHeight(SIDE_H)
		local fs = b.text or (b.GetFontString and b:GetFontString())
		b.text = fs
		function b.SetOn(on)
			b.on = on and true or nil
			if fs then Ink(fs, on and "pop" or "TEXT", on and 1 or 0.7) end
		end
		function b.FitWidth() b:SetWidth((fs and Width(fs) or 60) + 24) end
	end
	b.isSide = true
	function b.SetLabel(text)
		if b.text then b.text:SetText(text) end
		b.FitWidth()
	end
	return b
end

local function Pick(p, daylight)
	p.pick = daylight and true or false
	p.daylight.SetOn(p.pick)
	p.mine.SetOn(not p.pick)
end

local function Piece(kind)
	for _, p in ipairs(pool) do
		if not p.used and p.kind == kind then
			p.used = true
			return p
		end
	end
	local p = CreateFrame("Frame", nil, content)
	p.kind, p.used = kind, true
	if kind == "head" then
		p:SetHeight(HEAD)
		p.text = API.Text(p, "head", "LEFT")
		p.text:SetPoint("BOTTOMLEFT", 0, 6)
		p.line = p:CreateTexture(nil, "ARTWORK")
		p.line:SetHeight(1)
		p.line:SetPoint("BOTTOMLEFT", 0, 0)
		p.line:SetPoint("BOTTOMRIGHT", 0, 0)
	else
		p.name = API.Text(p, "body", "LEFT")
		p.name:SetWordWrap(true)
		p.what = API.Text(p, "small", "LEFT")
		p.what:SetWordWrap(true)
		-- The two sides: each a button (the D-pad steps between them, A picks), the picked one lit.
		p.daylight = Side(p)
		p.daylight.SetLabel("Daylight UI")
		p.mine = Side(p)
		p.daylight:SetScript("OnClick", function() Pick(p, true) end)
		p.mine:SetScript("OnClick", function() Pick(p, false) end)
		p.daylight:HookScript("OnEnter", function() Reveal(p) end)
		p.mine:HookScript("OnEnter", function() Reveal(p) end)
	end
	pool[#pool + 1] = p
	return p
end

-- A row laid out at the list's width: the picker right of the name when both fit on one line, else
-- under the name; the Daylight UI line under them, wrapped. Returns its height.
local function Lay(p, width)
	local inner = width - 8
	local dw, mw = p.daylight:GetWidth() or 0, p.mine:GetWidth() or 0
	local pickW = dw + SIDE_GAP + mw
	local sideH = p.daylight:GetHeight() or SIDE_H
	local nameW = Width(p.name)
	p.daylight:ClearAllPoints()
	p.mine:ClearAllPoints()
	p.name:ClearAllPoints()
	p.name:SetPoint("TOPLEFT", 4, -8)
	local y
	if nameW + 12 + pickW <= inner then
		p.name:SetWidth(inner - pickW - 12)
		p.mine:SetPoint("TOPRIGHT", p, "TOPRIGHT", -4, -4)
		p.daylight:SetPoint("RIGHT", p.mine, "LEFT", -SIDE_GAP, 0)
		y = math.max(4 + sideH, 8 + math.ceil(p.name:GetStringHeight() or 14))
	else
		p.name:SetWidth(inner)
		local nameH = math.ceil(p.name:GetStringHeight() or 14)
		p.daylight:SetPoint("TOPLEFT", p, "TOPLEFT", 4, -(8 + nameH + 6))
		p.mine:SetPoint("LEFT", p.daylight, "RIGHT", SIDE_GAP, 0)
		y = 8 + nameH + 6 + sideH
	end
	local h = y + 6
	if (p.what:GetText() or "") ~= "" then
		p.what:ClearAllPoints()
		p.what:SetPoint("TOPLEFT", p, "TOPLEFT", 4, -(y + 4))
		p.what:SetWidth(inner)
		h = y + 4 + math.ceil(p.what:GetStringHeight() or 12) + 8
	end
	return math.max(ROW, h)
end

-- `all`: every conflict (as picked now); otherwise the new ones. Nothing to ask: nothing shown
-- (with `all`, a line in chat says so).
function ns.ShowChoices(all)
	if InCombatLockdown() then return end
	local list = ns.Conflicts(all)
	if #list == 0 then
		if all then ns.Say(L["No addon overlaps Daylight UI right now."]) end
		return
	end
	if not frame then Build() end
	local was = frame:IsShown()
	for _, p in ipairs(pool) do
		p.used = false
		p:Hide()
	end
	wipe(rows)
	local width = content:GetWidth() or (W - PAD * 2 - BAR_ROOM)
	local y, last = 0, nil
	for _, c in ipairs(list) do
		if c.addon ~= last then
			last = c.addon
			local h = Piece("head")
			h:ClearAllPoints()
			h:SetPoint("TOPLEFT", 0, -y)
			h:SetPoint("RIGHT", content, "RIGHT", 0, 0)
			h.text:SetText(ns.targets[c.addon] or c.addon)
			Ink(h.text, "LABEL")
			ns.Tint(h.line, "pop", 0.5)
			h:Show()
			y = y + HEAD + 4
		end
		local row = Piece("row")
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", 0, -y)
		row:SetPoint("RIGHT", content, "RIGHT", 0, 0)
		row.name:SetText(c.item.label or c.item.key)
		Ink(row.name, "VALUE")
		row.mine.SetLabel(ns.targets[c.addon] or c.addon)
		local what = ""
		if c.item.daylight and c.item.reload then
			what = string.format(L["Daylight UI: %s. Needs a reload."], c.item.daylight)
		elseif c.item.daylight then
			what = string.format(L["Daylight UI: %s."], c.item.daylight)
		elseif c.item.reload then
			what = L["Needs a reload."]
		end
		row.what:SetText(what)
		Ink(row.what, "TEXT")
		row.what:SetShown(what ~= "")
		-- (The current pick: Daylight UI unless the player gave it to the addon.)
		Pick(row, c.daylight and true or false)
		local h = Lay(row, width)
		row:SetHeight(h)
		row.y = y
		row:Show()
		rows[#rows + 1] = { addon = c.addon, key = c.item.key, piece = row, reload = c.item.reload }
		y = y + h
	end
	content:SetHeight(math.max(10, y))
	scroll:SetVerticalScroll(0)
	frame.path:SetText(PathText())
	local top = PAD + (frame.title:GetStringHeight() or 20) + 8 + (frame.sub:GetStringHeight() or 16) + 14
	local bottom = 10 + (frame.path:GetStringHeight() or 14) + 10 + BUTTON_H + PAD
	frame:SetHeight(math.min(MAX_H, math.ceil(top + y + bottom + 4)))
	frame:Show()
	if scroll.bar and scroll.bar.Update then pcall(scroll.bar.Update) end
	-- (Open already: the controller finds the new rows' sides.)
	if was then PadRescan() end
end

-- First load, and any login with a conflict not answered yet: a moment after the world shows (the
-- addons' settings are read by then), out of a fight, and never on top of a window of Daylight
-- UI's own or of another Daylight plugin's guide (DaylightBusy, above). Nothing to ask: nothing
-- waits. Held back, it asks again only after something that can free the screen: a fight's end,
-- or a click (Daylight UI's windows and the guides are closed with one), a second later. No
-- standing timer: the window still comes in this session once the screen is free; a session that
-- ends first leaves the conflicts unanswered, and they are asked at the next login.
-- After any wait the screen must stay free for QUIET seconds first: Daylight UI's welcome looks
-- again every 5 s while its window is busy with something else (2.0 Welcome.lua:23, 546-554) and
-- its portrait question every 3 s behind the tour's question (2.0 Socket.lua:417-423), so the
-- next one of those gets to open before this does.
local FIRST, SETTLE, QUIET = 6, 1, 6
ns.me.On("Login", function()
	local waited, freeSince, any = false, nil, nil
	local timed = false
	local wake = CreateFrame("Frame")
	local ask
	-- One look, `delay` seconds from now (one at a time: a look already set covers this one).
	local function Soon(delay)
		if timed then return end
		timed = true
		C_Timer.After(delay, function()
			timed = false
			ask()
		end)
	end
	local function Woken() Soon(SETTLE) end
	wake:SetScript("OnEvent", Woken)
	-- (Its click through Shared.lua's one GLOBAL_MOUSE_UP listener; a fight's end on its own frame.)
	local CLICKS = "Choices:wake"
	local function Stop()
		wake:UnregisterAllEvents()
		ns.Clicks(CLICKS, nil)
	end
	ask = function()
		-- (Opened by hand meanwhile: the player is at it.)
		if frame and ns.WindowShown(frame) then return Stop() end
		-- (Read once here; ns.ShowChoices reads them again as it opens.)
		if any == nil then any = #ns.Conflicts(false) > 0 end
		if not any then return Stop() end
		if InCombatLockdown() or DaylightBusy() then
			-- Held back: asked again after a fight's end or a click (above).
			waited, freeSince = true, nil
			wake:RegisterEvent("PLAYER_REGEN_ENABLED")
			ns.Clicks(CLICKS, Woken)
			return
		end
		if waited then
			local now = GetTime()
			freeSince = freeSince or now
			if now - freeSince < QUIET then
				-- (Once: it's shown then, or held back again.)
				Soon(QUIET - (now - freeSince))
				return
			end
		end
		Stop()
		ns.ShowChoices(false)
	end
	Soon(FIRST)
end)
