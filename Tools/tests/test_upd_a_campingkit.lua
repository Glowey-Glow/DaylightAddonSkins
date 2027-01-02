-- dui: Skins
-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Camping Kit 1.14.1 on Daylight UI's real Window Skins, stand-ins from the kit's own shapes:
-- 1. Find a camp (CampSearch.lua, CampingKitSearchPanel): shell, X and buttons; a picked object's gold
--    ring in the accent, before and after a click; a result row made by a later fill dressed in it.
-- 2. The question of a player asking to join (CampJoin.lua, CampingKitJoinPopup): shell and buttons.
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
local function ShellOf(f)
	for _, c in ipairs({ f:GetChildren() }) do
		if MADE_BY[c] and MADE_BY[c]:find("Style.lua", 1, true) then return c end
	end
end

local function Settle(n)
	Advance(1)
	RunTimers(n or 2)
end
local function Red(parent)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b.Left, b.Middle, b.Right = b:CreateTexture(), b:CreateTexture(), b:CreateTexture()
	b:SetSize(80, 20)
	return b
end
Installed("CampingKit")
Login()
RunTimers(5)
local ns = NSOF.DaylightAddonSkins
WatchFails(ns)
FireAddonLoaded("CampingKit")
Settle()

local panel = CreateFrame("Frame", "CampingKitSearchPanel", UIParent, "BackdropTemplate")
panel:SetSize(400, 300)
panel.title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
panel.title:SetTextColor(1, 0.82, 0)
panel.search = Red(panel)
panel.buttons, panel.rows = {}, {}
for i = 1, 2 do
	local b = CreateFrame("Button", nil, panel)
	b.ring = b:CreateTexture(nil, "OVERLAY")
	b.ring:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
	if i == 1 then b.ring:SetVertexColor(1, 0.82, 0) else b.ring:SetVertexColor(0.55, 0.55, 0.55) end
	panel.buttons[i] = b
end
Settle()
local function Gold(t) return Same(rawget(t, "__vcolor"), { 1, 0.82, 0 }) and rawget(t, "__grad") == nil end
check("1. the search window wears the shell", ShellOf(panel) ~= nil)
check("1. its button is Daylight UI's", ns.Kit.ButtonOf(panel.search) ~= nil)
check("1. the object picked already: no gold ring", not Gold(panel.buttons[1].ring))
panel.buttons[2].ring:SetVertexColor(1, 0.82, 0)
check("1. one picked by a click: no gold ring", not Gold(panel.buttons[2].ring))
panel.buttons[2].ring:SetVertexColor(0.55, 0.55, 0.55)
check("1. ... let go again: its gray", Same(rawget(panel.buttons[2].ring, "__vcolor"), { 0.55, 0.55, 0.55 }))
local row = CreateFrame("Frame", nil, panel)
row.whisper = Red(row)
panel.rows[1] = row
panel:SetHeight(340)
check("1. a result's button dressed in the fill that made it", ns.Kit.ButtonOf(row.whisper) ~= nil)

local popup = CreateFrame("Frame", "CampingKitJoinPopup", UIParent, "BackdropTemplate")
popup:SetSize(300, 96)
popup.yes, popup.no = Red(popup), Red(popup)
Settle()
check("2. the join question wears the shell", ShellOf(popup) ~= nil)
check("2. its buttons are Daylight UI's", ns.Kit.ButtonOf(popup.yes) ~= nil and ns.Kit.ButtonOf(popup.no) ~= nil)
return finish()
