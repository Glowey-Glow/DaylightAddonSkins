-- dui: Skins
-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- UnrealWorld 1.1.3c's Questie menu (PadQuestie.lua:71-222: a named window, its pages unnamed frames on
-- it, each page making more buttons as a longer list asks for them) on Daylight UI's real Window Skins and
-- the real Packs/UnrealWorld.lua. The stand-in window below has the addon's pieces, not its code.
local out, fails, checks = {}, {}, 0
local function check(tag, ok, detail)
	checks = checks + 1
	out[#out + 1] = (ok and "ok   " or "FAIL ") .. tag .. (detail ~= nil and ("  [" .. tostring(detail) .. "]") or "")
	if not ok then fails[#fails + 1] = tag end
end
do
	local exists, state = C_AddOns.DoesAddOnExist, C_AddOns.GetAddOnEnableState
	C_AddOns.DoesAddOnExist = function(n) if n == "UnrealWorld" then return true end return exists(n) end
	C_AddOns.GetAddOnEnableState = function(n, ...) if n == "UnrealWorld" then return 2 end return state(n, ...) end
end
UnrealWorldAPI = { version = 4, Theme = function() return { look = "warm" } end }
Login()
RunTimers(5)
local ns = NSOF.DaylightAddonSkins
FireAddonLoaded("UnrealWorld")
Advance(1)
local Kit = ns.Kit
check("the pack ran with Daylight UI's Kit", type(Kit) == "table")

-- (What was given Daylight UI's button look: it keeps no shell of a button to ask for.)
local buttoned = {}
local realButton = Kit.Button
Kit.Button = function(b, ...) buttoned[b] = true return realButton(b, ...) end

local function Button(parent)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(120, 24)
	b.label = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	b.setText = function(t) b.label:SetText(t) end
	b.setText("Options")
	return b
end
local menu = CreateFrame("Frame", "UnrealWorldQuestieMenu", UIParent)
menu:SetSize(300, 200)
menu.edge = CreateFrame("Frame", nil, menu)
local page = CreateFrame("Frame", nil, menu)
local first = Button(page)
Advance(0.5)
check("the menu wears Daylight UI's shell", Kit.ShellOf(menu) ~= nil or Kit.ShellOf(menu.edge) ~= nil)
check("a button on its page has Daylight UI's look", buttoned[first] == true)
local late = Button(page)
Advance(0.5)
check("a button the page makes later too", buttoned[late] == true)
local own = CreateFrame("Frame", "SomeoneElsesMenu", UIParent)
local other = Button(CreateFrame("Frame", nil, own))
Advance(0.5)
check("another addon's button is left alone", not buttoned[other])

local errs = {}
for _, e in ipairs(ERRORS or {}) do errs[#errs + 1] = tostring(e):sub(1, 300) end
check("no Lua errors", #errs == 0, errs[1])
return table.concat(out, "\n") .. string.format("\n%s: %d checks, %d failed%s",
	#fails == 0 and "PASS" or "FAIL", checks, #fails, #fails > 0 and (" (" .. table.concat(fails, "; ") .. ")") or "")
