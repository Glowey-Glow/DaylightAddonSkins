-- Kerzo Quest Expansion: its own windows in the DaylightUI look. What it adds to the quest log
-- (the colored marker before a quest's name, the expansion logo, the tint behind a quest's text, the
-- badge on a quest giver's window) and its tooltip lines are its content and stay as they are.
-- With Kerzo Classic Quest Log on, it runs as that addon's library: no settings page and nothing
-- added to the game's windows, only the two windows the quest log opens.
-- Dressed here:
--   * Summary (KQEVentanaResumen, built on its first open): its dialog backdrop and the dark plate
--     under it give way to the window shell; its X, Close button and scroll bar DaylightUI's; its
--     gold title, column headings and total in DaylightUI's inks (a heading's white hover the
--     value ink); its striped rows quiet (every second row a faint wash), redone each time it
--     fills the list (every open and every sort). The expansion logos stay.
--   * Tints (KQEVentanaTintes, built on its first open): the same shell; its four preset buttons,
--     Close, X, the opacity slider, the inset well round the list, the list's scroll bar and each
--     expansion's checkbox DaylightUI's; its row stripes quiet. Each expansion's color swatch (and
--     its black edge) stays: it is the color you picked. The game's color picker it opens is the
--     Game windows pack's.
--   * Wowhead link (2.2, KQEVentanaUrlWowhead, from a quest's link in the summary): the same
--     shell; its X, variant buttons, link box and Close DaylightUI's; its gold variant line in the
--     label ink.
--   * Its settings page (KQEPanelAjustesBlizzard, only when it runs on its own: filled at login,
--     shown inside the game's Settings window): its own drawn checkboxes become a box of the input
--     look with an accent square when on (the game's minimal check art and its additive glow off);
--     an option's gold name in the label ink (value ink under the mouse, where it went pale gold),
--     its warm gray line in the text ink; the section headings in the label ink and their bronze
--     rules faint neutral lines; the title's gold color code taken out; its two buttons, the
--     old-style dropdowns (tooltip mode, language) and the scroll bar DaylightUI's. The dropdown's list is the Game windows pack's.
-- 3.0.0: the Summary is the game's portrait window (ButtonFrameTemplate) with a second view, the
--     quests of one expansion (marco.VistaNavegador: back, filters, search, its list); and its
--     settings, What's New, About and account profile windows come from its own library
--     (KerzoInternalLibrary: KIL_KQE_*), dialog boxes with gold rules and dark bands: the shell, the
--     bands and gold rules quiet, their controls DaylightUI's, their golds its inks. What's New's
--     notes stay dark ink on their parchment cards, the mascot and its speech bubble as drawn.
-- 3.1.1 (and Kerzo Classic Quest Log 8.0, which brings the same library): that library's shared
--     frames, one for both addons: the yes / no question (KIL_ConfirmDialog, with a secure button in
--     it: looks only), the copy box, the characters and friends lists, the menus
--     (KIL_ContextMenu_*), and each addon's page in the game's Settings window. Dressed right after
--     the library's own calls that open them. Not here: its controller marks and button legend, and
--     its calendar and icon-grid menus past their box (neither addon opens one).
local _, ns = ...
if not ns.ok then return end

local KEY = "Kerzo Quest Expansion"
-- (Its words are the game's font objects: the player's font goes on all of them.)
ns.Target(KEY, "Kerzo Quest Expansion", { window = true, controls = true, text = true, shadow = true, font = "daylight" })

local Usable = ns.Usable

local function Ink(fs, name)
	if not Usable(fs) or not fs.SetTextColor then return end
	local c = ns.Colors()[name]
	if c then fs:SetTextColor(c[1], c[2], c[3]) end
end

local IsTexture = ns.IsTexture

-- A colored line of its own (bronze rules, gray column rules): a faint neutral one.
local function Quiet(tex)
	if IsTexture(tex) then tex:SetColorTexture(1, 1, 1, 0.08) end
end

-- The flat plate it draws under its dialog backdrop (a BACKGROUND color texture on the window).
local function PlateOff(f)
	for _, r in ipairs({ f:GetRegions() }) do
		if IsTexture(r) and r:GetDrawLayer() == "BACKGROUND" then ns.Kill(r) end
	end
end

-- Its 1 px rules: thin ARTWORK color lines straight on a frame.
local function QuietRules(f)
	if not Usable(f) or not f.GetRegions then return end
	for _, r in ipairs({ f:GetRegions() }) do
		if IsTexture(r) and r:GetDrawLayer() == "ARTWORK" and (r:GetHeight() or 0) <= 1.5 then Quiet(r) end
	end
end

-- A striped row: every second one a faint wash, the others clear.
local function Stripe(tex, even)
	if not IsTexture(tex) then return end
	if even then tex:SetColorTexture(1, 1, 1, 0.03) else tex:SetColorTexture(0, 0, 0, 0) end
end

-- Its text look (font, size, outline, shadow from its page), on the strings there are now.
local TEXT_OPTS = { checks = false, scrollBars = false, fonts = true }
local function TextLook(f)
	if not ns.PlainText(KEY) then ns.Dress(f, TEXT_OPTS, 0, KEY) end
end

-- One of its two windows: the shell, its X, and DaylightUI's walk over it (buttons, checks, the
-- slider, scroll bars, gold text), again on every show.
local function Window(f, Kit, after)
	if not ns.Once(f) then return end
	if Usable(f.NineSlice) and Usable(f.Inset) then
		Kit.Window(f)
	else
		ns.NoBackdrop(f)
		PlateOff(f)
		ns.Shell(f, { window = true }, KEY)
	end
	if ns.Controls(KEY) and Usable(f.BotonCerrarX) then Kit.Close(f.BotonCerrarX) end
	Ink(f.Titulo, "VALUE")
	Ink(f.Subtitulo, "VALUE")
	Ink(f.Desc, "TEXT")
	if ns.Controls(KEY) and ns.Walk then ns.Walk(Kit, f, nil, after, nil, KEY) end
	TextLook(f)
end

-- ---------------------------------------------------------------------------------------------
-- Summary
-- ---------------------------------------------------------------------------------------------

local SummaryRows
-- The gold wash under the mouse on a row of either list: a white one.
local function HoverWash(row)
	if not Usable(row) or not ns.Once(row) then return end
	for _, r in ipairs({ row:GetRegions() }) do
		if IsTexture(r) and r:GetDrawLayer() == "HIGHLIGHT" then r:SetColorTexture(1, 1, 1, 0.06) end
	end
end

local function SortHeading(btn, f)
	if not Usable(btn) or not Usable(btn.Texto) or not ns.Once(btn) then return end
	Ink(btn.Texto, "LABEL")
	-- A sort fills the list again through a function of its own (no Refrescar): striped again.
	ns.ScriptOnce(btn, "OnClick", function() SummaryRows(f) end, KEY)
	ns.ScriptOnce(btn, "OnEnter", function() if ns.Enabled(KEY) then Ink(btn.Texto, "VALUE") end end, KEY)
	ns.ScriptOnce(btn, "OnLeave", function() if ns.Enabled(KEY) then Ink(btn.Texto, "LABEL") end end, KEY)
end

function SummaryRows(f)
	if not ns.Enabled(KEY) then return end
	local rows = f.filasCreadas
	if type(rows) == "table" then
		for i, row in ipairs(rows) do
			Stripe(row.Fondo, i % 2 == 0)
			HoverWash(row)
		end
	end
	Ink(f.TextoTotal, "VALUE")
	TextLook(f)
end

-- A text set to its ink again after its own hover colors.
local function HoverInk(btn, fs, rest)
	if not Usable(btn) or not Usable(fs) then return end
	Ink(fs, rest)
	ns.ScriptOnce(btn, "OnEnter", function() if ns.Enabled(KEY) then Ink(fs, "VALUE") end end, KEY)
	ns.ScriptOnce(btn, "OnLeave", function() if ns.Enabled(KEY) then Ink(fs, rest) end end, KEY)
end

-- 3.0.0: one expansion's quests. Its rows (fixed, made with the window) keep their gray stripes and
-- their status colors; their gold quest number in the label ink.
local function Navigator(nav)
	if not Usable(nav) then return end
	for _, child in ipairs({ nav:GetChildren() }) do
		if Usable(child) then
			if Usable(child.ID) and Usable(child.Estado) then
				HoverWash(child)
				Ink(child.ID, "LABEL")
			elseif child:GetObjectType() == "Frame" then
				QuietRules(child)
			end
		end
	end
	QuietRules(nav)
end

-- The column headings (an unnamed bar above the list) and the rules under it and the list.
local function Headings(host, f)
	for _, child in ipairs({ host:GetChildren() }) do
		if Usable(child) and child:GetObjectType() == "Frame" and child ~= f.Contenido then
			QuietRules(child)
			if Usable(child.LblPorcentaje) then Ink(child.LblPorcentaje, "LABEL") end
			for _, b in ipairs({ child:GetChildren() }) do
				if Usable(b) and b:GetObjectType() == "Button" then SortHeading(b, f) end
			end
		elseif Usable(child) and child:GetObjectType() == "Button" and Usable(child.Texto) then
			SortHeading(child, f)
		end
	end
	QuietRules(host)
end

local function Summary(f, Kit)
	Window(f, Kit, function() SummaryRows(f) end)
	Headings(f, f)
	if Usable(f.VistaExpansiones) then Headings(f.VistaExpansiones, f) end
	local all = _G.KQEResumenChkMostrarTodas
	if Usable(all) then
		for _, r in ipairs({ all:GetRegions() }) do
			if r:GetObjectType() == "FontString" then HoverInk(all, r, "TEXT") end
		end
		if Usable(all.Texto) then HoverInk(all, all.Texto, "TEXT") end
	end
	-- (The total is a button from 3.0.0; a line of the window's own before.)
	local total = f.TextoTotal
	if Usable(total) and total:GetParent() ~= f then HoverInk(total:GetParent(), total, "VALUE") end
	Navigator(f.VistaNavegador)
	if type(f.Refrescar) == "function" then
		ns.HookOnce(f, "Refrescar", function() SummaryRows(f) end, KEY)
	end
	SummaryRows(f)
end

-- ---------------------------------------------------------------------------------------------
-- Tints
-- ---------------------------------------------------------------------------------------------

local function Tints(f, Kit)
	Window(f, Kit)
	local scroll = _G.KQEScrollTintesExp
	local inset = Usable(scroll) and scroll:GetParent()
	if ns.Controls(KEY) and Usable(inset) and inset ~= f then Kit.Inset(inset) end
	if type(f.filasCreadas) == "table" then
		for i, row in ipairs(f.filasCreadas) do
			-- The stripe is the row's own BACKGROUND texture; the swatch and its edge are the
			-- color button's and stay.
			for _, r in ipairs({ row:GetRegions() }) do
				if IsTexture(r) and r:GetDrawLayer() == "BACKGROUND" then Stripe(r, i % 2 == 0) end
			end
			Ink(row.Nombre, "TEXT")
		end
	end
	Ink(f.TextoOpacidad, "LABEL")
	if ns.Controls(KEY) and ns.Slider and Usable(f.SliderOpacidad) then ns.Slider(f.SliderOpacidad) end
end

-- ---------------------------------------------------------------------------------------------
-- Wowhead link (2.2: KQEVentanaUrlWowhead, built on its first open from a quest's link in the
-- summary, interfaz/ventanaResumen.lua AbrirModalUrlWowhead): the summary's dialog backdrop and
-- dark plate, an unnamed X, the variant buttons, the link box, a gold "variant" line.
-- ---------------------------------------------------------------------------------------------

local function WowheadLink(f, Kit)
	Window(f, Kit)
	local x = ns.FindClose(f)
	if ns.Controls(KEY) and Usable(x) and ns.Once(x) then Kit.Close(x) end
	Ink(f.LblVariante, "LABEL")
	Ink(f.LblHint, "TEXT")
end

-- ---------------------------------------------------------------------------------------------
-- Its library's windows (KerzoInternalLibrary: this addon from 3.0.0, Kerzo Classic Quest Log from
-- 8.0). Each addon brings its own copy; the newest one serves both, so its shared frames (the yes /
-- no question, the copy box, the friends list, the menus) are one frame for the two: dressed once,
-- by whichever addon's pack is on. Kerzo Classic Quest Log's pack (loaded after this file) asks for
-- its own with ns.KerzoLibrary.
-- ---------------------------------------------------------------------------------------------

local LIB = {}          -- (one table: everything of the library's dressing, by name)
local libKeys = {}      -- the packs that asked, in order
local libraryWalks = {} -- window -> its walk's queue
local walkKey = {}      -- window -> the pack it's dressed for
local FLAT = { bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 }

-- The first pack that asked and is on.
function LIB.Key()
	for _, key in ipairs(libKeys) do
		if ns.Enabled(key) then return key end
	end
end

local function Field(f, k) return type(f) == "table" and rawget(f, k) or nil end
local function Boxed(f) return f.GetBackdrop ~= nil and type(f:GetBackdrop()) == "table" end

-- A note's card in What's New: parchment with dark ink written into its words' color codes. Left
-- whole: light ink on it couldn't be read.
local function Parchment(f)
	return Field(f, "_cab") ~= nil and Field(f, "_filas") ~= nil
end
-- The mascot's speech bubble there: a white ground with dark words (construirBocadilloMascota, which
-- also gives the window its CancelarTemporizadoresBocadillo). Left whole for the same reason.
local function Bubble(f)
	if type(f) ~= "table" or not f.GetParent or f:GetObjectType() ~= "Frame" then return false end
	if Field(f:GetParent(), "CancelarTemporizadoresBocadillo") == nil then return false end
	for _, r in ipairs({ f:GetRegions() }) do
		if r:GetObjectType() == "FontString" then
			local red, green, blue = r:GetTextColor()
			if red < 0.2 and green < 0.2 and blue < 0.2 then return true end
		end
	end
	return false
end
local SKIP = setmetatable({}, { __index = function(_, f) return Parchment(f) or Bubble(f) or nil end })

-- Its golds (1,.82,0 and the paler ones of its headings, lines and hovers), told from the status
-- greens and oranges, grays and class colors it also writes, which stay.
local function Golden(r, g, b)
	if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" or r < 0.82 then return false end
	return g / r > 0.72 and g / r < 0.95 and b / r < 0.72
end
-- The pale gold a heading takes under the mouse, and a slider's number: the value ink.
local function GoldInk(r, _, b) return (r > 0.99 and b >= 0.44) and "VALUE" or "LABEL" end

-- A gold string in DaylightUI's ink, and again after each time the library colors it: it writes its
-- labels' gold on every layout pass, every frame of a section sliding open included.
local inkOf = setmetatable({}, { __mode = "k" })
function LIB.Gold(fs, key, ink)
	if inkOf[fs] or not Usable(fs) or not fs.GetTextColor then return end
	local r, g, b = fs:GetTextColor()
	if not ink and not Golden(r, g, b) then return end
	inkOf[fs] = ink or "gold"
	local busy = false
	local function paint(_, r2, g2, b2)
		if busy or not Golden(r2, g2, b2) then return end
		busy = true
		Ink(fs, ink or GoldInk(r2, g2, b2))
		busy = false
	end
	ns.HookOnce(fs, "SetTextColor", paint, key, nil, "kerzo")
	paint(fs, r, g, b)
end

-- The same for gold written into a string's color codes: a window's title ("name vX", the version in
-- gray) in the value ink, any other in the label ink.
local function Code(ink)
	local c = ns.Colors()[ink]
	return c and string.format("|cff%02x%02x%02x", c[1] * 255, c[2] * 255, c[3] * 255)
end
local coded = setmetatable({}, { __mode = "k" })
function LIB.Codes(fs, key)
	if coded[fs] then return end
	local text = fs:GetText()
	if type(text) ~= "string" or (issecretvalue and issecretvalue(text)) or not text:find("|cffffd200", 1, true) then return end
	coded[fs] = true
	local busy = false
	local function put()
		if busy then return end
		local now = fs:GetText()
		if type(now) ~= "string" or (issecretvalue and issecretvalue(now)) or not now:find("|cffffd200", 1, true) then return end
		local code = Code(now:find("|cff888888", 1, true) and "VALUE" or "LABEL")
		if not code then return end
		busy = true
		fs:SetText((now:gsub("|cffffd200", code)))
		busy = false
	end
	ns.HookOnce(fs, "SetText", put, key, nil, "kerzo")
	put()
end

-- Its gold + / - beside a heading: the text ink, again after each of its tints (gray, shut, stays).
local tinted = setmetatable({}, { __mode = "k" })
function LIB.GoldArt(tex, key, ink)
	if tinted[tex] or not tex.GetVertexColor then return end
	local r, g, b = tex:GetVertexColor()
	if not Golden(r, g, b) then return end
	tinted[tex] = true
	local busy = false
	local function paint(_, r2, g2, b2)
		if busy or not Golden(r2, g2, b2) then return end
		local c = ns.Colors()[ink or "TEXT"]
		if not c then return end
		busy = true
		tex:SetDesaturated(true)
		tex:SetVertexColor(c[1], c[2], c[3], 1)
		busy = false
	end
	ns.HookOnce(tex, "SetVertexColor", paint, key, nil, "kerzo")
	paint(tex, r, g, b)
end

-- The line under a heading: three textures it colors again (bright under the mouse) through the
-- line's own SetRuleColor.
local function FadedRule(f, key)
	local function paint()
		for _, r in ipairs({ f:GetRegions() }) do
			if IsTexture(r) then
				Quiet(r)
				-- (Clears the fade to nothing it put on the two ends.)
				r:SetVertexColor(1, 1, 1, 1)
			end
		end
	end
	ns.HookOnce(f, "SetRuleColor", paint, key)
	paint()
end

-- The arrow beside a pick-one setting. Its art (an atlas set again on every refresh, or a ground, a
-- picture and a glow of its own) erased, DaylightUI's chevron in its place, faint when there is no
-- other choice that way.
local function Arrow(b, dir, key, Kit)
	if not ns.Once(b) then return end
	for _, r in ipairs({ b:GetRegions() }) do
		if IsTexture(r) then Kit.Erase(r) end
	end
	local chevron = Kit.BareButton(b, dir)
	if not chevron then return end
	local function paint() chevron:SetAlpha(b:IsEnabled() and 1 or 0.35) end
	ns.HookOnce(b, "ActualizarEstadoVisual", paint, key)
	paint()
end

-- A layout card in Kerzo Classic Quest Log's settings (construirBloqueTarjetasLayout): gold edge and
-- name for the one in use, gold edge under the mouse. The one in use in the accent; its little
-- picture is what the layout looks like, and stays.
local function LayoutCard(card, key)
	if ns.Once(card) then
		card:SetBackdrop(FLAT)
		local busy = false
		local function paint()
			if busy or not ns.Enabled(key) then return end
			local kql = _G.KerzosQuestLog
			local cfg = type(kql) == "table" and kql.cfg
			local picked = (type(cfg) == "table" and cfg.EstiloVentana or "dual") == card.estilo
			busy = true
			card:SetBackdropColor(1, 1, 1, 0.04)
			if picked then
				local r, g, b = ns.AccentOf(key)
				card:SetBackdropBorderColor(r, g, b, 1)
			else
				card:SetBackdropBorderColor(1, 1, 1, card:IsMouseOver() and 0.3 or 0.12)
			end
			Ink(card.Etiqueta, picked and "VALUE" or "TEXT")
			busy = false
		end
		ns.HookOnce(card, "SetBackdropBorderColor", paint, key)
		if Usable(card.Etiqueta) then
			inkOf[card.Etiqueta] = "card"
			ns.HookOnce(card.Etiqueta, "SetTextColor", paint, key)
		end
		paint()
	end
end

-- What the walk does before its own look at a frame: true when nothing more is to be done with it.
local function Before(f, name, key, Kit)
	if name == "BtnPrev" or name == "BtnNext" then
		Arrow(f, name == "BtnPrev" and "left" or "right", key, Kit)
		return true
	end
	if f:GetObjectType() == "Button" and Field(f, "estilo") ~= nil and f.SetBackdropBorderColor and Usable(f.Etiqueta) then
		LayoutCard(f, key)
		return true
	end
	-- (The footer's toggles: the gold over one that's on. The Kit dresses the button itself next.)
	local on = Field(f, "_brilloActivo")
	if IsTexture(on) and ns.Once(on) then
		on:SetBlendMode("BLEND")
		ns.FillAccent(on, 0.25, nil, key)
	end
	if f:GetObjectType() == "CheckButton" and IsTexture(Field(f, "_texFondo")) then
		Kit.Check(f)
		Kit.Erase(f._texFondo)
		if IsTexture(Field(f, "_texHigh")) then Kit.Erase(f._texHigh) end
		return true
	end
end

-- Every other frame of a window: its plain pieces (one-pixel edges and rules, flat boxes), its golds.
local function LibraryPiece(f, Kit, key, root)
	local edges = Field(f, "_kilBordes")
	local isFrame = f:GetObjectType() == "Frame"
	if type(edges) == "table" then
		for _, t in pairs(edges) do Quiet(t) end
	end
	if type(Field(f, "SetRuleColor")) == "function" then
		FadedRule(f, key)
		return
	end
	QuietRules(f)
	if f ~= root and isFrame then
		if Boxed(f) then
			if ns.Once(f) then f:SetBackdrop(FLAT) end
			ns.Soften(f, 0.3)
		elseif Usable(f.NineSlice) and IsTexture(f.Bg) then
			Kit.Inset(f)
		end
	end
	-- (A friends list heading: a blue ground and a blue bar before its words.)
	local heading = isFrame and IsTexture(Field(f, "_bg")) and Field(f, "_txt") ~= nil
	if heading then f._bg:SetColorTexture(1, 1, 1, 0.05) end
	-- (A text button's words are the Kit's.)
	local own = f.GetFontString and f:GetFontString()
	for _, r in ipairs({ f:GetRegions() }) do
		local kind = r:GetObjectType()
		if kind == "FontString" and r ~= own then
			LIB.Codes(r, key)
			LIB.Gold(r, key)
		elseif kind == "Texture" then
			local layer = r:GetDrawLayer()
			local wide = r:GetWidth() or 0
			if layer == "BACKGROUND" and isFrame and type(edges) == "table" then
				r:SetColorTexture(1, 1, 1, 0.03)
			elseif wide > 0 and wide <= 4 and ((layer == "OVERLAY" and Boxed(f)) or (heading and layer == "ARTWORK")) then
				ns.FillAccent(r, 1, "VERTICAL", key)
			elseif layer == "ARTWORK" then
				LIB.GoldArt(r, key)
			end
		end
	end
	-- (The pick-one box's own ground and arrow, shown again with each layout.)
	local main = Field(f, "BtnMain")
	if Usable(main) and Usable(Field(f, "BtnPrev")) then
		if IsTexture(main.Background) then Kit.Erase(main.Background) end
		if IsTexture(main.Arrow) then Kit.Erase(main.Arrow) end
	end
end

local LIBRARY_CLICKS = "KerzoQuestExpansion:library"
local function LibraryAgain()
	for f, queue in pairs(libraryWalks) do
		if ns.SafeBool(f:IsVisible()) then queue() end
	end
end
-- (Rows and pages are made, and lists filled again, from a click in the window.)
local function LibraryListen()
	local open
	for f in pairs(libraryWalks) do
		if ns.SafeBool(f:IsVisible()) then open = walkKey[f] end
	end
	ns.Clicks(LIBRARY_CLICKS, open and function() ns.Queue(LIBRARY_CLICKS, LibraryAgain, open) end or nil, open or LIB.Key())
end

-- The plates under a window's backdrop and behind its header and footer. The mascot in the settings'
-- corner is a BACKGROUND texture too, on a level of its own (-5): kept.
local function Plates(f)
	local any = false
	for _, r in ipairs({ f:GetRegions() }) do
		if IsTexture(r) then
			local layer, level = r:GetDrawLayer()
			if layer == "BACKGROUND" and level ~= -5 then
				ns.Kill(r)
				any = true
			end
		end
	end
	return any
end

-- What's in a window or a page of the library's: its bands' grounds off, then the walk.
function LIB.Page(f, Kit, key)
	for _, c in ipairs({ f:GetChildren() }) do
		if Usable(c) and c:GetObjectType() == "Frame" and not SKIP[c] and Field(c, "_kilBordes") == nil
			and not Boxed(c) and not Usable(c.NineSlice) and Plates(c) then
			-- A band: its first gold line is the window's name.
			for _, r in ipairs({ c:GetRegions() }) do
				if r:GetObjectType() == "FontString" and Golden(r:GetTextColor()) then
					LIB.Gold(r, key, "VALUE")
					break
				end
			end
		end
	end
	local title = Field(f, "_titulo")
	if Usable(title) then
		LIB.Gold(title, key, "VALUE")
		Ink(title, "VALUE")
	end
	if not ns.Controls(key) or not ns.Walk then return end
	walkKey[f] = key
	libraryWalks[f] = ns.Walk(Kit, f, {
		skip = SKIP, depth = 16,
		before = function(p, name) return Before(p, name, key, Kit) end,
	}, nil, function(p) LibraryPiece(p, Kit, key, f) end, key)
	ns.ScriptOnce(f, "OnShow", LibraryListen, key)
	ns.ScriptOnce(f, "OnHide", LibraryListen, key)
	LibraryListen()
end

function LIB.Window(f, Kit, key)
	if not Usable(f) or not ns.Once(f) then return end
	if Usable(f.NineSlice) and (Usable(f.Inset) or Usable(f.TitleContainer)) then
		-- (The characters and friends lists: the game's own window template.)
		Kit.Window(f)
	else
		ns.NoBackdrop(f)
		Plates(f)
		ns.Shell(f, { window = true }, key)
		local x = ns.Controls(key) and ns.FindClose(f)
		if Usable(x) and ns.Once(x) then Kit.Close(x) end
	end
	LIB.Page(f, Kit, key)
end

-- The yes / no question (KIL_ConfirmDialog, one for both addons). It holds a secure button (the one
-- that reloads), which makes the whole box protected: only looks here, its controls dressed the
-- Kit's quiet way (no script on its buttons), and none of it begun in a fight.
function LIB.Confirm()
	local d, Kit, key = _G.KIL_ConfirmDialog, ns.Kit, LIB.Key()
	if not Usable(d) or not Kit or not key then return end
	if InCombatLockdown() then
		ns.OutOfCombat(LIB.Confirm, "KerzoLibrary:confirm")
		return
	end
	if not ns.Once(d) then return end
	ns.NoBackdrop(d)
	Kit.Shell(d, "window", { quiet = true })
	Ink(Field(d, "_texto"), "TEXT")
	if ns.Controls(key) then
		for _, k in ipairs({ "BotonAceptar", "BotonAceptarSeguro", "BotonCancelar" }) do
			if Usable(d[k]) then Kit.Button(d[k], d) end
		end
		if Usable(d.CajaTexto) then Kit.EditBox(d.CajaTexto, d) end
	end
	if not ns.PlainText(key) then ns.FontsIn(d, key) end
end

-- ---- Its menus (KIL_ContextMenu_Nivel1, 2...: right clicks, the filter, its pick-one settings) ----

local function MenuRow(b, key, Kit)
	if ns.Once(b) then
		if type(Field(b, "_kilBordes")) == "table" then
			for _, t in pairs(b._kilBordes) do Kit.Erase(t) end
		end
		local wash = Field(b, "_hoverBg")
		-- (Colored, then shown, each time the mouse comes: a row's own scripts are set again on every
		-- opening, so the showing is what's followed.)
		if IsTexture(wash) then ns.HookOnce(wash, "Show", function() ns.FillAccent(wash, 0.18, nil, key) end, key) end
		local arrow = Field(b, "_flecha")
		if IsTexture(arrow) then
			local busy = false
			ns.HookOnce(arrow, "SetVertexColor", function()
				local c = ns.Colors().TEXT
				if busy or not c then return end
				busy = true
				arrow:SetDesaturated(true)
				arrow:SetVertexColor(c[1], c[2], c[3], 1)
				busy = false
			end, key)
			arrow:SetVertexColor(1, 1, 1, 1)
		end
	end
	Quiet(Field(b, "_sep"))
	Quiet(Field(b, "_titleSep"))
	local mark = Field(b, "_ico")
	if IsTexture(mark) and mark:IsShown() and mark:GetAtlas() == "common-icon-checkmark" then
		mark:SetDesaturated(true)
		mark:SetVertexColor(ns.AccentOf(key))
	end
	local fs = Field(b, "_txt")
	if Usable(fs) and Golden(fs:GetTextColor()) then
		-- (Gold words on a row that can be picked: the choice in use, in the settings' menus.)
		if Field(b, "_seleccionable") then fs:SetTextColor(ns.AccentOf(key)) else Ink(fs, "LABEL") end
	end
end

local menus = {}
local function PaintMenu(m)
	local key, Kit = LIB.Key(), ns.Kit
	if not key or not Kit then return end
	-- (It sets its own backdrop again on every opening.)
	m:SetBackdrop(FLAT)
	m:SetBackdropColor(0.06, 0.06, 0.07, 0.97)
	m:SetBackdropBorderColor(1, 1, 1, 0.1)
	local rows = Field(m, "_botones")
	if type(rows) == "table" then
		for _, b in ipairs(rows) do
			if Usable(b) and b:IsShown() then MenuRow(b, key, Kit) end
		end
	end
	if not ns.PlainText(key) then ns.FontsIn(m, key) end
end
local function PaintMenus()
	for m in pairs(menus) do
		if m:IsShown() then ns.Guard(PaintMenu, m) end
	end
end
local function FollowMenu(name)
	local m = _G[name]
	if not Usable(m) or menus[m] or not m.SetBackdrop then return end
	menus[m] = true
	ns.ScriptOnce(m, "OnShow", PaintMenu, LIB.Key(), "kerzo")
	-- (A new one is up before it's filled: painted once it is.)
	if m:IsShown() then ns.Queue("KerzoLibrary:menus", PaintMenus, LIB.Key()) end
end

-- ---- Wiring ----

local SHARED = { "KIL_DialogoCopiar", "KIL_BNetFriendsModal" }
local WINDOWS = { "SettingsModal", "WhatsNewModal", "AboutModal", "AccountProfileModal", "AltsModal" }
local ids = {}   -- pack -> its name in the library

local function Dress(name, key)
	local f, Kit = _G[name], ns.Kit
	if Usable(f) and Kit and ns.Enabled(key) then ns.Guard(LIB.Window, f, Kit, key) end
end
-- After any of its calls that make and show a window: what's there now, in the same frame.
local function DressAll()
	for _, key in ipairs(libKeys) do
		if ns.Enabled(key) then
			for _, w in ipairs(WINDOWS) do Dress("KIL_" .. ids[key] .. "_" .. w, key) end
			for _, name in ipairs(SHARED) do Dress(name, key) end
		end
	end
	LibraryAgain()
end

-- (Once everything is loaded: a newer copy of the library puts its own functions in these tables.)
local hooked = false
local function HookLibrary()
	local key = LIB.Key()
	local stub = _G.LibStub
	if hooked or not key or type(stub) ~= "table" or type(stub.GetLibrary) ~= "function" then return end
	local lib = stub:GetLibrary("KerzoInternalLibrary-1.0", true)
	local ui = type(lib) == "table" and lib.UI
	if type(ui) ~= "table" then return end
	hooked = true
	-- (A part or call this copy doesn't have is passed over; nil would mean a global's hook.)
	local none = {}
	for _, m in ipairs({ "Build", "Open", "Toggle", "OpenSection" }) do ns.HookOnce(ui.Settings or none, m, DressAll, key) end
	for _, m in ipairs({ "Open", "Refresh" }) do
		ns.HookOnce(ui.Alts or none, m, DressAll, key)
		ns.HookOnce(ui.BNetFriends or none, m, DressAll, key)
	end
	ns.HookOnce(ui.About or none, "Open", DressAll, key)
	ns.HookOnce(ui.WhatsNew or none, "Open", DressAll, key)
	ns.HookOnce(ui.Widgets or none, "CreateCopyDialog", DressAll, key)
	if type(ui.Settings) == "table" then
		-- (Its settings put inside another addon's window.)
		ns.HookOnce(ui.Settings, "MountInExternalContainer", function(_, _, host)
			if not Usable(host) or not ns.Kit then return end
			for _, c in ipairs({ host:GetChildren() }) do
				if Usable(c) and c:GetObjectType() == "Frame" and not c:GetName() and ns.Once(c) then
					ns.Guard(LIB.Page, c, ns.Kit, key)
				end
			end
		end, key)
	end
	if type(ui.Widgets) == "table" then
		ns.HookOnce(ui.Widgets, "CreateConfirmDialog", LIB.Confirm, key)
		ns.HookOnce(ui.Widgets, "CreateInfoModal", function(_, addon, name)
			Dress("KIL_" .. tostring(addon or "GEN") .. "_InfoModal_" .. tostring(name or "Default"), key)
		end, key)
	end
	if type(ui.ContextMenu) == "table" then
		for _, m in ipairs({ "Open", "RefreshVisibleTexts" }) do ns.HookOnce(ui.ContextMenu, m, PaintMenus, key) end
	end
	LIB.Confirm()
end

local MENU = "KIL_ContextMenu_"
local started = false
local function StartLibrary()
	if not started then
		started = true
		ns.OnFrameMade(function(_, name)
			if type(name) == "string" and name:sub(1, #MENU) == MENU then FollowMenu(name) end
		end)
		for _, kind in ipairs({ "Nivel", "GridNivel", "Cal" }) do
			for level = 1, 6 do FollowMenu(MENU .. kind .. level) end
		end
	end
	HookLibrary()
end

-- key: the pack; id: the addon's name in the library ("KQE", "KCQL"); page: what its page in the
-- game's Settings window is called.
function ns.KerzoLibrary(key, id, page)
	if ids[key] then return end
	ids[key] = id
	libKeys[#libKeys + 1] = key
	local function dress(f, Kit) LIB.Window(f, Kit, key) end
	for _, w in ipairs(WINDOWS) do ns.Watch(key, "KIL_" .. id .. "_" .. w, dress) end
	for _, name in ipairs(SHARED) do ns.Watch(key, name, dress) end
	-- Its page there has no name of its own to wait for: looked for while that window is up.
	ns.Watch(key, function()
		local panel = _G.SettingsPanel
		if not Usable(panel) or not panel:IsShown() or not _G["KIL_" .. id .. "_SettingsModal"]
			or not ns.Enabled("BlizzardSettings") then return nil end
		local canvas = type(panel.Container) == "table" and panel.Container.SettingsCanvas
		if not Usable(canvas) then return nil end
		for _, c in ipairs({ canvas:GetChildren() }) do
			if Usable(c) and c.name == page and c:IsShown() and not c:GetName() then return c end
		end
	end, function(f, Kit) if ns.Once(f) then LIB.Page(f, Kit, key) end end)
	-- (A watch's first look comes after login, whichever of the two packs runs when.)
	ns.Watch(key, "UIParent", StartLibrary)
end

-- ---------------------------------------------------------------------------------------------
-- Settings page (standalone only)
-- ---------------------------------------------------------------------------------------------

-- Its checkbox rows: a Button with three textures (box, glow, check) and two strings.
local function CheckRow(row, Kit)
	if not ns.Once(row) then return end
	local box, glow, mark
	for _, r in ipairs({ row:GetRegions() }) do
		if IsTexture(r) then
			local layer = r:GetDrawLayer()
			if layer == "BACKGROUND" then box = r
			elseif layer == "BORDER" then glow = r
			elseif layer == "ARTWORK" then mark = r end
		end
	end
	if not (box and mark) then return end
	-- Out of sight but kept: the row shows and hides its check itself.
	box:SetAlpha(0)
	mark:SetAlpha(0)
	if glow then glow:SetAlpha(0) end
	local holder = CreateFrame("Frame", nil, row)
	holder:SetSize(16, 16)
	holder:SetPoint("CENTER", box, "CENTER", 0, 0)
	holder:EnableMouse(false)
	local shell = Kit.Shell(holder, "input")
	local fill = holder:CreateTexture(nil, "OVERLAY")
	fill:SetSize(8, 8)
	fill:SetPoint("CENTER")
	local function paint()
		ns.FillAccent(fill, 1, nil, KEY)
		fill:SetShown(mark:IsShown())
	end
	ns.HookOnce(mark, "Show", paint, KEY)
	ns.HookOnce(mark, "Hide", paint, KEY)
	paint()
	Ink(row.labelTitulo, "LABEL")
	Ink(row.labelDesc, "TEXT")
	ns.ScriptOnce(row, "OnEnter", function()
		if not ns.Enabled(KEY) then return end
		Ink(row.labelTitulo, "VALUE")
		Kit.Paint(shell, Kit.ROW_HOVER)
	end, KEY)
	ns.ScriptOnce(row, "OnLeave", function()
		if not ns.Enabled(KEY) then return end
		Ink(row.labelTitulo, "LABEL")
		Kit.Paint(shell, nil)
	end, KEY)
	ns.ScriptOnce(row, "OnShow", paint, KEY)
end

local function Heading(h)
	if not ns.Once(h) then return end
	Ink(h.etiqueta, "LABEL")
	QuietRules(h)
	for _, r in ipairs({ h:GetRegions() }) do
		if IsTexture(r) then Quiet(r) end
	end
end

local function PlainTitle(panel)
	local t = panel.Titulo
	if not Usable(t) then return end
	local text = t:GetText()
	if type(text) == "string" and text:find("|cff", 1, true) then
		local off = ns.Colors().OFF
		local dim = off and string.format("|cff%02x%02x%02x", off[1] * 255, off[2] * 255, off[3] * 255) or ""
		text = text:gsub("|cffffd200(.-)|r", "%1"):gsub("|cff888888", dim)
		t:SetText(text)
	end
	Ink(t, "VALUE")
end

local function SettingsTexts(panel, Kit)
	if not ns.Enabled(KEY) then return end
	PlainTitle(panel)
	Ink(panel.Subtitulo, "TEXT")
	Ink(panel.EtiquetaModoTooltip, "LABEL")
	Ink(panel.DescModoTooltip, "TEXT")
	-- (2.1.0's language row: its gold label and warm gray line.)
	Ink(panel.EtiquetaIdioma, "LABEL")
	Ink(panel.DescIdioma, "TEXT")
	local content = panel.Contenido
	if not Usable(content) then return end
	for _, c in ipairs({ content:GetChildren() }) do
		if Usable(c) then
			if c.claveVar ~= nil and c.labelTitulo then
				CheckRow(c, Kit)
			elseif c.claveTexto ~= nil and c.etiqueta then
				Heading(c)
			else
				-- The tints button's holder row and the dropdown's.
				for _, cc in ipairs({ c:GetChildren() }) do
					if Usable(cc) and cc.claveVar ~= nil and cc.labelTitulo then CheckRow(cc, Kit) end
				end
			end
		end
	end
end

local function Settings(panel, Kit)
	if not ns.Once(panel) then return end
	Quiet(panel.LineaSeparadoraCabecera)
	if ns.Controls(KEY) then
		-- (2.1.0 added the Expansion Summary button beside the tints one, and the language dropdown.)
		for _, b in ipairs({ panel.BotonConfigTinte, panel.BotonResumenExp }) do
			if Usable(b) then Kit.Button(b) end
		end
		for _, d in ipairs({ panel.DropdownModoTooltip, panel.DropdownIdioma }) do
			if ns.OldDropdown and Usable(d) then ns.OldDropdown(d) end
		end
		local bar = _G.KQEPanelAjustesScrollScrollBar
		if Usable(bar) then Kit.ScrollBar(bar) end
	end
	SettingsTexts(panel, Kit)
	TextLook(panel)
	-- Its texts (title included) are set again on every show and language change.
	for _, m in ipairs({ "ActualizarTextosLocalizados", "Refrescar" }) do
		if type(panel[m]) == "function" then
			ns.HookOnce(panel, m, function() SettingsTexts(panel, Kit) end, KEY)
		end
	end
	ns.ScriptOnce(panel, "OnShow", function() SettingsTexts(panel, Kit) end, KEY)
end

-- Its windows are made, shown and filled in one call: dressed right after it (no undressed first
-- frames), through its public API, the way Kerzo Classic Quest Log opens them. The watches stay for
-- the settings page's own Tints and Expansion Summary buttons and its /kqe command, which go round
-- the API.
local function OnOpen(name, fn)
	return function()
		local f, Kit = _G[name], ns.Kit
		if Usable(f) and Kit and ns.Enabled(KEY) then ns.Guard(fn, f, Kit) end
	end
end

ns.Pack(KEY, "Kerzo Quest Expansion", function()
	local api = _G.KerzoQuestExpansion
	if type(api) == "table" then
		for _, m in ipairs({ "AbrirVentanaResumen", "OpenOverviewWindow" }) do
			if type(api[m]) == "function" then ns.HookOnce(api, m, OnOpen("KQEVentanaResumen", Summary), KEY) end
		end
		for _, m in ipairs({ "AbrirVentanaTintes", "OpenTintWindow" }) do
			if type(api[m]) == "function" then ns.HookOnce(api, m, OnOpen("KQEVentanaTintes", Tints), KEY) end
		end
	end
	ns.Watch(KEY, "KQEVentanaResumen", Summary)
	ns.Watch(KEY, "KQEVentanaTintes", Tints)
	-- (Opened by a local function of the summary's: no call of its own to follow.)
	ns.Watch(KEY, "KQEVentanaUrlWowhead", WowheadLink)
	ns.KerzoLibrary(KEY, "KQE", "Kerzo Quest Expansion")
	-- Filled at login only when it runs on its own; empty (and never shown) as a library.
	ns.Watch(KEY, function()
		local p = _G.KQEPanelAjustesBlizzard
		return Usable(p) and Usable(p.BotonConfigTinte) and p or nil
	end, Settings)
end, { window = true, controls = true, text = true, shadow = true })
