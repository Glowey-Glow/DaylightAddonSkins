-- Forever Leveling BiS: the shells of its windows (the main window, My gear, Stat weights and its
-- dialogs, Quest details, Settings, What's new, the selectors' lists, the gear panel beside the
-- Character frame) and its text in the player's font.
-- It keeps its theme private, so it is followed from outside: every string it draws takes one of
-- five font objects of its own (ForeverLevelingBiSFont*), which get the player's font here each
-- time it sets them; and its windows are found by the flat backdrop its W.Window gives them.
-- Only its Modern theme is dressed: pick Classic or a skin in its own settings and it is left as
-- it draws it. It fixes its theme for the session (a change takes a reload), so the theme is read
-- once, after login, and kept until the reload too.
-- The selectors' list beside the Character frame is moved there on the first click of a selector
-- in the gear panel: the panel's buttons' clicks look for it straight after, so it's dressed
-- before it's drawn.
-- Left alone: its buttons, tabs, rows and selectors (it recolors them on every hover and pick),
-- its scroll bars, bubbles, tooltip lines and its accent, and its question boxes (W.Confirm's and
-- W.Coach's, with a pointer notch and a pulsing halo of their own; their ground is a window's, so
-- they're told apart by the marks the addon gives them and skipped).
-- (1.6.2) The stat-weights editor's "Save your changes?" question (new in 1.6.1, on UIParent with
-- no question-box mark, so no scan reached it) wears a window's shell from its first showing.
-- (1.24) Best Buys on the Auction House: its tab and its page (ForeverLevelingBiS_Auction, loaded by
-- the first click on the tab) are flat brown and gold boxes on any Auction House but the game's own
-- art, whatever its theme: they take DaylightUI's ground, edges and inks here, the picks your accent.
-- On the game's own art it draws the game's own pieces, left alone. Its boxes with what an alt wears
-- (ForeverLevelingBiSCompareTooltip1 and 2) take DaylightUI's tooltip look.
-- Nothing is written to its saved settings.
local _, ns = ...
if not ns.ok then return end

ns.Target("ForeverLevelingBiS", "Forever Leveling BiS", { window = true, text = true, font = "daylight" })

-- Not loaded: nothing to look for (its windows, and the gear panel on DaylightUI's character
-- window, never come), so no watches or hooks are left waiting for them.
if not ns.AddonLoaded("ForeverLevelingBiS") then return end

local KEY = "ForeverLevelingBiS"
local abs = math.abs

-- Its theme, as the player set it (read only): a skin or Classic is left alone. It keeps the one
-- set when its first widget is made (its saved settings are in by then) until a reload: kept here
-- from the first read after login (a change in its settings before the reload isn't drawn yet).
local sessionModern
local function Modern()
	if sessionModern ~= nil then return sessionModern end
	local db = _G.ForeverLevelingBiSDB
	-- (No settings yet, a first install: its own default, the modern theme. The pack only runs
	-- with the addon loaded: the check at the top.)
	local display = type(db) == "table" and type(db.display) == "table" and db.display or nil
	local theme = display and display.theme
	local modern = theme == nil or theme == "modern"
	if type(db) == "table" and IsLoggedIn() then sessionModern = modern end
	return modern
end

local function On()
	return ns.Enabled(KEY) and Modern()
end

-- ---------------------------------------------------------------------------------------------
-- Fonts: its five font objects. What it set on each is kept, and the look is laid over that, so a
-- change of its own text size, or of ours, never adds up.
-- ---------------------------------------------------------------------------------------------

local FONTS = { "FontNormal", "FontNormalLarge", "FontNormalSmall", "FontHighlightSmall", "FontDisableSmall" }
local own = {}       -- font object -> { path, size, flags } as it set them
local busy = false

local function Restyle(font)
	local o = own[font]
	if not o or not o[1] or not o[2] then return end
	busy = true
	local ok, err = pcall(function()
		if On() and not ns.PlainText(KEY) then
			local path, size, flags = ns.FontFor(KEY, o[1], o[2], o[3])
			font:SetFont(path, size, flags or "")
		else
			font:SetFont(o[1], o[2], o[3] or "")
		end
	end)
	busy = false
	if not ok then geterrorhandler()(err) end
end

for _, name in ipairs(FONTS) do
	local font = _G["ForeverLevelingBiS" .. name]
	if type(font) == "table" and font.GetFont and font.SetFont then
		own[font] = { font:GetFont() }
		-- (Hooked directly, not through ns.HookOnce: it keeps the addon's own font even while this
		-- pack is off, for the switch to put back.)
		hooksecurefunc(font, "SetFont", function(self, path, size, flags)
			if busy then return end
			own[self] = { path, size, flags }
			Restyle(self)
		end)
	end
end

local function RestyleAll()
	for font in pairs(own) do Restyle(font) end
end

-- ---------------------------------------------------------------------------------------------
-- Windows: a Frame with W.Window's flat backdrop (a one-pixel WHITE8X8 border round its window
-- color, 0.06 / 0.06 / 0.08), or the selectors' lists' (0.05 gray).
-- ---------------------------------------------------------------------------------------------

