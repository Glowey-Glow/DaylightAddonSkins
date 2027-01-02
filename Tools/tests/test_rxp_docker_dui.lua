-- dui: Skins,InfoPanel,Quests
-- rxp: real
-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- "Glowey's Docker" for RestedXP (Packs/RXPDocker.lua) on the installed RestedXP Guides and Daylight
-- UI: the guide's steps on the tracker at the tracker's own scale, width and text sizes, whole and in
-- the window, for minimaps from 120 up and any UI scale; clicks reach RestedXP; its window and what it
-- saves are as they were once this is off.
local D = DaylightUI
local out, checks, failed = {}, 0, 0
local function ok(cond, what)
	checks = checks + 1
	if not cond then
		failed = failed + 1
		out[#out + 1] = "FAIL: " .. what
	end
end
local function near(a, b, by) return a and b and math.abs(a - b) <= (by or 0.6) end

ObjectiveTrackerManager = {}
C_QuestLog.GetNumQuestWatches = function() return 2 end
C_QuestLog.GetQuestIDForQuestWatchIndex = function(i) return 100 + i end
C_QuestLog.GetTitleForQuestID = function(id) return "Quest " .. id end
NSOF["DaylightUI_Quests"].Blizzard.Starve()
Login() Advance(3)
local ns = NSOF["DaylightAddonSkins"]
local set = { ["look.RXPGuides.dock"] = "off", ["look.RXPGuides.window"] = "docker" }
local setting = ns.Setting
ns.Setting = function(path) if set[path] ~= nil then return set[path] end return setting(path) end
local function Pick(what, v)
	set["look.RXPGuides." .. what] = v
	ns.RXPDockSoon() Advance(1)
end

local rxp = LibStub("AceAddon-3.0"):GetAddon("RXPGuides")
local steps = {}
for i = 9, 40 do steps[#steps + 1] = "step\n    +Extra goal number " .. i end
RXPGuides.RegisterGuide([[
#forever
#version 1
#group Docker Test
#subgroup Test Guide 1-10
#name 1-6 Sample Vale
#next 6-12 Sample Vale

step
    #completewith Far
    +Loot |cRXP_LOOT_Linen Cloth|r as you go
step
    +Talk to |cRXP_FRIENDLY_Marshal Dale|r and hear all that he has to say about the kobolds in the mine
    +Buy a |T134414:0|t[Hearthstone]
step
    #completewith next
    +Keep the candles
step
    #label Far
    +Head north
step
    #title The Long Way
    +One
    +Two
    +Three
step
    +Six is a longer line, so that a narrow window has to wrap it over a few lines
step
    +Seven
step
    +Eight
]] .. table.concat(steps, "\n"))
rxp:LoadGuide(rxp.guides[next(rxp.guides)]) Advance(2)
local f = rxp.RXPFrame
f:ClearAllPoints() f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 300, -200)
rxp.settings:SaveFramePositions() Advance(1)

local function Where()
	local p = {}
	for i = 1, f:GetNumPoints() do
		local a, rel, b, x, y = f:GetPoint(i)
		-- (SetPoint(point, x, y): the client gives back all five.)
		if type(rel) == "number" then a, rel, b, x, y = a, UIParent, a, rel, b end
		if type(rel) == "string" then rel = _G[rel] end
		p[i] = string.format("%s %s %s %.1f %.1f", a, tostring((rel or UIParent):GetName()), tostring(b), x, y)
	end
	return table.concat(p, ";") .. string.format(" w%.1f s%.3f c%s", f:GetWidth(), f:GetScale(), tostring(f:IsClampedToScreen()))
end
f.__clamped = true
f.IsClampedToScreen = function(s) return s.__clamped end
f.SetClampedToScreen = function(s, on) s.__clamped = on end
local home = Where()
local function Saved()
	local p = rxp.settings.profile.framePositions
	p = type(p) == "table" and p["RXPFrame"]
	if type(p) ~= "table" then return tostring(p) end
	local s = {}
	for k, v in pairs(p) do s[#s + 1] = tostring(k) .. "=" .. tostring(type(v) == "table" and table.concat(v, ",") or v) end
	table.sort(s)
	return table.concat(s, " ")
end
local saved = Saved()
ok(saved ~= "nil", "RestedXP saves its window's place")

local function Win() return ns.RXPDocker and ns.RXPDocker.Frame() end
local function Shown(o)
	while type(o) == "table" do
		if not rawget(o, "__shown") then return false end
		if o == UIParent then return true end
		o = rawget(o, "__parent")
	end
	return false
end
local function Collect(root, kind, list)
	list = list or {}
	for _, r in ipairs(rawget(root, "__regions") or {}) do
		if rawget(r, "__kind") == kind and Shown(r) then list[#list + 1] = r end
	end
	for _, k in ipairs(rawget(root, "__kids") or {}) do
		if rawget(k, "__kind") == kind and Shown(k) then list[#list + 1] = k end
		Collect(k, kind, list)
	end
	return list
end
local function Strings()
	local list = {}
	for _, fs in ipairs(Collect(Win(), "FontString")) do
		local text = PLAIN(rawget(fs, "__text"))
		if text ~= "" then
			local l, b, r, t = ScreenRect(fs)
			local _, size = fs:GetFont()
			list[#list + 1] = { fs = fs, text = text, l = l, b = b, r = r, t = t, size = size * fs:GetEffectiveScale(), cut = fs:IsTruncated(),
				body = fs:GetParent() ~= Win() }
		end
	end
	return list
end
local function Find(text)
	for _, s in ipairs(Strings()) do if s.text:find(text, 1, true) then return s end end
end
local function Box(text)
	for _, b in ipairs(Collect(Win(), "CheckButton")) do
		local row = b:GetParent()
		if PLAIN(rawget(row.text, "__text")):find(text, 1, true) then return b, row end
	end
end
local function Click(b, button)
	if b.__enabled == false then return end
	if b.__kind == "CheckButton" then b:SetChecked(not b:GetChecked()) end
	for _, s in ipairs({ "OnClick", "PostClick" }) do
		local fn = b:GetScript(s)
		if fn then fn(b, button or "LeftButton") end
	end
	Advance(1)
end

-- The choice is on the Guide Docks page, and RestedXP's own window is the default.
do
	local row
	for _, item in ipairs(ns.RXPGroup().items) do if item.key == "look.RXPGuides.window" then row = item end end
	ok(row and row.label == "Docked Window" and not row.hidden() and #row.order == 2, "the choice is there")
	ok(setting("look.RXPGuides.window") == "rxp", "RestedXP's window unless picked: " .. tostring(setting("look.RXPGuides.window")))
	local info = D.API.SettingInfo and D.API.SettingInfo("DaylightAddonSkins", "look.RXPGuides.window")
	ok(type(info) == "table", "Daylight UI's options know it")
end
ok(not (Win() and Win():IsShown()), "off: not there")
Pick("dock", "replace")
if not (Win() and Win():IsShown()) then return "FAIL: no window of ours on the tracker" end
ok(f:IsShown(), "RestedXP's window stays on")
do
	local _, _, r = ScreenRect(f)
	ok(r and r < 0, "and out of sight: " .. tostring(r))
end

local function Set(map, scale)
	-- (Daylight UI's own setting: it puts its saved scale back over any other.)
	D.DB.Root().uiScale = scale
	UIParent:SetScale(scale)
	UIParent.__w, UIParent.__h = 1920 / scale, 1080 / scale
	D:Set("InfoPanel", "map.size", map) Advance(1)
	Fire("UI_SCALE_CHANGED") Advance(2)
	ok(near(UIParent:GetEffectiveScale(), scale, 0.001), "the UI scale is " .. scale)
end
local function Look(where)
	local w = Win()
	local tracker = D.API.GetFrame("questtracker")
	local k = tracker:GetEffectiveScale()
	ok(near(w:GetEffectiveScale(), k, 0.001), where .. ": the tracker's scale, " .. w:GetEffectiveScale() .. " / " .. k)
	local L1, B1, R1, T1 = ScreenRect(w)
	ok(L1 >= -0.5 and R1 <= 1920.5 and B1 >= -0.5 and T1 <= 1080.5, where .. (": on the screen %.1f %.1f %.1f %.1f"):format(L1, B1, R1, T1))
	local list = Strings()
	local vl, vb, vr, vt = ScreenRect(w.scroll)
	ok(near(vl, L1 + 8 * k, 1) and near(vr, R1 - 8 * k, 1), where .. ": the part that scrolls")
	ok(#list > 8, where .. ": drawn (" .. #list .. ")")
	local talk = Find("Marshal Dale")
	ok(talk and near(talk.size, D.API.GetSetting("Quests", "sizes.objective") * k, 0.02), where .. ": a goal's text size")
	for i, s in ipairs(list) do
		ok(not s.cut, where .. ": cut: " .. s.text)
		ok(s.l >= L1 - 0.5 and s.r <= R1 + 0.5 and s.t <= T1 + 0.5, where .. ": outside: " .. s.text)
		if w.pill:IsShown() then ok(true) else ok(s.b >= B1 - 0.5, where .. ": below: " .. s.text) end
		for j = i + 1, #list do
			local o = list[j]
			if s.body == o.body then
				ok(not (s.l < o.r - 1 and o.l < s.r - 1 and s.b < o.t - 1 and o.b < s.t - 1), where .. ": over each other: " .. s.text .. " / " .. o.text)
			end
		end
		if not s.body then ok(s.b >= vt - 0.5, where .. ": in the head: " .. s.text) end
	end
	ok(vb >= B1 - 0.5, where .. ": the scrolled part ends in the window")
	local _, _, rr = ScreenRect(f)
	ok(rr < 0, where .. ": RestedXP's window out of sight")
end

rxp.SetStep(2) Advance(1)
for _, mode in ipairs({ "replace", "under" }) do
	Pick("dock", mode)
	for _, scale in ipairs({ 0.64, 0.8, 1, 1.15 }) do
		for _, map in ipairs({ 120, 150, 180, 226, 252, 300 }) do
			Set(map, scale)
			if mode == "replace" or Win():IsShown() then Look(string.format("%s, minimap %d, UI scale %.2f", mode, map, scale)) end
		end
	end
end
Pick("dock", "replace")
Set(252, 1)
ok(Win():IsShown(), "there at 252")

-- What it says.
ok(Find("SAMPLE VALE") and Find("Step 2/40"), "the guide's name and the step")
ok(Find("Linen Cloth"), "the step that runs along")
ok(Find("Head north") and not Find("The Long Way"), "the next steps")
-- The tracker's sizes changed: followed.
D:Set("Quests", "sizes.objective", 14) Advance(2)
Look("larger tracker text")
D:Set("Quests", "sizes.objective", 11) Advance(2)

-- A goal's box: RestedXP's step takes it, and the picture follows.
do
	local box, row = Box("Hearthstone")
	local e = row.element
	Click(box)
	ok(e.skip == true, "a box ticked is RestedXP's own skip")
	ok(e.frame.button:GetChecked() == true, "and its own box follows")
	local again = Box("Hearthstone")
	ok(again and again.tick:IsShown() and again:GetChecked(), "ticked in the window")
	Click(again)
	ok(not e.skip and not (Box("Hearthstone")).tick:IsShown(), "and off again")
	Click((Box("Hearthstone"))) Click((Box("Marshal Dale")))
	ok(rxp.GetGuideProgress() == 4 and Find("Step 4/40") and Find("Head north"), "all done: on to the next step, " .. tostring(rxp.GetGuideProgress()))
end
-- The arrows.
Click(Win().ahead)
ok(rxp.GetGuideProgress() == 5 and Find("The Long Way") and Find("Step 5/40"), "next: " .. tostring(rxp.GetGuideProgress()))
Click(Win().back)
ok(rxp.GetGuideProgress() == 4 and Find("Step 4/40"), "back: " .. tostring(rxp.GetGuideProgress()))
Click(Win().back)
ok(rxp.GetGuideProgress() == 2 and Find("Step 2/40"), "back over the step that runs along: " .. tostring(rxp.GetGuideProgress()))
rxp.SetStep(1) Advance(1)
rxp.SetStep(40) Advance(1)
ok(Find("Step 40/40") and not Find("UP NEXT"), "the last step")
Click(Win().ahead)
ok(rxp.GetGuideProgress() == 40, "no step after the last")
rxp.SetStep(4) Advance(1)
-- The menus are RestedXP's.
do
	local shown
	local own = rxp.ShowMenu
	rxp.ShowMenu = function(_, menu) shown = menu end
	for _, r in ipairs(Collect(Win(), "Button")) do if r.index == 5 then Click(r) end end
	ok(shown and shown[1].arg1 == 5 and tostring(shown[1].text):find("5", 1, true), "a coming step's menu")
	shown = nil
	Win():GetScript("OnMouseUp")(Win(), "RightButton")
	ok(shown ~= nil, "a right click opens the guide's menu")
	shown = nil
	Click(Win().menu)
	ok(shown ~= nil, "so does its button")
	rxp.ShowMenu = own
end

-- More than there is room for: it scrolls, by Daylight UI's own bar.
D:Set("Quests", "maxHeight", 200) D:Set("Quests", "sizes.objective", 16) Advance(2)
rxp.SetStep(5) Advance(1)
ok(Win().pill:IsShown() and Win():GetHeight() <= 200.5, "too much: scrolls, " .. Win():GetHeight())
D:Set("Quests", "maxHeight", 560) D:Set("Quests", "sizes.objective", 11) Advance(2)
ok(not Win().pill:IsShown(), "and with room no bar")

-- RestedXP reads and writes its places meanwhile: the player's spot stays.
rxp.settings:SaveFramePositions() Advance(1)
ok(Saved() == saved, "what RestedXP saves is the player's spot\n  " .. saved .. "\n  " .. Saved())
rxp.settings:LoadFramePositions() Advance(1)
ok(Win():IsShown() and select(3, ScreenRect(f)) < 0, "its places loaded again: still parked")

-- A quiet moment draws nothing.
do
	local n, own = 0, Win().SetHeight
	Win().SetHeight = function(...) n = n + 1 return own(...) end
	ns.RXPDockSoon() Advance(1)
	ok(n == 0, "the same again isn't drawn again")
	Win().SetHeight = own
end

-- A timer of RestedXP's: at the foot, the window grown by it; gone with it.
do
	local before = Win():GetHeight()
	local bar = rxp.StartTimer(60, "Flight") Advance(1)
	ok(bar and bar:IsShown(), "a timer runs")
	local h = 16 * bar:GetEffectiveScale() / Win():GetEffectiveScale()
	ok(near(Win():GetHeight(), before + math.ceil(h) + 4, 1), "the window makes room: " .. before .. " -> " .. Win():GetHeight())
	local l, b, r, t = ScreenRect(bar)
	local L1, B1, R1, T1 = ScreenRect(Win())
	ok(l and l >= L1 and r <= R1 and b >= B1 and t <= T1, "the bar is in it")
	local _, vb = ScreenRect(Win().scroll)
	ok(t <= vb + 0.5, "under the steps")
	bar:Stop() Advance(1)
	ok(near(Win():GetHeight(), before), "and gone after")
end

-- A fight that locks RestedXP's window: ours goes on following the guide, nothing of its is moved.
do
	local moved = 0
	COMBAT = true
	f.IsProtected = function() return true, true end
	local own = f.SetPoint
	f.SetPoint = function(...) moved = moved + 1 return own(...) end
	rxp.SetStep(6) Advance(1)
	ok(Win():IsShown() and Find("Step 6/40") and Find("Six is"), "a step in a fight is shown")
	ok(ns.Locked(f), "(the fight does lock RestedXP's window)")
	ok(moved == 0, "RestedXP's window isn't touched in it")
	rxp.settings:LoadFramePositions()
	moved = 0
	Advance(1)
	ok(moved == 0 and Win():IsShown(), "its places loaded in a fight: ours waits for the end")
	f.SetPoint, f.IsProtected = nil, nil
	COMBAT = false
	Fire("PLAYER_REGEN_ENABLED") Advance(1)
	ok(select(3, ScreenRect(f)) < 0, "and parks it again then")
	rxp.SetStep(4) Advance(1)
end

-- Daylight UI's look changed: drawn again.
do
	local n, own = 0, Win().SetHeight
	Win().SetHeight = function(...) n = n + 1 return own(...) end
	D.NotifyStyleChanged() Advance(2)
	ok(n > 0, "a new look is drawn")
	Win().SetHeight = own
end

-- RestedXP's party steps window (GuideWindow.lua:2753): beside RestedXP's window unless moved, which is
-- parked off the screen here. Beside ours instead, what RestedXP saves for it unchanged.
local party = rxp.v2:GetActivePartyStepsFrame()
party:SetSize(265, 105) Advance(1)
local function PartyPoint() local p, rel, rp, x, y = party.frame:GetPoint(1) return p, rel, rp, x, y end
do
	local l, b, r, t = ScreenRect(party.frame)
	local L1, _, R1 = ScreenRect(Win())
	ok(l >= 0 and r <= 1920 and b >= 0 and t <= 1080, ("the party steps are on the screen %.0f %.0f %.0f %.0f"):format(l, b, r, t))
	ok(r <= L1 or l >= R1, "beside ours, not over it")
	rxp.settings:SaveFramePositions()
	local s = rxp.settings.profile.framePositions.RXPActivePartyStepsFrame[1]
	ok(s[1] == "LEFT" and s[2] == "RXPFrame" and s[3] == "RIGHT" and s[4] == 0 and s[5] == 20, "saved as RestedXP places it: " .. tostring(s[2]))
	rxp.settings:LoadFramePositions() Advance(1)
	ok(select(3, ScreenRect(party.frame)) > 0, "loaded again: still on the screen")
	-- moved by the player: left there, and saved there
	party.frame:ClearAllPoints() party.frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 500, -300)
	rxp.settings:SaveFramePositions()
	ns.RXPDockSoon() Advance(1)
	s = rxp.settings.profile.framePositions.RXPActivePartyStepsFrame[1]
	ok(select(4, PartyPoint()) == 500 and s[4] == 500, "moved by the player: stays and is saved there")
	party.frame:ClearAllPoints() party.frame:SetPoint("LEFT", f, "RIGHT", 0, 20)
	ns.RXPDockSoon() Advance(1)
	ok(select(3, ScreenRect(party.frame)) > 0, "beside ours again")
end

-- RestedXP's own window docked, then ours, then none: it goes home each time.
Pick("window", "rxp")
ok(not Win():IsShown() and select(3, ScreenRect(f)) > 0, "RestedXP's own window docked instead")
ok(select(2, PartyPoint()) == f and PartyPoint() == "LEFT", "the party steps beside RestedXP's window again")
Pick("window", "docker")
ok(Win():IsShown() and select(3, ScreenRect(f)) < 0, "and ours again")
Pick("dock", "off")
ok(not Win():IsShown(), "off: gone")
ok(Where() == home, "RestedXP's window as it was\n  " .. home .. "\n  " .. Where())

ok(#ERRORS == 0, "no errors: " .. tostring(ERRORS[1]))
if #out > 25 then for i = #out, 26, -1 do out[i] = nil end end
out[#out + 1] = (failed == 0 and "PASS" or "FAIL") .. ": " .. checks .. " checks, " .. failed .. " failed"
return table.concat(out, "\n")
