-- UnrealWorld (checked against UnrealWorld 1.1.2a, UnrealWorldAPI version 4). Its code is MIT; its
-- map art (tiles, name pictures, markers, fog, caves, the room and guild pictures, its logos and
-- tab pictures) is the author's and is left exactly as it is drawn. Only UnrealWorld's own
-- window chrome and controls are dressed.
-- How it draws: every window and control comes from its private helpers (Ui.lua ns.U, out of
-- reach), each painted by a local Paint() that sets colors again on hover, enable, sync and tab
-- pick (Ui.lua:613-631, 690-697, 721-722, 777-789; Options.lua:93-106). So its pieces are found by
-- what they are (the fields its helpers leave on them: b.label / b.setText for a button, b.sign,
-- b.edge, f.slider, s.uwWhole, s.setInner, f.toggle, row.hover / row.found, f.edge for a panel,
-- f.bar for a title bar; since 1.1.2 its grounds and edges are rounded pieces of its isle_*.blp
-- pictures, Ui.lua Nine :263-297, told by their file) and the colors it sets again are followed:
-- the font string's, texture's or line's own setter is hooked and its palette (Ui.lua:163-168, in
-- its warm or black look, UnrealWorldAPI.Theme().look) turned into Daylight UI's as it is set.
-- Its looks: warm and black are dressed; "Like the game" (forever, BETA since 1.1.2: the game's own
-- pictures, Native.lua) is left exactly as it draws it. A look is taken with no reload since 1.1.2
-- (U.TakeLook, Ui.lua:127-143): its windows are made anew under the same names and dressed again,
-- and the map's frame drawn anew is looked over again as the map opens.
--   * Its windows on the screen (UnrealWorldSettings, UnrealWorldChangelog, UnrealWorldMarks and
--     its professions menu, UnrealWorldRoom, UnrealWorldRoomAsk, UnrealWorldGuildAsk,
--     UnrealWorldAbandon, the Gamepad UI's UnrealWorldPadQuests and, since 1.1.3c, its Questie
--     menu UnrealWorldQuestieMenu, PadQuestie.lua:199-222): its brown ground, edge and
--     corners off, Daylight UI's window shell on; the title bar's warm fade off, its rule a
--     hairline, the X Daylight UI's (its red box off).
--   * Text buttons (main, ghost, danger) and the dropdowns: Daylight UI's button look (Kit.Button),
--     its rounded box off, its words' gold and cream in Daylight UI's inks (danger's red kept); a
--     dropdown's list (made on its first opening, Ui.lua:1081-1115) wears the shell as it opens,
--     its rows' hover a quiet wash, the picked one in the value ink.
--   * Square icon buttons: the button look; bare icons and every sign (signs.blp) in Daylight UI's
--     inks, the check mark in the accent.
--   * Checkboxes: a neutral well, the edge a neutral line, the accent on hover.
--   * Sliders and the zoom ranges: the track neutral, the fill and the range in the accent (its
--     blue "master" ones kept blue, a switched-off range kept dim), the thumb in the text ink.
--   * Scroll bars (U.Scroll, a Slider of its own): a quiet track, the thumb in the text ink. Its
--     own wheel (the scroll frame), thumb drag and track click (the client's Slider) stay.
--   * Rows: the warm hover a neutral wash, the search hit in the accent wash; the settings rail's
--     picked tab in the accent (its wash and bar), its words value / label ink.
--   * Edges it lights (a picked card, a focused box, the room code boxes): the accent; at rest a
--     neutral line; a red one (a wrong code) kept.
--   * Its tooltips (UnrealWorldExitTip, PoiTip, ShipTip, GuildTip, QuestTip, PadTip, PadMarkTip):
--     Daylight UI's tooltip look, as they are made.
-- On the world map: UnrealWorld's Guard.lua hides (about every 0.3 s while the map is open) any
-- drawn frame of 48 px or more that another addon puts directly under WorldMapFrame, its
-- BorderFrame or the ScrollContainer (Guard.lua:2-6). So nothing is made there: only colors and
-- textures on UnrealWorld's own frames, and no Show / Hide / size scripts hooked under the map
-- (gamepad taint). Found as the map opens (the game's EventRegistry "WorldMapOnShow",
-- Blizzard_WorldMap.lua:402, a frame later):
--   * its frame round the map (Window.lua Backing / TitleArt / FootArt, :25-32, 100-116): the
--     ground in Daylight UI's window color, the title strip and the coordinates strip too, their
--     bronze rules hairlines, the title in the value ink;
--   * the resize grip's strokes (Window.lua:906-935): text ink, the accent under the mouse;
--   * the "Show me" pill (Nav.lua:976-1037): its words in the value ink, its edge neutral and the
--     accent under the mouse, its pulse in the accent;
--   * the Gamepad UI's guild menu on the map (UnrealWorldGuildPadMenu): colors only, as above.
-- The Gamepad UI's own map window (UnrealWorldPadBack, on the screen) is dressed like the map's
-- frame, its two buttons in the button look; its quest box (UnrealWorldPadQuest) edged in the
-- accent. Left as UnrealWorld draws them: its map and everything on it, its round map buttons (the
-- settings gear, icons, rooms, route, search: U.MapButton), the "NEW" and "BETA" badges, the
-- parchment of the Gamepad UI's quest page, the gamepad focus frame (unnamed, made inside Pad.lua;
-- with its key hint in PadSettings.lua since 1.1.3c),
-- and the windows new in 1.1.2: the look picker (UnrealWorldLookPick: it shows each look as it
-- draws), the search over the map (UnrealWorldSearch), the route panel and the map filter menu
-- (UnrealWorldMapFilter).
-- Fast path: each window by name as it's made (the frame-made look, Core.lua) and again on each
-- show (its OnShow, then once more a frame later for what it fills after showing: What's new's
-- lines); a page of the settings made later (a tab picked, /uwf) through the frame-made look
-- (a frame made on the window) and the rail tab's own click; a room's rows as they're made (by
-- name). Its slash commands aren't hooked (owner decision 2026-12-08). No polling: nothing runs
-- while nothing is opened.
local _, ns = ...
if not ns.ok then return end

local KEY = "UnrealWorld"
ns.Target(KEY, "UnrealWorld", { window = true, controls = true, text = true, shadow = true, colors = true })

