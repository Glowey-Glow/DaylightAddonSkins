-- dui: Skins,InfoPanel
-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- LayerSwap's minimap button (Packs/LayerSwap.lua) reads the layer off LayerSwap's launcher
-- tooltip. While LayerSwap has no layer yet ("Detecting...") it reads once a second, for 240 s:
-- LayerSwap's own look for a layer (1.14.85 LayerSwap.lua:5124 Layer.POLL_FOR = 240, :5421). LayerSwap
-- starts that look over on a landing with the layer unread (Layer.flightWatch :5353-5364, by
-- UnitOnTaxi("player")) and on Layer.want (:5398-5406: its panel opening, a layer asked for). Audit
-- COUNTER-OPT-3 (2026-12-17): the button's 240 s started over only on a zone change, a transfer or
-- a group change, so after those LayerSwap went on looking while the button read once per event.
-- 1. Unknown at login: read once a second, and no more after 240 s.
-- 2. A click on the button after that: reads once a second again.
-- 3. A landing after 240 s: reads once a second again.
-- 4. LayerSwap's panel shown after 240 s: reads once a second again.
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

-- LayerSwap installed, its launcher on LibDataBroker (LayerSwap.lua:9024), its tooltip's second
-- line the layer ("Detecting..." while unread, LayerSwap's English words).
do
	local exists, state = C_AddOns.DoesAddOnExist, C_AddOns.GetAddOnEnableState
	C_AddOns.DoesAddOnExist = function(n) if n == "LayerSwap" then return true end return exists(n) end
	C_AddOns.GetAddOnEnableState = function(n, ...) if n == "LayerSwap" then return 2 end return state(n, ...) end
end
local reads, layerLine = 0, "Detecting..."
local launcher = { type = "launcher", OnClick = function() end,
	OnTooltipShow = function(tt) reads = reads + 1 tt:AddLine("LayerSwap") tt:AddLine(layerLine) end }
local LDB = { GetDataObjectByName = function(_, name) if name == "LayerSwap" then return launcher end end }
local prevStub = LibStub
LibStub = setmetatable({}, { __call = function(_, name, silent)
	if name == "LibDataBroker-1.1" then return LDB end
	if type(prevStub) == "table" or type(prevStub) == "function" then return prevStub(name, silent) end
end })
local taxi = false
UnitOnTaxi = function() return taxi end

-- (The pack runs only with LayerSwap's saved settings there as it loads, Packs/LayerSwap.lua:82:
-- loaded again here, LayerSwapDB set.)
LayerSwapDB = {}
do
	local f = assert(io.open((rawget(_G, "ADDON_ROOT") or ".") .. "/Packs/LayerSwap.lua", "rb"))
	local src = f:read("*a")
	f:close()
	assert(loadstring(src, "@DaylightAddonSkins/Packs/LayerSwap.lua"))("DaylightAddonSkins", NSOF.DaylightAddonSkins)
end
FireAddonLoaded("LayerSwap")
Login()
RunTimers(5)
Advance(1)
local ns = NSOF.DaylightAddonSkins
check("Addon Skins loaded", type(ns) == "table")

-- The button: a child of the minimap whose words read "Layer: ...".
local dock
for _, c in ipairs({ Minimap:GetChildren() }) do
	for _, r in ipairs({ c:GetRegions() }) do
		if r.GetText and type(r:GetText()) == "string" and r:GetText():find("^Layer") then dock = c end
	end
end
check("the button is on the minimap", dock ~= nil)
if not dock then return finish() end
dock:Show()

local function Rate(seconds)
	local before = reads
	Advance(seconds, 0.25)
	return reads - before
end
check("1. unknown: read about once a second", Rate(10) >= 8)
Advance(240, 0.5)
check("1. after 240 s: no more reads", Rate(10) == 0, reads)

local click = dock:GetScript("OnClick")
click(dock, "LeftButton")
check("2. a click after 240 s: reads once a second again", Rate(10) >= 8)
Advance(240, 0.5)
check("2. and stops 240 s later", Rate(10) == 0)

taxi = true
Fire("UPDATE_MOUSEOVER_UNIT")
Advance(1)
taxi = false
Fire("UPDATE_MOUSEOVER_UNIT")
Advance(0.5)
check("3. a landing after 240 s: reads once a second again", Rate(10) >= 8)
Advance(240, 0.5)
check("3. and stops 240 s later", Rate(10) == 0)

-- (Made on its first opening, shown: dressed as it's made, by the pack's watch.)
local panel = CreateFrame("Frame", "LayerSwapPanel", UIParent)
check("4. LayerSwap's panel opened the first time after 240 s: reads once a second again", Rate(10) >= 8)
Advance(240, 0.5)
check("4. and stops 240 s later", Rate(10) == 0)
panel:Hide()
Advance(1)
panel:Show()
check("4. opened again after 240 s: reads once a second again", Rate(10) >= 8)

layerLine = "Layer B"
Advance(2)
check("the layer known: the button says it", dock and select(1, (function()
	for _, r in ipairs({ dock:GetRegions() }) do
		if r.GetText and r:GetText() == "Layer: B" then return true end
	end
	return false
end)()))
check("the layer known: reads stop", Rate(10) == 0)
return finish()
