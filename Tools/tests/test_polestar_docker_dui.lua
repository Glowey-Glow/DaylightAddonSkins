-- dui: Skins,InfoPanel,Quests
-- polestar: real
-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- "Glowey's Docker" (Packs/PolestarDocker.lua) on the installed Polestar and Daylight UI: listed in
-- Polestar's Theme page, and docked on the tracker at the tracker's own width and text size, whole and
-- in the window, for minimaps from 120 up and any UI scale; the layout (Atlas), every string and its
-- place as they were once another skin is picked.
local R = assert(loadstring(READ(ADDON_ROOT .. "/Tools/tests/polestar_real.lua"), "@polestar_real.lua"))()
local P, D, T = R.P, DaylightUI, R.P.Theme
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
local quests = { 101, 102 }
C_QuestLog.GetNumQuestWatches = function() return #quests end
C_QuestLog.GetQuestIDForQuestWatchIndex = function(i) return quests[i] end
C_QuestLog.GetTitleForQuestID = function(id) return "Quest " .. id end
NSOF["DaylightUI_Quests"].Blizzard.Starve()
LOAD_SKINS()
Login() Advance(3)
local ns = NSOF["DaylightAddonSkins"]
local dock, setting = "replace", ns.Setting
ns.Setting = function(path) if path == "look.Polestar.dock" then return dock end return setting(path) end
R.Sample() Advance(1)

