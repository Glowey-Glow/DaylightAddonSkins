-- dui: Skins,Quests
-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Shortest Path: Forever 1.62's Clear journey button (UI/Tracker.lua:567-592: the game's
-- BigRedExitButtonTemplate, unnamed, on the section's head) in the docked Forever column, on Daylight UI's
-- real Window Skins and Quests and the real Packs/ShortestPathForever.lua.
local out, fails, checks = {}, {}, 0
local function check(tag, ok, detail)
	checks = checks + 1
	out[#out + 1] = (ok and "ok   " or "FAIL ") .. tag .. (detail ~= nil and ("  [" .. tostring(detail) .. "]") or "")
	if not ok then fails[#fails + 1] = tag end
end
do
	local exists, state = C_AddOns.DoesAddOnExist, C_AddOns.GetAddOnEnableState
	C_AddOns.DoesAddOnExist = function(n) if n == "ShortestPathForever" then return true end return exists(n) end
	C_AddOns.GetAddOnEnableState = function(n, ...) if n == "ShortestPathForever" then return 2 end return state(n, ...) end
end
local host = CreateFrame("Frame", "ForeverTrackerCompanion", UIParent)
host:SetSize(260, 300)
ForeverCore = {}
ForeverTrackerHost = { SavePosition = function() end, SetAttached = function() end, GetSettings = function() return {} end }
local function Section()
	local m = CreateFrame("Frame", nil, host)
	m:SetSize(260, 80)
	m.Header = CreateFrame("Frame", nil, m)
	m.Header:SetSize(260, 26)
	m.Header.Text = m.Header:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	m.Header.Text:SetText("Journey")
	m.Header.Background = m.Header:CreateTexture(nil, "BACKGROUND")
	m.EndLayout = function() end
	return m
end
local function Exit(head, kit)
	local b = CreateFrame("Button", nil, head)
	b:SetSize(16, 16)
	b.buttonArtKit = kit
	b:SetNormalTexture("Interface\\Buttons\\UI-Panel-Button-Up")
	return b
end
local journey = Section()
-- (The pack stops at its first lines without the addon: loaded again with it there, as in the game.)
ShortestPathForever = {}
local fh = assert(io.open(ADDON_ROOT .. "/Packs/ShortestPathForever.lua", "rb"))
local src = fh:read("*a"):gsub("^\239\187\191", "")
fh:close()
assert(loadstring(src, "@Packs/ShortestPathForever.lua"))("DaylightAddonSkins", NSOF.DaylightAddonSkins)
Login()
RunTimers(5)
local ns = NSOF.DaylightAddonSkins
FireAddonLoaded("ShortestPathForever")
Advance(3)
local Kit = ns.Kit
check("the pack ran with Daylight UI's Kit", type(Kit) == "table")
check("the section is dressed (docked column)", journey.Header.Background:GetAlpha() == 0)
-- The first journey: the button made on the head, then the layout.
local clear = Exit(journey.Header, "128-redbutton-exit")
local other = Exit(journey.Header, "128-redbutton-refresh")
journey:EndLayout()
local n = #{ clear:GetRegions() }
check("Clear journey is Daylight UI's close button", clear:GetNormalTexture():GetAlpha() == 0 and n > 1, n)
check("another red button on the head is left alone", other:GetNormalTexture():GetAlpha() == 1)
journey:EndLayout()
check("dressed once", #{ clear:GetRegions() } == n)

local errs = {}
for _, e in ipairs(ERRORS or {}) do errs[#errs + 1] = tostring(e):sub(1, 300) end
check("no Lua errors", #errs == 0, errs[1])
return table.concat(out, "\n") .. string.format("\n%s: %d checks, %d failed%s",
	#fails == 0 and "PASS" or "FAIL", checks, #fails, #fails > 0 and (" (" .. table.concat(fails, "; ") .. ")") or "")
