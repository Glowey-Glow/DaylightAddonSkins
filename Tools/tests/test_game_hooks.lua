-- dui: Tooltip,Skins
-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- No hook on the game's ShowUIPanel (2026-12-08): a window the game's panel manager opens is heard
-- on the game's EventRegistry ("UIParentPanelManager.ShowUIPanel") and still starts the late-window
-- looks (Core.lua Burst), so a watched window opened that way is found on the next frame, as with
-- the old hook. Also: the dungeon-ready dialog's switch is gone (this client never loads the game's
-- group finder: Blizzard_GroupFinder.toc ExcludeLoadGameType: camelot). Runs on Daylight UI's real
-- files (dui.py) with stand_in.lua's EventRegistry, ShowUIPanel and hook recorder.
local out, fails, checks = {}, {}, 0
local function check(tag, ok, detail)
	checks = checks + 1
	out[#out + 1] = (ok and "ok   " or "FAIL ") .. tag .. (detail and ("  [" .. tostring(detail) .. "]") or "")
	if not ok then fails[#fails + 1] = tag end
end

local ADDON = "DaylightAddonSkins"
Login()
RunTimers(5)
local ns = NSOF[ADDON]
check("Addon Skins loaded", type(ns) == "table" and type(ns.Watch) == "function")
if not (type(ns) == "table" and ns.Watch) then
	return table.concat(out, "\n") .. string.format("\nFAIL: %d checks, %d failed", checks, #fails)
end

-- 1. Who hooks the game's ShowUIPanel: nothing of Addon Skins.
local ours = {}
for _, h in ipairs(HOOKS) do
	if type(h[1]) == "string" and string.find(h[3], ADDON, 1, true) then ours[#ours + 1] = h[1] .. " (" .. h[3] .. ")" end
end
local showHook
for _, h in ipairs(HOOKS) do
	if h[1] == "ShowUIPanel" and string.find(h[3], ADDON, 1, true) then showHook = h[3] end
end
check("no hooksecurefunc on the game's ShowUIPanel from Addon Skins", showHook == nil, showHook)
out[#out + 1] = "     (game functions Addon Skins still hooks by name: " .. (#ours > 0 and table.concat(ours, ", ") or "none") .. ")"
local heard = false
for owner in pairs(CALLBACKS["UIParentPanelManager.ShowUIPanel"] or {}) do
	if MADE_BY[owner] and string.find(MADE_BY[owner], ADDON, 1, true) then heard = true end
end
check("Addon Skins listens to EventRegistry \"UIParentPanelManager.ShowUIPanel\"", heard)

-- 2. A watched window, made with no click and no name at birth, opened through ShowUIPanel: found.
-- The looking frame: the one Core.lua made with an OnUpdate (Core.lua watcher).
local watcher
for f, file in pairs(MADE_BY) do
	if string.find(file, ADDON .. "/Core.lua", 1, true) and f:GetScript("OnUpdate") then watcher = f end
end
check("the late-window looking frame is there", watcher ~= nil)
local function Drive(elapsed)
	-- (What the client does each frame: a shown frame's OnUpdate runs.)
	for _ = 1, 20 do
		if not (watcher and watcher:IsShown()) then return end
		watcher:GetScript("OnUpdate")(watcher, elapsed)
	end
end
local seen
ns.Watch("BlizzardSettings", "GloweyHookTestPanel", function(frame) seen = frame end)
Drive(5)   -- (the burst the watch itself started runs out: nothing there yet)
check("watch waiting: nothing found before the window exists", seen == nil)
check("the looking frame rests between bursts", watcher and not watcher:IsShown())
local panel = CreateFrame("Frame", nil, UIParent)   -- (no name at birth: no frame-made burst)
panel:Hide()
_G.GloweyHookTestPanel = panel
Drive(0.01)
check("window made with no trigger: not looked for yet", seen == nil)
ShowUIPanel(panel)
check("ShowUIPanel starts the looks", watcher and watcher:IsShown())
Drive(0.01)
check("the watched window is found on the next frame after ShowUIPanel", seen == panel)
RunTimers(1)
check("its dressing ran (with Daylight UI's kit)", seen == panel)

-- 3. The dungeon-ready dialog: no target, no switch (the game never makes LFGDungeonReadyPopup here).
check("no BlizzardDungeonReady target", ns.targets == nil or ns.targets.BlizzardDungeonReady == nil)
local listed = false
for _, w in ipairs(ns.BLIZZ or {}) do
	if w.key == "BlizzardDungeonReady" then listed = true end
end
check("no Dungeon Ready switch on the All windows page", not listed)

return table.concat(out, "\n") .. string.format("\n%s: %d checks, %d failed%s",
	#fails == 0 and "PASS" or "FAIL", checks, #fails, #fails > 0 and (" (" .. table.concat(fails, "; ") .. ")") or "")