local WHITE = "interface\\buttons\\white8x8"

local function Near(r, g, b, R, G, B)
	return r and abs(r - R) < 0.006 and abs(g - G) < 0.006 and abs(b - B) < 0.006
end

-- "window", "list" or nil.
local function Kind(f)
	if not ns.Usable(f) or f:GetObjectType() ~= "Frame" or not f.GetBackdrop then return nil end
	-- Its question boxes (left alone: see the top).
	if f.isConfirm or f.isCoach then return nil end
	local bd = f:GetBackdrop()
	if type(bd) ~= "table" or bd.edgeSize ~= 1 or type(bd.bgFile) ~= "string" or bd.bgFile:lower() ~= WHITE then
		return nil
	end
	local w, h = f:GetSize()
	if not w or w < 80 or not h or h < 40 then return nil end   -- tags and chips, not windows
	local r, g, b = f:GetBackdropColor()
	-- (Its window color since 1.3.2; the older one before.)
	if Near(r, g, b, 0.059, 0.067, 0.082) or Near(r, g, b, 0.06, 0.06, 0.08) then return "window" end
	if Near(r, g, b, 0.05, 0.05, 0.05) then return "list" end
	return nil
end

-- The title band W.TitleBand draws: a dark square strip a pixel inside the top, which would show
-- its corners on DaylightUI's rounded shell. The shell's own band takes its place.
-- Its titles: since 1.3.4 the band's title is painted its own soft gold (T.TITLE), once, as it is
-- made. They take DaylightUI's title ink instead, again when the look changes.
local titles = setmetatable({}, { __mode = "k" })
local function InkTitle(fs)
	local c = ns.Colors().VALUE
	if c and ns.Usable(fs) then fs:SetTextColor(c[1], c[2], c[3]) end
end
local function InkTitles()
	if not On() then return end
	for fs in pairs(titles) do InkTitle(fs) end
end

local function FadeBand(f)
	for _, region in ipairs({ f:GetRegions() }) do
		if ns.Usable(region) and region:GetObjectType() == "Texture" and region:GetDrawLayer() == "BORDER"
			and region:GetNumPoints() >= 1 then
			local point, rel, relPoint, x, y = region:GetPoint(1)
			local h = region:GetHeight()
			if point == "TOPLEFT" and rel == f and relPoint == "TOPLEFT" and x == 1 and y == -1
				and h and abs(h - 30) < 1 then
				region:SetAlpha(0)
				-- (Since 1.3.2 a faint rule runs under the band: it goes too. The title sits on the
				-- band, or on the icon W.TitleIcon puts at the band's start.)
				for _, r in ipairs({ f:GetRegions() }) do
					if ns.Usable(r) and r:GetNumPoints() >= 1 then
						local on = select(2, r:GetPoint(1))
						local kind = r:GetObjectType()
						if kind == "Texture" and on == region then
							r:SetAlpha(0)
						elseif kind == "FontString" and (on == region or (ns.Usable(on) and on.GetObjectType
							and on:GetObjectType() == "Texture" and on:GetNumPoints() >= 1
							and select(2, on:GetPoint(1)) == region)) then
							titles[r] = true
							InkTitle(r)
						end
					end
				end
			end
		end
	end
end

local dressed = setmetatable({}, { __mode = "k" })

-- A dialog laid over the whole of a window it sits in (Stat weights' editors): solid, or the
-- window under it shows through.
local function Overlay(f)
	local parent = f:GetParent()
	if not parent or not dressed[parent] then return false end
	local w, h = f:GetSize()
	local pw, ph = parent:GetSize()
	return w and pw and abs(w - pw) < 1 and abs(h - ph) < 1
end

local Editor   -- (below: the stat-weights editor's unsaved-changes question)

local function Dress(f, kind)
	if dressed[f] then return end
	dressed[f] = kind
	ns.NoBackdrop(f)
	-- It may lay its backdrop on again: taken straight back off.
	local clearing = false
	ns.HookOnce(f, "SetBackdrop", function(self, info)
		if clearing or info == nil then return end
		clearing = true
		ns.NoBackdrop(self)
		clearing = false
	end, KEY)
	if kind == "list" then
		ns.Shell(f, { bgAlpha = 0.97 }, KEY)
	else
		FadeBand(f)
		if Overlay(f) then
			ns.Shell(f, { window = true, bgAlpha = 1 }, KEY)
		else
			ns.Shell(f, { window = true }, KEY)
		end
		if Editor then Editor(f) end
	end
end

-- The stat-weights editor's question for changes not saved (1.6.1, WeightsEditor.lua Question and
-- Ask): its own frame on UIParent (strata FULLSCREEN_DIALOG, the window's flat ground with an
-- accent edge, its words and Save, Don't Save and Keep Editing buttons), made the first time it is
-- needed and kept for the session. It has no isConfirm mark and sits outside every window, so no
-- scan reaches it; the editor's calls that ask it are its own (out of reach), so it's looked for
-- right after the editor's own moments that ask: a click in the window or a key in the editor
-- (its x, Escape: asked over the editor, which then shows its dimming), the editor's hiding (asked
-- in the middle of the screen), and a fight's end (asked by itself then, when the editor was hidden
-- in it with changes). Once found it's dressed like a window (its buttons left alone, as in every
-- other window) and looked for no more. The editor is told by its parts (its dimming, "Not saved"
-- line and close button), found as it's dressed.
local editor, question
local fightWatch

