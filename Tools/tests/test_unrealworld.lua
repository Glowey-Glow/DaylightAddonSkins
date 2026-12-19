-- dui: Skins
-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Packs/UnrealWorld.lua on Daylight UI's REAL Skins engine and Addon Skins' real .toc, with
-- UnrealWorld's OWN files where they can run here: Ui.lua (every helper its windows are built
-- from), Api.lua (UnrealWorldAPI, its Theme) and Options.lua (its real settings window, Build and
-- Pick, and the map's settings gear, OptionsButton), read from the installed addon (MIT code; its
-- art is never read). Its settings tabs are two stand-in tabs built with its own helpers (Tabs.lua
-- needs the whole addon). The map's frame is drawn by Window.lua's own Backing / TitleArt /
-- FootArt (its first lines, run as they are); the resize grip and the "Show me" pill are stand-ins
-- made of their lines (Window.lua:218-245, Nav.lua:815-890). What the player sees is asserted:
-- 1. The settings window wears Daylight UI's shell; UnrealWorld's brown ground, edge and corners
--    are off; its title in the value ink.
-- 2. Its buttons have Daylight UI's button look; their words follow its repaint on hover: main's
--    gold and cream the value ink, ghost's tan the label ink and its hover the text ink.
-- 3. A checkbox: its edge neutral at rest, the accent under the mouse (UnrealWorld sets it again);
--    the check mark in the accent.
-- 4. The rail: the picked tab's words in the value ink, the others the label ink; its wash in the
--    accent. A tab picked: its page (made then) dressed.
-- 5. A dropdown's list (made on its first opening) wears the shell; the picked row value ink.
-- 6. Scroll bar thumb in the text ink; slider fill in the accent.
-- 7. Controller: no mouse-enabled Button / CheckButton / Slider added inside its windows (its
--    Gamepad UI walks them, Pad.lua:1128-1145).
-- 8. The world map: its frame, title strip and coordinates strip in Daylight UI's window color, the
--    title in the value ink, the grip and the pill following their repaint into the text ink and
--    the accent, the gear's ring off and its ground centered on the icon.
-- 9. Nothing made under WorldMapFrame, its BorderFrame or the ScrollContainer (UnrealWorld's
--    Guard.lua hides such frames), and no script hooked on a frame under the map.
local out, fails, checks = {}, {}, 0
local function check(tag, ok, detail)
	checks = checks + 1
	out[#out + 1] = (ok and "ok   " or "FAIL ") .. tag .. (detail ~= nil and ("  [" .. tostring(detail) .. "]") or "")
	if not ok then fails[#fails + 1] = tag end
end
local function finish()
	local errs = {}
	for i = 1, #ERRORS do errs[#errs + 1] = ERRORS[i]:sub(1, 400) end
	check("no Lua errors", #errs == 0, #errs)
	return table.concat(out, "\n") .. string.format("\n%s: %d checks, %d failed%s\n%s",
		#fails == 0 and "PASS" or "FAIL", checks, #fails, #fails > 0 and (" (" .. table.concat(fails, "; ") .. ")") or "",
		table.concat(errs, "\n--\n"))
end

local UW = "D:/World of Warcraft/_forever_/Interface/AddOns/UnrealWorld/"
local probe = io.open(UW .. "Ui.lua", "rb")
if not probe then
	check("UnrealWorld not installed here: skipped", true)
	return finish()
end
probe:close()

local ADDON = "DaylightAddonSkins"

-- ---- the client, where the harness is simpler: draw layers, color textures, gradients ----
do
	local mt = getmetatable(UIParent)
	local idx = mt.__index
	local function region(kind)
		return function(s, name, layer, _, sub)
			local r = idx(s, kind == "Texture" and "CreateTexture" or kind == "Line" and "CreateLine" or "CreateFontString")(s, name)
			rawset(r, "__layer", layer or (kind == "FontString" and "ARTWORK" or "ARTWORK"))
			rawset(r, "__sub", sub or 0)
			return r
		end
	end
	local M = {
		CreateTexture = region("Texture"), CreateLine = region("Line"), CreateFontString = region("FontString"),
		GetDrawLayer = function(s) return rawget(s, "__layer") or "ARTWORK", rawget(s, "__sub") or 0 end,
		SetDrawLayer = function(s, l, sub) rawset(s, "__layer", l) if sub then rawset(s, "__sub", sub) end end,
		SetColorTexture = function(s, r, g, b, a) rawset(s, "__ctex", { r, g, b, a or 1 }) rawset(s, "__tex", nil) rawset(s, "__grad", nil) end,
		SetTexture = function(s, t) rawset(s, "__tex", t) rawset(s, "__ctex", nil) return true end,
		SetGradient = function(s, o, a, b) rawset(s, "__grad", { o, a, b }) end,
		SetVertexColor = function(s, r, g, b, a) rawset(s, "__vcolor", { r, g, b, a }) rawset(s, "__grad", nil) end,
	}
	mt.__index = function(self, k)
		local m = M[k]
		if m then return m end
		return idx(self, k)
	end
end

-- Scripts hooked from the pack, by frame (9.).
HOOKED_BY_PACK = {}
do
	local mt = getmetatable(UIParent)
	local idx = mt.__index
	mt.__index = function(self, k)
		if k == "HookScript" then
			return function(s, name, fn)
				for level = 2, 8 do
					local info = debug.getinfo(level, "S")
					if info and info.source and info.source:find("Packs/UnrealWorld.lua", 1, true) then
						HOOKED_BY_PACK[#HOOKED_BY_PACK + 1] = { s, name }
						break
					end
				end
				return idx(s, "HookScript")(s, name, fn)
			end
		end
		return idx(self, k)
	end
end

-- UnrealWorld installed and on, as the client's addon list says.
do
	local exists, state = C_AddOns.DoesAddOnExist, C_AddOns.GetAddOnEnableState
	C_AddOns.DoesAddOnExist = function(n) if n == "UnrealWorld" then return true end return exists(n) end
	C_AddOns.GetAddOnEnableState = function(n, ...) if n == "UnrealWorld" then return 2 end return state(n, ...) end
end

-- The game's world map: the frame, its border and canvas.
WorldMapFrame = CreateFrame("Frame", "WorldMapFrame", UIParent)
WorldMapFrame.ScrollContainer = CreateFrame("ScrollFrame", nil, WorldMapFrame)
WorldMapFrame.BorderFrame = CreateFrame("Frame", nil, WorldMapFrame)
WorldMapFrame.overlayFrames = {}
WorldMapFrame.EnumeratePinsByTemplate = function() return function() end end
WorldMapFrame:Hide()

Login()
RunTimers(1)
local ns = NSOF[ADDON]
check("Addon Skins loaded", type(ns) == "table" and type(ns.Watch) == "function")
if type(ns) ~= "table" then return finish() end

-- ---- UnrealWorld's own files ----
local uw = {}
uw.T = function(k) return k end
uw.Log = function() end
uw.Map = function() return nil end   -- (Core.lua's: its map window, not made here; Log.lua's watch reads it)
local function Load(rel, src)
	if not src then
		local f = assert(io.open(UW .. rel, "rb"))
		src = f:read("*a")
		f:close()
	end
	local fn, err = loadstring(src, "@UnrealWorld/" .. rel)
	if not fn then error(err) end
	return fn("UnrealWorld", uw)
end
local CHECK, LANG = false, "en"
local U
local function TabOne(p, drops)
	local s = p.add(U.Section(p, "sec_a", "tip_a"))
	s.add(U.Row(s, { key = "k_check", tip = "tip", check = { function() return CHECK end, function(v) CHECK = v end } }))
	s.add(U.Row(s, { key = "k_slider", slider = { min = 0, max = 100, step = 5, def = 50, get = function() return 40 end, set = function() end } }))
	local drop = U.Drop(s, 190, function() return { { "en", "English" }, { "de", "Deutsch" } } end,
		function() return LANG end, function(v) LANG = v end)
	drops[#drops + 1] = drop
	s.add(U.Row(s, { key = "k_lang", right = drop }))
	s.add(U.Line(s, 8, U.Button(s, "Reload", "main", function() end), U.Button(s, "Reset", "ghost", function() end)))
	s.add(U.Row(s, { key = "k_zoom", right = U.Zoom(s, { look = "group", get = function() return 5 end, set = function() end }) }))
end
local function TabTwo(p)
	local s = p.add(U.Section(p, "sec_b"))
	s.add(U.Line(s, 8, U.Button(s, "Leave", "danger", function() end)))
end
uw.Tabs = {
	-- (The fields its rail reads, as Settings.lua:318-341 makes them.)
	{ id = "general", group = "addon", pic = "#gear", name = "tab_general", desc = "tabd_general", build = TabOne,
		new = function() return false end, reset = function() end, index = function() return {} end },
	{ id = "map", group = "addon", pic = "#layers", name = "tab_map", desc = "tabd_map", build = TabTwo,
		new = function() return false end, reset = function() end, index = function() return {} end },
}
local okLoad, errLoad = pcall(function()
	-- (In its .toc's order: Util.lua holds ns.ScreenPx, Native.lua its game-art look, Log.lua ns.Safe.)
	Load("Util.lua")
	Load("Ui.lua")
	U = uw.U
	Load("Native.lua")
	Load("Log.lua")
	Load("Layers.lua")
	Load("Api.lua")
	Load("Options.lua")
end)
check("UnrealWorld's Ui.lua, Api.lua and Options.lua run here", okLoad, errLoad)
if not okLoad then return finish() end
FireAddonLoaded("UnrealWorld")
RunTimers(1)
check("UnrealWorldAPI version 2 or later with Theme (the pack's gate)", type(UnrealWorldAPI) == "table"
	and type(UnrealWorldAPI.version) == "number" and UnrealWorldAPI.version >= 2 and type(UnrealWorldAPI.Theme) == "function",
	type(UnrealWorldAPI) == "table" and UnrealWorldAPI.version)

local Kit = ns.Kit
local colors = ns.Colors()
local function Same(a, b, tol)
	tol = tol or 0.01
	if type(a) ~= "table" or type(b) ~= "table" then return false end
	for i = 1, 3 do if math.abs((a[i] or 0) - (b[i] or 0)) > tol then return false end end
	return true
end
local function TextIs(fs, ink) return Same({ fs:GetTextColor() }, colors[ink]) end
local function Accent() local r, g, b = ns.AccentOf("UnrealWorld") return { r, g, b } end
local function Hidden(t) return rawget(t, "__shown") == false or (rawget(t, "__alpha") or 1) == 0 end
local function MadeBy(f, what) return MADE_BY[f] and MADE_BY[f]:find(what, 1, true) ~= nil end
local function ShellOf(f)
	for _, c in ipairs({ f:GetChildren() }) do if MadeBy(c, "Style.lua") then return c end end
end
local function Each(f, fn, depth)
	depth = depth or 0
	if depth > 30 then return end
	fn(f)
	for _, c in ipairs({ f:GetChildren() }) do Each(c, fn, depth + 1) end
end
local function Find(root, test)
	local hit
	Each(root, function(f) if not hit and test(f) then hit = f end end)
	return hit
end

-- ---- 1. the settings window, opened as from the gear (Options.lua ToggleOptions) ----
uw.ToggleOptions()
Advance(0.2)
RunTimers(0.1)
local panel = _G.UnrealWorldSettings
check("UnrealWorld built its settings window", type(panel) == "table")
if type(panel) ~= "table" then return finish() end
check("1. the settings window wears Daylight UI's shell", ShellOf(panel) ~= nil)
-- (Since 1.1.2 its ground is rounded pieces, all BACKGROUND -8: U.Panel, Ui.lua:1356-1385.)
local grounds, groundsOn = 0, 0
for _, r in ipairs({ panel:GetRegions() }) do
	if r:GetObjectType() == "Texture" and rawget(r, "__layer") == "BACKGROUND" and rawget(r, "__sub") == -8 then
		grounds = grounds + 1
		if not Hidden(r) then groundsOn = groundsOn + 1 end
	end
end
check("1. ... its brown ground off", grounds > 0 and groundsOn == 0, groundsOn .. " of " .. grounds .. " shown")
local function IsleOn(f)
	local on = 0
	for _, r in ipairs({ f:GetRegions() }) do
		if r:GetObjectType() == "Texture" and tostring(r:GetTexture() or ""):find("isle_", 1, true) and not Hidden(r) then
			on = on + 1
		end
	end
	return on
end
local x = panel.bar and panel.bar.x
check("1. its title bar's X: Daylight UI's", x ~= nil and Kit.ButtonOf ~= nil)
if x then
	local left = IsleOn(x)
	for _, c in ipairs({ x:GetChildren() }) do left = left + IsleOn(c) end
	check("1. ... the X's red box off (U.PlainButtonSkin)", left == 0, left)
end
local edgeOn = 0
for _, r in ipairs({ panel.edge:GetRegions() }) do if not Hidden(r) then edgeOn = edgeOn + 1 end end
check("1. ... its gold edge and corners off", edgeOn == 0, edgeOn)
local head = Find(panel, function() return false end)
for _, r in ipairs({ panel:GetRegions() }) do
	if r:GetObjectType() == "FontString" and r:GetText() == "tab_general" then head = r end
end
check("1. the page title in the value ink", head and TextIs(head, "VALUE") or false)

-- ---- 2. buttons ----
local function ButtonWith(text)
	return Find(panel, function(f) return rawget(f, "label") and f.label:GetText() == text end)
end
local reload, reset = ButtonWith("Reload"), ButtonWith("Reset")
check("2. found its main and ghost buttons", reload ~= nil and reset ~= nil)
if reload and reset then
	check("2. main button: Daylight UI's button look", Kit.ButtonOf(reload) ~= nil)
	-- (Its own ground is the first texture U.Button makes, Ui.lua:205.)
	local bg = ({ reload:GetRegions() })[1]
	check("2. ... its red gradient off", bg and Hidden(bg) or false)
	check("2. ... its rounded box (ground and edge) off", IsleOn(reload) == 0, IsleOn(reload))
	check("2. main at rest: value ink (was gold)", TextIs(reload.label, "VALUE"))
	reload.__scripts.OnEnter(reload)
	check("2. main under the mouse (UnrealWorld paints cream): value ink", TextIs(reload.label, "VALUE"))
	reload.__scripts.OnLeave(reload)
	check("2. ghost at rest: label ink (was tan)", TextIs(reset.label, "LABEL"))
	reset.__scripts.OnEnter(reset)
	check("2. ghost under the mouse (UnrealWorld paints cream): text ink", TextIs(reset.label, "TEXT"))
	reset.__scripts.OnLeave(reset)
end

-- ---- 3. checkbox ----
local cb = Find(panel, function(f) return f:GetObjectType() == "CheckButton" and type(rawget(f, "sync")) == "function" end)
check("3. found its checkbox", cb ~= nil)
if cb then
	-- (Since 1.1.2 its edge is nine rounded pieces tinted by SetVertexColor: U.Skin, Ui.lua:337-343.)
	local e1 = cb.edge[1]
	local function Tint() return { e1:GetVertexColor() } end
	check("3. edge at rest: neutral line", Same(Tint(), { 1, 1, 1 }) and (Tint()[4] or 1) < 0.2, table.concat(Tint(), ","))
	cb.__scripts.OnEnter(cb)
	check("3. edge under the mouse (UnrealWorld sets gold): accent", Same(Tint(), Accent()))
	cb.__scripts.OnLeave(cb)
	check("3. edge after: neutral again", Same(Tint(), { 1, 1, 1 }))
	local mark
	for _, r in ipairs({ cb:GetRegions() }) do
		if r:GetObjectType() == "Texture" and tostring(r:GetTexture() or ""):find("signs") then mark = r end
	end
	check("3. check mark in the accent", mark and Same({ mark:GetVertexColor() }, Accent()) or false)
end

-- ---- 4. the rail ----
local tabs = {}
for _, c in ipairs({ panel:GetChildren() }) do
	if rawget(c, "sel") and rawget(c, "bar") and rawget(c, "text") then tabs[#tabs + 1] = c end
end
check("4. found the two rail tabs", #tabs == 2, #tabs)
if #tabs == 2 then
	check("4. picked tab: value ink", TextIs(tabs[1].text, "VALUE"))
	check("4. other tab: label ink", TextIs(tabs[2].text, "LABEL"))
	local g = rawget(tabs[1].sel, "__grad")
	check("4. picked tab's wash in the accent", g and Same({ g[2].r, g[2].g, g[2].b }, Accent()) or false)
	tabs[2]:Click()
	RunTimers(0.1)
	local leave = ButtonWith("Leave")
	check("4. a tab picked: its page (made then) dressed", leave ~= nil and Kit.ButtonOf(leave) ~= nil)
	check("4. ... the tabs' inks follow the pick", TextIs(tabs[2].text, "VALUE") and TextIs(tabs[1].text, "LABEL"))
	tabs[1]:Click()
	RunTimers(0.1)
end

-- ---- 5. dropdown ----
local drop = Find(panel, function(f) return type(rawget(f, "toggle")) == "function" and type(rawget(f, "pop")) == "function" end)
check("5. found its dropdown", drop ~= nil)
if drop then
	drop:Click()
	local pop = drop.pop()
	check("5. its list made on opening", pop ~= nil)
	if pop then
		check("5. the list wears the shell", ShellOf(pop) ~= nil)
		local picked, other
		for _, r in ipairs(drop.rows) do
			if r.value == "en" then picked = r.text else other = r.text end
		end
		check("5. picked row value ink, the other text ink", picked and other and TextIs(picked, "VALUE") and TextIs(other, "TEXT") or false)
	end
	drop.close()
end

-- ---- 6. scroll bar and slider ----
local scroll = Find(panel, function(f) return f:GetObjectType() == "ScrollFrame" and type(rawget(f, "setInner")) == "function" end)
local bar = scroll and Find(scroll, function(f) return f:GetObjectType() == "Slider" and rawget(f, "uwSkip") end)
local text = colors.TEXT
-- (Since 1.1.2 the thumb is rounded pieces on the client's clear thumb: U.Scroll, Ui.lua:1012-1016.)
local thumb
if bar then
	for _, r in ipairs({ bar:GetRegions() }) do
		if r:GetObjectType() == "Texture" and rawget(r, "__layer") == "ARTWORK" and tostring(r:GetTexture() or ""):find("isle_", 1, true) then
			thumb = r
		end
	end
end
check("6. scroll thumb in the text ink", thumb and Same({ thumb:GetVertexColor() }, text) or false)
local sl = Find(panel, function(f) return rawget(f, "slider") and rawget(f, "val") end)
local fill
if sl then
	for _, c in ipairs({ sl:GetChildren() }) do
		if c ~= sl.slider then
			for _, r in ipairs({ c:GetRegions() }) do
				if rawget(r, "__layer") == "ARTWORK" and (rawget(r, "__sub") or 0) == 0 then fill = r end
			end
		end
	end
end
local function InAccent(t)
	if not t then return false end
	local g = rawget(t, "__grad")
	if g then
		-- (ns.FillAccent: the accent's own pair when it is a gradient, else the accent.)
		local lo = ns.AccentPairOf("UnrealWorld")
		local want = lo and { lo[1], lo[2], lo[3] } or Accent()
		return Same({ g[2].r, g[2].g, g[2].b }, want)
	end
	return Same(rawget(t, "__ctex"), Accent()) or Same(rawget(t, "__vcolor"), Accent())
end
check("6. slider fill in the accent", InAccent(fill))

-- ---- 7. controller ----
local added = {}
Each(panel, function(f)
	local k = f:GetObjectType()
	if (k == "Button" or k == "CheckButton" or k == "Slider") and (MadeBy(f, "DaylightUI") or MadeBy(f, ADDON)) then
		added[#added + 1] = k
	end
end)
check("7. no mouse control added inside its window (its Gamepad UI's focus list)", #added == 0, table.concat(added, ","))
uw.CloseOptions()

-- ---- 8. the world map ----
local map, sc, border = WorldMapFrame, WorldMapFrame.ScrollContainer, WorldMapFrame.BorderFrame
do
	local f = assert(io.open(UW .. "Window.lua", "rb"))
	local src = f:read("*a")
	f:close()
	local stop = src:find("\nlocal kept = {}", 1, true)
	check("Window.lua's art functions found", stop ~= nil)
	src = src:sub(1, stop) .. "\nreturn Backing, TitleArt, FootArt\n"
	local Backing, TitleArt, FootArt = Load("Window.lua", src)
	map:Show()
	local frame = CreateFrame("Frame", nil, map)
	Backing(frame)
	local title = CreateFrame("Frame", nil, map)
	title:SetFrameStrata("HIGH")
	TitleArt(title)
	local titleText = title:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	titleText:SetTextColor(1, 0.82, 0)   -- (GameFontNormal's gold: the harness has no font objects)
	titleText:SetText("Elwynn Forest")
	local foot = CreateFrame("Frame", nil, frame)
	FootArt(foot)
	-- The grip, as Window.lua:218-245 makes it.
	local g = CreateFrame("Frame", nil, map)
	g:SetSize(16, 16)
	local strokes = {}
	for i = 1, 3 do strokes[i] = g:CreateLine(nil, "OVERLAY") end
	local function Paint(r, gg, b, a) for _, l in ipairs(strokes) do l:SetColorTexture(r, gg, b, a) end end
	Paint(0.78, 0.6, 0.28, 0.75)
	g:SetScript("OnEnter", function() Paint(1, 0.82, 0.3, 1) end)
	g:SetScript("OnLeave", function() Paint(0.78, 0.6, 0.28, 0.75) end)
	-- The gear: Options.lua's own.
	local gear = uw.OptionsButton()
	-- The "Show me" pill, as Nav.lua:838-890 makes it (Pill: three pieces per layer).
	local me = CreateFrame("Button", nil, sc)
	local function Pill(file, layer, sub)
		local p = {}
		for i = 1, 3 do
			local t = me:CreateTexture(nil, layer, nil, sub)
			t:SetTexture("Interface\\AddOns\\UnrealWorld\\Ui\\" .. file)
			p[i] = t
		end
		return p
	end
	local function Tint(p, r, gg, b, a) for _, t in ipairs(p) do t:SetVertexColor(r, gg, b, a) end end
	Tint(Pill("me_fill", "BACKGROUND", 0), 0.06, 0.045, 0.03, 0.92)
	local edge = Pill("me_edge", "BORDER", 0)
	Tint(edge, 0.78, 0.6, 0.28, 0.95)
	local glow = Pill("me_glow", "BACKGROUND", -1)
	Tint(glow, 1, 0.78, 0.3, 1)
	local icon = me:CreateTexture(nil, "ARTWORK")
	icon:SetTexture("Interface\\Minimap\\MinimapArrow")
	local words = me:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	words:SetText("me")
	words:SetTextColor(1, 0.82, 0)
	me:SetScript("OnEnter", function() Tint(edge, 1, 0.82, 0.3, 1) words:SetTextColor(1, 1, 1) end)
	me:SetScript("OnLeave", function() Tint(edge, 0.78, 0.6, 0.28, 0.95) words:SetTextColor(1, 0.82, 0) end)

	local function Count(fr) return select("#", fr:GetChildren()) end
	local before = { map = Count(map), sc = Count(sc), border = Count(border) }
	EventRegistry:TriggerEvent("WorldMapOnShow")
	RunTimers(0.1)
	check("the pack is not off after an error", not ns.Failed("UnrealWorld"), ns.Failed("UnrealWorld") and ns.Failed("UnrealWorld").err)
	local back = ns.BackColor()
	-- (Since 1.1.2: one ground, frame.backing, Window.lua:25-32.)
	local bg = rawget(frame, "backing")
	check("8. the map's frame: Daylight UI's window color", bg and Same(rawget(bg, "__ctex"), back) or false)
	-- (Its strips' grounds: four rounded pieces with gradients, U.BarGround, Ui.lua:346-386.)
	local function Grounds(strip)
		local n, ok, rule = 0, true, nil
		for _, r in ipairs({ strip:GetRegions() }) do
			if r:GetObjectType() == "Texture" then
				if rawget(r, "__layer") == "BACKGROUND" then
					n = n + 1
					ok = ok and Same(rawget(r, "__ctex"), back) and rawget(r, "__grad") == nil
				else
					rule = r
				end
			end
		end
		return n > 0 and ok, rule, n
	end
	local tOk, tline, tn = Grounds(title)
	check("8. its title strip: the window color, the gradient gone", tOk, tn)
	check("8. ... its bronze rule a hairline", tline and Same(rawget(tline, "__ctex"), { 1, 1, 1 }) or false)
	check("8. ... the map's name in the value ink", TextIs(titleText, "VALUE"))
	local fOk, _, fn = Grounds(foot)
	check("8. the coordinates strip: the window color", fOk, fn)
	check("8. the grip at rest: text ink", Same(rawget(strokes[1], "__ctex"), text))
	g.__scripts.OnEnter(g)
	check("8. the grip under the mouse (UnrealWorld paints gold): accent", Same(rawget(strokes[1], "__ctex"), Accent()))
	g.__scripts.OnLeave(g)
	check("8. the grip after: text ink", Same(rawget(strokes[1], "__ctex"), text))
	-- (Since 1.1.2 the gear is one of its round map buttons, U.MapButton: left as drawn, like the rest.)
	check("8. the gear: made by UnrealWorld, left as drawn", gear ~= nil and IsleOn(gear) + (function()
		local n = 0
		for _, c in ipairs({ gear:GetChildren() }) do n = n + IsleOn(c) end
		return n
	end)() > 0)
	check("8. the pill's words in the value ink", TextIs(words, "VALUE"))
	check("8. the pill's edge at rest: text ink", Same({ edge[1]:GetVertexColor() }, text))
	me.__scripts.OnEnter(me)
	check("8. the pill's edge under the mouse: accent", Same({ edge[1]:GetVertexColor() }, Accent()))
	me.__scripts.OnLeave(me)
	check("8. the pill's pulse in the accent", Same({ glow[1]:GetVertexColor() }, Accent()))
	-- 9.
	check("9. nothing made under WorldMapFrame", Count(map) == before.map, Count(map) .. " vs " .. before.map)
	check("9. nothing made under the ScrollContainer", Count(sc) == before.sc)
	check("9. nothing made under the BorderFrame", Count(border) == before.border)
	local under = {}
	for _, h in ipairs(HOOKED_BY_PACK) do
		local p = h[1]
		while p do
			if p == map then under[#under + 1] = h[2] break end
			p = p:GetParent()
		end
	end
	check("9. no script hooked on a frame under the map", #under == 0, table.concat(under, ","))
end

-- ---- 10a. the Gamepad UI's map window: one frame for the session, drawn anew on a new look ----
local PadShow, PadGround, PadBar
do
	local f = assert(io.open(UW .. "Window.lua", "rb"))
	local src = f:read("*a")
	f:close()
	src = src:sub(1, (src:find("\nlocal kept = {}", 1, true))) .. "\nreturn Backing, TitleArt, FootArt\n"
	local Backing, TitleArt, FootArt = Load("Window.lua", src)
	-- (As ns.PadWindow makes it, Window.lua:1015-1072.)
	local pad = CreateFrame("Frame", "UnrealWorldPadBack", UIParent)
	pad:Hide()
	U.Paint(pad, Backing)
	pad.title = CreateFrame("Frame", nil, pad)
	U.Paint(pad.title, TitleArt)
	pad.foot = CreateFrame("Frame", nil, pad)
	U.Paint(pad.foot, FootArt)
	function PadShow() pad:Show() RunTimers(0.2) end
	function PadGround() return Same(rawget(pad.backing, "__ctex"), ns.BackColor()) end
	function PadBar()
		for _, r in ipairs({ pad.title:GetRegions() }) do
			if r:GetObjectType() == "Texture" and rawget(r, "__layer") == "BACKGROUND" and r:IsShown()
				and not Same(rawget(r, "__ctex"), ns.BackColor()) then return false end
		end
		return true
	end
	PadShow()
	check("10a. the Gamepad UI's map window: Daylight UI's window color", PadGround() and PadBar())
end

-- ---- 10. its black look, taken with no reload (since 1.1.2: U.UseLook, Ui.lua:127-147) ----
-- Its black look swaps some colors outright (Ui.lua BLACK: its cream ink f1e6cf is dcdcdc there),
-- so the pack's palette must be the black one's, read again as its window opens.
local tookBlack = U.UseLook("black")
RunTimers(0.1)
check("10. UnrealWorld took its black look", tookBlack and U.Look() == "black", U.Look())
uw.ToggleOptions()
Advance(0.2)
RunTimers(0.1)
check("10. the Gamepad UI's map window, up all along: still Daylight UI's, its title strip too", PadGround() and PadBar())
U.UseLook("warm") RunTimers(0.2)
check("10. ... and through a look whose ground is another color, its settings open", PadGround() and PadBar())
U.UseLook("black") RunTimers(0.2)
_G.UnrealWorldPadBack:Hide()
U.UseLook("warm") RunTimers(0.1) PadShow()
check("10. ... and opened after a look taken while it was hidden", U.Look() ~= "black" and PadGround() and PadBar(), U.Look())
U.UseLook("black") RunTimers(0.1)
local dark = _G.UnrealWorldSettings
check("10. its settings window made again: Daylight UI's shell", dark ~= panel and ShellOf(dark) ~= nil)
local drop2 = Find(dark, function(f) return type(rawget(f, "toggle")) == "function" and type(rawget(f, "pop")) == "function" end)
if drop2 then
	drop2:Click()
	local picked, other
	for _, r in ipairs(drop2.rows) do
		if r.value == "en" then picked = r.text else other = r.text end
	end
	check("10. its black look's ink (dcdcdc) in the text ink, its gold in the value ink", picked and other
		and TextIs(picked, "VALUE") and TextIs(other, "TEXT") or false,
		other and table.concat({ other:GetTextColor() }, ","))
	drop2.close()
else
	check("10. found its dropdown again", false)
end
uw.CloseOptions()

-- ---- 11. "Like the game" (forever): the game's own pictures (Native.lua), left as it draws them ----
do
	local info = C_Texture and C_Texture.GetAtlasInfo
	C_Texture = C_Texture or {}
	C_Texture.GetAtlasInfo = function() return { width = 32, height = 32 } end   -- (its atlases are there)
	local took = U.UseLook("forever")
	RunTimers(0.1)
	check("11. UnrealWorld took its game look", took and U.Look() == "forever", U.Look())
	uw.ToggleOptions()
	Advance(0.2)
	RunTimers(0.1)
	local game = _G.UnrealWorldSettings
	check("11. its settings window made again, no Daylight UI shell on it", game ~= dark and ShellOf(game) == nil)
	local shelled = 0
	Each(game, function(f) if Kit.ButtonOf(f) then shelled = shelled + 1 end end)
	check("11. ... no Daylight UI button look in it", shelled == 0, shelled)
	uw.CloseOptions()
	C_Texture.GetAtlasInfo = info
end

return finish()
