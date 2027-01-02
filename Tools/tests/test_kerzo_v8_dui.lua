-- dui: Skins
-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- KerzoInternalLibrary's shared frames (Kerzo Quest Expansion 3.1, Kerzo Classic Quest Log 8) on
-- Daylight UI's real Window Skins, as stand-ins built to the library's own shapes (Rev 11:
-- CreateConfirmDialog, the menu levels' crearMarcoNivel, WhatsNew's bubble and parchment). Runs
-- without the addons; test_kerzo_real_dui.lua runs the addons themselves where they can be read.
local out, fails, checks, FAILED = {}, {}, 0, {}
local function check(tag, ok, detail)
	checks = checks + 1
	out[#out + 1] = (ok and "ok   " or "FAIL ") .. tag .. (detail ~= nil and ("  [" .. tostring(detail) .. "]") or "")
	if not ok then fails[#fails + 1] = tag end
end
do
	local mt = getmetatable(UIParent)
	local idx = mt.__index
	local function region(kind)
		return function(s, name, layer, _, sub)
			local r = idx(s, "Create" .. kind)(s, name)
			rawset(r, "__layer", layer or "ARTWORK")
			rawset(r, "__sub", sub or 0)
			return r
		end
	end
	local M = {
		CreateTexture = region("Texture"), CreateFontString = region("FontString"),
		GetDrawLayer = function(s) return rawget(s, "__layer") or "ARTWORK", rawget(s, "__sub") or 0 end,
		SetColorTexture = function(s, r, g, b, a) rawset(s, "__ctex", { r, g, b, a or 1 }) end,
		SetVertexColor = function(s, r, g, b, a) rawset(s, "__vcolor", { r, g, b, a or 1 }) end,
		GetVertexColor = function(s) local c = rawget(s, "__vcolor") or { 1, 1, 1, 1 } return c[1], c[2], c[3], c[4] end,
		GetAtlas = function() return nil end,
		SetBackdrop = function(s, b) rawset(s, "__bd", b or false) end,
		GetBackdrop = function(s) return rawget(s, "__bd") or nil end,
		SetBackdropBorderColor = function(s, ...) rawset(s, "__edge", { ... }) end,
	}
	mt.__index = function(self, k) if M[k] then return M[k] end return idx(self, k) end
	local exists, state, loaded = C_AddOns.DoesAddOnExist, C_AddOns.GetAddOnEnableState, C_AddOns.IsAddOnLoaded
	local K = "Kerzo Quest Expansion"
	C_AddOns.DoesAddOnExist = function(n) return n == K or exists(n) end
	C_AddOns.GetAddOnEnableState = function(n, ...) if n == K then return 2 end return state(n, ...) end
	C_AddOns.IsAddOnLoaded = function(n) if n == K then return true, true end return loaded(n) end
end
local function ShellOf(f)
	for _, c in ipairs({ f:GetChildren() }) do
		if MADE_BY[c] and MADE_BY[c]:find("Style.lua", 1, true) then return c end
	end
end
local function Gone(t) return rawget(t, "__shown") == false or (rawget(t, "__alpha") or 1) == 0 end

-- The library: its calls make their frames the first time.
local UI = { Settings = {}, About = {}, WhatsNew = {}, Alts = {}, BNetFriends = {}, Widgets = {}, ContextMenu = {} }
LibStub = setmetatable({ GetLibrary = function(_, n) if n == "KerzoInternalLibrary-1.0" then return { UI = UI } end end },
	{ __call = function(s, n) return s:GetLibrary(n) end })
local GOLDBOX = { edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", edgeSize = 24 }
function UI.Widgets.CreateConfirmDialog()
	local d = CreateFrame("Frame", "KIL_ConfirmDialog", UIParent, "BackdropTemplate")
	d:SetBackdrop(GOLDBOX)
	d._texto = d:CreateFontString()
	for _, k in ipairs({ "BotonAceptar", "BotonAceptarSeguro", "BotonCancelar" }) do d[k] = CreateFrame("Button", nil, d) end
	-- (Its secure button makes the box protected.)
	rawset(d, "IsProtected", function() return true, false end)
	rawset(d, "HookScript", function(s, ev, fn)
		if COMBAT then error("HookScript on a protected frame in a fight") end
		return UIParent.HookScript(s, ev, fn)
	end)
	return d
end
function UI.ContextMenu.Open()
	local m = KIL_ContextMenu_Nivel1
	if not m then
		m = CreateFrame("Frame", "KIL_ContextMenu_Nivel1", UIParent, "BackdropTemplate")
		local b = CreateFrame("Button", nil, m)
		b._hoverBg, b._txt, b._ico, b._flecha = b:CreateTexture(), b:CreateFontString(), b:CreateTexture(), b:CreateTexture()
		b._kilBordes = { b:CreateTexture(nil, "BORDER") }
		m._botones = { b }
	end
	m:SetBackdrop(GOLDBOX)
	m:SetBackdropBorderColor(0.72, 0.55, 0.22, 0.95)
	m._botones[1]._txt:SetTextColor(1, 0.82, 0.2)
	m:Show()
end

local ns = NSOF.DaylightAddonSkins
local orig = ns.Fail
ns.Fail = function(key, err) FAILED[#FAILED + 1] = tostring(key) .. ": " .. tostring(err) return orig(key, err) end
FireAddonLoaded("Kerzo Quest Expansion")
Login()
Advance(2)
RunTimers(3)
local C = ns.Colors()
local function TextIs(fs, ink) local r, g = fs:GetTextColor() return math.abs(r - C[ink][1]) + math.abs(g - C[ink][2]) < 0.02 end

-- A question first asked in a fight: untouched until it ends.
COMBAT = true
local d = UI.Widgets:CreateConfirmDialog()
Advance(0.5)
check("question first asked in a fight: left alone", d:GetBackdrop() ~= nil and ShellOf(d) == nil)
COMBAT = false
Fire("PLAYER_REGEN_ENABLED")
Advance(1)
RunTimers(2)
check("... and dressed once it's over", d:GetBackdrop() == nil and ShellOf(d) ~= nil and TextIs(d._texto, "TEXT"))

-- A menu, in the frame it opens, and again (it sets its own look each time).
for i = 1, 2 do
	UI.ContextMenu:Open()
	local m = KIL_ContextMenu_Nivel1
	check("menu opened, time " .. i .. ": flat, its gold words the label ink", m:GetBackdrop().edgeFile:find("WHITE8X8", 1, true) ~= nil
		and rawget(m, "__edge")[1] == 1 and rawget(m, "__edge")[2] == 1 and TextIs(m._botones[1]._txt, "LABEL"))
end

-- What's New: the speech bubble and the notes keep their light ground under dark words.
local w = CreateFrame("Frame", "KIL_KQE_WhatsNewModal", UIParent, "BackdropTemplate")
w.CancelarTemporizadoresBocadillo = function() end
local band, bubble = CreateFrame("Frame", nil, w), CreateFrame("Frame", nil, w)
local bandBack, title = band:CreateTexture(nil, "BACKGROUND"), band:CreateFontString()
title:SetTextColor(1, 0.82, 0)
local white, words = bubble:CreateTexture(nil, "BACKGROUND"), bubble:CreateFontString()
white:SetColorTexture(1, 1, 1, 1)
words:SetTextColor(0.09, 0.1, 0.12)
Fire("GLOBAL_MOUSE_UP", "LeftButton")
Advance(1)
RunTimers(2)
check("What's New: the shell, its band off, its name the value ink", ShellOf(w) ~= nil and Gone(bandBack) and TextIs(title, "VALUE"))
title:SetTextColor(1, 0.82, 0)
check("... and after the library colors it again", TextIs(title, "VALUE"))
check("What's New: the speech bubble stays white with dark words", not Gone(white) and rawget(white, "__ctex")[4] == 1 and words:GetTextColor() < 0.2)

check("no Lua errors", #ERRORS == 0, table.concat(ERRORS, " | "):sub(1, 600))
check("no pack switched off by an error", #FAILED == 0, table.concat(FAILED, " | "))
return table.concat(out, "\n") .. string.format("\n%s: %d checks, %d failed%s", #fails == 0 and "PASS" or "FAIL", checks, #fails,
	#fails > 0 and (" (" .. table.concat(fails, "; ") .. ")") or "")
