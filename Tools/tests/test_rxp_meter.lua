-- luacheck: ignore 111 112 113 (the stand-in's globals, set and read here)
-- Guide docks (RestedXP, OpenXP, Polestar: Packs/RXPGuides.lua PanelSpan, shared as
-- ns.TrackerDock) under the minimap's panel with Daylight UI's damage meter slid out beside the map:
-- the guide keeps the minimap's part of the panel, not the panel with the meter in it (the 1.20.3
-- fix). Since Daylight UI 2.5.6 the "meter" frame (DaylightUIDamageMeter) is only the meter's
-- detached window and stays hidden while the meter is docked, so it can't say the meter is out;
-- DUI.MinimapSpan (the minimap's box) decides first. RXPGuides.lua's own MapBox and WithoutMeter,
-- run on stand-ins.
local out, fails, checks = {}, {}, 0
local function check(tag, ok, detail)
	checks = checks + 1
	out[#out + 1] = (ok and "ok   " or "FAIL ") .. tag .. (detail and ("  [" .. tostring(detail) .. "]") or "")
	if not ok then fails[#fails + 1] = tag end
end

local f = assert(io.open((rawget(_G, "ADDON_ROOT") or ".") .. "/Packs/RXPGuides.lua", "rb"))
local src = f:read("*a")
f:close()
local a = src:find("local function MapBox()", 1, true)
local b = src:find("local function PanelSpan", 1, true)
check("RXPGuides.lua has MapBox and WithoutMeter before PanelSpan", a and b and b > a)
local chunk = src:sub(a, b - 1) .. "\nreturn WithoutMeter"

local function frame(l, r, shown)
	return { GetObjectType = function() return "Frame" end, GetLeft = function() return l end,
		GetRight = function() return r end, GetEffectiveScale = function() return 1 end,
		IsVisible = function() return shown end }
end

-- span: what DUI.MinimapSpan answers (boxLeft, boxRight), or nil for an older Daylight UI.
local function Build(span, meter, map)
	local frames = { meter = meter, minimap = map }
	local ns = {
		Usable = function(x) return type(x) == "table" and type(x.GetObjectType) == "function" end,
		SafeBool = function(v) return v == true end,
		SafeNumber = function(v) return type(v) == "number" and v or nil end,
	}
	local env = setmetatable({
		ns = ns,
		API = { GetFrame = function(k) return frames[k] end },
		UIParent = { GetEffectiveScale = function() return 1 end },
		DaylightUI = span and { MinimapSpan = function() return span[1], span[2] end } or {},
	}, { __index = _G })
	env._G = env
	local fn = assert(loadstring(chunk, "@RXPGuides.lua(slice)"))
	setfenv(fn, env)
	return fn()
end

local hidden = frame(0, 0, false)   -- 2.5.6: the detached meter window, hidden while docked

-- The panel: the meter out on the left (20..410), the minimap's box on the right (610..830).
local W = Build({ 610, 830 }, hidden, frame(620, 820, true))
local l, r = W(20, 830)
check("meter docked and out on the left, meter frame hidden: the minimap's part", l == 610 and r == 830, l .. ".." .. r)
l, r = W(610, 830)
check("meter folded: the panel as it is", l == 610 and r == 830, l .. ".." .. r)

-- The meter out on the right of the map.
W = Build({ 20, 240 }, hidden, frame(30, 230, true))
l, r = W(20, 650)
check("meter out on the right: the minimap's part", l == 20 and r == 240, l .. ".." .. r)

-- A frameless round map (Daylight UI's bare look): its box is the map picture, 10 px in from the
-- panel's edges. The guide keeps the panel's outer edges (1.20.1), less the meter.
W = Build({ 620, 820 }, hidden, frame(620, 820, true))
l, r = W(610, 830)
check("bare map, meter folded: the panel's outer edges", l == 610 and r == 830, l .. ".." .. r)
l, r = W(20, 830)
check("bare map, meter out on the left: the panel's edge mirrored on the meter's side", l == 610 and r == 830, l .. ".." .. r)

-- An older Daylight UI without MinimapSpan: the shown meter frame still trims it.
W = Build(nil, frame(30, 600, true), frame(620, 820, true))
l, r = W(20, 830)
check("no MinimapSpan, meter frame shown on the left: trimmed to the map's side", l == 610 and r == 830, l .. ".." .. r)
W = Build(nil, hidden, frame(620, 820, true))
l, r = W(20, 830)
check("no MinimapSpan, no meter shown: the panel as it is", l == 20 and r == 830, l .. ".." .. r)

return table.concat(out, "\n") .. string.format("\n%s: %d checks, %d failed%s",
	#fails == 0 and "PASS" or "FAIL", checks, #fails, #fails > 0 and (" (" .. table.concat(fails, "; ") .. ")") or "")
