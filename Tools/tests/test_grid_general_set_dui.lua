-- dui: Skins
-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Addon Skins' copies of Daylight UI's own Look rows (All Windows > Look: font, accent, windows;
-- Grid.lua ns.DaylightLookGroups) save through Daylight UI's public me.SetSetting (API 1.26), as a
-- click on Daylight UI's own row: its checks run and SettingChanged names the plugin. Before, the
-- copies wrote DUI:Set("general", ...), an internal call (audit REVIEW-B-2, 2026-12-17).
-- 1. The Windows group is there, its first row Window Opacity (windowAlpha).
-- 2. Its set saves the value Daylight UI reads back (API.GetSetting).
-- 3. SettingChanged says source "plugin:DaylightAddonSkins" (me.SetSetting), not nil (DUI:Set).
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

Login()
RunTimers(1)
local ns = NSOF.DaylightAddonSkins
check("Addon Skins loaded", type(ns) == "table" and type(ns.DaylightLookGroups) == "function")
if type(ns) ~= "table" or type(ns.DaylightLookGroups) ~= "function" then return finish() end
local API = DaylightUI.API

local windows
for _, g in ipairs(ns.DaylightLookGroups("look")) do
	if g.label == ns.L["Daylight UI Windows"] then windows = g end
end
check("1. the Windows group is there", windows ~= nil)
if not windows then return finish() end
local row = windows.items[1]
check("1. ... its first row a slider (Window Opacity)", row and row.type == "slider", row and row.type)
if not row then return finish() end

local was = API.GetSetting("general", "windowAlpha")
local want = (was == 0.5) and 0.6 or 0.5
local heard
API.On("SettingChanged", function(scope, path, value, source)
	if scope == "general" and path == "windowAlpha" then heard = { value, source } end
end, "test")
row.set(want)
RunTimers(0.1)
check("2. saved: Daylight UI reads it back", math.abs((API.GetSetting("general", "windowAlpha") or -1) - want) < 0.001,
	API.GetSetting("general", "windowAlpha"))
check("3. saved as the plugin, through me.SetSetting", heard ~= nil and heard[2] == "plugin:DaylightAddonSkins",
	heard and tostring(heard[2]))
row.set(was)
return finish()
