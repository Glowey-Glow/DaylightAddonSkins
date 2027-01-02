-- Kerzo Classic Quest Log: its quest log window, its settings, dialogs, What's New, menus and
-- tooltips in the DaylightUI look.
-- The addon re-applies its own art all the time: its theme pass (Barra:AplicarTemaVisual), the
-- window layout pass, and every refresh of the bar, list and detail panels re-show its frames,
-- set their alpha back to 1 and set their atlases again. So its art is taken off with
-- DaylightUI's eraser (a see-through mask that outlasts any Show, SetAlpha or new art), and the
-- colors it sets are put back to ours after each of those passes.
-- Its theme is kept on Dark while this skin is on (its light text for a dark window: every part
-- that tests for a dark theme draws bright text); the theme it had is given back when the skin is
-- turned off (at the next login).
-- Dressed here:
--   * The window (ButtonFrameTemplate): portrait, book icon, stone ground, gold frame and inset
--     off, the window shell, its title in the value ink, the X DaylightUI's (its minimize art,
--     set again on every theme pass, erased).
--   * The top bar: the quest counter box (its inset art off, a box of the input look; the ready
--     count keeps its green), the icon buttons' gold square hover a white wash, the Abandon /
--     Share / Track / Close buttons DaylightUI's (white when on, gray when off), the center
--     divider of the two-column layout (its gold line faint, its arrow in the text ink, the accent
--     under the mouse), the gray band between list and detail in the stacked (vanilla) layout (its
--     ground and shadow lines off, one faint line left), the What's New button.
--   * The quest list: its parchment / dark ground and inset art off, an inset well; every row a
--     faint white wash under the mouse; the picked quest's bar in the accent (not its difficulty
--     color); headings in the label ink, their fold arrows in the text ink, the plus glow off; the
--     tracked check in the accent; the expand-all tab's art off, its + / - in the text ink. Quest
--     difficulty colors, the multi-select green check, the ready / failed / daily tags, the
--     time-left red and the quick-abandon X stay. The search box, its X and the bulk-action
--     buttons DaylightUI's; the search label in the label ink; the hidden-quests eye's hover a
--     wash.
--   * The detail panel: ground and inset art off, an inset well; the quest title in the title
--     ink, the section headings in the label ink; each reward's parchment name plate a flat box of
--     the input look (quality edge, best-price ring and coin kept); the spell objective's plate
--     and gold rim off; the party progress box quiet; the quest chain's hover a wash and its dark
--     brown / red / green / blue words lightened so they read on a dark ground; the integration
--     buttons' gold slot rings off; the hidden tab's arrow in the text ink; the Questie card a
--     flat dark box; the quest item button's gold rim neutral. The expansion tint behind a quest's
--     text (Kerzo Quest Expansion's option; since 6.4.1 drawn on the Dark theme too, at half
--     strength) is that quest's expansion color and stays.
--   * Settings (its own window, or inside the game's Settings): the window shell; the section
--     headings flat (open: a brighter box and value ink; closed: text ink; hover lighter), their
--     + / - in the text ink, the gold glow off; its drawn checkboxes a box of the input look with an
--     accent square when on (dim when locked or off), names in the label ink (value under the
--     mouse, gray when unavailable), lines in the text ink; the two layout cards with the picked
--     one's edge in the accent; the old-style dropdowns, sliders, small checkboxes and buttons
--     DaylightUI's; the integrations box, add-on sub-headings and KQE banner quiet flat boxes;
--     labels in the label ink; the header's gold color code taken out. The mascot watermark stays.
--   * Dialogs (abandon, About, Forever notice, reset, difficulty colors, the KQE download window):
--     the window shell, their buttons, boxes and scroll bars DaylightUI's, titles in the value ink;
--     logos, alert icons and the difficulty swatches and preview colors stay (6.6.0: a swatch is a
--     button that opens the game's color picker; its gold edge neutral, the accent under the mouse).
--   * The quest details window (6.6.0, the tracker's "Open Quest Details Only" click mode): the
--     window shell, its portrait and stone ground off, its four buttons DaylightUI's; the detail
--     panel it borrows is the one dressed above.
--   * What's New: the window shell; the parchment cards flat dark boxes with light words; the
--     notice and scroll boxes quiet; buttons, box, X and scroll bar DaylightUI's. The mascot, its
--     speech bubble and the green NEW badge stay.
--   * Its right-click menu: a flat dark box, a neutral edge, the hover in the accent, titles in the
--     label ink.
--   * Its tooltip and compare tooltips: made as it loads so DaylightUI's tooltip skin takes them
--     (DaylightUI only finds tooltips that exist at the first loading screen).
-- 8.0 (settings, What's New, About, copy box, questions and menus moved to KerzoInternalLibrary:
-- dressed by that library's dressing, KerzoQuestExpansion.lua's ns.KerzoLibrary; the older windows
-- above stay for 7.x):
--   * The side tabs (Quests / History) as DaylightUI's side tiles, the picked one's edge in the
--     accent; the History button on the top bar; the minimize button a chevron, and the small bar it
--     leaves (KQL_BarraMinimizada) the window shell.
--   * History (KQLPanelHistorial): both wells, its three scroll bars, the filter, order, search,
--     Wowhead and map buttons, the expand-all tab, rows (the picked one in the accent, groups in the
--     label ink), the statistics box, the alts table, the quest's own page. The status colors and
--     icons, class colors and quest difficulty stay. Put back after each of its refreshes.
--   * The timed-quest banner: a flat dark red box, its edge brighter in the last minute; its glass,
--     sweeping light and pulsing glow off; the alert icon and the time's own colors stay.
--   * The map beside the log (KQLVentanaMapaLateral), the button that moves it there and the
--     coordinates by the mouse over it (KQLTooltipCoordsMapa). The map itself and its pins stay.
--   * The quest list's filter button, magnifier, clear mark and search strip.
-- Not here: the minimap button (DaylightUI's addon button drawer), the copy / chain popups
-- (the game's StaticPopup, DaylightUI's), the quest marks over nameplates and the lines it adds
-- to item tooltips (its content), Spoken's play buttons (Spoken's), the campaign panel and weekly
-- tracker (Retail only: never shown on this client), the gamepad focus frame (gamepad only).
local _, ns = ...
if not ns.ok then return end

local KEY = "Kerzo Classic Quest Log"
-- Its words in the player's font: it puts its own fonts back on every refresh (its font setting),
-- so the player's goes on right after, in the same two calls of its own every text goes through.
-- A font picked in its own settings (OpenDyslexic, Arial...) is the player's choice and stays; its
-- "Default" (the game's font) is the one that turns into DaylightUI's.
local CAPS = { window = true, controls = true, text = true, shadow = true, font = "daylight" }
ns.Target(KEY, "Kerzo Classic Quest Log", CAPS)

local Usable = ns.Usable
local FLAT = { bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 }
local DARK = { dark = true, elvui = true, ellesmere = true }

local On = ns.PackKit(KEY).On
local Kind = ns.Kind
local IsTexture = ns.IsTexture

local Ink = ns.PackKit(KEY).Ink

local Wash = ns.PackKit(KEY).Wash

local function Quiet(tex)
	if IsTexture(tex) then tex:SetColorTexture(1, 1, 1, 0.08) end
end

-- Gold art kept for its shape (+ / -, arrows), in the text ink.
local Tint = ns.PackKit(KEY).Tint

local function AccentTint(tex)
	if not IsTexture(tex) then return end
	tex:SetDesaturated(true)
	tex:SetVertexColor(ns.AccentOf(KEY))
end

local function Erase(tex)
	local Kit = ns.Kit
	if Kit and IsTexture(tex) then Kit.Erase(tex) end
end

-- Every texture a frame holds itself.
local function EraseAll(f)
	if not Usable(f) or not f.GetRegions then return end
	for _, r in ipairs({ f:GetRegions() }) do
		if IsTexture(r) then Erase(r) end
	end
end

local function EraseNine(f)
	if Usable(f) and Usable(f.NineSlice) then EraseAll(f.NineSlice) end
end

-- Inline color codes out of a string it builds itself (|cffffd200Title|r |cff888888v1|r).
local function Plain(fs)
	if Kind(fs) ~= "FontString" then return end
	local text = fs:GetText()
	if type(text) ~= "string" or not text:find("|c", 1, true) then return end
	fs:SetText((text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")))
end

-- One of its inline color codes swapped for one of DaylightUI's inks (the rest of the string kept).
local function Hex(ink)
	local c = ns.Colors()[ink]
	if not c then return nil end
	return string.format("|cff%02x%02x%02x", c[1] * 255, c[2] * 255, c[3] * 255)
end
local function Recode(fs, code, ink)
	if Kind(fs) ~= "FontString" then return end
	local text, hex = fs:GetText(), Hex(ink)
	if type(text) ~= "string" or not hex then return end
	local out = text:gsub(code, hex)
	if out ~= text then fs:SetText(out) end
end

-- A box of the input look under a frame (a child below its level: the frame's own art and words
-- stay on top). Kept apart from its backdrop, which the addon clears and sets again.
local function Box(f, inset)
	local Kit = ns.Kit
	if not Kit or not Usable(f) then return end
	local box = CreateFrame("Frame", nil, f)
	box:SetPoint("TOPLEFT", f, "TOPLEFT", inset or 0, -(inset or 0))
	box:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -(inset or 0), inset or 0)
	box:SetFrameLevel(math.max(0, f:GetFrameLevel() - 1))
	box:EnableMouse(false)
	Kit.Shell(box, "input")
	return box
end

-- One of its boxes that colors its backdrop again itself (on hovers, on each opening): flat, in
-- colors of ours after each of those.
local function KeepBox(f, paint)
	if not Usable(f) or not f.SetBackdrop or not ns.Once(f) then return end
	f:SetBackdrop(FLAT)
	local busy = false
	local function again()
		if busy or not On() then return end
		busy = true
		paint(f)
		busy = false
	end
	ns.HookOnce(f, "SetBackdropColor", again, KEY)
	ns.HookOnce(f, "SetBackdropBorderColor", again, KEY)
	again()
end

-- A small gold picture it tints again on each hover: the text ink, the value ink under the mouse.
-- (Green is its sign for a filter that's on: left.)
local function KeepTint(tex, over)
	if not IsTexture(tex) or not ns.Once(tex) then return end
	local busy = false
	local function again()
		if busy or not On() then return end
		local r, g = tex:GetVertexColor()
		if g > r + 0.1 then return end
		busy = true
		Tint(tex, Usable(over) and over:IsMouseOver() and "VALUE" or "TEXT")
		busy = false
	end
	ns.HookOnce(tex, "SetVertexColor", again, KEY)
	again()
end

-- A flat dark box in place of a tooltip-border backdrop.
local function FlatBox(f, alpha)
	if not Usable(f) or not f.SetBackdrop then return end
	if ns.Once(f) then f:SetBackdrop(FLAT) end
	ns.Soften(f, alpha)
end

-- The template text buttons' art (UIPanelButtonTemplate, MagicButtonTemplate), kept out of sight
-- through the addon's own "flat button" passes, which set every piece's alpha back to 1.
local PIECES = { "Left", "Middle", "Right", "LeftSeparator", "RightSeparator" }
local BUTTON_ART = { "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture", "GetDisabledTexture" }
local function EraseButtonArt(b)
	if not Usable(b) then return end
	local name = b.GetName and b:GetName()
	for _, k in ipairs(PIECES) do
		Erase(b[k])
		if name then Erase(_G[name .. k]) end
	end
	-- (DaylightUI's button look is drawn on textures of its own: the game's four go for good.)
	for _, get in ipairs(BUTTON_ART) do
		if b[get] then Erase(b[get](b)) end
	end
end

local function TextButton(b, Kit)
	if not Usable(b) then return end
	if ns.Once(b) then Kit.Button(b) end
	EraseButtonArt(b)
end

-- ---------------------------------------------------------------------------------------------
-- Theme: Dark while the skin is on
-- ---------------------------------------------------------------------------------------------

local DB = ns.SV

local function KeepDark(kql)
	local api = _G.KerzosQuestLogAPI
	if not api or type(kql.TemaVisual) ~= "function" then return end
	local ok, theme = pcall(kql.TemaVisual, kql)
	if not ok or DARK[theme] then return end
	local db = DB()
	if db.kcqlTheme == nil then db.kcqlTheme = theme end
	pcall(api.ApplyTheme, api, "dark")
end

-- At login with the skin off: its own theme back, once.
local function GiveThemeBack(kql)
	local db = DB()
	local was = db.kcqlTheme
	if was == nil then return end
	db.kcqlTheme = nil
	local api = _G.KerzosQuestLogAPI
	if api and type(kql.TemaVisual) == "function" and kql:TemaVisual() == "dark" then
		pcall(api.ApplyTheme, api, was)
	end
end

-- ---------------------------------------------------------------------------------------------
-- The window and its top bar
-- ---------------------------------------------------------------------------------------------

local WINDOW_ART = { "Bg", "TopTileStreaks", "IconLibro", "ElvuiFondo", "ElvuiBarraSuperior",
	"VanillaBgTopLeft", "VanillaBgTopRight", "VanillaBgBotLeft", "VanillaBgBotRight" }
local ICON_BUTTONS = { "BotonConfig", "BotonMapaMundi", "BotonFastAbandon", "BotonShowNameplates", "BotonWeeklyTracker",
	"BotonHistorial" }   -- (8.0, interfaz/marco.xml)

local function CloseArt(btn)
	if not Usable(btn) then return end
	for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture", "GetDisabledTexture" }) do
		local art = btn[get] and btn[get](btn)
		Erase(art)
	end
end

local function Divider(kql)
	local d = kql.DivisorCentral
	if not Usable(d) or not ns.Once(d) then return end
	local function paint()
		if not On() then return end
		local over = d:IsMouseOver()
		-- (Both are WHITE8X8 its own scripts tint: tinted again after them.)
		if IsTexture(d.Linea) then
			if over then
				ns.PaintAccent(d.Linea, 0.8, nil, KEY)
			else
				d.Linea:SetVertexColor(1, 1, 1, 0.12)
			end
		end
		if IsTexture(d.FlechaFondo) then d.FlechaFondo:SetVertexColor(0, 0, 0, 0.3) end
		Tint(d.Flecha, over and "VALUE" or "TEXT")
	end
	ns.ScriptOnce(d, "OnEnter", paint, KEY)
	ns.ScriptOnce(d, "OnLeave", paint, KEY)
	paint()
end

-- The stacked (vanilla) layout's band between the list and the detail panel: a solid gray strip
-- with four 1 px edge lines, made the first time that layout is laid out and colored only then.
-- Its ground and three lines go; the light groove line stays, faint and neutral, between the two
-- wells.
local function VanillaBand(kql)
	local sep = kql.SeparadorVanilla
	if not Usable(sep) or not ns.Once(sep) then return end
	for _, k in ipairs({ "Fondo", "BordeTop", "BordeBot", "RanuraSombra" }) do
		if IsTexture(sep[k]) then sep[k]:SetAlpha(0) end
	end
	Quiet(sep.RanuraLuz)
end

local function Bar(kql, Kit)
	local bar = kql.Barra
	if not Usable(bar) then return end
	local ind = bar.IndicadorMisiones
	if Usable(ind) then
		EraseNine(ind)
		EraseAll(ind)
		if ns.Once(ind) then Box(ind) end
		Ink(ind.Text, "LABEL")
		-- (The vanilla layout's label is gold inline; the counts' white and the ready green stay.)
		Recode(ind.Text, "|cffffd100", "LABEL")
	end
	local grip = bar.AsaRedimensionar
	if Usable(grip) then
		for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture" }) do
			local tex = grip[get] and grip[get](grip)
			if IsTexture(tex) then tex:SetDesaturated(true) end
		end
	end
	local radio = bar.ControlSeguirVanilla
	if Usable(radio) then Tint(radio.RadioRing, "LABEL") end
	for _, k in ipairs(ICON_BUTTONS) do
		local b = bar[k]
		if Usable(b) and b.GetHighlightTexture then Wash(b:GetHighlightTexture(), 0.1) end
	end
	if type(bar.ArrayBotonesAccion) == "table" then
		for _, b in ipairs(bar.ArrayBotonesAccion) do
			TextButton(b, Kit)
			local fs = b.Text or (b.GetFontString and b:GetFontString())
			Ink(fs, b:IsEnabled() and "VALUE" or "OFF")
		end
	end
end

-- The side tabs (8.0: marco.lua CrearBotonPestanaLateral, and the pass that sizes, moves and grays
-- them, ActualizarPestanasLaterales).
local SIDE_TABS = { "PestanaPersonales", "PestanaMundo", "PestanaWeekly", "PestanaHistorial" }
local function SideTabs(kql)
	local holder = kql.ContenedorPestanasLaterales
	if not Usable(holder) or not On() then return end
	for _, k in ipairs(SIDE_TABS) do
		local tab = holder[k]
		if Usable(tab) and IsTexture(tab.Icono) then
			if ns.Once(tab) then
				for _, art in ipairs({ "FondoPestana", "BrilloSeleccion", "Highlight" }) do Erase(tab[art]) end
				ns.SideTile(tab, { icon = tab.Icono, key = KEY, picked = function()
					local now = type(kql.cfg) == "table" and kql.cfg.PestanaRegistro or "personal"
					return now == tab.tipoPestana
				end })
			end
			-- (It grays the others' pictures; the tile dims them.)
			tab.Icono:SetVertexColor(1, 1, 1, 1)
			ns.SideTilePaint(tab)
		end
	end
end

-- Its library's minimize button and the small bar it leaves (AttachMinimizeBar: arrow art or, in its
-- flat themes, a box and a dash, put back to full on each of its passes).
local function MiniButton(b, Kit, dir)
	if not Usable(b) or type(b.AplicarEstiloPlano) ~= "function" or not ns.Once(b) then return end
	CloseArt(b)
	EraseAll(b)
	if Kind(b._fsX) == "FontString" then b._fsX:SetAlpha(0) end
	if dir then Kit.BareButton(b, dir) else Kit.Close(b) end
end
local function MiniBar(Kit)
	local bar = _G.KQL_BarraMinimizada
	if not Usable(bar) or not On() or not ns.Once(bar) then return end
	ns.NoBackdrop(bar)
	ns.Shell(bar, { window = true }, KEY)
	Ink(bar._lblTitulo, "VALUE")
	Ink(bar._lblResumen, "TEXT")
	if Usable(bar._btnCerrarBlizz) then Kit.Close(bar._btnCerrarBlizz) end
	MiniButton(bar._btnCerrarPlano, Kit)
	MiniButton(bar._btnAmpliar, Kit, "up")
	if not ns.PlainText(KEY) then ns.FontsIn(bar, KEY) end
end

local function Chrome(kql, Kit)
	if not On() then return end
	EraseNine(kql)
	for _, k in ipairs(WINDOW_ART) do Erase(kql[k]) end
	local pc = kql.PortraitContainer
	if Usable(pc) then
		EraseAll(pc)
		for _, c in ipairs({ pc:GetChildren() }) do EraseAll(c) end
	end
	if Usable(kql.Inset) then
		EraseNine(kql.Inset)
		Erase(kql.Inset.Bg)
	end
	local tc = kql.TitleContainer
	if Usable(tc) then Ink(tc.TitleText, "VALUE") end
	CloseArt(_G.KerzosQuestLogCloseButton or kql.CloseButton)
	Bar(kql, Kit)
	Divider(kql)
	VanillaBand(kql)
	SideTabs(kql)
	MiniButton(kql.BotonCompactar, Kit, "down")
	local news = kql.BotonNovedadesCabecera
	if Usable(news) then
		TextButton(news, Kit)
		if IsTexture(news.tinteNov) then
			ns.FillAccent(news.tinteNov, 0.15, nil, KEY)
		end
		Plain(news.GetFontString and news:GetFontString())
	end
end

-- ---------------------------------------------------------------------------------------------
-- Quest list
-- ---------------------------------------------------------------------------------------------

local rowWash = setmetatable({}, { __mode = "k" })

-- Kerzo Quest Expansion marks a WoW Forever quest with "∞" before its level, drawn in the
-- title's font (ours). DaylightUI's fonts without that letter (it would show as an empty box):
-- the mark's string gets Kerzo's own Nowar Sans, which has it, at the same size.
local INFINITY = "\226\136\158"
local NO_INFINITY = {
	["audiowide.ttf"] = true, ["bangers.ttf"] = true, ["chewy.ttf"] = true, ["delius.ttf"] = true,
	["expresswayfree.ttf"] = true, ["fredoka-semibold.ttf"] = true, ["grandstander-black.ttf"] = true,
	["lilitaone.ttf"] = true, ["luckiestguy.ttf"] = true, ["mplusrounded-extrabold.ttf"] = true,
	["orbitron-black.ttf"] = true, ["permanentmarker.ttf"] = true, ["pirataone.ttf"] = true,
	["russoone-regular.ttf"] = true, ["sniglet-extrabold.ttf"] = true, ["squadaone.ttf"] = true,
	["titanone.ttf"] = true,
}
local MARK_FACE = "Interface\\AddOns\\Kerzo Classic Quest Log\\fonts\\NowarSans-Regular.ttf"
local function ForeverMark(row)
	local fs = row.TextoPrefijo
	if Kind(fs) ~= "FontString" or not fs:IsShown() or not On() then return end
	local text = fs:GetText()
	if type(text) ~= "string" or (issecretvalue and issecretvalue(text)) or not text:find(INFINITY, 1, true) then return end
	local path, size, flags = fs:GetFont()
	local file = type(path) == "string" and path:match("([^\\/]+)$")
	if file and NO_INFINITY[file:lower()] and type(size) == "number" and size > 0 then
		fs:SetFont(MARK_FACE, size, flags or "")
	end
end

local function ListRow(row)
	if not rowWash[row] then
		local w = row:CreateTexture(nil, "HIGHLIGHT")
		w:SetAllPoints(row)
		w:SetColorTexture(1, 1, 1, 0.05)
		rowWash[row] = w
		Erase(row.BrilloExpandir)
		-- (It draws a row again on its own, outside the list's refresh, and sets the mark's font
		-- each time.)
		if type(row.DibujarQuest) == "function" then ns.HookOnce(row, "DibujarQuest", ForeverMark, KEY) end
	end
	ForeverMark(row)
	local info = row.info
	if type(info) ~= "table" then return end
	if info.isHeader then
		Ink(row.Text, "LABEL")
		Tint(row.BotonExpandir)
		return
	end
	local sel = row.Seleccion
	if IsTexture(sel) and sel:IsShown() then
		-- (It tints the bar by the quest's difficulty first; that tint would multiply in: the fill
		-- puts its own vertex colors back.)
		ns.FillAccent(sel, 0.2, nil, KEY)
		sel:SetBlendMode("BLEND")
	end
	AccentTint(row.Marca)
end

-- Its scroll bars' track pieces, which its theme pass shows again (Track.Middle at 0.2).
local function Track(sf)
	local bar = Usable(sf) and sf.ScrollBar
	local track = Usable(bar) and bar.Track
	if not Usable(track) then return end
	for _, k in ipairs({ "Begin", "Middle", "End" }) do Erase(track[k]) end
end

-- The timed-quest banner over the list (8.0, registroMisiones.lua "BannerTemporizador").
local function Timer(p)
	local b = p.BannerTemporizador
	if not Usable(b) or not b.SetBackdrop then return end
	if not ns.Once(b) then return end
	b:SetBackdrop(FLAT)
	for _, r in ipairs({ b:GetRegions() }) do
		if IsTexture(r) and r ~= b.Icono then
			if r:GetDrawLayer() == "HIGHLIGHT" then
				r:SetBlendMode("BLEND")
				Wash(r, 0.06)
			else
				Erase(r)
			end
		end
	end
	-- Its glass, the light that sweeps over it and the glow that pulses in the last minute.
	local function glass(f)
		for _, c in ipairs({ f:GetChildren() }) do
			ns.NoBackdrop(c)
			EraseAll(c)
			glass(c)
		end
	end
	glass(b)
	local urgent = false
	local function paint()
		if not On() then return end
		b:SetBackdropColor(0.16, 0.05, 0.05, 0.95)
		if urgent then b:SetBackdropBorderColor(1, 0.3, 0.25, 1) else b:SetBackdropBorderColor(0.6, 0.2, 0.18, 1) end
	end
	ns.HookOnce(b, "FijarLatidoUrgente", function(_, on) urgent = on and true or false paint() end, KEY)
	Ink(b.Titulo, "LABEL")
	Ink(b.NombreMision, "VALUE")
	paint()
end

local function List(kql, Kit)
	local p = kql.RegistroMisiones
	if not Usable(p) or not On() then return end
	EraseNine(p)
	Erase(p.Bg)
	Erase(p.Back)
	if ns.Once(p) then
		Kit.Inset(p)
		local sf = p.ScrollFrame
		if Usable(sf) and Usable(sf.ScrollBar) then Kit.ScrollBar(sf.ScrollBar) end
	end
	Track(p.ScrollFrame)
	local content = p.ScrollFrame and p.ScrollFrame.Content
	if Usable(content) and type(content.Buttons) == "table" then
		for _, row in ipairs(content.Buttons) do
			if Usable(row) and row:IsShown() then ListRow(row) end
		end
	end
	local all = p.BotonExpandirTodo
	if Usable(all) then
		if type(all.KQLTexturasTab) == "table" then
			for _, t in pairs(all.KQLTexturasTab) do Erase(t) end
		end
		Tint(all:GetNormalTexture())
		Tint(all:GetPushedTexture())
		Tint(all:GetDisabledTexture(), "OFF")
		Wash(all:GetHighlightTexture(), 0.08)
		Ink(all:GetFontString(), "LABEL")
	end
	local bulk = p.BarraMasiva
	if Usable(bulk) then
		-- (7.2.0 adds Pin, BotonFijar: paneles/registroMisiones.lua, UIPanelButtonTemplate.)
		for _, k in ipairs({ "BotonCerrar", "BotonOcultar", "BotonAbandonar", "BotonFijar" }) do TextButton(bulk[k], Kit) end
	end
end

local function Search(kql, Kit)
	local p = kql.RegistroMisiones
	if not Usable(p) or not On() then return end
	if Usable(p.InputBusqueda) and ns.Once(p.InputBusqueda) then Kit.EditBox(p.InputBusqueda) end
	-- (7.0 shows the box's Left / Middle / Right art again on every refresh, paneles/
	-- registroMisiones.lua:166-172: erased under a mask, so its SetAlpha / SetShown can't bring it back.)
	local eb = p.InputBusqueda
	if Usable(eb) then
		local n = eb:GetName()
		for _, k in ipairs({ "Left", "Middle", "Right" }) do
			Erase(eb[k])
			if n then Erase(_G[n .. k]) end
		end
	end
	-- (8.0's is a bare mark inside the box, .Icono; before, a text button beside it.)
	local clear = p.BotonLimpiar
	if Usable(clear) and IsTexture(clear.Icono) then KeepTint(clear.Icono, clear) else TextButton(clear, Kit) end
	Ink(p.SearchLabel, "LABEL")
	local eye = p.BotonOcultas
	if Usable(eye) then
		if eye.GetHighlightTexture then Wash(eye:GetHighlightTexture(), 0.1) end
		KeepTint(eye.Icono, eye)
	end
	-- 8.0: the magnifier and hint in the box, the filter button (its own gold while a filter is on,
	-- here the accent), the strip they all sit on.
	if Usable(eb) then
		KeepTint(eb.IconoLupa)
		Ink(eb.Placeholder, "OFF")
	end
	local filter = p.BotonFiltroBusqueda
	if Usable(filter) then
		TextButton(filter, Kit)
		KeepTint(filter.FlechaMenu, filter)
		local fs = filter.GetFontString and filter:GetFontString()
		if Kind(fs) == "FontString" then
			local text = fs:GetText()
			if type(text) == "string" and text:find("|c", 1, true) then
				Plain(fs)
				fs:SetTextColor(ns.AccentOf(KEY))
			else
				Ink(fs, "VALUE")
			end
		end
	end
	Erase(p.BarraBusquedaFondo)
	Quiet(p.BarraBusquedaLinea)
end

-- ---------------------------------------------------------------------------------------------
-- Detail panel
-- ---------------------------------------------------------------------------------------------

-- Its quest-chain lines are written in dark inks for parchment: each made light.
local CHAIN_INKS = {
	["|cff8b0000"] = "|cffff7070", ["|cff1b6e1b"] = "|cff66d066", ["|cff104e8b"] = "|cff78b4ec",
	["|cff4a3b2c"] = "|cffc8bca8",
}
local function LightChain(fs)
	if Kind(fs) ~= "FontString" then return end
	local text = fs:GetText()
	if type(text) ~= "string" then return end
	local out = text:gsub("|cff%x%x%x%x%x%x", function(code) return CHAIN_INKS[code:lower()] or code end)
	if out ~= text then fs:SetText(out) end
end

local function Chain(v)
	local content = v.ScrollFrame and v.ScrollFrame.Content
	local chain = content and content.QuestChainFrame
	if not Usable(chain) then return end
	Ink(chain.cabecera, "LABEL")
	if type(chain.filas) == "table" then
		for _, row in ipairs(chain.filas) do
			if Usable(row) then
				Wash(row.resaltado, 0.06)
				LightChain(row.texto)
			end
		end
	end
end

local function Party(v)
	local content = v.ScrollFrame and v.ScrollFrame.Content
	local party = content and content.PartyProgressFrame
	if not Usable(party) then return end
	Ink(party.cabecera, "LABEL")
	if Usable(party.caja) then ns.Soften(party.caja, 0.3) end
end

local function AuxBar(v)
	local aux = _G.KQL_BarraAuxiliarDetalle or v.BarraAuxiliar
	if Usable(aux) then
		-- (8.0 puts the ground's picture, gray and tint back on every theme pass,
		-- visorDetalle.lua AplicarTemaBarraAuxiliar.)
		if IsTexture(aux.Fondo) then
			aux.Fondo:SetColorTexture(0.1, 0.1, 0.11, 1)
			aux.Fondo:SetVertexColor(1, 1, 1, 1)
		end
		for _, r in ipairs({ aux:GetRegions() }) do
			if IsTexture(r) and r ~= aux.Fondo and r:GetDrawLayer() == "BORDER" then
				Quiet(r)
				-- (7.0 tints the bar's bottom line brown on every theme pass, visorDetalle.lua:622.)
				r:SetVertexColor(1, 1, 1, 1)
			end
		end
	end
	local tab = _G.KQL_PestanhaBarraAuxiliar or v.PestanhaBarraAuxiliar
	if Usable(tab) then
		Tint(tab.Flecha, tab:IsMouseOver() and "VALUE" or "TEXT")
		if ns.Once(tab) then
			ns.ScriptOnce(tab, "OnEnter", function() if On() then Tint(tab.Flecha, "VALUE") end end, KEY)
			ns.ScriptOnce(tab, "OnLeave", function() if On() then Tint(tab.Flecha, "TEXT") end end, KEY)
		end
	end
end

local INTEGRATIONS = { "KQL_BotonQuestieDetalle", "KQL_BotonTomTomDetalle", "KQL_BotonForeverHUNDetalle",
	"KQL_BotonWowheadDetalle" }   -- (Wowhead: 7.0, visorDetalle.lua:2826)

local function Detail(kql, Kit)
	local v = kql.VisorDetalle
	if not Usable(v) or not On() then return end
	EraseNine(v)
	Erase(v.Bg)
	Erase(v.Back)
	if ns.Once(v) then
		Kit.Inset(v)
		local sf = v.ScrollFrame
		if Usable(sf) and Usable(sf.ScrollBar) then Kit.ScrollBar(sf.ScrollBar) end
	end
	Track(v.ScrollFrame)
	local c = v.ScrollFrame and v.ScrollFrame.Content
	if Usable(c) then
		Ink(c.TitleHeader, "TITLE")
		Ink(c.DescriptionHeader, "LABEL")
		if Usable(c.RewardsFrame) then Ink(c.RewardsFrame.Header, "LABEL") end
		local special = c.SpecialObjectivesFrame
		if Usable(special) and Usable(special.SpellObjectiveFrame) then
			Erase(special.SpellObjectiveFrame.NameFrame)
			Erase(special.SpellObjectiveFrame.SpellBorder)
		end
	end
	Party(v)
	Chain(v)
	AuxBar(v)
	for _, name in ipairs(INTEGRATIONS) do
		local b = _G[name]
		if Usable(b) then
			Erase(b.Borde)
			Wash(b.Resalte, 0.1)
		end
	end
	local item = _G.KQLBotonObjetoMision
	if Usable(item) and IsTexture(item.Border) then item.Border:SetVertexColor(0.5, 0.5, 0.5) end
end

-- (Further down, with the rest of its fonts.)
local WindowFonts, FollowWindowFonts

-- ---- The map, 8.0 ----

-- The button on the detail panel's map that moves it beside the window (its colors are set again on
-- the mouse's coming and going and on every map drawn).
local function MapButton(host)
	local b = Usable(host) and host.BotonSepararMapa
	if not Usable(b) then return end
	KeepBox(b, function(self)
		self:SetBackdropColor(0.06, 0.06, 0.07, 0.85)
		self:SetBackdropBorderColor(1, 1, 1, self:IsMouseOver() and 0.3 or 0.12)
	end)
	KeepTint(b.Icono, b)
end

-- That map's own window.
local function MapWindow()
	local f = _G.KQLVentanaMapaLateral
	if not Usable(f) or not On() then return end
	if ns.Once(f) then
		ns.NoBackdrop(f)
		ns.Shell(f, { window = true }, KEY)
		for _, r in ipairs({ f:GetRegions() }) do
			if IsTexture(r) and r:GetDrawLayer() == "ARTWORK" and (r:GetHeight() or 0) <= 1.5 then Quiet(r) end
		end
		for _, k in ipairs({ "BotonReintegrar", "BotonToggleMapaActual" }) do
			if Usable(f[k]) then KeepTint(f[k].Icono, f[k]) end
		end
		FollowWindowFonts(f)
	end
	for _, k in ipairs({ "TituloZona", "TituloZonaActual" }) do
		Ink(f[k], "VALUE")
		Recode(f[k], "|cffd6ccb8", "TEXT")
	end
end

-- The coordinates by the mouse over a map (made on the first hover, colored again on each).
local function CoordsTip(f)
	KeepBox(f, function(self)
		self:SetBackdropColor(0.06, 0.06, 0.07, 0.94)
		self:SetBackdropBorderColor(1, 1, 1, 0.12)
	end)
	FollowWindowFonts(f)
end

-- ---- History, 8.0 (panelHistorial.lua) ----

-- Words it colored gold (or one of its pale golds): told from the status and class colors, which stay.
local function IsGold(fs)
	local r, g, b = fs:GetTextColor()
	return r >= 0.82 and g / r > 0.72 and g / r < 0.95 and b / r < 0.72
end

local function HistoryRow(row)
	local d = row.datosFila
	if type(d) ~= "table" then return end
	if ns.Once(row) then
		if IsTexture(row.Highlight) then
			row.Highlight:SetBlendMode("BLEND")
			row.Highlight:SetVertexColor(1, 1, 1, 1)
			Wash(row.Highlight, 0.06)
		end
		if IsTexture(row.Seleccion) then row.Seleccion:SetBlendMode("BLEND") end
	end
	if IsTexture(row.Seleccion) then ns.FillAccent(row.Seleccion, 0.2, nil, KEY) end
	Tint(row.IconoExp)
	if d.tipo == "raiz_actual" or d.tipo == "raiz_alters" then
		Ink(row.TextoIzq, "VALUE")
	elseif d.tipo == "nodo_grupo" then
		Ink(row.TextoIzq, "LABEL")
	end
end

local function HistoryStats(box)
	if not Usable(box) then return end
	if ns.Once(box) then
		local function grounds(f, a)
			for _, r in ipairs({ f:GetRegions() }) do
				if IsTexture(r) then
					if r:GetDrawLayer() == "BACKGROUND" then
						r:SetColorTexture(1, 1, 1, a)
					elseif (r:GetHeight() or 0) <= 1.5 then
						Quiet(r)
					end
				end
			end
		end
		grounds(box, 0.03)
		for _, c in ipairs({ box:GetChildren() }) do
			if Kind(c) == "Button" then
				grounds(c, 0.05)
				local w = c:CreateTexture(nil, "HIGHLIGHT")
				w:SetAllPoints(c)
				w:SetColorTexture(1, 1, 1, 0.05)
			end
		end
		if type(box.Filas) == "table" then
			for _, row in ipairs(box.Filas) do
				grounds(row, 0.03)
				Ink(row.Clave, "LABEL")
			end
		end
	end
	Tint(box.IconoExp)
	Ink(box.Titulo, "LABEL")
	if type(box.Filas) == "table" then
		for _, row in ipairs(box.Filas) do
			if Kind(row.Valor) == "FontString" and IsGold(row.Valor) then Ink(row.Valor, "VALUE") end
		end
	end
end

local HISTORY_INKS = { DetalleTitulo = "TITLE", DetalleMeta = "TEXT", DetalleMetaDer = "TEXT", DetalleCuerpo = "TEXT",
	CabeceraInfoHist = "LABEL", CabeceraCadenaHist = "LABEL", CabeceraAltsHist = "LABEL", CabeceraMapaHist = "LABEL",
	TextoCadenaHist = "TEXT" }
local function HistoryOnce(p, Kit)
	for _, k in ipairs({ "PanelIzq", "PanelDer" }) do
		if Usable(p[k]) then Kit.Inset(p[k]) end
	end
	local stats = p.PanelEstadisticas
	for _, sf in ipairs({ p.ScrollFrame or false, p.ScrollDetalle or false, Usable(stats) and stats.ScrollFrame or false }) do
		if Usable(sf) then
			local name = sf:GetName()
			local bar = sf.ScrollBar or (name and _G[name .. "ScrollBar"])
			if Usable(bar) then Kit.ScrollBar(bar) end
		end
	end
	local order = p.BotonOrden
	KeepBox(order, function(self)
		self:SetBackdropColor(1, 1, 1, 0.05)
		self:SetBackdropBorderColor(1, 1, 1, 0.14)
	end)
	if Usable(order) then
		local w = order:CreateTexture(nil, "HIGHLIGHT")
		w:SetAllPoints(order)
		w:SetColorTexture(1, 1, 1, 0.08)
		KeepTint(order.Icono, order)
	end
	local eb = p.CajaBuscar
	if Usable(eb) then
		-- (Its magnifier is an unnamed texture over the box's own art.)
		for _, r in ipairs({ eb:GetRegions() }) do
			if IsTexture(r) and r:GetDrawLayer() == "OVERLAY" then KeepTint(r) end
		end
		Kit.EditBox(eb)
		for _, k in ipairs({ "Left", "Middle", "Right" }) do Erase(eb[k]) end
		Ink(eb.Placeholder, "OFF")
	end
	local clear = p.BotonLimpiar
	if Usable(clear) then
		for _, r in ipairs({ clear:GetRegions() }) do
			if IsTexture(r) then KeepTint(r, clear) end
		end
	end
	Quiet(p.LineaSepDetalle)
	KeepBox(p.TablaAltsHist, function(self)
		self:SetBackdropColor(0, 0, 0, 0.28)
		self:SetBackdropBorderColor(1, 1, 1, 0.08)
	end)
end

local function History(kql, Kit)
	local p = kql.PanelHistorial
	if not Usable(p) or not On() then return end
	if ns.Once(p) then HistoryOnce(p, Kit) end
	for _, k in ipairs({ "PanelIzq", "PanelDer" }) do EraseNine(p[k]) end
	Erase(p.FondoIzq)
	Erase(p.FondoDer)
	Erase(p.FondoBarraBusqueda)
	for _, sf in ipairs({ p.ScrollFrame or false, p.ScrollDetalle or false }) do Track(sf) end
	local all = p.BotonExpandirTodo
	if Usable(all) then
		if type(all.TexturasTab) == "table" then
			for _, t in ipairs(all.TexturasTab) do Erase(t) end
		end
		Tint(all:GetNormalTexture())
		Tint(all:GetPushedTexture())
		Wash(all:GetHighlightTexture(), 0.08)
		Ink(all.Text, "LABEL")
	end
	if Usable(p.ScrollChild) then
		for _, row in ipairs({ p.ScrollChild:GetChildren() }) do
			if Usable(row) and row:IsShown() then HistoryRow(row) end
		end
	end
	HistoryStats(p.PanelEstadisticas)
	local filter = p.BotonFiltroEstado
	if Usable(filter) then
		TextButton(filter, Kit)
		KeepTint(filter.FlechaMenu, filter)
		-- (Green while a filter is on, its own sign for it: kept.)
		local fs = filter.GetFontString and filter:GetFontString()
		if Kind(fs) == "FontString" then
			local r, g = fs:GetTextColor()
			if g <= r + 0.05 then Ink(fs, "VALUE") end
		end
	end
	TextButton(p.BotonWowheadDetalle, Kit)
	TextButton(p.BotonMapaDetalle, Kit)
	for k, ink in pairs(HISTORY_INKS) do Ink(p[k], ink) end
	local alts = p.TablaAltsHist
	if Usable(alts) then
		Quiet(alts.DivisorCentro)
		if type(alts.Celdas) == "table" then
			for _, cell in ipairs(alts.Celdas) do Ink(cell.Nivel, "TEXT") end
		end
	end
	WindowFonts(p)
end

-- A reward button (pooled; filled one by one): its parchment name plate off, a flat box under it.
local function Reward(btn)
	if not Usable(btn) or not On() then return end
	Erase(btn.Back)
	if ns.Once(btn) then Box(btn, 1) end
end

local function Card()
	local card = _G.KQL_CardTooltipQuestie
	if not Usable(card) or not On() then return end
	if ns.Once(card) then card:SetBackdrop(FLAT) end
	card:SetBackdropColor(0.06, 0.06, 0.07, 0.96)
	card:SetBackdropBorderColor(1, 1, 1, 0.1)
	Quiet(card.Separador)
	Ink(card.Cabecera, "VALUE")
end

-- ---------------------------------------------------------------------------------------------
-- Settings
-- ---------------------------------------------------------------------------------------------

-- Its drawn checkbox (KQLCasillaOpcionTemplate: box, glow and check textures on a Button).
local casillas = setmetatable({}, { __mode = "k" })

local function PaintCasilla(row)
	local s = casillas[row]
	if not s then return end
	local on = IsTexture(row.CheckMark) and row.CheckMark:IsShown()
	ns.FillAccent(s.fill, 1, nil, KEY)
	s.fill:SetShown(on)
	local off = row.deshabilitada == true
	s.box:SetAlpha(off and 0.4 or 1)
	s.fill:SetAlpha((off or row.bloqueadoActivo) and 0.5 or 1)
	if row:IsMouseOver() and not off then
		Ink(row.Text, "VALUE")
	else
		Ink(row.Text, off and "OFF" or "LABEL")
	end
	Ink(row.Desc, off and "OFF" or "TEXT")
end

local function Casilla(row, Kit)
	if not Usable(row) then return end
	if not casillas[row] then
		local box = IsTexture(row.CheckButton) and row.CheckButton
		if not box then return end
		local holder = CreateFrame("Frame", nil, row)
		holder:SetSize(16, 16)
		holder:SetPoint("CENTER", box, "CENTER", 0, 0)
		holder:EnableMouse(false)
		Kit.Shell(holder, "input")
		local fill = holder:CreateTexture(nil, "OVERLAY")
		fill:SetSize(8, 8)
		fill:SetPoint("CENTER")
		casillas[row] = { box = holder, fill = fill }
		local function paint() if On() then PaintCasilla(row) end end
		if IsTexture(row.CheckMark) then
			ns.HookOnce(row.CheckMark, "Show", paint, KEY)
			ns.HookOnce(row.CheckMark, "Hide", paint, KEY)
			ns.HookOnce(row.CheckMark, "SetShown", paint, KEY)
		end
		ns.ScriptOnce(row, "OnEnter", paint, KEY)
		ns.ScriptOnce(row, "OnLeave", paint, KEY)
	end
	-- (Its theme pass sets the atlases, alpha and color of these again on every refresh.)
	Erase(row.CheckButton)
	Erase(row.Highlight)
	Erase(row.CheckMark)
	PaintCasilla(row)
end

local function PaintHeader(sec)
	local h = sec.Cabecera
	if not Usable(h) then return end
	local open = Usable(sec.Cuerpo) and sec.Cuerpo:IsShown()
	local over = h:IsMouseOver()
	h:SetBackdropColor(1, 1, 1, over and 0.08 or open and 0.06 or 0.03)
	local a = open and 0.14 or 0.08
	if type(h.EstablecerColorBorde) == "function" then
		pcall(h.EstablecerColorBorde, h, 1, 1, 1, over and 0.2 or a)
	end
	Ink(h.Texto, (open or over) and "VALUE" or "TEXT")
	Tint(h.Icono, (open or over) and "VALUE" or "TEXT")
end

local function Header(sec)
	local h = sec.Cabecera
	if not Usable(h) then return end
	if ns.Once(h) then
		h:SetBackdrop(FLAT)
		Erase(h.Resalte)
		ns.ScriptOnce(h, "OnEnter", function() if On() then PaintHeader(sec) end end, KEY)
		ns.ScriptOnce(h, "OnLeave", function() if On() then PaintHeader(sec) end end, KEY)
	end
	PaintHeader(sec)
end

-- The two layout cards: the picked one (the window style in use) with the accent edge.
local function Cards(kql)
	local content = kql.PanelAjustes and kql.PanelAjustes.ScrollFrame and kql.PanelAjustes.ScrollFrame.Content
	if not Usable(content) then return end
	local vanilla = type(kql.cfg) == "table" and kql.cfg.EstiloVentana == "vanilla"
	for _, k in ipairs({ "TarjetaVanilla", "TarjetaClassic" }) do
		local card = content[k]
		if Usable(card) and card.SetBackdropBorderColor then
			local picked = (k == "TarjetaVanilla") == vanilla
			local r, g, b = ns.AccentOf(KEY)
			if picked then
				card:SetBackdropBorderColor(r, g, b, 1)
			else
				card:SetBackdropBorderColor(1, 1, 1, card:IsMouseOver() and 0.3 or 0.12)
			end
			card:SetBackdropColor(1, 1, 1, 0.04)
			if IsTexture(card.Resalte) then card.Resalte:SetColorTexture(r, g, b, 0.12) end
			Ink(card.Etiqueta, picked and "VALUE" or "TEXT")
			if ns.Once(card) then
				ns.ScriptOnce(card, "OnEnter", function() if On() then Cards(kql) end end, KEY)
				ns.ScriptOnce(card, "OnLeave", function() if On() then Cards(kql) end end, KEY)
			end
		end
	end
end

local DROPDOWNS = { "KQL_ThemeDropdown", "KQL_LanguageDropdown", "KQL_FontDropdown", "KQL_TrackerDropdown",
	"KQL_ReadyHeadersDropdown", "KQL_ReadyStyleDropdown", "KQL_PresetDropdown", "KQL_LayoutDropdown" }
local LABELS = { "LayoutLabel", "ThemeLabel", "LanguageLabel", "FontLabel", "TrackerLabel", "ReadyHeadersLabel",
	"ReadyStyleLabel", "PresetLabel" }

local function Settings(kql, Kit)
	local panel = kql.PanelAjustes
	if not Usable(panel) or not On() then return end
	local content = panel.ScrollFrame and panel.ScrollFrame.Content
	if not Usable(content) then return end
	local head = panel.CabeceraAjustes
	if Usable(head) then
		Plain(head.Titulo)
		Ink(head.Titulo, "VALUE")
		Ink(head.Subtitulo, "TEXT")
		Quiet(head.Linea)
	end
	if type(content.PanelesCategorias) == "table" then
		for _, sec in pairs(content.PanelesCategorias) do
			if Usable(sec) then Header(sec) end
		end
	end
	if type(content.CheckButtons) == "table" then
		for _, row in ipairs(content.CheckButtons) do Casilla(row, Kit) end
	end
	Cards(kql)
	for _, name in ipairs(DROPDOWNS) do
		local dd = _G[name]
		if Usable(dd) then
			if ns.OldDropdown then ns.OldDropdown(dd) end
			-- (Its theme pass sets every piece of these back to full alpha.)
			for _, k in ipairs({ "Left", "Middle", "Right" }) do
				Erase(dd[k])
				Erase(_G[name .. k])
			end
		end
	end
	-- (6.5.1+: Kerzo Quest Expansion's pick-one settings, e.g. the tooltip display mode, as
	-- old-style dropdown rows "KQL_KQEDropdown_<setting>" under the Expansion section.)
	if type(content.DropdownsKQE) == "table" then
		for _, row in pairs(content.DropdownsKQE) do
			local dd = Usable(row) and row.Dropdown
			if Usable(dd) then
				if ns.OldDropdown then ns.OldDropdown(dd) end
				local name = dd:GetName()
				for _, k in ipairs({ "Left", "Middle", "Right" }) do
					Erase(dd[k])
					if name then Erase(_G[name .. k]) end
				end
				if Kind(row.Label) == "FontString" then Ink(row.Label, "LABEL") end
			end
		end
	end
	for _, k in ipairs(LABELS) do
		local fs = content[k]
		-- (A label it grays because its control is off stays gray.)
		if Kind(fs) == "FontString" then
			local r = fs:GetTextColor()
			if r > 0.6 then Ink(fs, "LABEL") end
		end
	end
	for _, k in ipairs({ "ScaleSlider", "FontSizeSlider" }) do
		local s = content[k]
		if Usable(s) then
			if ns.Slider then ns.Slider(s) end
			Ink(s.Label, "LABEL")
		end
	end
	local box = content.CajaIntegraciones
	if Usable(box) then
		FlatBox(box, 0.3)
		Ink(box.Titulo, "LABEL")
		if type(box.Filas) == "table" then
			for _, f in ipairs(box.Filas) do
				local row = type(f) == "table" and f.marco
				if Usable(row) then
					for _, r in ipairs({ row:GetRegions() }) do
						if IsTexture(r) and r:GetDrawLayer() == "HIGHLIGHT" then Wash(r, 0.06) end
					end
				end
			end
		end
	end
	local banner = content.BannerKQE
	if Usable(banner) then
		FlatBox(banner, 0.3)
		if IsTexture(banner.BordeIzq) then ns.FillAccent(banner.BordeIzq, 1, "VERTICAL", KEY) end
		Ink(banner.Titulo, "VALUE")
		Ink(banner.Desc, "TEXT")
	end
	-- The sub-headings inside a section. Since 6.6.0 every section has them, closed until clicked
	-- and remembered under "<section>:<sub-heading>"; before, only the add-ons section did, open
	-- unless closed and remembered under the sub-heading's own id.
	if type(content.PanelesCategorias) == "table" then
		local opened = type(content.SubSeccionesAbiertas) == "table" and content.SubSeccionesAbiertas or {}
		local keyed = type(panel.ExpandirTodasSecciones) == "function"
		for catId, sec in pairs(content.PanelesCategorias) do
			if Usable(sec) and type(sec.SubCabeceras) == "table" then
				for id, sub in pairs(sec.SubCabeceras) do
					if Usable(sub) then
						FlatBox(sub, 0.25)
						local open
						if keyed then
							open = opened[tostring(catId) .. ":" .. tostring(id)] == true
						else
							open = opened[id] ~= false
						end
						Ink(sub.Texto, open and "VALUE" or "TEXT")
						Tint(sub.Icono, open and "VALUE" or "TEXT")
					end
				end
			end
		end
	end
	-- Its theme pass colors three buttons' words (gold About and Difficulty colors, orange Reset).
	for k, ink in pairs({ AboutButton = "VALUE", DifficultyColorsButton = "VALUE", ResetDefaultsButton = "WARN" }) do
		local b = content[k]
		if Usable(b) then Ink(b.Text or (b.GetFontString and b:GetFontString()), b:IsEnabled() and ink or "OFF") end
	end
end

-- Whether its words get the player's font now: the skin on, a text look, its own pick "Default"
-- and a font with this client's letters (ns.SafeFace: where DaylightUI's has none of them,
-- Kerzo's own font choice stays).
local function Ours(kql)
	if not On() or ns.PlainText(KEY) or ns.FaceDropped(KEY) then return false end
	local ok, pick = pcall(kql.ObtenerFuenteSeleccionada, kql)
	return ok and (pick == nil or pick == "default")
end

-- Every string in one of its windows, Kerzo's own font calls or not (its settings checkboxes,
-- the URL box, menu rows, What's New): only while its pick is "Default" (a font picked there
-- stays on what it reaches).
function WindowFonts(f)
	local kql = _G.KerzosQuestLog
	if Usable(f) and Usable(kql) and type(kql.ObtenerFuenteSeleccionada) == "function" and Ours(kql) then
		ns.FontsIn(f, KEY)
	end
end

-- Now and on every show (rows and boxes it fills in late). Once per window.
local fontsFollowed = setmetatable({}, { __mode = "k" })
function FollowWindowFonts(f)
	if not Usable(f) then return end
	WindowFonts(f)
	if fontsFollowed[f] then return end
	fontsFollowed[f] = true
	-- (A window holding a secure button is one ns.ScriptOnce refuses: hooked as before then.)
	local function shown(self) WindowFonts(self) end
	if not ns.ScriptOnce(f, "OnShow", shown, KEY) then f:HookScript("OnShow", shown) end
end

-- Its settings window (the panel above is moved into it on each show).
local function SettingsWindow(f, Kit)
	ns.NoBackdrop(f)
	for _, r in ipairs({ f:GetRegions() }) do
		if IsTexture(r) and r ~= f.MascotaFondo and r:GetDrawLayer() == "BACKGROUND" then ns.Kill(r) end
	end
	ns.Shell(f, { window = true }, KEY)
	local close = ns.FindClose(f)
	if close and ns.Once(close) then Kit.Close(close) end
	if ns.Walk then ns.Walk(Kit, f, nil, nil, nil, KEY) end
	FollowWindowFonts(f)
end

-- ---------------------------------------------------------------------------------------------
-- Dialogs, What's New, the menu
-- ---------------------------------------------------------------------------------------------

-- A dialog made from DialogBorderDarkTemplate (the frame is the nine-slice itself): its art off,
-- the window shell, its controls by DaylightUI's walk. keep: textures of its own to leave.
local function Dialog(f, Kit, keep, after)
	if not Usable(f) or not ns.Once(f) then return end
	-- (keep: the texture keys Kit.Window leaves, by name.)
	Kit.Window(f, { keep = keep or {} })
	Ink(f.Title or f.Titulo, "VALUE")
	if ns.Walk then ns.Walk(Kit, f, nil, after, nil, KEY) end
	FollowWindowFonts(f)
end

-- A window drawn on a dialog backdrop with a solid plate under it.
local function BackdropWindow(f, Kit, after)
	if not Usable(f) or not ns.Once(f) then return end
	ns.NoBackdrop(f)
	for _, r in ipairs({ f:GetRegions() }) do
		if IsTexture(r) and r:GetDrawLayer() == "BACKGROUND" then ns.Kill(r) end
	end
	ns.Shell(f, { window = true }, KEY)
	local close = f.BotonCerrarX or ns.FindClose(f)
	if Usable(close) and ns.Once(close) then Kit.Close(close) end
	if ns.Walk then ns.Walk(Kit, f, nil, after, nil, KEY) end
	FollowWindowFonts(f)
end

-- Its boxes inside a window (tooltip-border backdrops, flat bronze-edged ones): quiet flat boxes.
local function QuietBoxes(f, depth)
	if not Usable(f) or (depth or 0) > 3 then return end
	for _, c in ipairs({ f:GetChildren() }) do
		if Usable(c) and c.GetBackdrop and c:GetBackdrop() and not (c.IsProtected and c:IsProtected()) then
			FlatBox(c, 0.3)
		end
		QuietBoxes(c, (depth or 0) + 1)
	end
end

local function Download(f)
	if not On() then return end
	QuietBoxes(f)
	Ink(f.Titulo, "VALUE")
	Ink(f.Subtitulo, "TEXT")
	Ink(f.FeaturesHeader, "LABEL")
	Ink(f.FeaturesList, "TEXT")
	Ink(f.Explicacion, "TEXT")
	Ink(f.TextoNotas, "TEXT")
	for _, k in ipairs({ "bordeIzqFeat", "bordeIzqNotas" }) do
		if IsTexture(f[k]) then ns.FillAccent(f[k], 0.8, "VERTICAL", KEY) end
	end
	Quiet(f.lineaBanner)
	Recode(f.TextoNotas, "|cffffd200", "LABEL")
	Recode(f.FeaturesList, "|cffd4af37", "LABEL")
end

-- The difficulty colors' swatches (6.6.0): each a button with a gold edge of its own, brighter
-- under the mouse, that opens the game's color picker. A neutral edge, the accent under the
-- mouse; the swatch's color is the setting and stays.
local SWATCH_ROWS = { "FilaRojo", "FilaNaranja", "FilaAmarillo", "FilaVerde", "FilaGris" }
local function PaintSwatch(b, over)
	if not Usable(b) or not b.SetBackdropBorderColor or not On() then return end
	if over then
		local r, g, bl = ns.AccentOf(KEY)
		b:SetBackdropBorderColor(r, g, bl, 1)
	else
		b:SetBackdropBorderColor(1, 1, 1, 0.25)
	end
end
local function Swatches(f)
	for _, k in ipairs(SWATCH_ROWS) do
		local row = f[k]
		local tex = Usable(row) and row.CuadritoTex
		local b = IsTexture(tex) and tex:GetParent()
		if Usable(b) and b ~= row and Kind(b) == "Button" then
			-- (After its own scripts, which set the gold again.)
			ns.ScriptOnce(b, "OnEnter", function(self) PaintSwatch(self, true) end, KEY)
			ns.ScriptOnce(b, "OnLeave", function(self) PaintSwatch(self, false) end, KEY)
			PaintSwatch(b, b:IsMouseOver())
		end
	end
end

local function Colors(f)
	if not On() then return end
	Ink(f.Desc, "TEXT")
	Ink(f.TextoTituloPreview, "LABEL")
	QuietBoxes(f)
	Swatches(f)
end

local function News(f)
	if not On() then return end
	Plain(f.Titulo)
	Ink(f.Titulo, "VALUE")
	Ink(f.TxtAvisoIngles, "LABEL")
	Ink(f.TxtVisitaWeb, "LABEL")
	Quiet(f.sepTop)
	QuietBoxes(f)
	if type(f.Pergaminos) == "table" then
		for _, card in ipairs(f.Pergaminos) do
			if Usable(card) then
				FlatBox(card, 0.3)
				if IsTexture(card.fondoBase) then card.fondoBase:SetColorTexture(1, 1, 1, 0.03) end
				Erase(card.texPapiro)
				Quiet(card.lineaTinta)
				Plain(card.cabVersion)
				Ink(card.cabVersion, "VALUE")
				if type(card.filas) == "table" then
					for _, row in ipairs(card.filas) do
						if type(row) == "table" then
							Ink(row.TxtDesc, "TEXT")
							-- (Its bullet is an unnamed bullet string beside the line, in dark brown.)
							if row.GetRegions then
								for _, r in ipairs({ row:GetRegions() }) do
									if Kind(r) == "FontString" and r ~= row.TxtDesc then Ink(r, "LABEL") end
								end
							end
						end
					end
				end
			end
		end
	end
end

-- The quest details window (6.6.0: KQLVentanaDetalleAislada, a ButtonFrameTemplate window the
-- tracker's "Open Quest Details Only" click mode opens instead of the quest log). It is made on
-- its first opening and borrows the detail panel while it is up; the addon skins it again on
-- every opening (its frame art back to 0.35, its ground painted again), so that art is erased,
-- not just faded.
local DETAIL_BUTTONS = { "BtnAbrirLog", "BtnAbandonar", "BtnCompartir", "BtnSeguir" }
local function DetailWindow(kql, Kit)
	local f = _G.KQLVentanaDetalleAislada
	if not Usable(f) or not On() then return end
	if ns.Once(f) then
		Kit.Window(f)
		FollowWindowFonts(f)
	end
	EraseNine(f)
	Erase(f.Bg)
	Erase(f.TopTileStreaks)
	local pc = f.PortraitContainer
	if Usable(pc) then
		EraseAll(pc)
		for _, c in ipairs({ pc:GetChildren() }) do EraseAll(c) end
	end
	for _, k in ipairs(DETAIL_BUTTONS) do TextButton(f[k], Kit) end
	-- The panel's well: DaylightUI draws an inset's shade on the inset itself, or, for one raised
	-- above its window (the stacked layout raises this panel), on the window under it. That one
	-- stays behind on the hidden quest log, so the panel's holder here gets a well of its own then.
	local v, hold = kql.VisorDetalle, f.Contenedor
	local shade = Usable(v) and type(Kit.ShadeOf) == "function" and Kit.ShadeOf(v)
	if Usable(hold) and not (Usable(shade) and shade:GetParent() == v) then Kit.Inset(hold) end
	Detail(kql, Kit)
end

local function Menu()
	local m = _G.KQLMenuContextualFlotante
	if not Usable(m) or not On() then return end
	-- (Its rows go through its font calls; this catches any that don't.)
	WindowFonts(m)
	if m.SetBackdropColor then
		m:SetBackdropColor(0.06, 0.06, 0.07, 0.97)
		m:SetBackdropBorderColor(1, 1, 1, 0.1)
	end
	if type(m.filas) ~= "table" then return end
	for _, row in ipairs(m.filas) do
		if Usable(row) and row:IsShown() then
			if IsTexture(row.fondoHover) then ns.FillAccent(row.fondoHover, 0.18, nil, KEY) end
			Quiet(row.lineaSep)
			local fs = row.texto
			if Kind(fs) == "FontString" then
				local tr, tg, tb = fs:GetTextColor()
				if tr > 0.95 and tg > 0.75 and tg < 0.9 and tb < 0.2 then Ink(fs, "LABEL") end
			end
		end
	end
end

-- ---------------------------------------------------------------------------------------------
-- Wiring
-- ---------------------------------------------------------------------------------------------

-- (Once per object and method, an error switching the pack off. A frame ns.HookOnce refuses, one
-- holding a secure button, is hooked as before.)
local function Hook(owner, method, fn)
	if type(owner) == "table" and type(owner[method]) == "function" then
		if not ns.HookOnce(owner, method, fn, KEY) then hooksecurefunc(owner, method, fn) end
		return true
	end
end

-- With the skin off, nothing of the pack runs (its watches and skin function are skipped): its
-- own theme is given back from here, once the world is up.
local giveBack = CreateFrame("Frame")
giveBack:RegisterEvent("PLAYER_ENTERING_WORLD")
giveBack:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_ENTERING_WORLD")
	C_Timer.After(2, function()
		local kql = _G.KerzosQuestLog
		if Usable(kql) and type(kql.cfg) == "table" and not On() then GiveThemeBack(kql) end
	end)
end)

-- (fs: a string, or one of its font objects.)
local function DaylightFace(kql, fs, size)
	if not fs or type(fs.GetFont) ~= "function" or not Ours(kql) then return end
	local okF, path, now, flags = pcall(fs.GetFont, fs)
	size = size or now
	if okF and path and type(size) == "number" and size > 0 then ns.SetFont(KEY, fs, path, size, flags) end
end

-- Is this old-style dropdown one of its own (its test, which it keeps local)?
local function OwnDropdown(menu)
	menu = menu or _G.UIDROPDOWNMENU_OPEN_MENU
	if type(menu) ~= "table" then return false end
	if menu.esDropdownKQL then return true end
	local name = menu.GetName and menu:GetName()
	return type(name) == "string" and name:sub(1, 4) == "KQL_"
end

local fontsHooked = false
local function FollowFonts(kql)
	if fontsHooked or type(kql.ObtenerFuenteSeleccionada) ~= "function" then return end
	fontsHooked = true
	-- With its pick on "Default" it sends most strings (quest list rows, headings, its menu)
	-- through its two font calls only when a size change is set, so the hooks below never saw
	-- them. While its words are ours its test says yes; its own answer otherwise.
	local should = kql.DebeUsarTipografiaPersonalizada
	if type(should) == "function" then
		kql.DebeUsarTipografiaPersonalizada = function(self, fs, ...)
			if Ours(self) then return true end
			return should(self, fs, ...)
		end
	end
	for _, method in ipairs({ "AplicarTipografiaPersonalizada", "RestaurarTipografiaOriginal" }) do
		Hook(kql, method, function(self, fs) if Kind(fs) == "FontString" then DaylightFace(self, fs) end end)
	end
	-- Its dropdown words are set to Nowar Sans 11 apart from its font setting (the font object
	-- its dropdowns use, and the open list's rows): the player's font on them, at its 11.
	Hook(kql, "ObtenerFontObjectDropdown", function(self)
		DaylightFace(self, _G.KQL_DropdownFont, 11)
	end)
	Hook(kql, "ActualizarTipografiaDropdownLists", function(self, menu)
		if not OwnDropdown(menu) or not Ours(self) then return end
		local most = _G.UIDROPDOWNMENU_MAXBUTTONS or 32
		for level = 1, 2 do
			for i = 1, most do
				local fs = _G["DropDownList" .. level .. "Button" .. i .. "NormalText"]
				if Kind(fs) == "FontString" then DaylightFace(self, fs, 11) end
			end
		end
	end)
	-- Once now, over everything it has made (its own pass, which the two hooks follow).
	if type(kql.ActualizarTipografiaGlobal) == "function" then pcall(kql.ActualizarTipografiaGlobal, kql) end
end

local function Setup(kql, Kit)
	if not On() then return end
	FollowFonts(kql)
	KeepDark(kql)
	-- 6.5.0's "light parchment in quest details on dark themes" would paint the detail panel's
	-- words in its dark parchment inks over our dark well (its parchment is erased here): while
	-- skinned its test answers "dark" whatever that switch says (the switch itself is left as set,
	-- so it's back as soon as the skin is off).
	local darkDetail = kql.EsFondoOscuroDetalle
	if type(darkDetail) == "function" then
		kql.EsFondoOscuroDetalle = function(self, ...)
			if On() then return true end
			return darkDetail(self, ...)
		end
	end
	-- A theme picked in its settings is remembered as the one to give back (its dropdown reloads
	-- the UI straight after, so this is the only moment to see it); Dark again after.
	Hook(kql, "FijarTemaVisual", function(_, theme)
		if not On() then return end
		if type(theme) == "string" and not DARK[theme] then DB().kcqlTheme = theme end
		ns.Queue("KerzoClassicQuestLog:dark", function() KeepDark(kql) end, KEY)
	end)

	-- The window.
	Kit.Window(kql)
	local close = _G.KerzosQuestLogCloseButton or kql.CloseButton
	if Usable(close) and ns.Once(close) then Kit.Close(close) end
	local function chrome() Chrome(kql, Kit) end
	-- (Once a frame at most: the divider being dragged lays the window out every frame.)
	local function chromeSoon()
		ns.Queue("KerzoClassicQuestLog:chrome", chrome, KEY)
	end
	if Usable(kql.Barra) then
		Hook(kql.Barra, "AplicarTemaVisual", chrome)
		Hook(kql.Barra, "Refrescar", chrome)
	end
	Hook(kql, "AplicarDistribucionVentana", chrome)
	Hook(kql, "AplicarGeometriaDual", chromeSoon)
	-- Its header pass centers the title again; DaylightUI's window title sits on the left.
	Hook(kql, "CalibrarCabeceraYCierre", function()
		local tc = kql.TitleContainer
		if On() and Usable(tc) and Kind(tc.TitleText) == "FontString" then Kit.Title(kql, tc.TitleText) end
	end)
	Hook(kql, "ActualizarVisibilidadBotonNovedades", chrome)
	-- 8.0: the side tabs, and the minimize button (made and refreshed by the header pass).
	Hook(kql, "ActualizarPestanasLaterales", function() SideTabs(kql) end)
	Hook(kql, "AsegurarBotonMinimizarCabecera", function() if On() then MiniButton(kql.BotonCompactar, Kit, "down") end end)
	local windows = type(kql.KIL) == "table" and type(kql.KIL.UI) == "table" and kql.KIL.UI.Windows
	if type(windows) == "table" then Hook(windows, "UpdateMinimizeBar", function() MiniBar(Kit) end) end
	MiniBar(Kit)
	if not ns.ScriptOnce(kql, "OnShow", chrome, KEY) then kql:HookScript("OnShow", chrome) end
	chrome()

	-- The list and detail panels.
	local function list()
		List(kql, Kit)
		if On() and Usable(kql.RegistroMisiones) then Timer(kql.RegistroMisiones) end
	end
	local function search() Search(kql, Kit) end
	local function detail() Detail(kql, Kit) end
	if Usable(kql.RegistroMisiones) then
		Hook(kql.RegistroMisiones, "Refrescar", function() list() search() end)
		Hook(kql.RegistroMisiones, "RefrescarWidgetsBusqueda", search)
	end
	local v = kql.VisorDetalle
	if Usable(v) then
		Hook(v, "Refrescar", detail)
		Hook(v, "RellenarPremio", function(_, btn) Reward(btn) end)
		Hook(v, "RenderizarProgresoGrupo", function() if On() then Party(v) end end)
		Hook(v, "RenderizarCadenaMisiones", function() if On() then Chain(v) end end)
		Hook(v, "AplicarTemaBarraAuxiliar", function() if On() then AuxBar(v) end end)
		Hook(v, "MostrarTooltipCardQuestie", Card)
		-- 8.0's map: drawn on the detail panel, or in the window beside the log.
		Hook(v, "DibujarMiniMapa", function(_, _, _, _, _, host)
			if not On() then return end
			local c = v.ScrollFrame and v.ScrollFrame.Content
			MapButton(Usable(c) and c.MarcoMapaZona)
			MapButton(host)
		end)
		Hook(v, "MostrarMapaEnVentanaLateral", MapWindow)
		local c = v.ScrollFrame and v.ScrollFrame.Content
		MapButton(Usable(c) and c.MarcoMapaZona)
	end
	Hook(kql, "AsegurarVentanaMapaLateral", MapWindow)
	MapWindow()
	ns.Watch(KEY, "KQLTooltipCoordsMapa", CoordsTip)
	-- 8.0's history page: every refresh paints all of it again.
	if Usable(kql.PanelHistorial) then
		Hook(kql.PanelHistorial, "Refrescar", function() History(kql, Kit) end)
		History(kql, Kit)
	end
	-- 8.0's tooltip keeps a dark ground of its own under the words, shown again on each opening:
	-- over DaylightUI's.
	if type(kql.ObtenerTooltipAddon) == "function" then
		local ok, tip = pcall(kql.ObtenerTooltipAddon, kql)
		if ok and type(tip) == "table" then Erase(tip._kilFondoOpaco) end
	end
	list()
	search()
	detail()

	-- Settings.
	local panel = kql.PanelAjustes
	if Usable(panel) then
		local function settings() Settings(kql, Kit) end
		Hook(panel, "Refrescar", settings)
		Hook(panel, "ActualizarLayoutAcordeon", settings)
		local content = panel.ScrollFrame and panel.ScrollFrame.Content
		if Usable(content) then Hook(content, "ActualizarTarjetasDiseno", function() if On() then Cards(kql) end end) end
		if ns.Walk then ns.Walk(Kit, panel, nil, settings, nil, KEY) end
		FollowWindowFonts(panel)
		-- Inside the game's Options window it pins Reset Defaults / About / "Hide options not
		-- available" to the page's bottom edge but leaves its list running to that edge, so the
		-- list's last rows show through the buttons. The list ends above them there (its own window
		-- keeps a strip for them already, so its 16 px stays).
		local function listBottom(y)
			local sf = panel.ScrollFrame
			if On() and Usable(sf) then sf:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -26, y) end
		end
		Hook(panel, "MostrarEnBlizzard", function() listBottom(50) end)
		Hook(panel, "MostrarEnModal", function() listBottom(16) end)
		if panel.enBlizzardSettings then listBottom(50) end
	end
	ns.Watch(KEY, "KQLModalAjustes", function(f, K) if ns.Once(f) then SettingsWindow(f, K) end end)
	-- (Made and shown in one call: dressed right after it is made, before its first show.)
	Hook(kql, "CrearModalAjustes", function()
		local f = _G.KQLModalAjustes
		if On() and Usable(f) and ns.Once(f) then SettingsWindow(f, Kit) end
	end)

	-- Dialogs.
	ns.Watch(KEY, "KQLVentanaDialogoConfirmacion", function(f, K) Dialog(f, K) end)
	ns.Watch(KEY, "KQLVentanaInfo", function(f, K)
		Dialog(f, K, { "Divider" }, function(w)
			if not On() then return end
			Ink(w.TxtVisitaWeb, "LABEL")
			local more = w.BotonVerNovedades
			if Usable(more) then Plain(more.GetFontString and more:GetFontString()) end
			local body = w.ScrollFrame and w.ScrollFrame.Content and w.ScrollFrame.Content.Body
			Recode(body, "|cffffd200", "LABEL")
		end)
		Quiet(f.Divider)
	end)
	ns.Watch(KEY, "KQLAvisoForever", function(f, K)
		Dialog(f, K, { "Logo" })
		Ink(f.Headline, "VALUE")
	end)
	ns.Watch(KEY, "KQLModalResetAjustes", function(f, K)
		Dialog(f, K, { "IconoAlerta" })
		Ink(f.Titulo, "VALUE")
		Ink(f.TextoExplicativo, "TEXT")
	end)
	ns.Watch(KEY, "KQLVentanaColoresDificultad", function(f, K)
		Dialog(f, K, nil, Colors)
		Colors(f)
	end)
	ns.Watch(KEY, "KQLVentanaCurseForgeKQE", function(f, K)
		BackdropWindow(f, K, Download)
		Download(f)
	end)
	ns.Watch(KEY, "KQL_VentanaNovedades", function(f, K)
		BackdropWindow(f, K, News)
		News(f)
	end)
	Hook(kql, "AbrirModalNovedades", function()
		local f = _G.KQL_VentanaNovedades
		if not Usable(f) or not On() then return end
		BackdropWindow(f, Kit, News)
		News(f)
		-- (It lays its cards out again a moment later.)
		C_Timer.After(0.1, function() News(f) WindowFonts(f) end)
	end)

	-- Dialogs made and shown in one call: dressed right after.
	local dialogs = kql.VentanaDialogo
	if type(dialogs) == "table" then
		Hook(dialogs, "AbrirColoresDificultad", function()
			local f = _G.KQLVentanaColoresDificultad
			if On() and Usable(f) then Dialog(f, Kit, nil, Colors) Colors(f) end
		end)
		Hook(dialogs, "MostrarModalDescargaKQE", function()
			local f = _G.KQLVentanaCurseForgeKQE
			if On() and Usable(f) then BackdropWindow(f, Kit, Download) Download(f) end
		end)
	end

	-- The quest details window (6.6.0): made and shown in one call, dressed right after, and
	-- again on every opening (its own skin pass runs each time).
	Hook(kql, "AbrirVentanaDetalleAislada", function() DetailWindow(kql, Kit) end)

	-- The menu.
	Hook(kql, "MostrarMenuContextual", Menu)
end

ns.Pack(KEY, "Kerzo Classic Quest Log", function()
	local kql = _G.KerzosQuestLog
	-- Made now, while it loads: DaylightUI's tooltip skin takes the tooltips that exist at the
	-- first loading screen.
	if kql and On() and type(kql.ObtenerTooltipAddon) == "function" then pcall(kql.ObtenerTooltipAddon, kql) end
	-- 8.0: its settings, What's New, About, questions and menus are its library's.
	ns.KerzoLibrary(KEY, "KCQL", "Kerzo Classic Quest Log")
	-- The rest once it has set itself up at login (its settings, bar and panels).
	ns.Watch(KEY, function()
		local k = _G.KerzosQuestLog
		return Usable(k) and type(k.cfg) == "table" and Usable(k.Barra) and Usable(k.Barra.IndicadorMisiones)
			and Usable(k.RegistroMisiones) and k.RegistroMisiones.SearchLabel and k or nil
	end, Setup)
end, CAPS)