local function IsQuestion(c)
	if c.keep == nil or c.drop == nil or c.save == nil then return false end
	return ns.Usable(c) and c:GetObjectType() == "Frame" and not c:GetName() and c.GetBackdrop ~= nil
		and ns.Usable(c.text) and ns.Usable(c.save) and ns.Usable(c.drop) and ns.Usable(c.keep)
		and c:GetFrameStrata() == "FULLSCREEN_DIALOG"
end

local function QuestionAmong(...)
	for i = 1, select("#", ...) do
		local c = select(i, ...)
		if type(c) == "table" and IsQuestion(c) then return c end
	end
end

local function Asked()
	if question and dressed[question] then return end
	if not On() then return end
	question = question or QuestionAmong(UIParent:GetChildren())
	if not question then return end
	Dress(question, "window")
	if fightWatch then fightWatch:UnregisterAllEvents() end
end

-- Asked over the editor only with its dimming shown: one look then, none on its other keys and clicks.
local function AskedOver()
	if question and dressed[question] then return end
	if editor and ns.Usable(editor.dim) and editor.dim:IsShown() then ns.Guard(Asked) end
end

function Editor(f)
	if editor or not (ns.Usable(f.dim) and ns.Usable(f.close) and ns.Usable(f.dirty)
		and f.dirty.GetObjectType and f.dirty:GetObjectType() == "FontString") then return end
	editor = f
	ns.ScriptOnce(f, "OnHide", function()
		if not (question and dressed[question]) then ns.Guard(Asked) end
	end, KEY)
	ns.ScriptOnce(f, "OnKeyDown", AskedOver, KEY)
	-- (Hidden in a fight with changes, it asks by itself once the fight is over, in a handler of
	-- its own that may run before or after this one: looked for then, and on the next frame.)
	fightWatch = CreateFrame("Frame")
	fightWatch:RegisterEvent("PLAYER_REGEN_ENABLED")
	fightWatch:SetScript("OnEvent", function()
		if (question and dressed[question]) or f:IsVisible() then return end
		ns.Guard(Asked)
		C_Timer.After(0, function() ns.Guard(Asked) end)
	end)
end

-- Its windows among root and what is in it, `depth` levels down (parents first, so a dialog knows
-- its window is dressed).
local Scan
-- (The children as the game hands them back, with no table made: this runs after every click.)
local function ScanChildren(depth, ...)
	for i = 1, select("#", ...) do
		local child = select(i, ...)
		if ns.Usable(child) and child:GetObjectType() == "Frame" then Scan(child, depth) end
	end
end
function Scan(root, depth)
	if not ns.Usable(root) then return end
	local kind = not dressed[root] and Kind(root)
	if kind then Dress(root, kind) end
	if depth <= 0 or not root.GetChildren then return end
	ScanChildren(depth - 1, root:GetChildren())
end

local function Guarded(fn)
	return function(...) ns.Guard(fn, ...) end
