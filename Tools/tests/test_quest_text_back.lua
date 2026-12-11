-- luacheck: ignore 111 112 113 (the stand-in's globals, set and read here)
-- Quest text colors put back (Packs/BlizzardFallbacks.lua, SystemSkinsOn and QuestTextBack). The
-- quest text the world map's quest log shares with the quest window gets the game's colors back
-- when that window closes, unless Daylight UI's own skins dress the map. With Daylight UI's Skins
-- module OFF every Skins setting reads nil (DaylightUI/Core.lua:924-937), and nil was taken as
-- "Daylight UI dresses the map": the text stayed lit on the map's parchment. Run on stand-ins:
-- 1. Skins module off: the colors come back.
-- 2. Skins on, the map's switch on (2.8.3 windows.map): left to Daylight UI.
-- 3. Skins on, the map's switch off: the colors come back.
local out, fails, checks = {}, {}, 0
local function check(tag, ok, detail)
	checks = checks + 1
	out[#out + 1] = (ok and "ok   " or "FAIL ") .. tag .. (detail ~= nil and ("  [" .. tostring(detail) .. "]") or "")
	if not ok then fails[#fails + 1] = tag end
end

local f = assert(io.open((rawget(_G, "ADDON_ROOT") or ".") .. "/Packs/BlizzardFallbacks.lua", "rb"))
local src = f:read("*a")
f:close()
local a = src:find("local QUEST_SHARED_HEADS", 1, true)
local b = src:find("\nlocal function InQuestWindows", 1, true)
check("BlizzardFallbacks.lua has SystemSkinsOn and QuestTextBack", a and b)
local chunk = src:sub(a, b) .. "\nreturn QuestTextBack\n"

local function Run(moduleOn, settings)
	local unlit = {}
	local desc = { GetObjectType = function() return "FontString" end }
	local env = setmetatable({
		ns = { ModuleOn = function(name) return name == "Skins" and moduleOn end },
		Setting = function(scope, path) if scope == "Skins" then return settings[path] end end,
		Usable = function(x) return type(x) == "table" end,
		QuestInfoDescriptionText = desc,
		GetMaterialTextColors = function() return { 0.2, 0.1, 0 }, { 0, 0, 0 } end,
	}, { __index = _G })
	env._G = env
	local fn = assert(loadstring(chunk, "@BlizzardFallbacks.lua(QuestTextBack)"))
	setfenv(fn, env)
	local Back = fn()
	Back({ Unlight = function(fs) if fs ~= nil then unlit[fs] = true end end })
	return unlit[desc] == true
end

-- 1. (Module off: Daylight UI's GetSetting answers nil for every Skins path.)
check("1. Skins module off: quest text gets the game's colors back", Run(false, {}))
-- 2.
check("2. Skins on, map switch on: left to Daylight UI", not Run(true, { ["windows.map"] = true }))
-- 3.
check("3. Skins on, map switch off: colors back", Run(true, { ["windows.map"] = false }))

return table.concat(out, "\n") .. string.format("\n%s: %d checks, %d failed%s",
	#fails == 0 and "PASS" or "FAIL", checks, #fails, #fails > 0 and (" (" .. table.concat(fails, "; ") .. ")") or "")