local function Set(map, scale)
	-- (Daylight UI's own setting: it puts its saved scale back over any other.)
	D.DB.Root().uiScale = scale
	UIParent:SetScale(scale)
	UIParent.__w, UIParent.__h = 1920 / scale, 1080 / scale
	D:Set("InfoPanel", "map.size", map) Advance(1)
	Fire("UI_SCALE_CHANGED") Advance(2)
	ok(near(UIParent:GetEffectiveScale(), scale, 0.001), "the UI scale is " .. scale)
	R.Sample() Advance(1)
end
local function Shot()
	local s = {}
	for _, x in ipairs(R.Strings(R.Frame())) do s[#s + 1] = string.format("%s @%.2f %.1f,%.1f,%.1f,%.1f", x.text, x.size, x.l, x.b, x.r, x.t) end
	table.sort(s)
	return table.concat(s, "\n")
end

-- In the menu.
local card
for _, c in ipairs(T.SkinChoices()) do if c.value == "gloweys-docker" then card = c end end
ok(card and card.text == "Glowey's Docker" and card.addon == "DaylightAddonSkins", "listed in Polestar's Theme page")
local bg = T.PaletteFor("gloweys-docker")
ok(bg and bg ~= nil, "its card has colors")

Set(252, 1)
ok(T.LayoutId() == "atlas", "Atlas in use before")
local before = Shot()
local fl, _, fr = ScreenRect(R.Frame())

P.Set("ui.skin", "gloweys-docker") Advance(2)
R.Sample() Advance(1)
ok(T.SkinId() == "gloweys-docker" and T.LayoutId() == nil and P.GetStored("ui.layout") == nil, "picked: its own arrangement, Atlas put away")
local l2, _, r2 = ScreenRect(R.Frame())
ok(near(fl, l2) and near(fr, r2), "the same width on the tracker")

local function Look(where)
	local f, g = R.Frame(), T.GuideParts()
	local tracker = D.API.GetFrame("questtracker")
	local k = tracker:GetEffectiveScale()
	ok(near(f:GetEffectiveScale(), k, 0.001), where .. ": the tracker's scale, " .. f:GetEffectiveScale() .. " / " .. k)
	local L1, B1, R1, T1 = ScreenRect(f)
	local list = R.Strings(f)
	local function size(text, want)
		local seen
		for _, s in ipairs(list) do if s.text:find(text, 1, true) then seen = s.size break end end
		ok(near(seen, want * k, 0.02), where .. ": " .. text .. " at " .. tostring(seen) .. ", the tracker's is " .. want * k)
	end
	size("Marshal Dughan", D.API.GetSetting("Quests", "sizes.title"))
	size("Kobold Worker", D.API.GetSetting("Quests", "sizes.objective"))
	ok(#list > 8, where .. ": drawn (" .. #list .. ")")
	for i, s in ipairs(list) do
		-- (A guide's tab too narrow for its name: the whole name stands over the step.)
		local whole = not s.cut
		if s.cut and s.fs:GetParent().psActive then
			for _, o in ipairs(list) do if o.text == s.text:upper() and not o.cut then whole = true end end
		end
		ok(whole, where .. ": cut: " .. s.text)
		ok(s.l >= L1 - 0.5 and s.r <= R1 + 0.5 and s.b >= B1 - 0.5 and s.t <= T1 + 0.5, where .. ": outside: " .. s.text)
		for j = i + 1, #list do
			local o = list[j]
			ok(not (s.l < o.r - 1 and o.l < s.r - 1 and s.b < o.t - 1 and o.b < s.t - 1), where .. ": over each other: " .. s.text .. " / " .. o.text)
		end
	end
	ok(g.nav.Menu:IsShown() and g.nav.Steps:IsShown(), where .. ": the step and the menu stay")
end
for _, compact in ipairs({ true, false }) do
	P.Set("ui.compact", compact)
	for _, scale in ipairs({ 0.64, 0.8, 1, 1.15 }) do
		for _, map in ipairs({ 120, 150, 180, 226, 252, 300 }) do
			Set(map, scale)
			Look(string.format("minimap %d, UI scale %.2f%s", map, scale, compact and ", compact" or ""))
		end
	end
end

-- The tracker's sizes changed: followed.
P.Set("ui.compact", true)
Set(252, 1)
D:Set("Quests", "sizes.objective", 14) D:Set("Quests", "sizes.title", 15) Advance(2)
R.Sample() Advance(1)
Look("larger tracker text")
D:Set("Quests", "sizes.objective", 11) D:Set("Quests", "sizes.title", 12) Advance(2)

-- Off the tracker: Polestar's own size and width, still whole.
dock = "off"
Fire("UI_SCALE_CHANGED") Advance(2)
R.Sample() Advance(1)
ok(near(R.Frame():GetScale(), 0.8, 0.001) and near(R.Frame():GetWidth(), 338), "undocked: Polestar's scale and width, " .. R.Frame():GetScale() .. " " .. R.Frame():GetWidth())
for _, s in ipairs(R.Strings(R.Frame())) do ok(not s.cut, "undocked: cut: " .. s.text) end
dock = "replace"
Fire("UI_SCALE_CHANGED") Advance(2)

-- Another skin again.
P.Set("ui.skin", "polestar") Advance(2)
R.Sample() Advance(1)
ok(T.LayoutId() == "atlas" and P.GetStored("ui.layout") == "atlas", "another skin: Atlas is back")
local after = Shot()
ok(after == before, "and every string as it was:\n--- before\n" .. before .. "\n--- after\n" .. after)

-- A layout picked with this skin in use stays the player's.
P.Set("ui.skin", "gloweys-docker") Advance(2)
T.SetLayout("atlas") Advance(1)
P.Set("ui.skin", "polestar") Advance(2)
ok(P.GetStored("ui.layout") == "atlas", "a layout picked meanwhile is kept")
P.Set("ui.layout", nil)
P.Set("ui.skin", "gloweys-docker") Advance(1)
P.Set("ui.skin", "polestar") Advance(1)
ok(P.GetStored("ui.layout") == nil, "none before, none after")

ok(#ERRORS == 0, "no errors: " .. table.concat(ERRORS, "\n", 1, math.min(3, #ERRORS)))
if #out > 25 then for i = #out, 26, -1 do out[i] = nil end end
out[#out + 1] = (failed == 0 and "PASS" or "FAIL") .. ": " .. checks .. " checks, " .. failed .. " failed"
return table.concat(out, "\n")