end

-- The buttons in a window, `depth` levels down: a click on one looks again at once (after its own
-- click has run), for the panel, dialog or list it may just have made and opened, so that is
-- dressed before it's drawn.
local HookClicks
local function HookChildren(depth, look, ...)
	for i = 1, select("#", ...) do
		local child = select(i, ...)
		if ns.Usable(child) then
			if child:GetObjectType() == "Button" then
				ns.ScriptOnce(child, "OnClick", look, KEY)
			elseif depth > 0 then
				HookClicks(child, depth - 1, look)
			end
		end
	end
end
function HookClicks(f, depth, look)
	if ns.Usable(f) and f.GetChildren then HookChildren(depth, look, f:GetChildren()) end
end

-- Its side panels, dialogs and lists are made on their first open, while the window is up, by a
-- click on one of its buttons: each of them looks again straight after its click (and hooks the
-- buttons that click made). Also looked at once in the next update after any mouse button is let
-- go while it is shown (for one opened some other way, and to reach buttons made since); nothing
-- runs in between, and nothing at all while it is hidden. (Was a look twice a second while shown.)
local function Main(frame)
	if not On() then return end
	local Look
	local function Clicked()
		if On() then
			ns.Guard(Look)
			-- (The editor's x, asking about changes not saved: above.)
			AskedOver()
		end
	end
	function Look()
		Scan(frame, 2)
		HookClicks(frame, 5, Clicked)
	end
	local soon = CreateFrame("Frame")
	soon:Hide()
	soon:SetScript("OnUpdate", function(self)
		self:Hide()
		if On() and frame:IsShown() then ns.Guard(Look) end
	end)
	-- (Clicks through Shared.lua's one GLOBAL_MOUSE_UP listener, while the window is shown.)
	local function ClickedSoon() soon:Show() end
	frame:HookScript("OnShow", Guarded(function()
		Look()
		ns.Clicks(soon, ClickedSoon, KEY)
	end))
	frame:HookScript("OnHide", function() ns.Clicks(soon, nil) end)
	Look()
	if frame:IsShown() then ns.Clicks(soon, ClickedSoon, KEY) end
end

-- My gear beside the character window: on a holder of its own in the window in sight, the game's
-- Character frame or (since 1.3.2) DaylightUI's, which parks the game's frame where it never shows.
local function SheetOn(cf)
	if not ns.Usable(cf) or not cf.HookScript then return end
	local function Clicked()
		if On() then ns.Guard(Scan, cf, 2) end
	end
	local function Look()
		if not On() then return end
		Scan(cf, 2)
		-- The panel is the window on its holder (two down).
		for _, holder in ipairs({ cf:GetChildren() }) do
			if ns.Usable(holder) and holder:GetObjectType() == "Frame" and not holder:GetName() then
				for _, panel in ipairs({ holder:GetChildren() }) do
					if dressed[panel] == "window" then HookClicks(panel, 4, Clicked) end
				end
			end
		end
	end
	-- The panel is made and shown by its own hook on the window's showing, which runs before
	-- this one (it's put on when it loads): looked for right away, so it's dressed before it's
	-- drawn, and again a frame and half a second on, in case it comes up late.
	local function Shown()
		ns.Guard(Look)
		C_Timer.After(0, Guarded(Look))
		C_Timer.After(0.5, Guarded(Look))
	end
	cf:HookScript("OnShow", Shown)
	-- (Its holder moves over when DaylightUI's window is resized or its pages change.)
	cf:HookScript("OnSizeChanged", function() C_Timer.After(0, Guarded(Look)) end)
	if cf:IsShown() then C_Timer.After(0, Guarded(Look)) end
end

local function Sheet()
	SheetOn(_G.CharacterFrame)
end
-- (DaylightUI's character window is made as DaylightUI starts, at login.)
ns.Watch(KEY, "DaylightUICharacter", SheetOn)

-- Its main window and What's new are made on their first opening, by calls it keeps to itself.
-- Both are named frames (UI.lua CreateFrame "ForeverLevelingBiSFrame", WhatsNew.lua
-- "ForeverLevelingBiSWhatsNew"): their making starts the looks (Core.lua's frame-made burst for a
-- watched name), so however they first open (/bis and its key binding, the addon compartment, the
-- minimap button, What's new's own timer, its other buttons, the wish list) they're found then,
-- and the main window is dressed again on every show (Main's OnShow). The addon compartment's
-- entry and the minimap button still look at once after they've run.
local function Opened() ns.WatchNow() end

ns.Watch(KEY, "ForeverLevelingBiSFrame", Main)
ns.Watch(KEY, "ForeverLevelingBiSWhatsNew", function(frame)
	if not On() then return end
	Scan(frame, 0)
	-- Its buttons (Open, and each change's "Try it now") may open the main window.
	HookClicks(frame, 3, Opened)
end)
-- The Wish list dock on the main window (1.3.2): by name, since folded it's too short for the scan.
-- From 1.4.3 the dock itself is a bare holder: the panel's look is on a face of its own (frame.face,
-- hidden while folded), and folded it is a small star tab with the wish count (frame.tab, a button
-- with the window's backdrop). Those two are dressed then, and the holder left bare (a shell on it
-- would double the face's, and sit behind the tab).
ns.Watch(KEY, "ForeverLevelingBiSWishDock", function(frame)
	if not On() then return end
	local face, tab = frame.face, frame.tab
	if ns.Usable(face) and face.GetBackdrop then
		Dress(face, "window")
		if ns.Usable(tab) and tab.GetBackdrop then Dress(tab, "window") end
	else
		Dress(frame, "window")
	end
end)
-- The wish list picker (1.5.0) opened from the on-screen tracker's title is put on the tracker
-- (WishLists.lua WS.ShowMenu, TopWindow), which no other watch reaches: looked for after that click.
ns.Watch(KEY, "ForeverLevelingBiSWishList", function(frame)
	if not On() or not ns.Usable(frame.pick) then return end
	ns.ScriptOnce(frame.pick, "OnClick", function() if On() then ns.Guard(Scan, frame, 1) end end, KEY)
end)
-- (1.17.0) The tooltip editor and the wish toast, both on UIParent, made the first time they're
-- needed: windows with the same flat ground as the others, out of the scans' reach.
for _, name in ipairs({ "ForeverLevelingBiSTooltipEditor", "ForeverLevelingBiSWishToast" }) do
	ns.Watch(KEY, name, function(frame)
		if not On() or not frame.GetBackdrop then return end
		Dress(frame, "window")
		Scan(frame, 1)
	end)
end
-- (The button is made at login.)
ns.Watch(KEY, "ForeverLevelingBiSMinimapButton", function(button)
	ns.ScriptOnce(button, "OnClick", Opened, KEY)
end)

-- ---------------------------------------------------------------------------------------------
-- Best Buys on the Auction House (1.24: AuctionButton.lua, and View, Parts, Menus and Ask in
-- ForeverLevelingBiS_Auction). Its parts are unnamed, on the Auction House in sight, and told by
-- their own fields: a flat box has Paint and BoxShown (AuctionButton.lua Look.Box), a menu Toggle
-- and Fit, the page `game` and `money`. Only textures and text are recolored, and the red buttons
-- and the X dressed: nothing is put on the game's frame, as the addon itself takes care not to.
-- ---------------------------------------------------------------------------------------------

local Buys = {}   -- (one table: what follows stays in it)
do
	local GOLD, OPEN = { 1, 0.82, 0 }, { 0.788, 0.635, 0.153 }   -- its gold; an open menu button's edge
	local DIM = { 0.561, 0.533, 0.494 }                          -- a slot with nothing on sale
	local boxes = setmetatable({}, { __mode = "k" })     -- flat box -> { ground, lines, kind, open }
	local accents = setmetatable({}, { __mode = "k" })   -- texture -> its alpha in the accent
	local marks = setmetatable({}, { __mode = "k" })     -- texture (white art) -> "accent" or an ink
	local inks = setmetatable({}, { __mode = "k" })      -- font string -> the ink it has now
	local bars = setmetatable({}, { __mode = "k" })      -- a - or + piece -> true while in the ink
	local seen = setmetatable({}, { __mode = "k" })
	local counts = setmetatable({}, { __mode = "k" })    -- a list -> its children when last dressed
	local inking = false

	local function Is(r, g, b, c) return Near(r, g, b, c[1], c[2], c[3]) end
	local function Has(f, key) return type(rawget(f, key)) == "function" end

	local function PaintBox(s)
		local c = ns.BackColor()
		local t = s.ground
		if s.kind == "well" then
			t:SetColorTexture(0, 0, 0, 0.35)
		else
			local up = s.kind == "button" and 0.04 or 0
			t:SetColorTexture(c[1] + up, c[2] + up, c[3] + up, 1)
		end
		t:SetVertexColor(1, 1, 1, 1)   -- (and its gradient off)
		local r, g, b
		if s.open then
			r, g, b = ns.AccentOf(KEY)
		else
			local e = ns.Kit.CONTROL_BORDER
			r, g, b = e[1], e[2], e[3]
		end
		for _, line in ipairs(s.lines) do line:SetVertexColor(r, g, b, 1) end
	end

	-- A flat box: its ground (BACKGROUND) and four edges (BORDER). It paints them again when its menu
	-- opens or closes, or the page is shown: the edge it gives says which.
	local function Box(f)
		local s = { lines = {} }
		for _, r in ipairs({ f:GetRegions() }) do
			if ns.IsTexture(r) then
				local layer = r:GetDrawLayer()
				if layer == "BACKGROUND" and not s.ground then
					s.ground = r
				elseif layer == "BORDER" and #s.lines < 4 then
					s.lines[#s.lines + 1] = r
				end
			end
		end
		if not s.ground or #s.lines < 4 then return end
		local parent = f:GetParent()
		s.kind = f:GetObjectType() == "Button" and "button"
			or (Has(f, "Toggle") or (ns.Usable(parent) and parent:GetObjectType() == "Button" and ns.Usable(rawget(f, "buy"))))
			and "panel" or "well"
		boxes[f] = s
		local function Painted()
			local r, g, b = s.lines[1]:GetVertexColor()
			s.open = Is(r, g, b, GOLD) or Is(r, g, b, OPEN)
			PaintBox(s)
		end
		-- (A slot's button has a Paint of its own in its place, which leaves the box alone.)
		if not rawget(f, "lit") then ns.HookOnce(f, "Paint", Painted, KEY) end
		Painted()
	end

	local function PaintInk(fs)
		local c = ns.Colors()[inks[fs]]
		if not c then return end
		inking = true
		fs:SetTextColor(c[1], c[2], c[3])
		inking = false
	end
	-- Its gold: a menu's headings in the label ink, all else in the text one. What means something
	-- (green, blue, red, orange, qualities) and its white stay.
	local function Words(fs, gold)
		if seen[fs] then return end
		seen[fs] = true
		local function Follow()
			if inking or not ns.Enabled(KEY) then return end
			local r, g, b = fs:GetTextColor()
			inks[fs] = Is(r, g, b, GOLD) and gold or Is(r, g, b, DIM) and "OFF" or nil
			if inks[fs] then PaintInk(fs) end
		end
		ns.HookOnce(fs, "SetTextColor", Follow, KEY)
		Follow()
	end

	local function PaintMark(t)
		local c = marks[t]
		if c == "accent" then
			t:SetVertexColor(ns.AccentOf(KEY))
		else
			c = ns.Colors()[c]
			if c then t:SetVertexColor(c[1], c[2], c[3]) end
		end
	end

	local function Accent(t, alpha)
		if not ns.IsTexture(t) or accents[t] then return end
		accents[t] = alpha
		ns.FillAccent(t, alpha, nil, KEY)
	end

	-- A number's - and +: drawn bars, gold again as the mouse leaves.
	local function Bar(t)
		if seen[t] then return end
		seen[t] = true
		local painting = false
		local function Follow(_, r, g, b)
			if painting or not ns.Enabled(KEY) then return end
			bars[t] = Is(r, g, b, GOLD) or nil
			local c = bars[t] and ns.Colors().TEXT
			if not c then return end
			painting = true
			t:SetColorTexture(c[1], c[2], c[3], 1)
			painting = false
		end
		ns.HookOnce(t, "SetColorTexture", Follow, KEY)
		Follow(t, 1, 0.82, 0)
	end

	local function Stepper(f)
		if f:GetObjectType() ~= "Button" or Has(f, "BoxShown") or f:GetNumChildren() > 0 then return false end
		local n = f:GetNumRegions()
		if n < 1 or n > 2 then return false end
		for _, r in ipairs({ f:GetRegions() }) do
			if not ns.IsTexture(r) or r:GetDrawLayer() ~= "ARTWORK" or (r:GetWidth() or 99) > 9 then return false end
		end
		return true
	end

	local function Wash(t)
		t:SetColorTexture(1, 1, 1, ns.Kit.HOVER_WASH or 0.08)
		t:SetVertexColor(1, 1, 1, 1)
	end

	local function Regions(f)
		local menu, row = Has(f, "Toggle"), type(rawget(f, "coins")) == "table"
		local heading = Has(f, "Sorted")
		for _, r in ipairs({ f:GetRegions() }) do
			if ns.IsTexture(r) then
				if not seen[r] and not accents[r] and not bars[r] then
					seen[r] = true
					local layer = r:GetDrawLayer()
					if layer == "HIGHLIGHT" then
						Wash(r)
					elseif heading and layer == "BACKGROUND" then
						r:SetColorTexture(1, 1, 1, 0.05)
						r:SetVertexColor(1, 1, 1, 1)
					elseif menu and layer == "ARTWORK" and (r:GetHeight() or 0) <= 1.5 then
						r:SetColorTexture(1, 1, 1, 0.08)   -- (the rule after a heading)
						r:SetVertexColor(1, 1, 1, 1)
					-- (Not on an auction: its quality edge, star and tick say something.)
					elseif not row and (layer == "ARTWORK" or layer == "OVERLAY") then
						local cr, cg, cb = r:GetVertexColor()
						if Is(cr, cg, cb, GOLD) then
							local p = f:GetParent()
							marks[r] = ns.Usable(p) and rawget(p, "check") == r and "accent" or "TEXT"
							PaintMark(r)
						end
					end
				end
			elseif not row and ns.Usable(r) and r:GetObjectType() == "FontString" then
				Words(r, menu and "LABEL" or "TEXT")
			end
		end
	end

	local Deep
	local function Children(f, depth)
		for _, c in ipairs({ f:GetChildren() }) do
			if ns.Usable(c) then Deep(c, depth) end
		end
	end

	local function Piece(f)
		local Kit, kind = ns.Kit, f:GetObjectType()
		if kind == "Slider" then
			if ns.Slider then ns.Slider(f) end
			return
		end
		if kind == "Button" and not Has(f, "BoxShown") then
			if ns.TextButton(f) then
				Kit.Button(f)
				return
			end
			local face = f.GetNormalTexture and f:GetNormalTexture()
			if ns.IsTexture(face) and (face:GetAtlas() or face:GetTexture()) then
				Kit.Close(f)   -- (UIPanelCloseButton, which puts the filter back)
				return
			end
		end
		if Has(f, "BoxShown") then Box(f) end
		Accent(rawget(f, "lit"), 0.18)
		Accent(rawget(f, "progress"), 1)   -- (on the list: the line along its heading row)
		if Stepper(f) then
			for _, r in ipairs({ f:GetRegions() }) do Bar(r) end
		else
			Regions(f)
		end
		if Has(f, "Toggle") and Has(f, "Fit") then
			-- (Its lines may be made as it opens: each opening ends with Fit.)
			ns.HookOnce(f, "Fit", function() Deep(f, 4) end, KEY)
		end
	end

	-- Every frame once; what is in it every time.
	function Deep(f, depth)
		if not seen[f] then
			seen[f] = true
			Piece(f)
		end
		if depth > 0 then Children(f, depth - 1) end
	end

	-- What the page makes as it is drawn: the slots' buttons, then the auctions' rows, before the
	-- list's height is set (View.lua PaintSlots, PaintList).
	local function Fresh(f)
		local n = f:GetNumChildren()
		if counts[f] == n then return end
		counts[f] = n
		Children(f, 1)
	end

	local function View(view)
		if not seen[view] then
			seen[view] = true
			local floor
			for _, r in ipairs({ view:GetRegions() }) do
				if ns.IsTexture(r) and r:GetDrawLayer() == "BACKGROUND" then floor = floor or r end
			end
			if floor then
				ns.PaintBack(floor, 1)   -- (solid: the Auction House's own page is under it)
				floor:SetVertexColor(1, 1, 1, 1)
			end
			Regions(view)
			local lists, child = {}, nil
			for _, f in ipairs({ view:GetChildren() }) do
				if ns.Usable(f) and type(rawget(f, "rows")) == "table" then
					local c = rawget(f, "child")
					if ns.Usable(c) then
						child = c
						lists[#lists + 1] = c
					else
						lists[#lists + 1] = f
					end
				end
			end
			if child then
				ns.HookOnce(child, "SetHeight", function()
					for _, f in ipairs(lists) do Fresh(f) end
				end, KEY)
			end
		end
		Children(view, 6)
	end

	-- The Auction House in sight, as it picks it (AuctionButton.lua B.Host).
	local function Host()
		local window = _G.DaylightUIAuctionHouse
		if ns.Usable(window) and ns.SafeBool(window:IsShown()) then return window end
		return _G.AuctionHouseFrame
	end

	local Soon
	local function Look()
		local host = Host()
		if not ns.Enabled(KEY) or not ns.Kit or not ns.Usable(host) then return end
		for _, f in ipairs({ host:GetChildren() }) do
			if ns.Usable(f) and not f:GetName() then
				if rawget(f, "game") == false and ns.Usable(rawget(f, "money")) then
					View(f)
				elseif f:GetObjectType() == "Frame" and f:GetNumChildren() > 0 and f:GetNumChildren() <= 4 then
					-- (The holder of its tab: one a look, made as each is first needed.)
					for _, tab in ipairs({ f:GetChildren() }) do
						if ns.Usable(tab) and tab:GetObjectType() == "Button" and rawget(tab, "side") ~= nil
							and Has(tab, "BoxShown") and rawget(tab, "icon") and not rawget(tab, "game") then
							Deep(tab, 0)
							-- The click makes and shows the page; moved to the window's edge, another tab
							-- takes this one's place.
							ns.ScriptOnce(tab, "OnClick", Look, KEY)
							ns.ScriptOnce(tab, "OnHide", function() Soon() end, KEY)
						end
					end
				end
			end
		end
	end
	function Soon() ns.Queue("ForeverLevelingBiS.buys", Look, KEY) end

	-- Its tab is put up a frame after the Auction House opens, and looked over half a second on.
	local events = CreateFrame("Frame")
	events:RegisterEvent("AUCTION_HOUSE_SHOW")
	events:SetScript("OnEvent", function()
		C_Timer.After(0, Soon)
		C_Timer.After(0.55, Soon)
	end)

	-- The boxes with what an alt wears, beside an item's tooltip: made on the first comparison, long
	-- after DaylightUI's tooltips looked for the game's.
	local tips = {}
	local function Art(tip)
		if ns.Usable(tip.NineSlice) then tip.NineSlice:SetAlpha(0) end
	end
	local function Tip(tip)
		if not ns.Enabled(KEY) or not ns.ModuleOn("Tooltip") or tips[tip] then return end
		tips[tip] = true
		ns.SkinTip(tip)
		local head = tip.CompareHeader
		if ns.Usable(head) then
			for _, r in ipairs({ head:GetRegions() }) do
				if ns.IsTexture(r) then r:SetAlpha(0) end
			end
			ns.API.Skin(head, ns.TipLook())
			if ns.Usable(head.Label) then Words(head.Label, "LABEL") end
		end
		ns.ScriptOnce(tip, "OnShow", Art, KEY)
		Art(tip)
	end
	for i = 1, 2 do ns.Watch(KEY, "ForeverLevelingBiSCompareTooltip" .. i, Tip) end

	function Buys.Repaint()
		if not ns.Kit then return end
		for _, s in pairs(boxes) do PaintBox(s) end
		for t, alpha in pairs(accents) do ns.FillAccent(t, alpha, nil, KEY) end
		for t in pairs(marks) do PaintMark(t) end
		for fs in pairs(inks) do PaintInk(fs) end
		local c = ns.Colors().TEXT
		for t in pairs(bars) do
			if c then t:SetColorTexture(c[1], c[2], c[3], 1) end
		end
	end
	ns.me.On("SettingChanged", function(scope, path)
		if not ns.TipLookChanged(scope, path) then return end
		for tip in pairs(tips) do
			ns.SkinTip(tip)
			if ns.Usable(tip.CompareHeader) then ns.API.Skin(tip.CompareHeader, ns.TipLook()) end
		end
	end)
end

local ok = false
ns.Pack(KEY, nil, function()
	if ok then return end
	ok = true
	Sheet()
	RestyleAll()
	if type(_G.ForeverLevelingBiS_OnAddonCompartmentClick) == "function" then
		ns.HookOnce(nil, "ForeverLevelingBiS_OnAddonCompartmentClick", Opened, KEY)
	end
end)

-- Its text follows the DaylightUI font, and this plugin's page for it.
ns.me.On("Login", Guarded(RestyleAll))
ns.me.On("StyleChanged", Guarded(RestyleAll))
ns.me.On("StyleChanged", Guarded(InkTitles))
ns.me.On("StyleChanged", Guarded(Buys.Repaint))
ns.me.On("SettingChanged", function(scope, path)
	if scope ~= "DaylightAddonSkins" or type(path) ~= "string" then return end
	if path == KEY or path == "followDaylight" or string.sub(path, 1, 24) == "look.ForeverLevelingBiS." then
		ns.Guard(RestyleAll)
	end
end)