local Usable = ns.Usable
local busy = false
local WHITE = "Interface\\Buttons\\WHITE8X8"
local PATH = "Interface\\AddOns\\UnrealWorld\\Ui\\"

local function Api()
	local a = rawget(_G, "UnrealWorldAPI")
	if type(a) == "table" and type(a.version) == "number" and a.version >= 2 and type(a.Theme) == "function" then return a end
end

local function Ink(name)
	local c = ns.Colors()[name]
	if type(c) ~= "table" then return 1, 1, 1 end
	return c[1], c[2], c[3]
end

local function Colored() return ns.Look(KEY, "daylightColors") ~= false end

-- ---------------------------------------------------------------------------------------------
-- Its palette, in the look it runs in this session
-- ---------------------------------------------------------------------------------------------

local function Raw(hex)
	return tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255
end

-- Its black look swaps some colors outright (Ui.lua BLACK, :11-21; only the ones matched here) and
-- turns the other warm ones gray (Ui.lua Tone, :36-42: red over blue and little color in it); its
-- colors are made through that (Ui.lua Hex / InLook, :46-63).
local BLACK = { f1e6cf = "dcdcdc", ["3a2f20"] = "2a2a2a", d8b063 = "c9a24f", ffd200 = "e6be32" }
local function Toned(hex, look)
	if look == "black" and BLACK[hex] then return Raw(BLACK[hex]) end
	local r, g, b = Raw(hex)
	if look == "black" and r >= b and math.max(r, g, b) - math.min(r, g, b) < 0.4 then
		local y = 0.299 * r + 0.587 * g + 0.114 * b
		return y, y, y
	end
	return r, g, b
end

-- Text: gold (names, headings, a picked row) the value ink, its cream the text ink, its tans the
-- label ink, its gray off. (Ui.lua C, :163-168: gold ffd36b, gold2 c99a45, ink f1e6cf, dim b4a587,
-- mute 8d8069; the main button's hover words fff0c4, :585; the map's title in its black look
-- ffd200, U.MAP_SIGN, Window.lua:176-180.)
local TEXT_HEX = { ffd36b = "VALUE", fff0c4 = "VALUE", c99a45 = "LABEL", f1e6cf = "TEXT", b4a587 = "LABEL",
	["8d8069"] = "OFF", ffd200 = "VALUE" }
-- Signs (its white glyphs, tinted): gold in the text ink, tans the label ink; the slider and zoom
-- thumbs (Ui.lua:758, 932) too. (e8b07a / fff0c8: the X before 1.1.2.)
local SIGN_HEX = { ffd36b = "TEXT", c99a45 = "LABEL", f1e6cf = "TEXT", b4a587 = "LABEL", ["8d8069"] = "OFF",
	e8b07a = "LABEL", fff0c8 = "VALUE", ffe19a = "VALUE", d6b06a = "LABEL", ffe6a3 = "VALUE", d9b878 = "LABEL",
	["7a6a50"] = "OFF" }
