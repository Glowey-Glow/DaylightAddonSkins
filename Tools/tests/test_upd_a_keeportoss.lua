-- dui: Skins
-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Keep or Toss 2.12.0 on Daylight UI's real Window Skins, stand-ins from its own shapes:
-- 1. Its question (Dialog.lua, KeepOrTossDialog) asked with none of its windows open, as a bag item's
--    menu and the vendor button now do: shell, the game's dialog tile off, buttons.
-- 2. The sell button on the vendor window (MerchantSell.lua, KeepOrTossMerchantSell): the slot edge and
--    ground off, a quiet hover, its coin and icon kept.
-- 3. A New mark (Native.lua NewMark): the glow off, the word in the accent.
local out, fails, checks = {}, {}, 0
local FAILED = {}
local function check(tag, ok, detail)
	checks = checks + 1
	out[#out + 1] = (ok and "ok   " or "FAIL ") .. tag .. (detail ~= nil and ("  [" .. tostring(detail) .. "]") or "")
	if not ok then fails[#fails + 1] = tag end
end
local function finish()
	local errs = {}
	for i = 1, #ERRORS do errs[#errs + 1] = ERRORS[i]:sub(1, 400) end
	check("no Lua errors", #errs == 0, #errs)
	-- (A pack that fails is switched off quietly: ns.Fail.)
	check("no pack switched off by an error", #FAILED == 0, table.concat(FAILED, " | "))
	return table.concat(out, "\n") .. string.format("\n%s: %d checks, %d failed%s\n%s",
		#fails == 0 and "PASS" or "FAIL", checks, #fails, #fails > 0 and (" (" .. table.concat(fails, "; ") .. ")") or "",
		table.concat(errs, "\n--\n"))
end

-- The client, where the harness is simpler: draw layers, color textures, vertex colors.
do
	local mt = getmetatable(UIParent)
	local idx = mt.__index
	local function region(kind)
		return function(s, name, layer, font, sub)
			local r = idx(s, "Create" .. kind)(s, name)
			rawset(r, "__layer", layer or "ARTWORK")
			rawset(r, "__sub", sub or 0)
			if kind == "FontString" then rawset(r, "__fontobj", font) end
			return r
		end
	end
	local M = {
		CreateTexture = region("Texture"), CreateFontString = region("FontString"),
		GetDrawLayer = function(s) return rawget(s, "__layer") or "ARTWORK", rawget(s, "__sub") or 0 end,
		SetColorTexture = function(s, r, g, b, a) rawset(s, "__ctex", { r, g, b, a or 1 }) rawset(s, "__atlas", nil) end,
		SetAtlas = function(s, a) rawset(s, "__atlas", a) rawset(s, "__ctex", nil) end,
		SetGradient = function(s, o, lo, hi) rawset(s, "__grad", { o, lo, hi }) end,
		SetVertexColor = function(s, r, g, b, a) rawset(s, "__vcolor", { r, g, b, a }) end,
	}
	mt.__index = function(self, k)
		local m = M[k]
		if m then return m end
		return idx(self, k)
	end
end
local function Installed(...)
	local names = {}
	for _, n in ipairs({ ... }) do names[n] = true end
	local exists, state = C_AddOns.DoesAddOnExist, C_AddOns.GetAddOnEnableState
	C_AddOns.DoesAddOnExist = function(n) return names[n] or exists(n) end
	C_AddOns.GetAddOnEnableState = function(n, ...) if names[n] then return 2 end return state(n, ...) end
	local loaded = C_AddOns.IsAddOnLoaded
	C_AddOns.IsAddOnLoaded = function(n) if names[n] then return true, true end return loaded(n) end
end
local function WatchFails(ns)
	local orig = ns.Fail
	ns.Fail = function(key, err)
		FAILED[#FAILED + 1] = tostring(key) .. ": " .. tostring(err)
		return orig(key, err)
	end
end
local function Same(a, b)
	if type(a) ~= "table" or type(b) ~= "table" then return false end
	for i = 1, 3 do if math.abs((a[i] or 0) - (b[i] or 0)) > 0.01 then return false end end
	return true
end
local function Hidden(t) return rawget(t, "__shown") == false or (rawget(t, "__alpha") or 1) == 0 end
local function Wash(t, a)
	local c = rawget(t, "__ctex")
	return c ~= nil and Same(c, { 1, 1, 1 }) and (a == nil or math.abs(c[4] - a) < 0.005)
end
local function ShellOf(f)
	for _, c in ipairs({ f:GetChildren() }) do
		if MADE_BY[c] and MADE_BY[c]:find("Style.lua", 1, true) then return c end
	end
end

local function Settle(n)
	Advance(1)
	RunTimers(n or 2)
end
Installed("KeepOrToss")
KeepOrTossDB = { theme = "blizzard", looksRetired = true }
KeepOrTossFrame = CreateFrame("Frame", "KeepOrTossFrame", UIParent)
KeepOrTossFrame:Hide()
Login()
RunTimers(5)
local ns = NSOF.DaylightAddonSkins
WatchFails(ns)
FireAddonLoaded("KeepOrToss")
Settle()

local ask = CreateFrame("Frame", "KeepOrTossDialog", UIParent, "BackdropTemplate")
ask:SetSize(340, 140)
ask.dialogSliced, ask.dialogBack = true, ask:CreateTexture(nil, "BACKGROUND")
ask.TopEdge = ask:CreateTexture(nil, "BORDER")
local yes = CreateFrame("Button", nil, ask, "UIPanelButtonTemplate")
yes.Left, yes.Middle, yes.Right = yes:CreateTexture(), yes:CreateTexture(), yes:CreateTexture()
yes:SetSize(90, 22)
Settle()
check("1. asked with no window open: the shell", ShellOf(ask) ~= nil)
check("1. ... the dialog tile off", Hidden(ask.dialogBack))
check("1. ... its button dressed", ns.Kit.ButtonOf(yes) ~= nil)

MerchantFrame = MerchantFrame or CreateFrame("Frame", "MerchantFrame", UIParent)
local b = CreateFrame("Button", "KeepOrTossMerchantSell", MerchantFrame)
b:SetSize(32, 32)
b.ground, b.icon = b:CreateTexture(nil, "BACKGROUND"), b:CreateTexture(nil, "ARTWORK")
b.edge, b.coin = b:CreateTexture(nil, "ARTWORK"), b:CreateTexture(nil, "OVERLAY")
local hl = b:CreateTexture(nil, "HIGHLIGHT")
b.GetHighlightTexture = function() return hl end
local function Mark(parent)
	local m = CreateFrame("Frame", nil, parent)
	m.words, m.glow = m:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"), m:CreateTexture(nil, "BACKGROUND")
	m.words:SetTextColor(1, 0.82, 0)
	m.glow:SetAtlas("collections-newglow")
	return m
end
b.newMark = Mark(b)
Settle()
check("2. the sell button: slot edge and ground off", Hidden(b.edge) and Hidden(b.ground))
check("2. ... its icon and coin kept", not Hidden(b.icon) and not Hidden(b.coin))
check("2. ... a quiet white hover", Wash(hl, 0.12))
check("3. its New mark: no glow, the word in the accent",
	Hidden(b.newMark.glow) and Same({ b.newMark.words:GetTextColor() }, { ns.AccentOf("KeepOrToss") }))
return finish()
