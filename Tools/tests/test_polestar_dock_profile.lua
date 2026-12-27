-- dui: Skins,InfoPanel,Quests
-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Polestar's guide window, on Daylight UI's REAL Quests and InfoPanel and this addon's real
-- Packs/PolestarDock.lua and Packs/Polestar.lua (rulings 11 and 12, 2026-12-26):
-- 12. Docked to the quest tracker (Guide Docks > Polestar > Replace Tracker), the spot and width
--     Polestar saves are written straight back to what they were. Those kept values belong to the
--     Polestar profile they were read in: another profile picked while docked, a drag or its grip
--     must leave that profile's OWN spot and width (before: the first profile's were written over
--     them), and the dock taken off shows the window at the profile in use's spot. The same when
--     Polestar's "ui" settings are reset while docked.
-- 11. The window's own opacity (guideWindow.bgOpacity, on the frame as psBgAlpha) changed: its shell
--     is laid on again with it, and only when it changed (before: the first shell's stayed).
-- Must fail: 12 without PolestarDock.lua's p.On("SETTING_CHANGED", ...) (ReadHome on "" and "ui");
-- 11 with the old form of Polestar.lua's Window(): `if shelled[f] ~= "on" then`.
-- Polestar is a stand-in as in test_polestar_hidden.lua, with its settings per profile and its
-- messages: P.Set fires SETTING_CHANGED with the path; a switch, SETTING_CHANGED "" and
-- PROFILES_CHANGED (Core/Profiles.lua changed); a reset of a section, SETTING_CHANGED with its name.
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

-- ---- the client's parent/child visibility (as test_polestar_hidden.lua) ----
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
local DEFAULTS = { ["ui.width"] = 340, ["ui.scale"] = 1, ["ui.shown"] = true }
local profiles = {
	A = { ["ui.pos"] = { 10, 900 }, ["ui.width"] = 340 },
	B = { ["ui.pos"] = { 700, 800 }, ["ui.width"] = 420 },
	C = {},   -- (Polestar's defaults: neither saved)
}
local settings = profiles.A
local PS, GF, listeners = {}, {}, {}
_G.Polestar = PS
function PS.On(msg, fn)
	listeners[msg] = listeners[msg] or {}
	table.insert(listeners[msg], fn)
end
local function Send(msg, ...) for _, fn in ipairs(listeners[msg] or {}) do fn(...) end end
function PS.GetStored(path) return settings[path] end
function PS.Get(path)
	local v = settings[path]
	if v == nil then v = DEFAULTS[path] end
	return v
end
function PS.Set(path, v)
	settings[path] = v
	Send("SETTING_CHANGED", path, v)
end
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
-- (Its own window follows a settings change.)
PS.On("SETTING_CHANGED", function(path)
	if path == "" or path == "ui" then
		GF.ApplyPosition()
		GF.ApplyWidth()
	end
end)
local function Switch(name)
	settings = profiles[name]
	Send("SETTING_CHANGED", "", nil)
	Send("PROFILES_CHANGED")
end
GF.ApplyPosition()
LOADED.Polestar = true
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
local function finish()
	local errs = {}
	for i = 1, #ERRORS do errs[#errs + 1] = ERRORS[i]:sub(1, 400) end
	check("no Lua errors", #errs == 0, #errs)
	return table.concat(out, "\n") .. string.format("\n%s: %d checks, %d failed%s\n%s",
		#fails == 0 and "PASS" or "FAIL", checks, #fails, #fails > 0 and (" (" .. table.concat(fails, "; ") .. ")") or "",
		table.concat(errs, "\n--\n"))
end

-- ---------------------------------------------------------------------------------------------
-- 12. The dock and Polestar's profiles
-- ---------------------------------------------------------------------------------------------
local mode = "replace"
local setting = ns.Setting
ns.Setting = function(path)
	if path == "look.Polestar.dock" then return mode end
	return setting(path)
end
local function Look()   -- (the dock looks again: the mode above)
	Fire("UI_SCALE_CHANGED")
	Advance(1)
end
local holder = D.API.GetFrame("questtracker")
local function Docked()
	local _, rel = F:GetPoint(1)
	return F:IsVisible() and rel == holder
end
local function Kept(name, x, y, w)
	local p = profiles[name]
	local pos = p["ui.pos"]
	return type(pos) == "table" and pos[1] == x and pos[2] == y and p["ui.width"] == w
end
local function Said(name)
	local p = profiles[name]
	local pos = p["ui.pos"]
	return string.format("%s: %s, %s, width %s", name, tostring(pos and pos[1]), tostring(pos and pos[2]), tostring(p["ui.width"]))
end
-- What Polestar saves after a drag and after its width grip.
local function DragAndGrip()
	PS.Set("ui.pos", { 1, 2 })
	PS.Set("ui.width", 999)
	Advance(0.5)
end

Look()
check("12. docked in profile A", Docked())
if not Docked() then return finish() end
DragAndGrip()
check("12. a drag and the grip in A while docked: A's own spot and width kept", Kept("A", 10, 900, 340), Said("A"))

Switch("B")
Advance(0.5)
check("12. another profile picked: still docked", Docked())
check("12. ... its spot and width as they were, before any drag", Kept("B", 700, 800, 420), Said("B"))
DragAndGrip()
check("12. a drag and the grip in B: B's OWN spot and width kept", Kept("B", 700, 800, 420), Said("B"))
check("12. ... and A's untouched", Kept("A", 10, 900, 340), Said("A"))

-- At once after the switch, no frame between.
Switch("A")
PS.Set("ui.pos", { 3, 4 })
check("12. back in A and dragged in the same frame: A's own spot", Kept("A", 10, 900, 340), Said("A"))
check("12. ... B's untouched", Kept("B", 700, 800, 420), Said("B"))

-- A profile that saved neither: neither is given to it.
Switch("C")
DragAndGrip()
check("12. in a profile with Polestar's default spot and width: still the defaults", profiles.C["ui.pos"] == nil
	and profiles.C["ui.width"] == nil, Said("C"))

-- The dock off in B: the window at B's own spot.
Switch("B")
DragAndGrip()
mode = "off"
Look()
local p, rel, rp, x, y = F:GetPoint(1)
check("12. the dock taken off in B: the window at B's own spot", p == "TOPLEFT" and rel == UIParent and rp == "BOTTOMLEFT"
	and x == 700 and y == 800, tostring(x) .. ", " .. tostring(y))
PS.Set("ui.pos", { 50, 600 })
check("12. not docked: a drag is saved as ever", profiles.B["ui.pos"][1] == 50 and profiles.B["ui.pos"][2] == 600, Said("B"))

-- Docked again in B, and its "ui" settings reset while docked.
mode = "replace"
Look()
check("12. docked again in B", Docked())
settings["ui.pos"], settings["ui.width"] = nil, nil
Send("SETTING_CHANGED", "ui", nil)
DragAndGrip()
check("12. \"ui\" reset while docked, then a drag: the reset stands", profiles.B["ui.pos"] == nil
	and profiles.B["ui.width"] == nil, Said("B"))
mode = "off"
Look()

-- ---------------------------------------------------------------------------------------------
-- 11. The window's opacity (Packs/Polestar.lua: read again now that Polestar has its Theme)
-- ---------------------------------------------------------------------------------------------
PS.Theme = {
	Palette = function() return { skinId = "polestar" } end,
	Refresh = function() end,
	SkinKey = function() return "polestar" end,
	SkinId = function() return "polestar" end,
	SKIN_PAINT = {},
	Paint = { house = { window = function() end } },
}
do
	local fh = assert(io.open(ADDON_ROOT .. "/Packs/Polestar.lua", "rb"))
	local src = fh:read("*a"):gsub("^\239\187\191", "")
	fh:close()
	assert(loadstring(src, "@DaylightAddonSkins/Packs/Polestar.lua"))("DaylightAddonSkins", ns)
end
local paint = PS.Theme.SKIN_PAINT.polestar and PS.Theme.SKIN_PAINT.polestar.window
check("11. the pack paints Polestar's windows", type(paint) == "function")
if type(paint) ~= "function" then return finish() end
local shells = {}
local shell = ns.Shell
ns.Shell = function(f, opts, key)
	shells[#shells + 1] = { f = f, alpha = opts and opts.bgAlpha }
	return shell(f, opts, key)
end
local win = CreateFrame("Frame", nil, layer)
win:SetSize(300, 200)
local function Paint(alpha)
	win.psBgAlpha = alpha
	shells = {}
	paint(win)
	return #shells, shells[1] and shells[1].alpha
end
local n, a = Paint(0.9)
check("11. the first paint: one shell, at its opacity", n == 1 and a == 0.9, n .. " at " .. tostring(a))
n = Paint(0.9)
check("11. painted again, nothing changed: no new shell", n == 0, n)
n, a = Paint(0.4)
check("11. its opacity changed to 0.4: the shell laid on again with it", n == 1 and a == 0.4, n .. " at " .. tostring(a))
n = Paint(0.4)
check("11. painted again at 0.4: no new shell", n == 0, n)
n, a = Paint(1)
check("11. changed again: with the new one", n == 1 and a == 1, n .. " at " .. tostring(a))
ns.Shell = shell

return finish()
