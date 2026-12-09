-- dui: Skins,InfoPanel,Quests
-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Polestar's guide in the quest tracker's place (Guide Docks > Polestar > Replace Tracker,
-- Packs/PolestarDock.lua) and Polestar hidden: the tracker comes back; Polestar shown again: the
-- guide takes its place again (owner decision 2026-12-08). Before, Apply asked only IsShown, which
-- stays true for the window while its layer is hidden: the dock stayed on, the tracker stayed put
-- away, and the player saw neither. On Daylight UI's REAL Quests and InfoPanel files and Addon
-- Skins' real pack; Polestar is a stand-in made of its real lines:
--   * the layer PolestarUIParent on UIParent, the screen's size (Core/Init.lua:503-505); "Hide
--     Polestar" is layer:SetShown(not hidden) (Init.lua applyLayer, :540-541);
--   * the window PolestarGuideFrame under the layer (UI/GuideFrame.lua:3873); closing it, a fight
--     (ui.combat "hide"), a dungeon, a flight or a pause is F:SetShown(show) (UI/GuideFrameWindow.lua
--     GF.ApplyVisibility, :51-57); its spot GF.ApplyPosition (:89-100), as written there;
--   * its public table: Get / Set / GetStored, UI.GuideFrame, UI.MIN_WIDTH / MIN_HEIGHT.
-- The client, where the harness's stand-in is simpler: hiding or showing a parent fires OnHide /
-- OnShow on its shown children, and SetParent moves a frame between its parents' children (firing
-- OnShow / OnHide when that changes whether it's seen). Modeled here for this test only.
REAL_GEOMETRY = true
QUESTS = { 101, 102, 103 }
C_QuestLog.GetNumQuestLogEntries = function() return #QUESTS + 1, #QUESTS end
C_QuestLog.GetInfo = function(i)
	if i == 1 then return { isHeader = true, title = "Elwynn Forest" } end
	local id = QUESTS[i - 1]
	return id and { questID = id, title = "Quest " .. id, level = 10 } or nil
end
C_QuestLog.GetNumQuestWatches = function() return #QUESTS end
C_QuestLog.GetQuestIDForQuestWatchIndex = function(i) return QUESTS[i] end
C_QuestLog.GetLogIndexForQuestID = function(id) for i, q in ipairs(QUESTS) do if q == id then return i + 1 end end end
C_QuestLog.GetTitleForQuestID = function(id) return "Quest " .. id end
C_QuestLog.GetQuestObjectives = function()
	return { { text = "0/8 Wolves", finished = false, numFulfilled = 0, numRequired = 8, type = "monster" } }
end

-- ---- the client's parent/child visibility ----
local mt = getmetatable(UIParent)
local idx = mt.__index
local function fire(f, what)
	local s = rawget(f, "__scripts")
	local fn = s and s[what]
	if fn then fn(f) end
end
local function each(f, what)
	for _, k in ipairs(rawget(f, "__kids") or {}) do
		if rawget(k, "__shown") then
			fire(k, what)
			each(k, what)
		end
	end
end
local function SetParent(s, p)
	local was = s:IsVisible()
	local old = rawget(s, "__parent")
	if type(old) == "table" and rawget(old, "__kids") then
		for i, c in ipairs(old.__kids) do if c == s then table.remove(old.__kids, i) break end end
	end
	rawset(s, "__parent", p)
	if type(p) == "table" and rawget(p, "__kids") then p.__kids[#p.__kids + 1] = s end
	local now = s:IsVisible()
	if now ~= was then fire(s, now and "OnShow" or "OnHide") each(s, now and "OnShow" or "OnHide") end
end
local function Show(s)
	if rawget(s, "__shown") then return end
	local parentSeen = not rawget(s, "__parent") or s.__parent:IsVisible()
	rawset(s, "__shown", true)
	fire(s, "OnShow")
	if parentSeen then each(s, "OnShow") end
end
local function Hide(s)
	if not rawget(s, "__shown") then return end
	local seen = s:IsVisible()
	rawset(s, "__shown", false)
	fire(s, "OnHide")
	if seen then each(s, "OnHide") end
end
local function SetShown(s, on) if on then Show(s) else Hide(s) end end
mt.__index = function(self, k)
	if k == "SetParent" then return SetParent end
	if k == "Show" then return Show end
	if k == "Hide" then return Hide end
	if k == "SetShown" then return SetShown end
	return idx(self, k)
end

-- ---- Polestar ----
local layer = CreateFrame("Frame", "PolestarUIParent", UIParent)
layer:SetAllPoints(UIParent)
local F = CreateFrame("Frame", "PolestarGuideFrame", layer)
F:SetSize(340, 300)
local stored = { ["ui.width"] = 340, ["ui.scale"] = 1, ["ui.shown"] = true }
local PS = {}
_G.Polestar = PS
local GF = {}
function PS.Get(path) return stored[path] end
function PS.GetStored(path) return stored[path] end
function PS.Set(path, v) stored[path] = v end
PS.UI = { GuideFrame = GF, MIN_WIDTH = 260, MIN_HEIGHT = 200 }
function GF.ApplyPosition()
	local pos = PS.Get("ui.pos")
	F:ClearAllPoints()
	if type(pos) == "table" and type(pos[1]) == "number" and type(pos[2]) == "number" then
		F:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", pos[1], pos[2])
	else
		F:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -64, -240)
	end
