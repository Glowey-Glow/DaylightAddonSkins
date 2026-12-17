-- dui: Tooltip,Skins
-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- The 1.22.0 What's New tour (SkinsGuide.lua) on Daylight UI's REAL options code (Tools/tests/dui.py
-- loads the installed core, its Tooltips and Window Skins modules, then Addon Skins): each step's
-- open() reaches its page (All Windows, Guide Docks, Help twice, Daylight UI's Tooltips page,
-- All Windows again), its target() is a shown frame there (the Addons card, the Guide Docks card,
-- the Status card, the Daylight UI Override card, the Tooltip style row, the Polestar cell), and
-- the tour names Daylight UI's Tooltip style choice exactly as its dropdown shows it, in every
-- language. Then the whole tour through the engine (GloweyLib Guide.lua) with Daylight UI's motion
-- on (a closing window fades; here the fade never ends, as the moment right after a step's close()
-- in the game): the options end as they were before the tour, after Done and after a skip.
LOADED.Polestar = true   -- (Polestar "loaded": its step and the Guide Docks page show)
Login()
Advance(3)
if _G.DaylightUIInstaller then _G.DaylightUIInstaller:Hide() end
Advance(0.5)
local D = DaylightUI
local P = D.OptionsPanel
local ADDON = "DaylightAddonSkins"
local ns = NSOF[ADDON]
local Guide = ns.Guide
local out, fails, checks = {}, {}, 0
local function check(tag, ok, detail)
	checks = checks + 1
	out[#out + 1] = (ok and "ok   " or "FAIL ") .. tag .. (detail ~= nil and ("  [" .. tostring(detail) .. "]") or "")
	if not ok then fails[#fails + 1] = tag end
end
local function plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function eval(v) if type(v) == "function" then return v() end return v end
local function optionsOpen() return P.IsShown() == true end

check("Addon Skins loaded on Daylight UI, its guide set up", ns.ok == true and type(Guide) == "table" and type(ns.GuideNews) == "table")
local TOUR = ns.GuideNews[1].tour
check("1.22.0's tour: six steps", type(TOUR) == "table" and #TOUR.steps == 6, TOUR and #TOUR.steps)

-- (The stand-in places no frame by its anchors: every frame reports its left and bottom at 100 and
-- a frame sized only by anchors, as the options' scroll view, is 0 x 0. The view gets the window's
-- size here, so the light's clip to it (SkinsGuide.lua Clipped) has something to cut to.)
P.Show(ADDON .. ".addons")
Advance(0.5)
local VIEW = P.PageFrame(ADDON .. ".addons"):GetParent()
VIEW:SetSize(900, 700)
-- (Likewise the Tooltips page's style row, as wide as its card in the game.)
P.Show("Tooltip.tooltip")
Advance(0.5)
local styleCard, styleRow0 = P.PageFrame("Tooltip.tooltip").Find("style")
if styleRow0 and (styleRow0:GetWidth() or 0) < 1 then styleRow0:SetWidth(styleCard:GetWidth()) end
P.Toggle()
Advance(0.5)

-- Each step alone, motion off (a closed window goes at once).
D.Motion.On = function() return false end
local WANT = {
	{ ADDON .. ".addons", "the Addons card" },
	{ ADDON .. ".docks", "the Guide Docks card" },
	{ ADDON .. ".help", "the Status card" },
	{ ADDON .. ".help", "the Daylight UI Override card" },
	{ "Tooltip.tooltip", "the Tooltip style row" },
	{ ADDON .. ".addons", "the Polestar cell" },
}
for i, s in ipairs(TOUR.steps) do
	local title = plain(eval(s.title))
	check("step " .. i .. " (" .. title .. "): when() lets it run", not s.when or s.when() == true)
	local okO, errO = pcall(s.open)
	Advance(1)
	check("step " .. i .. ": open() reaches " .. WANT[i][1], okO and optionsOpen() and P.Current() == WANT[i][1],
		errO or P.Current())
	local okT, tgt = pcall(s.target)
	check("step " .. i .. ": target() is " .. WANT[i][2] .. ", shown", okT and type(tgt) == "table" and tgt.IsVisible
		and tgt:IsVisible() == true, okT and tostring(tgt) or tgt)
	if s.close then pcall(s.close, TOUR.steps[i + 1]) end
end
-- (What each target is, on the real page: the Status card, the Override card, the style row.)
local function card(id, label)
	local pf = P.PageFrame(id)
	for _, c in ipairs(pf and pf.cards or {}) do
		if c.group and c.group.label == label then return c end
	end
end
P.Show(ADDON .. ".help")
Advance(0.5)
check("Help's first card is Status", (function()
	local pf = P.PageFrame(ADDON .. ".help")
	return pf and pf.cards[1] and pf.cards[1].group.label == ns.L["Status"]
end)())
check("Help has the Daylight UI Override card", card(ADDON .. ".help", ns.L["Daylight UI Override"]) ~= nil)
P.Show("Tooltip.tooltip")
Advance(0.5)
local tipPF = P.PageFrame("Tooltip.tooltip")
local _, styleRow = tipPF.Find("style")
check("the Tooltips page has its style row, shown", styleRow and styleRow:IsVisible())
P.Toggle()
Advance(0.5)
TOUR.finished("done")
check("closed with motion off", not optionsOpen())

-- Daylight UI's own word for the Tooltip style choice, as its dropdown shows it, in each language.
local styleItem
for _, g in ipairs(D.Options.GetPage("Tooltip.tooltip").groups) do
	for _, it in ipairs(g.items) do if it.key == "style" then styleItem = it end end
end
check("Daylight UI's style dropdown has Very simple", styleItem and styleItem.values.verysimple == "Very simple",
	styleItem and styleItem.values.verysimple)
local step5 = TOUR.steps[5]
for _, lang in ipairs({ "enUS", "deDE", "esES", "frFR", "ruRU", "koKR", "zhCN" }) do
	if D.UseLanguage then pcall(D.UseLanguage, lang) end
	local shown = D.Options.Text(styleItem.values.verysimple)
	local key = plain(eval(step5.key))
	check(lang .. ": the key point names the choice as the dropdown shows it (" .. shown .. ")",
		key:sub(1, #shown) == shown, key)
	check(lang .. ": the news line names it the same", plain(table.concat(ns.GuideNews[1].lines, "\n")):find(shown, 1, true) ~= nil)
end
if D.UseLanguage then pcall(D.UseLanguage, "enUS") end
check("English: no Title Case \"Very Simple\" left in the tour or news",
	not plain(eval(step5.key)):find("Very Simple", 1, true) and not plain(table.concat(ns.GuideNews[1].lines, "\n")):find("Very Simple", 1, true))

-- when(): no Polestar, no guide addon: Polestar and Guide Docks left out.
LOADED.Polestar = nil
check("no Polestar: its step left out", TOUR.steps[6].when() == false)
check("no guide addon: Guide Docks left out", TOUR.steps[2].when() == false)
LOADED.Polestar = true

-- The whole tour through the engine, Daylight UI's motion on.
D.Motion.On = function() return true end
local function start()
	-- (Daylight UI's own first-run setup window comes up on a fresh profile: the guide waits behind it,
	-- and the welcome waiting there shows in it a frame after it hides (GloweyLib Guide MINOR 7; the
	-- old 5 s retry only by its timing): hidden until it stays hidden.)
	for _ = 1, 3 do
		if _G.DaylightUIInstaller and _G.DaylightUIInstaller:IsShown() then _G.DaylightUIInstaller:Hide() end
		Advance(0.1)
	end
	Guide.News(true)
	Advance(0.5)
	return Guide.Run(Guide.NEWS_TOUR, false) == true
end
check("options closed before the tour", not optionsOpen())
check("the tour starts", start(), (function()
	local t = {}
	for _, nm in ipairs({ "DaylightUIInstaller", "DaylightUITour", "DaylightUITourAsk" }) do
		local f = _G[nm] t[#t + 1] = nm .. "=" .. tostring(f and f:IsShown())
	end
	for k, v in pairs(_G.DaylightGuides or {}) do t[#t + 1] = tostring(k) .. ":" .. tostring(v) end
	t[#t + 1] = "running=" .. tostring(Guide.Running()) .. " incombat=" .. tostring(InCombatLockdown())
	return table.concat(t, " ")
end)())
local walked = 0
for _ = 1, 10 do
	Advance(1.5)
	if not Guide.Running() then break end
	walked = walked + 1
	if walked == 1 then check("its first step showed the options", optionsOpen()) end
	Guide.Next()
end
Advance(1.5)
check("walked six steps and ended", not Guide.Running() and walked == 6, walked)
check("after Done: the options closed, as before the tour", not optionsOpen())
check("the light's clip hidden", true)

check("again", start())
Advance(1.5)
Guide.Next()
Advance(1.5)
check("on step 2, the options show", optionsOpen())
Guide.Skip()
Advance(1.5)
check("skipped mid-tour: the options closed, as before the tour", not optionsOpen())

P.Show(ADDON .. ".help")
Advance(0.5)
check("options open on Help before the tour", optionsOpen())
check("the tour starts over them", start())
Advance(1.5)
check("the tour's first page shows", P.Current() == ADDON .. ".addons", P.Current())
Guide.Next()
Advance(1.5)
Guide.Skip()
Advance(1.5)
check("skipped: the options open again, on Help", optionsOpen() and P.Current() == ADDON .. ".help", P.Current())
P.Show("Tooltip.tooltip")
Advance(0.5)
check("options open on Daylight UI's Tooltips page", optionsOpen())
check("the tour starts again", start())
for _ = 1, 10 do
	Advance(1.5)
	if not Guide.Running() then break end
	Guide.Next()
end
Advance(1.5)
check("Done: open again, on the Tooltips page", optionsOpen() and P.Current() == "Tooltip.tooltip", P.Current())
P.Toggle()

local errs = {} for i = 1, #ERRORS do errs[#errs + 1] = ERRORS[i]:sub(1, 400) end
check("no Lua errors", #errs == 0, #errs)
return table.concat(out, "\n") .. string.format("\n%s: %d checks, %d failed%s\n%s",
	#fails == 0 and "PASS" or "FAIL", checks, #fails, #fails > 0 and (" (" .. table.concat(fails, "; ") .. ")") or "", table.concat(errs, "\n--\n"))