-- Edges it lights: the accent (gold, gold2; a focused box's d8b063, U.PILL.hi, Ui.lua:392).
local LIT_HEX = { "ffd36b", "c99a45", "d8b063" }
-- Colors that mean something: kept (bad, red, ok, blue, warn, beta).
local KEEP_HEX = { "ff6f5f", "ff9b80", "5fd36f", "8fe0ff", "ffcc33", "ff9933", "c8f0ff", "e4f8ff" }
-- The zoom range: switched off (3a2f20) and its blue looks (Ui.lua:925-927) kept.
local ZOOM_KEEP_HEX = { "3a2f20", "8fe0ff", "4b95b8" }

-- Its look (warm, black or forever: Ui.lua U.LOOKS, :70), switched with no reload since 1.1.2
-- (U.TakeLook, :127-143: its windows made again, the map's frame drawn again). Read as a window or
-- the map opens, through its public UnrealWorldAPI.Theme().look.
local palette
local look = "warm"
local function ReadLook()
	local api = Api()
	local ok, theme = pcall(api and api.Theme or error)
	local now = ok and type(theme) == "table" and theme.look or "warm"
	if now ~= look then
		look = now
		palette = nil
	end
	return look
end
-- "Like the game" (forever): drawn with the game's own pictures (Native.lua), left as it draws it.
local function GameArt() return ReadLook() == "forever" end

local function Palette()
	if palette then return palette end
	local function list(map)
		local out = {}
		for hex, name in pairs(map) do
			local r, g, b = Toned(hex, look)
			out[#out + 1] = { r, g, b, name }
		end
		return out
	end
	local function set(hexes)
		local m = {}
		for _, hex in ipairs(hexes) do m[hex] = true end
		return list(m)
	end
	palette = { text = list(TEXT_HEX), sign = list(SIGN_HEX), lit = set(LIT_HEX), keep = set(KEEP_HEX),
		zoomKeep = set(ZOOM_KEEP_HEX) }
	-- Colors set as they are, not through its look: the game's gold (GameFontNormal, the "Show me"
	-- words, Nav.lua:1035), white (a sign under the mouse, Ui.lua:573), a wrong room code's edge
	-- (Room.lua:526).
	palette.text[#palette.text + 1] = { 1, 0.82, 0, "VALUE" }
	palette.sign[#palette.sign + 1] = { 1, 1, 1, "VALUE" }
	palette.keep[#palette.keep + 1] = { 0.64, 0.23, 0.165, true }
	return palette
end

local function Match(list, r, g, b)
	if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then return nil end
	for i = 1, #list do
		local e = list[i]
		if math.abs(e[1] - r) < 0.012 and math.abs(e[2] - g) < 0.012 and math.abs(e[3] - b) < 0.012 then return e[4] end
	end
	return nil
end

-- What is painted in the accent, painted again when the look changes.
local accented = setmetatable({}, { __mode = "k" })   -- region -> fn(region)
local function Accent(region, fn)
	accented[region] = fn
	busy = true
	fn(region)
	busy = false
end
ns.me.On("StyleChanged", function()
	if not ns.Enabled(KEY) then return end
	busy = true
	for region, fn in pairs(accented) do pcall(fn, region) end
	busy = false
end)

-- ---------------------------------------------------------------------------------------------
-- Followed setters
-- ---------------------------------------------------------------------------------------------

local function Hex(r, g, b)
	return ("%02x%02x%02x"):format(math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
end
-- Its color codes inside text (a version title, a zone's levels, a quest's name).
local CODES = { b4a587 = "LABEL", b8a27a = "LABEL", ffd100 = "VALUE", ffd36b = "VALUE", f1e6cf = "TEXT",
	["8d8069"] = "OFF", c99a45 = "LABEL" }
local function Recode(a, hex)
	local name = CODES[string.lower(hex)]
	if not name then return nil end
	return "|c" .. a .. Hex(Ink(name))
end

local function InkColor(self, r, g, b, a)
	if busy or not Colored() then return end
	local name = Match(Palette().text, r, g, b)
	if not name then return end
	local nr, ng, nb = Ink(name)
	busy = true
	self:SetTextColor(nr, ng, nb, a)
	busy = false
end

local function InkCodes(self, t)
	if busy or type(t) ~= "string" or not string.find(t, "|c", 1, true) or not Colored() then return end
	local new = string.gsub(t, "|c(%x%x)(%x%x%x%x%x%x)", Recode)
	if new ~= t then
		busy = true
		self:SetText(new)
		busy = false
	end
end

local inked = setmetatable({}, { __mode = "k" })
-- colorOnly: its color followed, not its text (strings under the map, set on every map change).
local function InkText(fs, colorOnly)
	if inked[fs] or not Usable(fs) or not fs.SetTextColor then return end
	inked[fs] = true
	ns.HookOnce(fs, "SetTextColor", InkColor, KEY)
	InkColor(fs, fs:GetTextColor())
	if colorOnly then return end
	ns.HookOnce(fs, "SetText", InkCodes, KEY)
	InkCodes(fs, fs:GetText())
end

local accentSign = setmetatable({}, { __mode = "k" })
local function SignColor(self, r, g, b, a)
	if busy or type(r) ~= "number" then return end
	if accentSign[self] then
		busy = true
		local ar, ag, ab = ns.AccentOf(KEY)
		self:SetVertexColor(ar, ag, ab, a or 1)
		busy = false
		return
	end
	if not Colored() then return end
	local name = Match(Palette().sign, r, g, b)
	if not name then return end
	local nr, ng, nb = Ink(name)
	busy = true
	self:SetVertexColor(nr, ng, nb, a)
	busy = false
end

local signed = setmetatable({}, { __mode = "k" })
local function Sign(t, accent)
	if accent then
		accentSign[t] = true
		accented[t] = function(tex) local ar, ag, ab = ns.AccentOf(KEY) tex:SetVertexColor(ar, ag, ab, 1) end
	end
	if signed[t] then return end
	signed[t] = true
	ns.HookOnce(t, "SetVertexColor", SignColor, KEY)
	SignColor(t, t:GetVertexColor())
end

-- An edge it sets again (U.Edge's e.set): lit = the accent, a color that means something kept,
-- the rest a neutral line.
local function EdgeColor(self, r, g, b)
	if busy or type(r) ~= "number" then return end
	local p = Palette()
	busy = true
	if Match(p.lit, r, g, b) then
		local ar, ag, ab = ns.AccentOf(KEY)
		self:SetColorTexture(ar, ag, ab, 1)
		accented[self] = function(tex) local cr, cg, cb = ns.AccentOf(KEY) tex:SetColorTexture(cr, cg, cb, 1) end
	elseif not Match(p.keep, r, g, b) then
		self:SetColorTexture(1, 1, 1, 0.12)
		accented[self] = nil
	end
	busy = false
end

local edged = setmetatable({}, { __mode = "k" })
local function Edge(t)
	if edged[t] then return end
	edged[t] = true
	ns.HookOnce(t, "SetColorTexture", EdgeColor, KEY)
	-- (What it was set to before is out of reach: at rest until UnrealWorld sets it again.)
	EdgeColor(t, 0, 0, 0)
end

-- A rounded edge (since 1.1.2: Ui.lua Nine, :263-297, nine pieces of its isle_edge or isle_box_edge
-- picture, tinted by SetVertexColor and tinted again on hover and focus, U.Skin / U.Isle, :299-343):
-- the picture kept, its tint as EdgeColor's.
local function EdgePieceColor(self, r, g, b)
	if busy or type(r) ~= "number" then return end
	local p = Palette()
	busy = true
	if Match(p.lit, r, g, b) then
		local ar, ag, ab = ns.AccentOf(KEY)
		self:SetVertexColor(ar, ag, ab, 1)
		accented[self] = function(tex) local cr, cg, cb = ns.AccentOf(KEY) tex:SetVertexColor(cr, cg, cb, 1) end
	elseif not Match(p.keep, r, g, b) then
		self:SetVertexColor(1, 1, 1, 0.12)
		accented[self] = nil
	end
	busy = false
end

local function EdgePiece(t)
	if edged[t] then return end
	edged[t] = true
	ns.HookOnce(t, "SetVertexColor", EdgePieceColor, KEY)
	EdgePieceColor(t, t:GetVertexColor())
end

-- The zoom range (U.Zoom's run and mix, Ui.lua:899-904): its gold in the accent, alphas kept.
local function ZoomGradient(self, orient, from, to)
	if busy or type(from) ~= "table" or type(to) ~= "table" then return end
	local r, g, b = from.r, from.g, from.b
	if Match(Palette().zoomKeep, r, g, b) then accented[self] = nil return end
	local a1, a2 = from.a or 1, to.a or 1
	Accent(self, function(tex)
		local ar, ag, ab = ns.AccentOf(KEY)
		tex:SetGradient(orient or "HORIZONTAL", CreateColor(ar, ag, ab, a1), CreateColor(ar, ag, ab, a2))
	end)
end

-- ---------------------------------------------------------------------------------------------
-- What a texture is
-- ---------------------------------------------------------------------------------------------

local FILES
local function FileKind(tex)
	if not FILES then
		FILES = ns.FileIDs({
			[PATH .. "signs.blp"] = "sign", [WHITE] = "white",
			-- Its rounded grounds and edges (since 1.1.2, Ui.lua:263): its own drawing, not pictures.
			[PATH .. "isle_fill.blp"] = "isle", [PATH .. "isle_edge.blp"] = "isle", [PATH .. "isle_shadow.blp"] = "isle",
			[PATH .. "isle_box_fill.blp"] = "isle", [PATH .. "isle_box_red.blp"] = "isle", [PATH .. "isle_box_edge.blp"] = "isle",
			["Interface\\Buttons\\UI-OptionsButton"] = "gear", ["Interface\\Minimap\\MiniMap-TrackingBorder"] = "ring",
			["Interface\\Minimap\\UI-Minimap-Background"] = "ground", ["Interface\\Minimap\\MinimapArrow"] = "arrow",
		})
	end
	local ok, file = pcall(tex.GetTexture, tex)
	if not ok or file == nil then return nil end
	if type(file) == "string" then file = string.lower(file) end
	return FILES[file]
end

local function Atlas(tex)
	if not tex.GetAtlas then return nil end
	local ok, a = pcall(tex.GetAtlas, tex)
	return ok and type(a) == "string" and a or nil
end

-- A flat color (U.Fill: SetColorTexture) or its white gradient ground (U.Grad): no atlas, not one
-- of the files it draws pictures with here. (What GetTexture answers for a color texture isn't
-- relied on: the rules that use this also ask for the layer and a 1 px edge, or the spot its
-- helper puts the piece in, where its pictures never are.)
local PICTURES = { sign = true, gear = true, ring = true, ground = true, arrow = true }
local function Fill(tex)
	if Atlas(tex) then return false end
	return not PICTURES[FileKind(tex) or ""]
end

local function Thin(tex)
	local w, h = tex:GetWidth() or 0, tex:GetHeight() or 0
	return (h > 0 and h <= 1.5) or (w > 0 and w <= 1.5)
end

local function Layer(tex)
	local layer, sub = tex:GetDrawLayer()
	return layer, tonumber(sub) or 0
end

local function IsTexture(r) return Usable(r) and r:GetObjectType() == "Texture" end
local function IsIsle(r) return FileKind(r) == "isle" end

local done = setmetatable({}, { __mode = "k" })   -- region or frame -> dressed
local skip = setmetatable({}, { __mode = "k" })   -- Daylight UI's own frames inside its windows

local function Kill(t)
	done[t] = true
	ns.Kill(t)
end

local function Hairline(t, a)
	done[t] = true
	t:SetColorTexture(1, 1, 1, a or 0.08)
	t:SetVertexColor(1, 1, 1, 1)
end

-- What a frame holds now, to tell Daylight UI's pieces (put on it next) from its own.
local function Held(f)
	local had = {}
	for _, r in ipairs({ f:GetRegions() }) do had[r] = true end
	return had
end
-- The regions put on a frame since Held: Daylight UI's, left out of the walk.
local function MarkNew(f, had)
	for _, r in ipairs({ f:GetRegions() }) do
		if not had[r] then done[r] = true end
	end
end

-- Daylight UI's shell on a window, and the frame it is drawn in kept out of the walk.
local function Shell(f, opts)
	local before = {}
	for _, c in ipairs({ f:GetChildren() }) do before[c] = true end
	ns.Shell(f, opts or { window = true }, KEY)
	for _, c in ipairs({ f:GetChildren() }) do
		if not before[c] then skip[c] = true end
	end
end

local function Controls(ctx) return not ctx.quiet and ns.Controls(KEY) and ns.Kit ~= nil end

-- ---------------------------------------------------------------------------------------------
-- Its pieces
-- ---------------------------------------------------------------------------------------------

-- U.Panel (Ui.lua:1356-1388): its ground (BACKGROUND -8; before 1.1.2 a solid and a gradient), an
-- edge frame above it (its edge, gold corners).
local function Panel(f, ctx)
	local e = rawget(f, "edge")
	for _, r in ipairs({ f:GetRegions() }) do
		if IsTexture(r) and not done[r] then
			local layer, sub = Layer(r)
			if layer == "BACKGROUND" and (sub == -8 or sub == -7) and Fill(r) then
				if ctx.quiet and sub == -8 then
					done[r] = true
					ns.PaintBack(r, 0.97)
				else
					Kill(r)
				end
			end
		end
	end
	done[e] = true
	for _, r in ipairs({ e:GetRegions() }) do
		if IsTexture(r) and not done[r] then
			if ctx.quiet and Thin(r) then Hairline(r, 0.12) else Kill(r) end
		end
	end
	if not ctx.quiet then Shell(f) end
end

-- U.TitleBar (Ui.lua:1423-1451).
local function TitleBar(bar, ctx)
	done[bar] = true
	for _, r in ipairs({ bar:GetRegions() }) do
		if IsTexture(r) and not done[r] and Fill(r) then
			local layer = Layer(r)
			if layer == "BACKGROUND" then Kill(r) elseif Thin(r) then Hairline(r) end
		end
	end
	local x = rawget(bar, "x")
	if Usable(x) and Controls(ctx) then
		done[x] = true
		-- (Since 1.1.2 its X is drawn by U.PlainButtonSkin, Ui.lua:521-551: a red rounded box in a
		-- frame of its own inside the button, a highlight edge and the cross; all off for Daylight UI's.)
		for _, r in ipairs({ x:GetRegions() }) do
			if IsTexture(r) then Kill(r) end
		end
		for _, c in ipairs({ x:GetChildren() }) do
			done[c] = true
			for _, r in ipairs({ c:GetRegions() }) do
				if IsTexture(r) then Kill(r) end
			end
		end
		local had = Held(x)
		ns.Kit.Close(x)
		MarkNew(x, had)
	end
end

-- Its art on a button (ground, edges; since 1.1.2 a rounded box, U.Skin, Ui.lua:337-343) off, for
-- Daylight UI's button look.
local function Bare(b)
	for _, r in ipairs({ b:GetRegions() }) do
		if IsTexture(r) and not done[r] and Fill(r) then
			local layer = Layer(r)
			if layer == "BACKGROUND" or (layer == "BORDER" and (Thin(r) or IsIsle(r))) then Kill(r) end
		end
	end
end

-- U.Drop's list, made on its first opening (Ui.lua:1081-1087), parented to the settings window.
local Walk, Dress
local function DropList(f, ctx)
	local ok, pop = pcall(f.pop)
	if not ok or not Usable(pop) then return end
	if not done[pop] then
		done[pop] = true
		Bare(pop)
		if not ctx.quiet then Shell(pop, {}) end
	end
	Walk(pop, ctx, 1)
end

-- U.Button (Ui.lua:589-673) and U.Drop (:1060-1121).
local function Button(b, ctx)
	done[b] = true
	if Controls(ctx) then
		Bare(b)
		local had = Held(b)
		ns.Kit.Button(b)
		MarkNew(b, had)
	end
	if type(rawget(b, "toggle")) == "function" and type(rawget(b, "pop")) == "function" then
		-- (Called as f.toggle(), with nothing: the dropdown is this one.)
		local list = { root = ctx.root, quiet = ctx.quiet }
		ns.HookOnce(b, "toggle", function() DropList(b, list) end, KEY)
	end
end

-- U.IconButton (Ui.lua:675-702); the title bar's X is TitleBar's.
local function IconButton(b, ctx)
	done[b] = true
	if type(rawget(b, "edge")) == "table" and Controls(ctx) then
		Bare(b)
		local had = Held(b)
		ns.Kit.Button(b)
		MarkNew(b, had)
	end
	Sign(b.sign)
end

-- U.Check (Ui.lua:704-729).
local function Check(b)
	done[b] = true
	for _, r in ipairs({ b:GetRegions() }) do
		if IsTexture(r) and not done[r] then
			local layer = Layer(r)
			if FileKind(r) == "sign" then
				done[r] = true
				Sign(r, true)
			elseif layer == "BACKGROUND" and IsIsle(r) then
				done[r] = true
				r:SetVertexColor(0, 0, 0, 0.35)
			elseif layer == "BORDER" and IsIsle(r) then
				done[r] = true
				EdgePiece(r)
			elseif layer == "BACKGROUND" and Fill(r) then
				done[r] = true
				r:SetColorTexture(0, 0, 0, 0.35)
				r:SetVertexColor(1, 1, 1, 1)
			elseif layer == "BORDER" and Thin(r) and Fill(r) then
				done[r] = true
				Edge(r)
			end
		end
	end
end

-- U.Slider (Ui.lua:731-836): a track frame beside the Slider.
local function Slider(f)
	done[f] = true
	local val = rawget(f, "val")
	local tone = "gold"
	if Usable(val) then
		local r, g, b = val:GetTextColor()
		local hit = Match(Palette().keep, r, g, b)
		if hit then tone = "blue" elseif Match(Palette().text, r, g, b) == "LABEL" then tone = "small" end
	end
	for _, track in ipairs({ f:GetChildren() }) do
		if track ~= f.slider and track:GetObjectType() == "Frame" then
			done[track] = true
			for _, r in ipairs({ track:GetRegions() }) do
				if IsTexture(r) and not done[r] then
					local layer, sub = Layer(r)
					if layer == "BACKGROUND" then
						done[r] = true
						r:SetColorTexture(1, 1, 1, 0.08)
					elseif layer == "BORDER" then
						Hairline(r, 0.12)
					elseif layer == "ARTWORK" and tone ~= "blue" then
						done[r] = true
						local alpha = sub >= 1 and 0.55 or (tone == "small" and 0.7 or 1)
						Accent(r, function(tex) ns.FillAccent(tex, alpha, "HORIZONTAL", KEY) end)
					elseif layer == "OVERLAY" then
						Hairline(r, 0.3)
					end
				end
			end
		end
	end
	local th = f.slider.GetThumbTexture and f.slider:GetThumbTexture()
	if IsTexture(th) then
		done[th] = true
		Sign(th)
	end
end

-- U.Zoom (Ui.lua:884-994): a Slider drawn on itself.
local function Zoom(s)
	done[s] = true
	local th = s.GetThumbTexture and s:GetThumbTexture()
	for _, r in ipairs({ s:GetRegions() }) do
		if IsTexture(r) and not done[r] and r ~= th then
			local layer = Layer(r)
			if layer == "BACKGROUND" then
				Hairline(r, 0.15)
			elseif layer == "BORDER" then
				done[r] = true
				ns.HookOnce(r, "SetGradient", ZoomGradient, KEY)
			end
		end
	end
	-- (Its range is painted as it's made, before this: told by the thumb's color, which is read
	-- back. The run is set again whenever the range is switched on or off.)
	if IsTexture(th) then
		done[th] = true
		local r, g, b = th:GetVertexColor()
		local p = Palette()
		if not Match(p.zoomKeep, r, g, b) and not Match(p.keep, r, g, b) and Match(p.sign, r, g, b) ~= "OFF" then
			local big = Match(p.sign, r, g, b) == "VALUE"
			local a = big and 1 or 0.34
			for _, t in ipairs({ s:GetRegions() }) do
				if IsTexture(t) and t ~= th and Layer(t) == "BORDER" then
					-- (The run is always shown; the mixed band, Ui.lua:902, only for a mixed range.)
					local a1, a2 = a, a
					if not t:IsShown() then a1, a2 = a * 0.25, a * 0.6 end
					Accent(t, function(tex)
						local ar, ag, ab = ns.AccentOf(KEY)
						tex:SetGradient("HORIZONTAL", CreateColor(ar, ag, ab, a1), CreateColor(ar, ag, ab, a2))
					end)
				end
			end
		end
		Sign(th)
	end
end

-- U.Scroll (Ui.lua:996-1050): its bar is a Slider of its own (uwSkip). Since 1.1.2 the bar is a
-- rounded track (U.Isle) and its thumb rounded pieces (Nine, ARTWORK) on the client's thumb, which
-- it leaves clear (:1014-1016).
local function Scroll(s)
	done[s] = true
	for _, bar in ipairs({ s:GetChildren() }) do
		if bar:GetObjectType() == "Slider" and rawget(bar, "uwSkip") and not done[bar] then
			done[bar] = true
			local th = bar.GetThumbTexture and bar:GetThumbTexture()
			local rounded = false
			for _, r in ipairs({ bar:GetRegions() }) do
				if IsTexture(r) and not done[r] and r ~= th then
					local layer = Layer(r)
					if IsIsle(r) then
						done[r] = true
						if layer == "BACKGROUND" then
							r:SetVertexColor(1, 1, 1, 0.04)
						elseif layer == "BORDER" then
							EdgePiece(r)
						elseif layer == "ARTWORK" then
							rounded = true
							local cr, cg, cb = Ink("TEXT")
							r:SetVertexColor(cr, cg, cb, 0.45)
						end
					elseif layer == "BACKGROUND" and Fill(r) then
						done[r] = true
						r:SetColorTexture(1, 1, 1, 0.04)
					end
				end
			end
			if rounded then th = nil end
			if IsTexture(th) then
				done[th] = true
				local r, g, b = Ink("TEXT")
				th:SetVertexColor(r, g, b, 0.45)
			end
		end
	end
end

-- U.Lit (Ui.lua:1192-1210): a row's hover and search-hit washes.
local function Lit(row)
	local hover, found = rawget(row, "hover"), rawget(row, "found")
	if IsTexture(hover) and not done[hover] then
		done[hover] = true
		hover:SetColorTexture(1, 1, 1, 0.05)
	end
	if IsTexture(found) and not done[found] then
		done[found] = true
		Accent(found, function(tex) local ar, ag, ab = ns.AccentOf(KEY) tex:SetColorTexture(ar, ag, ab, 0.13) end)
	end
end

-- The settings rail's tabs (Options.lua:448-493): the picked one's wash and bar in the accent.
local function RailTab(b, ctx)
	done[b] = true
	local sel, bar = rawget(b, "sel"), rawget(b, "bar")
	if IsTexture(sel) then
		done[sel] = true
		Accent(sel, function(tex)
			local ar, ag, ab = ns.AccentOf(KEY)
			tex:SetColorTexture(1, 1, 1, 1)
			tex:SetGradient("HORIZONTAL", CreateColor(ar, ag, ab, 0.16), CreateColor(ar, ag, ab, 0))
		end)
	end
	if IsTexture(bar) then
		done[bar] = true
		Accent(bar, function(tex) ns.FillAccent(tex, 1, "VERTICAL", KEY) end)
	end
	-- (A tab picks its page in its own click, building it the first time: dressed right after.)
	local root = ctx.root
	ns.ScriptOnce(b, "OnClick", function() Dress(root) end, KEY)
end

local function Region(r, ctx)
	if done[r] then return end
	local kind = r:GetObjectType()
	if kind == "FontString" then
		done[r] = true
		InkText(r, ctx.colorOnly)
		return
	end
	if kind ~= "Texture" then return end
	if FileKind(r) == "sign" then
		done[r] = true
		Sign(r)
		return
	end
	if not Fill(r) then return end
	local layer = Layer(r)
	-- (A rounded edge, Ui.lua Nine: a card's, a box's, a hover's.)
	if IsIsle(r) and (layer == "BORDER" or layer == "HIGHLIGHT") then
		done[r] = true
		EdgePiece(r)
	elseif IsIsle(r) then
		return
	elseif layer == "HIGHLIGHT" then
		done[r] = true
		r:SetColorTexture(1, 1, 1, 0.06)
		r:SetVertexColor(1, 1, 1, 1)
	elseif Thin(r) then
		if layer == "BORDER" then
			done[r] = true
			Edge(r)
		else
			Hairline(r)
		end
	end
end

local function Frame(f, ctx)
	local kind = f:GetObjectType()
	local edge = rawget(f, "edge")
	if type(edge) == "table" and Usable(edge) and edge:GetObjectType() == "Frame" then
		Panel(f, ctx)
	end
	local bar = rawget(f, "bar")
	if type(bar) == "table" and Usable(bar) and rawget(bar, "logo") and rawget(bar, "title") and not done[bar] then
		TitleBar(bar, ctx)
	end
	if kind == "Button" then
		if rawget(f, "label") and type(rawget(f, "setText")) == "function" then
			Button(f, ctx)
		elseif IsTexture(rawget(f, "sign")) then
			IconButton(f, ctx)
		elseif IsTexture(rawget(f, "sel")) and IsTexture(rawget(f, "bar")) then
			RailTab(f, ctx)
		elseif Usable(rawget(f, "Left")) and Usable(rawget(f, "Middle")) and Usable(rawget(f, "Right")) and Controls(ctx) then
			-- (The game's UIPanelButtonTemplate: the Gamepad UI's quest page, Quests.lua:608.)
			done[f] = true
			local had = Held(f)
			ns.Kit.Button(f)
			MarkNew(f, had)
		end
	elseif kind == "CheckButton" and type(rawget(f, "sync")) == "function" and type(edge) == "table" then
		Check(f)
	elseif kind == "Slider" and rawget(f, "uwWhole") and rawget(f, "lab") then
		Zoom(f)
	elseif kind == "ScrollFrame" and type(rawget(f, "setInner")) == "function" then
		Scroll(f)
	elseif rawget(f, "slider") and rawget(f, "val") then
		Slider(f)
	end
	if IsTexture(rawget(f, "hover")) and IsTexture(rawget(f, "found")) then Lit(f) end
end

Walk = function(f, ctx, depth)
	if depth > 24 or skip[f] or not Usable(f) then return end
	if not done[f] then Frame(f, ctx) end
	if f.GetRegions then
		for _, r in ipairs({ f:GetRegions() }) do
			if Usable(r) then Region(r, ctx) end
		end
	end
	if f.GetChildren then
		for _, c in ipairs({ f:GetChildren() }) do Walk(c, ctx, depth + 1) end
	end
end

local function UnderMap(f)
	local map = _G.WorldMapFrame
	local p = f
	for _ = 1, 40 do
		p = p and p.GetParent and p:GetParent()
		if not p then return false end
		if p == map then return true end
	end
	return false
end

-- ---------------------------------------------------------------------------------------------
-- Its windows
-- ---------------------------------------------------------------------------------------------

local roots = setmetatable({}, { __mode = "k" })
-- A page of its Questie menu -> the menu: a page keeps its controls and makes more as a longer list
-- asks for them (PadQuestie.lua New / p.fill, :71-170), on the page, not on the window.
local PAGED = "UnrealWorldQuestieMenu"
local pageOf = setmetatable({}, { __mode = "k" })

local function Shown(self)
	Dress(self)
	-- (What it fills right after showing: What's new's lines, Changelog.lua Fill.)
	ns.Queue(self, function() Dress(self) end, KEY)
end

Dress = function(root)
	if not Usable(root) or not ns.Enabled(KEY) or GameArt() then return end
	local quiet = UnderMap(root)
	roots[root] = true
	if root:GetName() == PAGED then
		for _, page in ipairs({ root:GetChildren() }) do pageOf[page] = root end
	end
	Walk(root, { root = root, quiet = quiet }, 0)
	if quiet then return end
	ns.FontsIn(root, KEY)
	ns.ScriptOnce(root, "OnShow", Shown, KEY)
end

-- What is drawn now: a look taken again hides what it drew before (U.TakeLook, Ui.lua:139).
local function Showing(r) return r.IsShown == nil or r:IsShown() end

-- The map's frame (Window.lua Backing, :25-32): since 1.1.2 one ground, kept as f.backing (made again
-- with the look); before, a ground and five shadow steps, all BACKGROUND.
local BACKING_SUBS = { [0] = true, [-7] = true, [-6] = true, [-5] = true, [-4] = true, [-3] = true }
local function IsBacking(f)
	if f:GetObjectType() ~= "Frame" then return false end
	if IsTexture(rawget(f, "backing")) then return true end
	local n = 0
	for _, r in ipairs({ f:GetRegions() }) do
		if not IsTexture(r) then return false end
		local layer, sub = Layer(r)
		if layer ~= "BACKGROUND" or not BACKING_SUBS[sub] then return false end
		n = n + 1
	end
	return n == 6
end

local function Backing(f)
	done[f] = true
	for _, r in ipairs({ f:GetRegions() }) do
		local _, sub = Layer(r)
		if sub == 0 and Showing(r) then
			done[r] = true
			ns.PaintBack(r, 0.95)
		end
	end
end

-- Its title and coordinates strips (TitleArt / FootArt, Window.lua:100-116): a ground (since 1.1.2
-- four rounded pieces, U.BarGround, Ui.lua:346-386) and a rule.
local function Strip(f, colorOnly)
	done[f] = true
	for _, r in ipairs({ f:GetRegions() }) do
		if not done[r] then
			if IsTexture(r) then
				local layer = Layer(r)
				if layer == "BACKGROUND" then
					done[r] = true
					ns.PaintBack(r, 1)
					-- (Its title's gradient goes: a plain vertex color clears it.)
					r:SetVertexColor(1, 1, 1, 1)
				elseif Thin(r) then
					Hairline(r)
				end
			elseif r:GetObjectType() == "FontString" then
				done[r] = true
				InkText(r, colorOnly)
			end
		end
	end
end

local function IsStrip(f)
	local tex, text, isle = 0, 0, 0
	for _, r in ipairs({ f:GetRegions() }) do
		local kind = r:GetObjectType()
		-- (One not shown: left before a look was taken again.)
		local shown = Showing(r)
		if shown and kind == "Texture" then
			tex = tex + 1
			if Layer(r) == "BACKGROUND" and IsIsle(r) then isle = isle + 1 end
		elseif shown and kind == "FontString" then
			text = text + 1
		elseif shown then
			return false
		end
	end
	return tex == 2 or (isle >= 1 and tex == isle + 1), text
end

-- The resize grip (Window.lua:906-935): three strokes, set again on enter and leave.
local function GripColor(self, r, g, _, a)
	if busy or type(r) ~= "number" then return end
	busy = true
	if r > 0.95 and g > 0.75 then
		local ar, ag, ab = ns.AccentOf(KEY)
		self:SetColorTexture(ar, ag, ab, a or 1)
	else
		local tr, tg, tb = Ink("TEXT")
		self:SetColorTexture(tr, tg, tb, 0.5)
	end
	busy = false
end

local function Grip(g)
	done[g] = true
	for _, l in ipairs({ g:GetRegions() }) do
		done[l] = true
		ns.HookOnce(l, "SetColorTexture", GripColor, KEY)
		GripColor(l, 0.78, 0.6, 0.28, 0.75)
	end
end

local function IsGrip(f)
	local lines = 0
	for _, r in ipairs({ f:GetRegions() }) do
		if Showing(r) then
			if r:GetObjectType() ~= "Line" then return false end
			lines = lines + 1
		end
	end
	return lines == 3
end

-- The settings gear before 1.1.2 (Options.lua 1.1.1:461-479): ring off, its round ground under the
-- icon. (Since 1.1.2 it is one of its round map buttons, U.MapButton, left as drawn like the others.)
local function Gear(b)
	local icon, ring, ground
	for _, r in ipairs({ b:GetRegions() }) do
		if IsTexture(r) then
			local k = FileKind(r)
			if k == "gear" then icon = r elseif k == "ring" then ring = r elseif k == "ground" then ground = r end
		end
	end
	if not (icon and ring) then return false end
	done[b] = true
	ring:SetAlpha(0)
	if ground then
		ground:ClearAllPoints()
		ground:SetPoint("CENTER", icon, "CENTER", 0, 0)
	end
	return true
end

-- The "Show me" pill (Nav.lua:976-1037): its edge set again on enter and leave.
local function PillEdge(self, r, g, _, a)
	if busy or type(r) ~= "number" then return end
	busy = true
	if r > 0.95 and g > 0.75 then
		local ar, ag, ab = ns.AccentOf(KEY)
		self:SetVertexColor(ar, ag, ab, a or 1)
	else
		local tr, tg, tb = Ink("TEXT")
		self:SetVertexColor(tr, tg, tb, 0.35)
	end
	busy = false
end

local function Pill(b)
	local arrow
	for _, r in ipairs({ b:GetRegions() }) do
		if IsTexture(r) and FileKind(r) == "arrow" then arrow = r end
	end
	if not arrow then return end
	done[b] = true
	for _, r in ipairs({ b:GetRegions() }) do
		if r:GetObjectType() == "FontString" then
			done[r] = true
			InkText(r, true)
		elseif IsTexture(r) and r ~= arrow then
			local layer, sub = Layer(r)
			if layer == "BORDER" then
				done[r] = true
				ns.HookOnce(r, "SetVertexColor", PillEdge, KEY)
				PillEdge(r, 0.78, 0.6, 0.28, 0.95)
			elseif layer == "BACKGROUND" and sub == -1 then
				done[r] = true
				Accent(r, function(tex) local ar, ag, ab = ns.AccentOf(KEY) tex:SetVertexColor(ar, ag, ab, 1) end)
			end
		end
	end
end

-- A look taken again draws the map's frame anew on the same frames (U.Paint, Ui.lua:112-125):
-- those are looked over again.
local function Again(f, was)
	if look == was then return was end
	if was ~= nil and f then
		done[f] = nil
		for _, c in ipairs({ f:GetChildren() }) do
			done[c] = nil
			for _, cc in ipairs({ c:GetChildren() }) do done[cc] = nil end
		end
	end
	return look
end

-- The world map's chrome: only UnrealWorld's own frames, only their colors.
local chromeLook
local function Chrome()
	local map = _G.WorldMapFrame
	if not Usable(map) or not Api() then return end
	ReadLook()
	chromeLook = Again(map, chromeLook)
	if look == "forever" then return end
	for _, c in ipairs({ map:GetChildren() }) do
		if Usable(c) and not done[c] then
			local kind = c:GetObjectType()
			if kind == "Button" then
				Gear(c)
			elseif kind == "Frame" then
				if IsBacking(c) then
					Backing(c)
					for _, foot in ipairs({ c:GetChildren() }) do
						if Usable(foot) and not done[foot] and IsStrip(foot) then Strip(foot, true) end
					end
				elseif IsGrip(c) then
					Grip(c)
				elseif c:GetFrameStrata() == "HIGH" then
					local strip, texts = IsStrip(c)
					if strip and texts == 1 then Strip(c, true) end
				end
			end
		end
	end
	local sc = map.ScrollContainer
	if Usable(sc) then
		for _, c in ipairs({ sc:GetChildren() }) do
			if Usable(c) and not done[c] and c:GetObjectType() == "Button" then Pill(c) end
		end
	end
end

-- The Gamepad UI's map window (Window.lua:1015-1070): the map's frame on a window of its own.
local padLook
local PadBack
function PadBack(pad)
	if not Usable(pad) or not ns.Enabled(KEY) then return end
	ReadLook()
	-- (Kept by UnrealWorld for the session and drawn anew on a new look: looked over as it opens.)
	ns.ScriptOnce(pad, "OnShow", function(f) ns.Queue(f, function() PadBack(f) end, KEY) end, KEY)
	padLook = Again(pad, padLook)
	if look == "forever" then return end
	if not done[pad] then Backing(pad) end
	local title, foot = rawget(pad, "title"), rawget(pad, "foot")
	if Usable(title) and not done[title] then Strip(title) end
	if Usable(foot) and not done[foot] then Strip(foot) end
	if Usable(title) then Walk(title, { root = pad, quiet = false }, 1) end
end

local WINDOWS = { "UnrealWorldSettings", "UnrealWorldChangelog", "UnrealWorldMarks", "UnrealWorldMarksProfs",
	"UnrealWorldRoom", "UnrealWorldRoomAsk", "UnrealWorldGuildAsk", "UnrealWorldAbandon", "UnrealWorldPadQuests",
	"UnrealWorldGuildPadMenu", PAGED }
local TIPS = { "UnrealWorldExitTip", "UnrealWorldPoiTip", "UnrealWorldShipTip", "UnrealWorldGuildTip",
	"UnrealWorldQuestTip", "UnrealWorldPadTip", "UnrealWorldPadMarkTip" }

local mapOwner = {}
-- Its windows by name, for when they are made again: a look taken again with no reload (since 1.1.2,
-- U.TakeLook, Ui.lua:127-143) puts each window away (U.Away) and makes it anew under the same name
-- (Options.lua:598-620), after its watch (once) has found the first one.
local AGAIN = {}

ns.Pack(KEY, "UnrealWorld", function()
	if not Api() then return end
	for _, name in ipairs(WINDOWS) do
		ns.Watch(KEY, name, Dress)
		AGAIN[name] = { fn = Dress }
	end
	for _, name in ipairs(TIPS) do ns.Watch(KEY, name, function(tip) ns.SkinTip(tip) end) end
	ns.Watch(KEY, "UnrealWorldPadBack", PadBack)
	AGAIN.UnrealWorldPadBack = { fn = PadBack }
	ns.Watch(KEY, "UnrealWorldPadQuest", function(box)
		if not box.SetBackdropBorderColor then return end
		Accent(box, function(f) local ar, ag, ab = ns.AccentOf(KEY) f:SetBackdropBorderColor(ar, ag, ab, 1) end)
	end)
	-- A frame made on one of its windows while it's open (a settings page picked from outside the
	-- rail, /uwf; a dropdown's list) or a room's row (by name, made as people come): that window
	-- once more on the next frame. (A table lookup: this runs for every frame made.)
	ns.OnFrameMade(function(_, name, parent)
		local again = name ~= nil and AGAIN[name]
		if again then
			-- (Made now, filled right after: looked at on the next frame, as the first time. Dressing
			-- is kept once per piece, so the first one, also found by its watch, isn't done twice.)
			ns.Queue(again, function() local f = _G[name] if f then again.fn(f) end end, KEY)
			-- (Its windows made again can mean a new look: the Gamepad UI's, if up, isn't made again.)
			local pad = _G.UnrealWorldPadBack
			if pad and name ~= "UnrealWorldPadBack" then ns.Queue(pad, function() PadBack(pad) end, KEY) end
		elseif parent ~= nil and roots[parent] then
			ns.Queue(parent, function() Dress(parent) end, KEY)
		elseif parent ~= nil and pageOf[parent] then
			local menu = pageOf[parent]
			ns.Queue(menu, function() Dress(menu) end, KEY)
		elseif type(name) == "string" and string.find(name, "^UnrealWorldRoom[RC]") then
			local room = _G.UnrealWorldRoom
			if room then ns.Queue(room, function() Dress(room) end, KEY) end
		end
	end)
	-- The map's chrome, made as the map first opens: looked over each time it opens, a frame later
	-- (through the game's EventRegistry, apart from the map's own code).
	local reg = _G.EventRegistry
	if type(reg) == "table" and type(reg.RegisterCallback) == "function" then
		reg:RegisterCallback("WorldMapOnShow", function()
			C_Timer.After(0, function() ns.RunFor(KEY, Chrome) end)
		end, mapOwner)
	end
	local map = _G.WorldMapFrame
	if Usable(map) and map:IsShown() then Chrome() end
end)