end
function GF.ApplyWidth() F:SetWidth(PS.Get("ui.width")) end
function GF.Layout() end
local inCombat = false
function GF.ApplyVisibility()
	local show = PS.Get("ui.shown") and not (inCombat and PS.Get("ui.combat") == "hide")
	F:SetShown(show and true or false)
end
local hidden = false
local function SetHidden(on) hidden = on layer:SetShown(not hidden) end   -- (ns.SetHidden / applyLayer)
GF.ApplyPosition()
LOADED.Polestar = true
-- (Daylight UI keeps the game's tracker from starting as the file loads, DaylightUI_Quests/Blizzard.lua
-- B.Starve, when ObjectiveTrackerManager is there: it's made here after the files, so asked now.)
ObjectiveTrackerManager = {}
NSOF["DaylightUI_Quests"].Blizzard.Starve()

Login()
Advance(3)
local D = DaylightUI
local ns = NSOF["DaylightAddonSkins"]
local out, fails, checks = {}, {}, 0
local function check(tag, ok, detail)
	checks = checks + 1
	out[#out + 1] = (ok and "ok   " or "FAIL ") .. tag .. (detail ~= nil and ("  [" .. tostring(detail) .. "]") or "")
	if not ok then fails[#fails + 1] = tag end
end

-- Guide Docks > Polestar > Guide Window: Replace Tracker.
local setting = ns.Setting
ns.Setting = function(path)
	if path == "look.Polestar.dock" then return "replace" end
	return setting(path)
end
local QT = NSOF["DaylightUI_Quests"].Tracker
local holder = D.API.GetFrame("questtracker")
local view = QT.view
check("Daylight UI's tracker made, its list in the holder", holder and view and view:GetParent() == holder and view:IsVisible())
local function OnHolder()
	local _, rel = F:GetPoint(1)
	return rel == holder
end
local function Docked(tag)
	check(tag .. ": the guide on the tracker's holder", F:IsVisible() and OnHolder())
	check(tag .. ": the tracker's list put away", view:GetParent() ~= holder and not view:IsVisible())
end
local function Back(tag)
	check(tag .. ": the tracker's list back in its holder and seen", view:GetParent() == holder and view:IsVisible())
	check(tag .. ": the guide home, off the tracker", not OnHolder())
end

Fire("UI_SCALE_CHANGED")   -- (the dock looks again: the setting above)
Advance(1)
Docked("Replace Tracker")

-- Hide Polestar: the layer hides, the window keeps its shown flag.
SetHidden(true)
check("Polestar hidden: the window's flag still shown, not seen", F:IsShown() and not F:IsVisible())
Back("Polestar hidden, at once")
Advance(1)
Back("Polestar hidden, a second later")
-- What Glowey's Essentials' XP Bar reads to dock under the tracker (XPBar.lua Tracker, OnTracker):
-- a ScrollFrame in the holder, and no guide seen hanging off it.
local scroll = false
for _, k in ipairs({ holder:GetChildren() }) do if k:IsObjectType("ScrollFrame") and k == view then scroll = true end end
check("XP Bar's view: the list among the holder's children, the guide not seen", scroll and not F:IsVisible())

-- Shown again: docked again before it's drawn (the same call, no frame between).
SetHidden(false)
Docked("Polestar shown again, at once")
Advance(1)
Docked("Polestar shown again, a second later")

-- The window closed (its own SetShown), and opened.
stored["ui.shown"] = false
GF.ApplyVisibility()
Back("window closed")
stored["ui.shown"] = true
GF.ApplyVisibility()
Docked("window opened")

-- A fight with ui.combat "hide": the window hides in combat; the tracker's parts move only out of
-- combat (Packs/RXPGuides.lua PutAway / GiveBack), so it comes back as the fight ends, not before.
stored["ui.combat"] = "hide"
COMBAT, inCombat = true, true
GF.ApplyVisibility()
Advance(0.5)
check("in a fight: the guide hidden, the tracker still put away (moved only out of combat)",
	not F:IsVisible() and view:GetParent() ~= holder)
COMBAT = false
Fire("PLAYER_REGEN_ENABLED")
Advance(0.5)
Back("the fight over, the window still hidden")
inCombat = false
GF.ApplyVisibility()
Docked("the window back after the fight")

-- Hidden in a fight by Hide Polestar, the same.
COMBAT = true
SetHidden(true)
Advance(0.5)
check("Polestar hidden in a fight: the tracker waits for the fight's end", view:GetParent() ~= holder)
COMBAT = false
Fire("PLAYER_REGEN_ENABLED")
Advance(0.5)
Back("Polestar hidden, the fight over")
SetHidden(false)
Docked("Polestar shown after the fight")

-- The whole UI hidden (Alt-Z): nothing changes.
UIParent:Hide()
Fire("UI_SCALE_CHANGED")
Advance(0.5)
UIParent:Show()
Advance(0.5)
Docked("UI hidden and shown again")

local errs = {} for i = 1, #ERRORS do errs[#errs + 1] = ERRORS[i]:sub(1, 400) end
return table.concat(out, "\n") .. string.format("\nother errors: %d\n%s\n%s: %d checks, %d failed%s",
	#errs, table.concat(errs, "\n--\n"),
	(#fails == 0 and #errs == 0) and "PASS" or "FAIL", checks, #fails, #fails > 0 and (" (" .. table.concat(fails, "; ") .. ")") or "")
