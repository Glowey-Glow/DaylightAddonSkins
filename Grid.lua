-- The skin switches as two grids on the options page (Options.lua): Addons and Blizzard, a
-- DaylightUI switch and a name per cell, in as many columns as the longest name lets fit (never
-- cut off). An addon that isn't installed shows "Get Addon" beside its name in the accent: a
-- click opens a box with its CurseForge link to copy (the game can't open a browser).
-- Built from DaylightUI's own widgets (API.Switch, API.Text, API.Button, API.Input, API.Skin).
local ADDON, ns = ...
if not ns.ok then return end

local API = ns.API
local L = ns.L
local DUI = _G.DaylightUI

local PAD, GAP, CELL_H, TOP_H = 16, 8, 28, 36
local MAX_COLS = 4

local function Get(key)
	local ok, v = pcall(API.GetSetting, ADDON, key)
	-- (Other addons' switches, "auto.<folder>", are off until turned on.)
	if type(key) == "string" and key:sub(1, 5) == "auto." then return ok and v == true end
	return ok and v ~= false
end

local function Set(key, on)
	ns.Guard(function() DUI:Set(ADDON, key, on and true or false) end)
end

-- (Core.lua: painted again whenever the look changes.)
local Ink = ns.Ink

local function Width(fs, text)
	local w = fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth() or fs:GetStringWidth()
	if type(w) ~= "number" or w <= 0 then w = #(text or "") * 7 end
	return math.ceil(w)
end

-- ---------------------------------------------------------------------------------------------
-- Installed or not (Core.lua's ns.TargetState: every folder of a target, enabled for this
-- character or not)
-- ---------------------------------------------------------------------------------------------

local function Installed(addon)
	for _, folder in ipairs(ns.Folders(addon)) do
		if ns.AddonExists(folder) then return true end
	end
	return false
end

-- ---------------------------------------------------------------------------------------------
-- The copy box: a CurseForge link ("Get Addon"), or the status report (Status.lua) in a taller
-- box whose text scrolls. Ctrl+C copies and closes it.
-- ---------------------------------------------------------------------------------------------

local box
local REPORT_H = 240

-- (Core.lua ns.CloseWindow: faded out with Daylight UI's close sound when it wired the box.)
local function CloseBox()
	if box.input then box.input:ClearFocus() end
	if box.text then box.text:ClearFocus() end
	ns.CloseWindow(box)
end

local function CopiedSoon(_, key)
	if key == "C" and IsControlKeyDown() then C_Timer.After(0.1, CloseBox) end
end

local function Box()
	if box then return box end
	box = CreateFrame("Frame", "DaylightAddonSkinsLink", UIParent)
	box:SetSize(440, 140)
	box:SetPoint("CENTER", 0, 120)
	box:SetFrameStrata("FULLSCREEN_DIALOG")
	box:SetToplevel(true)
	box:SetClampedToScreen(true)
	box:EnableMouse(true)
	box:SetMovable(true)
	box:RegisterForDrag("LeftButton")
	box:SetScript("OnDragStart", box.StartMoving)
	box:SetScript("OnDragStop", box.StopMovingOrSizing)
	API.Skin(box, { window = true })
	-- Escape, sounds, fade and the controller (Core.lua ns.Window; the name is Escape's fallback),
	-- at Daylight UI's global scale.
	ns.Window(box, "DaylightAddonSkinsLink", 6)
	ns.Scaled(box, 1)
	box.title = API.Text(box, "head", "LEFT")
	box.title:SetPoint("TOPLEFT", PAD, -PAD)
	box.title:SetPoint("RIGHT", box, "RIGHT", -40, 0)
	box.sub = API.Text(box, "body", "LEFT")
	box.sub:SetPoint("TOPLEFT", box.title, "BOTTOMLEFT", 0, -8)
	box.sub:SetPoint("RIGHT", box, "RIGHT", -PAD, 0)
	local close = API.Close(box, CloseBox)
	close:SetPoint("TOPRIGHT", -10, -10)
	box.input = API.Input(box, { height = 28 })
	box.input:SetPoint("BOTTOMLEFT", PAD, PAD)
	box.input:SetPoint("BOTTOMRIGHT", -PAD, PAD)
	box.input:HookScript("OnEscapePressed", CloseBox)
	box.input:HookScript("OnKeyDown", CopiedSoon)

	-- The report: many lines, in a dark well that scrolls.
	local well = CreateFrame("Frame", nil, box)
	well:SetPoint("BOTTOMLEFT", PAD, PAD)
	well:SetPoint("BOTTOMRIGHT", -PAD, PAD)
	well:SetHeight(REPORT_H)
	local ground = well:CreateTexture(nil, "BACKGROUND")
	ground:SetAllPoints()
	ground:SetColorTexture(0, 0, 0, 0.3)
	local scroll = CreateFrame("ScrollFrame", nil, well, "ScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 8, -6)
	scroll:SetPoint("BOTTOMRIGHT", -22, 6)
	local text = CreateFrame("EditBox", nil, scroll)
	text:SetMultiLine(true)
	text:SetAutoFocus(false)
	text:SetFont(API.Font(), 12, "")
	text:SetWidth(400)
	text:SetScript("OnEscapePressed", CloseBox)
	text:SetScript("OnKeyDown", CopiedSoon)
	-- (Read only: whatever is typed, the report comes back, all of it picked.)
	text:SetScript("OnTextChanged", function(self, user)
		if user and self.locked and self:GetText() ~= self.locked then
			self:SetText(self.locked)
			self:HighlightText()
		end
	end)
	text:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
	scroll:SetScrollChild(text)
	scroll:SetScript("OnSizeChanged", function(self, w) text:SetWidth(math.max(40, (w or self:GetWidth()) - 4)) end)
	-- (Clicking anywhere in the well puts the cursor in the text.)
	well:EnableMouse(true)
	well:SetScript("OnMouseDown", function() text:SetFocus() end)
	if scroll.ScrollBar then ns.WithKit(function(Kit) ns.Guard(Kit.ScrollBar, scroll.ScrollBar) end) end
	box.well, box.text = well, text
	return box
end

-- Opens the box: title, a sentence on what to do, and the text to copy (multi = many lines).
function ns.ShowCopy(title, sub, value, multi)
	local b = Box()
	b.title:SetText(title)
	b.sub:SetText(sub)
	Ink(b.title, "VALUE")
	Ink(b.sub, "TEXT")
	b:SetWidth(multi and 560 or 440)
	local top = PAD + (b.title:GetStringHeight() or 18) + 8 + (b.sub:GetStringHeight() or 14) + 14
	b.input:SetShown(not multi)
	b.well:SetShown(multi and true or false)
	if multi then
		b:SetHeight(math.ceil(top + REPORT_H + PAD))
		Ink(b.text, "TEXT")
		b.text.locked = value
		b.text:SetText(value)
		b.text:SetCursorPosition(0)
		b:Show()
		b.text:SetFocus()
		b.text:HighlightText()
		return
	end
	b:SetHeight(math.ceil(top + 28 + PAD))
	b.input.Lock(value)
	b:Show()
	b.input:SetFocus()
	b.input:HighlightText()
end

function ns.ShowLink(name, url)
	ns.ShowCopy(string.format(L["Get %s"], name), L["Ctrl+C copies the link; paste it in a browser."], url)
end

-- ---------------------------------------------------------------------------------------------
-- The lists
-- ---------------------------------------------------------------------------------------------

-- The targets that are the game's own windows (shown in the Blizzard grid, or not at all:
-- "Blizzard" is the old switch for every game window, see Windows.lua).
local function GameKeys()
	local keys = { Blizzard = true }
	for _, w in ipairs(ns.BLIZZ) do keys[w.key] = true end
	return keys
end

local function ByLabel(a, b) return a.label:lower() < b.label:lower() end

local function AddonList()
	local game, list = GameKeys(), {}
	for _, addon in ipairs(ns.order) do
		if not game[addon] and ns.Listed(addon) then
			local have = Installed(addon)
			-- (Installed but not ticked for this character: dimmed, no link.)
			local here = false
			if have then
				for _, folder in ipairs(ns.Folders(addon)) do
					if ns.AddonExists(folder) and ns.AddonEnabledHere(folder) then
						here = true
						break
					end
				end
			end
			local tip = string.format(L["Dress %s's windows."], ns.targets[addon])
			-- (A pack's own note on what it covers, Polestar's: its house skin only.)
			local note = ns.caps[addon] and ns.caps[addon].note
			if type(note) == "string" then tip = tip .. " " .. note end
			list[#list + 1] = { key = addon, label = ns.targets[addon], url = not have and ns.LINKS[addon] or nil,
				missing = not here, notHere = have and not here, tip = tip }
		end
	end
	table.sort(list, ByLabel)
	return list
end

-- Addons without a pack whose windows Auto.lua found (ns.AutoAddons).
local function AutoList()
	local list = {}
	for _, a in ipairs(ns.AutoAddons and ns.AutoAddons() or {}) do
		list[#list + 1] = { key = ns.AutoKey(a.folder), label = a.label,
			tip = string.format(L["Basic Daylight UI look on %s's windows, found automatically. Its art and colors stay."], a.label) }
	end
	return list
end

local function BlizzardList()
	local list = {}
	for _, w in ipairs(ns.BLIZZ) do
		-- (The older switch, the settings window's, only while its target is there.)
		if w.id or ns.targets[w.key] then
			list[#list + 1] = { key = w.key, label = w.label,
				tip = L["Daylight UI look on this game window."] }
		end
	end
	table.sort(list, ByLabel)
	return list
end

-- ---------------------------------------------------------------------------------------------
-- The grid: an options "custom" row
-- ---------------------------------------------------------------------------------------------

-- What Try Again does, and when the skin is tried again without it.
local function TryAgainWhen(key)
	if ns.IsGameTarget(key) then
		return string.format(L["%s: retried at the next reload. Otherwise: when the game or Addon Skins updates."], ns.Pop(L["Try Again"]))
	end
	return string.format(L["%s: retried at the next reload. Otherwise: when %s or Addon Skins updates."], ns.Pop(L["Try Again"]),
		ns.targets[key] or key)
end

-- "Dungeon Journal's skin will try again after a reload." (the game's windows: their own line)
local function WillTryAgain(key)
	if key == "Blizzard" then return L["Game windows' skin retries after a reload."] end
	return string.format(L["%s's skin retries after a reload."], ns.targets[key] or key)
end

-- Try Again on a card (or its right-click): the record goes, the skin runs at the next reload.
local function RetryKey(key)
	if ns.Failed(key) and ns.Retry(key) then
		ns.Say(WillTryAgain(key))
		return true
	end
	return false
end
ns.RetryCard = RetryKey

-- The options window laid out again (a broken skin's tag, the line at the top of All Windows):
-- Daylight UI's own refresh (DaylightUI\Options\Panel.lua Panel.Refresh), once on the next frame,
-- only while the window is open and out of a fight.
local refreshing = false
local function RefreshOptions()
	if refreshing then return end
	refreshing = true
	C_Timer.After(0, function()
		refreshing = false
		if InCombatLockdown() then return end
		local P = type(DUI) == "table" and rawget(DUI, "OptionsPanel")
		if type(P) ~= "table" or type(P.IsShown) ~= "function" or type(P.Refresh) ~= "function" then return end
		local ok, shown = pcall(P.IsShown)
		if ok and shown then pcall(P.Refresh) end
	end)
end

-- A warning band: a faint fill and a 1 px edge in the warning ink (the Error and Reload Needed
-- tags, the line at the top of All Windows, the Blizzard card's line).
local function WarnBand(f, fill, edge)
	local bg = f:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	ns.Tint(bg, "WARN", fill or 0.15)
	local function side(a1, a2, w, h)
		local t = f:CreateTexture(nil, "BORDER")
		t:SetPoint(a1)
		t:SetPoint(a2)
		if w then t:SetWidth(w) else t:SetHeight(h) end
		ns.Tint(t, "WARN", edge or 0.6)
	end
	side("TOPLEFT", "TOPRIGHT", nil, 1)
	side("BOTTOMLEFT", "BOTTOMRIGHT", nil, 1)
	side("TOPLEFT", "BOTTOMLEFT", 1, nil)
	side("TOPRIGHT", "BOTTOMRIGHT", 1, nil)
end

-- A small tag ("Error", "Reload Needed") in the warning ink.
local TAG_H = 18
local function MakeTag(parent)
	local t = CreateFrame("Frame", nil, parent)
	t:SetHeight(TAG_H)
	WarnBand(t, 0.18, 0.6)
	t.text = API.Text(t, "small", "CENTER")
	t.text:SetPoint("CENTER", 0, 0)
	t.text:SetWordWrap(false)
	Ink(t.text, "WARN")
	function t.Set(text)
		t.text:SetText(text)
		t.need = Width(t.text, text) + 12
		t.text:SetWidth(t.need)
		t:SetWidth(t.need)
	end
	t:Hide()
	return t
end

-- "Try Again" as a link in the accent, as "Get Addon" is (a button: the D-pad stops on it).
local function MakeAgain(parent, onClick, tipTitle, tipText)
	local b = CreateFrame("Button", nil, parent)
	b:SetHeight(CELL_H)
	b.text = API.Text(b, "body", "LEFT")
	b.text:SetPoint("LEFT", 0, 0)
	b.text:SetWordWrap(false)
	b.text:SetText(L["Try Again"])
	b.need = Width(b.text, L["Try Again"])
	b.text:SetWidth(b.need + 2)
	b:SetWidth(b.need + 2)
	b.line = b:CreateTexture(nil, "ARTWORK")
	b.line:SetHeight(1)
	b.line:SetPoint("TOPLEFT", b.text, "BOTTOMLEFT", 0, -2)
	b.line:SetPoint("TOPRIGHT", b.text, "BOTTOMRIGHT", 0, -2)
	b.line:Hide()
	ns.Tint(b.line, "pop", 0.8)
	Ink(b.text, "pop")
	b:SetScript("OnEnter", function(self)
		self.line:Show()
		ns.Untrack(self.text)
		self.text:SetTextColor(1, 1, 1)
		ns.Tip(self, tipTitle(), tipText())
	end)
	b:SetScript("OnLeave", function(self)
		self.line:Hide()
		Ink(self.text, "pop")
		GameTooltip:Hide()
	end)
	b:SetScript("OnClick", onClick)
	b:Hide()
	return b
end

local function Tip(owner, item)
	ns.TipLines(owner, function(t)
		t.Line(item.label, "TITLE")
		if item.tip then t.Line(item.tip, "TEXT", true) end
		-- A pack off after an error: what it was, and what Try Again does.
		local rec = ns.Failed(item.key)
		if rec then
			t.Line(L["Stopped by an error; windows left as they are:"], "WARN", true)
			t.Line(rec.err, "VALUE", true)
			t.Line(TryAgainWhen(item.key), "TEXT", true)
			return
		end
		if ns.Pending(item.key) then
			t.Line(WillTryAgain(item.key), "WARN", true)
			return
		end
		if item.notHere then t.Line(L["Not enabled on this character."], "OFF", true) end
		t.Line(L["Applies after a reload."], "LABEL", true)
	end)
end

-- The game windows' own switches while the game windows' skin is off after an error.
-- A card's switch set. Turned off while its skin is off after an error (or waits for a reload):
-- nothing is left to try again, so the record and the wait go too.
local function SetSwitch(key, on)
	Set(key, on)
	if on then return end
	if ns.Failed(key) then ns.Retry(key, true) end
	if ns.retryPending[key] then
		ns.retryPending[key] = nil
		RefreshOptions()
	end
end

local function GameDown(key)
	return type(key) == "string" and key:sub(1, 6) == "blizz." and ns.Failed("Blizzard") ~= nil
end

local function PaintCell(c)
	local key = c.item.key
	local on = Get(key)
	c.switch.SetOn(on)
	-- A skin off after an error keeps the player's choice, drawn at half strength; the tag says why.
	local failed = ns.Failed(key) ~= nil
	local pending = not failed and on and ns.Pending(key)
	c.switch:SetAlpha(((failed or GameDown(key)) and on) and 0.45 or 1)
	Ink(c.name, c.item.missing and "TEXT" or "VALUE", c.item.missing and 0.55 or 1)
	if failed then
		c.tag.Set(L["Error"])
	elseif pending then
		c.tag.Set(L["Reload Needed"])
	end
	c.tag:SetShown(failed or pending)
	c.again:SetShown(failed)
	if c.link then
		if c.link.hot then
			ns.Untrack(c.link.text)
			c.link.text:SetTextColor(1, 1, 1)
		else
			Ink(c.link.text, "pop")
		end
		ns.Tint(c.link.line, "pop", 0.8)
	end
end

local function MakeCell(row, item)
	local c = CreateFrame("Button", nil, row)
	c.item = item
	c:SetHeight(CELL_H)
	c.switch = API.Switch(c)
	c.switch:SetPoint("LEFT", 0, 0)
	local function flip()
		SetSwitch(item.key, not Get(item.key))
		PaintCell(c)
	end
	c.switch:SetScript("OnClick", flip)
	-- Try Again (or a right-click) on a card whose pack is off after an error: tried again after a
	-- reload; the card says Reload Needed until then.
	local function again()
		if RetryKey(item.key) then
			PaintCell(c)
			if c:IsMouseOver() then Tip(c, item) end
		end
	end
	c:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	c:SetScript("OnClick", function(_, button)
		if button == "RightButton" then return again() end
		c.switch:Click()
	end)
	c.name = API.Text(c, "body", "LEFT")
	c.name:SetPoint("LEFT", c.switch, "RIGHT", GAP, 0)
	c.name:SetWordWrap(false)
	c.name:SetText(item.label)
	c:SetScript("OnEnter", function(self) Tip(self, item) end)
	c:SetScript("OnLeave", function() GameTooltip:Hide() end)
	c.switch:HookScript("OnEnter", function() Tip(c, item) end)
	c.switch:HookScript("OnLeave", function() GameTooltip:Hide() end)
	if item.url then
		local link = CreateFrame("Button", nil, c)
		link:SetHeight(CELL_H)
		link:SetPoint("LEFT", c.name, "RIGHT", GAP + 2, 0)
		link.text = API.Text(link, "body", "LEFT")
		link.text:SetPoint("LEFT", 0, 0)
		link.text:SetText(L["Get Addon"])
		link.line = link:CreateTexture(nil, "ARTWORK")
		link.line:SetHeight(1)
		link.line:SetPoint("TOPLEFT", link.text, "BOTTOMLEFT", 0, -2)
		link.line:SetPoint("TOPRIGHT", link.text, "BOTTOMRIGHT", 0, -2)
		link.line:Hide()
		link:SetScript("OnEnter", function(self)
			self.hot = true
			self.line:Show()
			PaintCell(c)
			ns.Tip(self, item.label, L["Not installed. Click for its CurseForge link."])
		end)
		link:SetScript("OnLeave", function(self)
			self.hot = false
			self.line:Hide()
			PaintCell(c)
			GameTooltip:Hide()
		end)
		link:SetScript("OnClick", function() ns.ShowLink(item.label, item.url) end)
		c.link = link
	end
	-- The Error / Reload Needed tag and Try Again, after the name (and its link).
	c.tag = MakeTag(c)
	c.tag:SetPoint("LEFT", c.link and c.link.text or c.name, "RIGHT", GAP, 0)
	c.again = MakeAgain(c, again, function() return L["Try Again"] end, function() return TryAgainWhen(item.key) end)
	c.again:SetPoint("LEFT", c.tag, "RIGHT", GAP, 0)
	return c
end

-- The width a cell needs to show everything in it.
local function Need(c)
	local w = c.switch:GetWidth() + GAP + Width(c.name, c.item.label)
	c.name:SetWidth(Width(c.name, c.item.label) + 2)
	if c.link then
		local lw = Width(c.link.text, L["Get Addon"])
		c.link:SetWidth(lw)
		w = w + GAP + 2 + lw
	end
	if c.tag:IsShown() then w = w + GAP + (c.tag.need or 0) end
	if c.again:IsShown() then w = w + GAP + (c.again.need or 0) + 2 end
	return w + 18
end

local function HeadButton(row, text, func)
	local b = API.Button(row, text, 24)
	local fs = b.text or (b.GetFontString and b:GetFontString())
	local w = fs and Width(fs, text) or #text * 7
	b:SetSize(math.max(96, w + 28), 24)
	b:SetScript("OnClick", func)
	return b
end

-- Reload Interface: addon code can't reload on this client ([ADDON_ACTION_BLOCKED] 'Reload()',
-- 2026-12-08; GloweyLib Handover.lua "Reload from a click"), so the mouse's click lands on
-- GloweyLib's secure "/reload" key laid over the button. The button's own click (keyboard, a
-- controller, the key not placed) opens the Reload Interface box (ns.ReloadAsk, Core.lua).
local function ReloadButton(row)
	local b = HeadButton(row, L["Reload Interface"], function() ns.ReloadAsk() end)
	-- (GloweyLib's Handover is ns.Handovers here: Core.lua's ns.Handover is the packs' own.)
	local HO = ns.Handovers
	if type(HO) == "table" and type(HO.Reload) == "function" then HO.Reload(b, true) end
	return b
end

-- The grids built so far: repainted when a pack fails or is tried again (its card's error look),
-- and the options window laid out again (the tags' room, the line at the top of All Windows).
local gridRows = setmetatable({}, { __mode = "k" })
local PaintBand
ns.OnStatusChange(function()
	for row in pairs(gridRows) do
		for _, c in ipairs(row.skinCells or {}) do PaintCell(c) end
		if row.band then PaintBand(row) end
	end
	RefreshOptions()
end)

-- The Blizzard card's line while the game windows' skin is off after an error (or waits for a
-- reload): every game window skin is under one target, "Blizzard", which has no card of its own.
local BAND_H = 32
local function GameState()
	if ns.Failed("Blizzard") then return "failed" end
	if ns.Pending("Blizzard") then return "pending" end
	return nil
end

local function MakeBand(row)
	local band = CreateFrame("Frame", nil, row)
	band:SetHeight(BAND_H)
	band:SetPoint("TOPLEFT", PAD, -6)
	band:SetPoint("TOPRIGHT", -PAD, -6)
	WarnBand(band)
	band.tag = MakeTag(band)
	band.tag:SetPoint("LEFT", 8, 0)
	band.tag:Show()
	band.again = MakeAgain(band, function()
		if RetryKey("Blizzard") then PaintBand(row) end
	end, function() return L["Try Again"] end, function() return TryAgainWhen("Blizzard") end)
	band.again:SetPoint("RIGHT", -8, 0)
	band.text = API.Text(band, "body", "LEFT")
	band.text:SetWordWrap(false)
	Ink(band.text, "VALUE")
	band:Hide()
	row.band = band
end

PaintBand = function(row)
	local band = row.band
	local state = GameState()
	if state == "failed" then
		band.tag.Set(L["Error"])
		band.text:SetText(L["Stopped by an error; the game draws these windows."])
	elseif state == "pending" then
		band.tag.Set(L["Reload Needed"])
		band.text:SetText(WillTryAgain("Blizzard"))
	end
	band.again:SetShown(state == "failed")
	band.text:ClearAllPoints()
	band.text:SetPoint("LEFT", band.tag, "RIGHT", GAP, 0)
	if state == "failed" then
		band.text:SetPoint("RIGHT", band.again, "LEFT", -GAP, 0)
	else
		band.text:SetPoint("RIGHT", band, "RIGHT", -8, 0)
	end
	band:SetShown(state ~= nil)
end

-- kind: "addons", "blizzard" or "auto". The options item: one row holding the whole grid.
function ns.SkinGrid(kind)
	-- (Below the Blizzard card's error line while it shows.)
	local function Top(row)
		return (row.band and row.band:IsShown()) and (BAND_H + 8) or 0
	end
	local function build(row)
		local list = (kind == "addons" and AddonList()) or (kind == "auto" and AutoList()) or BlizzardList()
		local cells = {}
		row.skinCells = cells
		gridRows[row] = true
		for i, item in ipairs(list) do cells[i] = MakeCell(row, item) end
		local function all(on)
			for _, c in ipairs(cells) do SetSwitch(c.item.key, on) end
			for _, c in ipairs(cells) do PaintCell(c) end
		end
		if kind == "blizzard" then MakeBand(row) end
		local on = HeadButton(row, L["Turn All On"], function() all(true) end)
		on:SetPoint("TOPLEFT", PAD, -6)
		local off = HeadButton(row, L["Turn All Off"], function() all(false) end)
		off:SetPoint("LEFT", on, "RIGHT", GAP, 0)
		row.headOn = on
		-- One Reload Interface on the page: the first card's (the page's line says to reload).
		if kind == "addons" then
			local reload = ReloadButton(row)
			reload:SetPoint("TOPRIGHT", -PAD, -6)
		end
		if row.band then PaintBand(row) end
		for _, c in ipairs(cells) do PaintCell(c) end
	end
	local function height(row)
		local cells = row.skinCells
		if not cells then return TOP_H end
		local top = Top(row)
		if row.headOn then
			row.headOn:ClearAllPoints()
			row.headOn:SetPoint("TOPLEFT", PAD, -(6 + top))
		end
		local avail = (row:GetWidth() or 0) - PAD * 2
		if avail <= 0 then avail = 640 end
		local need = 1
		for _, c in ipairs(cells) do need = math.max(need, Need(c)) end
		local cols = math.max(1, math.min(MAX_COLS, math.floor(avail / need)))
		local w = math.floor(avail / cols)
		for i, c in ipairs(cells) do
			local col, line = (i - 1) % cols, math.floor((i - 1) / cols)
			c:ClearAllPoints()
			c:SetPoint("TOPLEFT", row, "TOPLEFT", PAD + col * w, -(top + TOP_H + line * CELL_H))
			c:SetWidth(w)
		end
		return top + TOP_H + math.ceil(#cells / cols) * CELL_H + 6
	end
	local function update(row)
		local cells = row.skinCells
		if not cells then return end
		-- (The Auto Skinner's list grows as addons' windows are found: a card for each new one,
		-- the cards kept in the list's order. DaylightUI measures the row after this.)
		if kind == "auto" then
			local have = {}
			for _, c in ipairs(cells) do have[c.item.key] = c end
			local list, grew = AutoList(), false
			for _, item in ipairs(list) do
				if not have[item.key] then
					have[item.key] = MakeCell(row, item)
					grew = true
				end
			end
			if grew then
				for i = #cells, 1, -1 do cells[i] = nil end
				for i, item in ipairs(list) do cells[i] = have[item.key] end
			end
		end
		if row.band then PaintBand(row) end
		for _, c in ipairs(cells) do PaintCell(c) end
	end
	local labels = { addons = L["Addons"], auto = ns.AutoTitle and ns.AutoTitle() or "", blizzard = L["Blizzard"] }
	-- (The Auto Skinner's card only while it found something: Daylight UI hides a card whose rows
	-- are all hidden; a group's own hidden isn't read.)
	local hidden
	if kind == "auto" then hidden = function() return not (ns.AutoAddons and #ns.AutoAddons() > 0) end end
	return { type = "custom", label = labels[kind] or L["Blizzard"],
		build = build, height = height, update = update, hidden = hidden }
end

-- ---------------------------------------------------------------------------------------------
-- The line at the top of All Windows: shown only while a skin is off after an error ("1 skin hit
-- an error: Dungeon Journal." and Try Again, for all of them), or while skins tried again wait for
-- a reload ("1 skin will try again after a reload." and Reload Interface).
-- ---------------------------------------------------------------------------------------------

local LINE_PAD = 10

-- The line's words, and which state it is in ("failed" or "pending"), or nil.
local function BrokenText()
	local names = ns.FailedNames()
	local n = #names
	if n > 0 then
		local list = names[1]
		for i = 2, math.min(3, n) do list = string.format(L["%s, %s"], list, names[i]) end
		if n > 3 then list = string.format(L["%s and %d more"], list, n - 3) end
		local form = ns.Plural(n, L["%d skin hit an error: %s."], L["%d skins hit an error: %s."],
			rawget(L, "%d skins hit an error: %s.|few"))
		return string.format(form, n, list), "failed"
	end
	local p = ns.PendingCount()
	if p > 0 then
		local form = ns.Plural(p, L["%d skin will try again after a reload."], L["%d skins will try again after a reload."],
			rawget(L, "%d skins will try again after a reload.|few"))
		return string.format(form, p), "pending"
	end
	return nil
end
ns.BrokenText = BrokenText

function ns.BrokenLine()
	local function build(row)
		local band = CreateFrame("Frame", nil, row)
		band:SetPoint("TOPLEFT", 0, -4)
		band:SetPoint("BOTTOMRIGHT", 0, 4)
		WarnBand(band)
		row.lineBand = band
		row.again = HeadButton(band, L["Try Again"], function()
			if ns.RetryAll() then ns.Say(L["Every failed skin retries after a reload."]) end
		end)
		row.again:HookScript("OnEnter", function(self)
			ns.Tip(self, L["Try Again"], L["Failed skins retry after a reload."])
		end)
		row.again:HookScript("OnLeave", function() GameTooltip:Hide() end)
		row.reload = ReloadButton(band)
		row.again:SetPoint("RIGHT", -LINE_PAD, 0)
		row.reload:SetPoint("RIGHT", -LINE_PAD, 0)
		row.text = API.Text(band, "body", "LEFT")
		row.text:SetPoint("LEFT", LINE_PAD, 0)
		row.text:SetWordWrap(true)
		Ink(row.text, "WARN")
	end
	local function paint(row)
		local text, state = BrokenText()
		row.text:SetText(text or "")
		row.again:SetShown(state == "failed")
		row.reload:SetShown(state == "pending")
		return state
	end
	local function height(row)
		if not row.text then return 44 end
		local state = paint(row)
		local button = state == "pending" and row.reload or row.again
		local w = row:GetWidth() or 0
		if w <= 0 then w = 680 end
		row.text:SetWidth(math.max(80, w - (button:GetWidth() or 96) - LINE_PAD * 3))
		local h = math.ceil(row.text:GetStringHeight() or 14)
		return math.max(44, h + 22)
	end
	return { type = "custom", label = "", build = build, height = height, update = function(row) paint(row) end,
		hidden = function() return not (ns.AnyFailed() or ns.PendingCount() > 0) end }
end

-- ---------------------------------------------------------------------------------------------
-- The Look and Feel page's pick: which addon's (or game window's) look its tabs show, a setting
-- ("lookPick"), so the page shows that one's cards. Picked from each tab's "Applies to" list.
-- ---------------------------------------------------------------------------------------------

ns.LOOK_PICK = "lookPick"

local function Picked(list)
	local ok, v = pcall(API.GetSetting, ADDON, ns.LOOK_PICK)
	if ok and type(v) == "string" and ns.targets[v] then return v end
	return list[1]
end

-- ---------------------------------------------------------------------------------------------
-- Under each Look and Feel tab: the addons its settings reach. Each cell: a Custom Settings switch
-- ("look.<addon>.own") and the addon's name; a click on the name picks it (its settings show in
-- the cards above), the picked one in the accent. Addons A to Z, then the game's windows.
-- ---------------------------------------------------------------------------------------------

function ns.LookList(addons)
	local game = GameKeys()
	local list, tail = {}, {}
	for _, addon in ipairs(addons) do
		local entry = { addon = addon, label = ns.targets[addon], key = "look." .. addon .. ".own" }
		if game[addon] then tail[#tail + 1] = entry else list[#list + 1] = entry end
	end
	table.sort(list, ByLabel)
	table.sort(tail, ByLabel)
	for _, e in ipairs(tail) do list[#list + 1] = e end

	local function Paint(c)
		local ok, v = pcall(API.GetSetting, ADDON, c.entry.key)
		c.switch.SetOn(ok and v == true)
		local picked = Picked({ ns.lookPickDefault })
		if c.entry.addon == picked then
			Ink(c.name, "pop")
		elseif c.hot then
			Ink(c.name, "VALUE")
		else
			Ink(c.name, "TEXT")
		end
	end

	local function build(row)
		local cells = {}
		row.listCells = cells
		for i, e in ipairs(list) do
			local c = CreateFrame("Frame", nil, row)
			c.entry = e
			c:SetHeight(CELL_H)
			c.switch = API.Switch(c)
			c.switch:SetPoint("LEFT", 0, 0)
			c.switch:SetScript("OnClick", function()
				local ok, v = pcall(API.GetSetting, ADDON, e.key)
				ns.Guard(function() DUI:Set(ADDON, e.key, not (ok and v == true)) end)
				Paint(c)
			end)
			c.switch:HookScript("OnEnter", function(self)
				ns.Tip(self, string.format(L["Custom Settings for %s"], e.label),
					L["On: this page's settings. Off: follows Daylight UI."])
			end)
			c.switch:HookScript("OnLeave", function() GameTooltip:Hide() end)
			local pick = CreateFrame("Button", nil, c)
			pick:SetHeight(CELL_H)
			pick:SetPoint("LEFT", c.switch, "RIGHT", GAP, 0)
			c.name = API.Text(pick, "body", "LEFT")
			c.name:SetPoint("LEFT", 0, 0)
			c.name:SetWordWrap(false)
			c.name:SetText(e.label)
			c.need = Width(c.name, e.label)
			c.name:SetWidth(c.need + 2)
			pick:SetWidth(c.need + 2)
			pick:SetScript("OnEnter", function() c.hot = true; Paint(c) end)
			pick:SetScript("OnLeave", function() c.hot = false; Paint(c) end)
			pick:SetScript("OnClick", function()
				-- (DaylightUI.Sound.Play isn't in API.md: DaylightUI/Sound.lua:158-180, so checked.)
				local sound = type(DUI.Sound) == "table" and DUI.Sound.Play
				if type(sound) == "function" then pcall(sound, "click") end
				ns.Guard(function() DUI:Set(ADDON, ns.LOOK_PICK, e.addon) end)
				for _, other in ipairs(cells) do Paint(other) end
			end)
			cells[i] = c
		end
		for _, c in ipairs(cells) do Paint(c) end
	end
	local function height(row)
		local cells = row.listCells
		if not cells then return CELL_H end
		local avail = (row:GetWidth() or 0) - PAD * 2
		if avail <= 0 then avail = 640 end
		local need = 1
		for _, c in ipairs(cells) do need = math.max(need, c.switch:GetWidth() + GAP + c.need + 18) end
		local cols = math.max(1, math.min(MAX_COLS, math.floor(avail / need)))
		local w = math.floor(avail / cols)
		for i, c in ipairs(cells) do
			local col, line = (i - 1) % cols, math.floor((i - 1) / cols)
			c:ClearAllPoints()
			c:SetPoint("TOPLEFT", row, "TOPLEFT", PAD + col * w, -(4 + line * CELL_H))
			c:SetWidth(w - GAP)
		end
		return 4 + math.ceil(#cells / cols) * CELL_H + 6
	end
	local function update(row)
		for _, c in ipairs(row.listCells or {}) do Paint(c) end
	end
	return { type = "custom", label = L["Applies To"], build = build, height = height, update = update }
end

-- ---------------------------------------------------------------------------------------------
-- DaylightUI's own look on the Look and Feel page's General tab: the rows of DaylightUI's General >
-- Appearance page that the skins follow, drawn by DaylightUI from its own row specs and reading and
-- writing DaylightUI's own settings ("general"), so a change here is the change there. A row
-- DaylightUI doesn't have (an older or newer DaylightUI) is left out.
-- ---------------------------------------------------------------------------------------------

local LOOK_ROWS = {
	{ "Daylight UI Font", { "font", "textOutline", "textShadow" } },
	-- (The custom gradient's count and colors since DaylightUI 1.9.2.)
	{ "Daylight UI Accent", { "accent", "accentColor", "accentGradient.count", "accentGradient.c1", "accentGradient.c2",
		"accentGradient.c3", "accentGradient.c4", "accentGradient.c5", "gradientBorder" } },
	{ "Daylight UI Windows", { "windowAlpha", "windowTint", "windowTintColor", "borderPx", "borderAlpha" } },
}

-- Read through API.GetSetting (public); saved through me.SetSetting (API 1.26, API.md "Daylight UI's
-- settings in your own window"; DaylightUI/API.lua:3704 View.SetSetting): as a click on Daylight UI's
-- own row, with its checks, and SettingChanged tells "plugin:DaylightAddonSkins". Only on a Daylight
-- UI older than 1.26: DUI:Get / DUI:Set (not in API.md, DaylightUI/Core.lua:1000, :1104), checked
-- and pcall'd.
local function GeneralGet(key)
	local ok, v = pcall(API.GetSetting, "general", key)
	if ok then return v end
	if type(DUI.Get) ~= "function" then return nil end
	ok, v = pcall(DUI.Get, DUI, "general", key)
	if ok then return v end
	return nil
end

local function GeneralSet(key, v)
	local me = ns.me
	if me and type(me.SetSetting) == "function" then
		pcall(me.SetSetting, "general", key, v)
		return
	end
	if type(DUI.Set) == "function" then pcall(DUI.Set, DUI, "general", key, v) end
end

-- A copy of one of DaylightUI's rows, on DaylightUI's "general" settings instead of ours.
local function Borrow(item)
	local copy = {}
	for k, v in pairs(item) do copy[k] = v end
	local key = item.key
	copy.key, copy.since = nil, nil
	copy.noSearch = true   -- (found on DaylightUI's own page)
	copy.get = function() return GeneralGet(key) end
	copy.set = function(v) GeneralSet(key, v) end
	-- (No default: "Reset page" on our page must never reset DaylightUI's own look.)
	-- (Its own rules read DaylightUI's settings, not ours.)
	for _, name in ipairs({ "disabled", "hidden" }) do
		local rule = item[name]
		if type(rule) == "function" then copy[name] = function() return rule(GeneralGet) end end
	end
	return copy
end

function ns.DaylightLookGroups(tab)
	local groups = {}
	local O = DUI.Options
	local ok, page = pcall(function() return O and O.GetPage and O.GetPage("appearance") end)
	if not ok or type(page) ~= "table" or page.scope ~= "general" then return groups end
	local byKey = {}
	for _, g in ipairs(page.groups or {}) do
		for _, item in ipairs(g.items or {}) do
			if type(item.key) == "string" then byKey[item.key] = item end
		end
	end
	for _, spec in ipairs(LOOK_ROWS) do
		local items = {}
		for _, key in ipairs(spec[2]) do
			if byKey[key] then items[#items + 1] = Borrow(byKey[key]) end
		end
		if #items > 0 then
			groups[#groups + 1] = { label = L[spec[1]], tab = tab,
				desc = L["Daylight UI's own settings (Look › Appearance); changes apply there too."],
				items = items }
		end
	end
	return groups
end
