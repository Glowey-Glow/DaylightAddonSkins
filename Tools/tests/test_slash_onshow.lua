-- dui: Skins
-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- No hook on other addons' slash commands (owner decision 2026-12-08): the packs for Curator,
-- Forever Leveling BiS, Guildy, High Fidelity World Map, LFG Forever, LayerSwap, LootTriage and
-- TrueshotLodge no longer hooksecurefunc a SlashCmdList entry. Their windows are found as they're
-- made (Core.lua's frame-made looks) and dressed on every show by their own OnShow hooks, however
-- they open. Two needed a signal of their own:
--   * LootTriage's settings window has no name: a frame of its kind made (SettingsWindow.lua Build,
--     CreateFrame("Frame", nil, nil, "ButtonFrameTemplate")) lets the looks find it.
--   * High Fidelity World Map's map buttons, made by /hfwm on|off|toggle with no options change:
--     heard as either is made by name.
-- On Daylight UI's real Skins engine and Addon Skins' real packs; the addons are stand-ins with
-- the names and fields the packs read (taken from their real source, named at each).
local out, fails, checks = {}, {}, 0
local function check(tag, ok, detail)
	checks = checks + 1
	out[#out + 1] = (ok and "ok   " or "FAIL ") .. tag .. (detail and ("  [" .. tostring(detail) .. "]") or "")
	if not ok then fails[#fails + 1] = tag end
end

local ADDON = "DaylightAddonSkins"
local SLASH = { Curator = "CURATOR", Guildy = "GUILDY", LFGForever = "LFGFOREVER", LayerSwap = "LAYERSWAP",
	LootTriage = "LOOTTRIAGE", TrueshotLodge = "TRUESHOTLODGE", HighFidelityWorldMap = "ACECONSOLE_HFWM" }

-- ---- the addons: installed and on (as the client's addon list says), their slash commands and
-- saved settings, before they "load" ----
local FAKE = { Curator = true, Guildy = true, LFGForever = true, LayerSwap = true, LootTriage = true,
	TrueshotLodge = true, HighFidelityWorldMap = true }
do
	local exists, state = C_AddOns.DoesAddOnExist, C_AddOns.GetAddOnEnableState
	C_AddOns.DoesAddOnExist = function(n) if FAKE[n] then return true end return exists(n) end
	C_AddOns.GetAddOnEnableState = function(n, ...) if FAKE[n] then return 2 end return state(n, ...) end
end
SlashCmdList = SlashCmdList or {}
for _, name in pairs(SLASH) do SlashCmdList[name] = function() end end
SlashCmdList.ACECONSOLE_HFWMFOREVER = function() end
-- HFWM's AceDB profile (Profile() in the pack: AceDB's registry entry whose sv is the saved table):
-- its toggle button and cave map off at the start, so the pack's watches for them stop.
HighFidelityWorldMapDB = {}
local hfwmProfile = { enabled = true, toggleButtonEnabled = false, caveEnabled = false }
local hfwmDB = { sv = HighFidelityWorldMapDB, profile = hfwmProfile }
local fakeAceDB = { db_registry = { [hfwmDB] = true } }
if type(LibStub) == "table" then
	LibStub.libs = LibStub.libs or {}
	if not LibStub.libs["AceDB-3.0"] then LibStub.libs["AceDB-3.0"] = fakeAceDB else
		LibStub.libs["AceDB-3.0"].db_registry = LibStub.libs["AceDB-3.0"].db_registry or {}
		LibStub.libs["AceDB-3.0"].db_registry[hfwmDB] = true
	end
else
	LibStub = setmetatable({ libs = { ["AceDB-3.0"] = fakeAceDB } }, {
		__call = function(self, name) return self.libs[name] end })
end

Login()
RunTimers(5)
local ns = NSOF[ADDON]
check("Addon Skins loaded", type(ns) == "table" and type(ns.Watch) == "function")
if not (type(ns) == "table" and ns.Watch) then
	return table.concat(out, "\n") .. string.format("\nFAIL: %d checks, %d failed", checks, #fails)
end

-- Each addon loads now (Daylight UI's Skins engine runs the pack).
for _, folder in ipairs({ "Curator", "Guildy", "LFGForever", "LayerSwap", "LootTriage", "TrueshotLodge", "HighFidelityWorldMap" }) do
	FireAddonLoaded(folder)
end
RunTimers(1)
RunTimers(1)
local Kit = ns.Kit
check("the packs ran with Daylight UI's Kit", type(Kit) == "table" and type(Kit.Window) == "function")
if type(Kit) ~= "table" then
	return table.concat(out, "\n") .. string.format("\nFAIL: %d checks, %d failed", checks, #fails)
end

-- 1. No hook of Addon Skins' on any slash command.
local slashHooks = {}
for _, h in ipairs(HOOKS) do
	if h[1] == SlashCmdList and string.find(h[3], ADDON, 1, true) then slashHooks[#slashHooks + 1] = tostring(h[2]) end
end
check("no hooksecurefunc on SlashCmdList from Addon Skins (packs run)", #slashHooks == 0, table.concat(slashHooks, ", "))
-- (Forever Leveling BiS's pack only runs with the addon loaded as Addon Skins loads: its file read.)
local readOld = {}
for _, file in ipairs({ "Curator", "ForeverLevelingBiS", "Guildy", "HighFidelityWorldMap", "LFGForever", "LayerSwap",
	"LootTriage", "TrueshotLodge" }) do
	local n = 0
	for line in io.lines(ADDON_ROOT .. "/Packs/" .. file .. ".lua") do
		n = n + 1
		local code = line:gsub("%-%-.*$", "")
		if code:find("Hook[%w]*%(%s*[%w_%.]*[Ss]lash") then readOld[#readOld + 1] = file .. ":" .. n end
	end
end
check("no pack file hooks a slash command (Forever Leveling BiS too)", #readOld == 0, table.concat(readOld, ", "))

-- The looking frame (Core.lua's watcher: the one Core.lua made with an OnUpdate).
local watcher
for f, file in pairs(MADE_BY) do
	if string.find(file, ADDON .. "/Core.lua", 1, true) and f:GetScript("OnUpdate") then watcher = f end
end
check("the late-window looking frame is there", watcher ~= nil)
local function Drive()
	-- (What the client does each frame: a shown frame's OnUpdate runs.)
	for _ = 1, 20 do
		if not (watcher and watcher:IsShown()) then return end
		watcher:GetScript("OnUpdate")(watcher, 0.01)
	end
end
-- What the Kit was asked to dress.
local windowed, buttoned = {}, {}
local kitWindow, kitButton = Kit.Window, Kit.Button
Kit.Window = function(f, ...) windowed[f] = true return kitWindow(f, ...) end
Kit.Button = function(b, ...) buttoned[b] = true return kitButton(b, ...) end
Drive()   -- (the bursts the loads started run out)

-- 2. LootTriage's window, opened by /lt (or its options page): made with no name or parent, then
-- put on UIParent and shown (SettingsWindow.lua New / Build / Open). Not on its options page.
local win = CreateFrame("Frame", nil, nil, "ButtonFrameTemplate")
win:SetParent(UIParent)
-- (The client lists it among UIParent's children now; the harness's SetParent doesn't.)
local kids = rawget(UIParent, "__kids")
if kids then kids[#kids + 1] = win end
win.Refresh = function() end
win.pages, win.list = {}, {}
win.news = CreateFrame("Button", nil, win)
win.Inset = CreateFrame("Frame", nil, win)
win:Show()
Drive()
RunTimers(0.1)
check("LootTriage: its window, made by /lt with no hook, is dressed", windowed[win] == true)
RunTimers(2)

-- 3. High Fidelity World Map: /hfwm on makes its toggle button (ToggleButton.lua, with no options
-- change): dressed a frame later, though the button's watch had stopped (it was off at login).
hfwmProfile.toggleButtonEnabled = true
local toggle = CreateFrame("Button", "HFWMForeverToggleButton", UIParent)
RunTimers(0.1)
check("High Fidelity World Map: its toggle button, made by /hfwm on, is dressed", buttoned[toggle] == true)

-- 4. TrueshotLodge: /tsl makes and shows its named window (src/ui/window.lua ADDON_NAME .. "Frame").
local tsl = CreateFrame("Frame", "TrueshotLodgeFrame", UIParent)
tsl:Show()
Drive()
RunTimers(0.1)
check("TrueshotLodge: its window, made by /tsl, is dressed", windowed[tsl] == true)

-- 5. A named window found as it's made, dressed again as it shows: LFG Forever's (core/window.lua
-- Prepare: LFGForeverFrame with its Content and FilterPanel), shown by /lfg.
local lfg = CreateFrame("Frame", "LFGForeverFrame", UIParent)
lfg.Content = CreateFrame("Frame", nil, lfg)
lfg.Content.FilterPanel = CreateFrame("Frame", nil, lfg.Content)
lfg:Show()
Drive()
RunTimers(0.1)
check("LFG Forever: its window, made by /lfg, is dressed", windowed[lfg.Content] == true)

Kit.Window, Kit.Button = kitWindow, kitButton
local errs = {}
for _, e in ipairs(ERRORS or {}) do if string.find(tostring(e), ADDON, 1, true) then errs[#errs + 1] = tostring(e) end end
check("no Addon Skins error", #errs == 0, errs[1])

return table.concat(out, "\n") .. string.format("\n%s: %d checks, %d failed%s",
	#fails == 0 and "PASS" or "FAIL", checks, #fails, #fails > 0 and (" (" .. table.concat(fails, "; ") .. ")") or "")
