-- dui: Skins
-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- LFG Forever 3.5.0's "Player class" dropdown (core/filterpanel_playerclass.lua:214-217) on Daylight
-- UI's real Window Skins and Addon Skins' real Packs/LFGForever.lua. LFG Forever sizes it once, to
-- its longest choice in the game's font (core/filterpanel.lua:1108-1111: the widest of "All",
-- "Only A, B or C", "No A, B or C", "n selected" + 34 + 8). In the player's font a long choice is
-- wider: after the window is dressed the dropdown is widened to fit it (FitClassDropdown), never
-- narrowed. German class names here (the longest trio: "Only Priester, Schamane or Hexenmeister").
-- The stand-in measures text by its font: the game's font 7 px a byte, any other (the player's
-- font, which Daylight UI's walk puts on the dropdown's words) 9, a narrower one 5.
local out, fails, checks = {}, {}, 0
local function check(tag, ok, detail)
	checks = checks + 1
	out[#out + 1] = (ok and "ok   " or "FAIL ") .. tag .. (detail ~= nil and ("  [" .. tostring(detail) .. "]") or "")
	if not ok then fails[#fails + 1] = tag end
end

local GAME_FONT = "Fonts\\FRIZQT__.TTF"
local NARROW = "Fonts\\Narrow.ttf"
local function Per(path)
	if path == nil or path == GAME_FONT then return 7 end
	return path == NARROW and 5 or 9
end
do
	local mt = getmetatable(UIParent)
	local idx = mt.__index
	local function width(s)
		local f = rawget(s, "__font")
		return Per(f and f[1]) * #tostring(rawget(s, "__text") or "")
	end
	mt.__index = function(self, key)
		if key == "GetStringWidth" or key == "GetUnboundedStringWidth" then return width end
		return idx(self, key)
	end
end
CLASS_SORT_ORDER = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
LOCALIZED_CLASS_NAMES_MALE = { WARRIOR = "Krieger", PALADIN = "Paladin", HUNTER = "Jaeger", ROGUE = "Schurke",
	PRIEST = "Priester", SHAMAN = "Schamane", MAGE = "Magier", WARLOCK = "Hexenmeister", DRUID = "Druide" }
local LONGEST = "Only Priester, Schamane or Hexenmeister"

do
	local exists, state = C_AddOns.DoesAddOnExist, C_AddOns.GetAddOnEnableState
	C_AddOns.DoesAddOnExist = function(n) if n == "LFGForever" then return true end return exists(n) end
	C_AddOns.GetAddOnEnableState = function(n, ...) if n == "LFGForever" then return 2 end return state(n, ...) end
end
Login()
RunTimers(5)
local ns = NSOF.DaylightAddonSkins
-- (Its key / compartment opener, core/window.lua: the pack dresses the window from a hook on it.)
function LFGForever_ToggleWindow() if LFGForeverFrame then LFGForeverFrame:Show() end end
FireAddonLoaded("LFGForever")
Advance(1)
check("the pack ran with Daylight UI's Kit", type(ns.Kit) == "table")

-- LFG Forever's window (core/window.lua Prepare) with the filter panel's Player class dropdown:
-- WowStyle1DropdownTemplate's Text (Mainline/MenuTemplates.xml: GameFontHighlight, TOPLEFT 8 and
-- TOPRIGHT on the arrow), sized as MeasureLayout sizes it, in the game's font.
local function Build(name)
	local f = CreateFrame("Frame", name, UIParent)
	f.Content = CreateFrame("Frame", nil, f)
	local fp = CreateFrame("Frame", nil, f.Content)
	f.Content.FilterPanel = fp
	fp.FilterSections = {}
	local dd = CreateFrame("DropdownButton", nil, fp, "WowStyle1DropdownTemplate")
	dd.Text = dd:CreateFontString(nil, "ARTWORK")
	dd.Text:SetPoint("TOPLEFT", 8, -8)
	dd.Text:SetPoint("TOPRIGHT", -20, -8)
	local probe = fp:CreateFontString(nil, "ARTWORK")
	probe:SetText(LONGEST)
	local game = probe:GetStringWidth()
	dd:SetWidth(math.max(210, 34 + game) + 8)
	dd.Text:SetText("All")
	fp.PlayerClassDropdown = dd
	return f, dd, game
end

local f, dd, game = Build("LFGForeverFrame")
local before = dd:GetWidth()
LFGForever_ToggleWindow()
Advance(1)
Advance(1)
local font = dd.Text:GetFont()
check("the walk put the player's font on its words", font ~= GAME_FONT, font)
local wide = Per(font) * #LONGEST
check("sized by LFG Forever for the game's font", before == math.max(210, 34 + game) + 8, before)
check("in the player's wider font: widened", dd:GetWidth() > before, before .. " -> " .. tostring(dd:GetWidth()))
check("the longest choice fits (its width + LFG Forever's 42 of room)", dd:GetWidth() >= wide + 42,
	string.format("%s >= %d", tostring(dd:GetWidth()), wide + 42))
-- Shown again: no change.
local w1 = dd:GetWidth()
f:Hide()
f:Show()
Advance(1)
Advance(1)
check("shown again: the same width", dd:GetWidth() == w1, dd:GetWidth())

-- A narrower font: never narrowed.
dd.Text:SetFont(NARROW, 12, "")
f:Hide()
f:Show()
Advance(1)
Advance(1)
check("a narrower font: never narrowed", dd:GetWidth() == w1, dd:GetWidth())

local errs = {}
for _, e in ipairs(ERRORS or {}) do if string.find(tostring(e), "DaylightAddonSkins", 1, true) then errs[#errs + 1] = tostring(e):sub(1, 300) end end
check("no Addon Skins error", #errs == 0, errs[1])
return table.concat(out, "\n") .. string.format("\n%s: %d checks, %d failed%s",
	#fails == 0 and "PASS" or "FAIL", checks, #fails, #fails > 0 and (" (" .. table.concat(fails, "; ") .. ")") or "")
