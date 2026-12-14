-- dui: Skins
-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Packs/QuestieJourney.lua on Daylight UI's real Window Skins: Questie 12.20's Journey window. Questie's
-- modules are stand-ins made of their lines (12.20.0 Modules/Journey/Window: JourneyWindow.Show,
-- JourneyScrollBox.Create, JourneyList _CreateRow / _UpdateRow / _UpdateBackground, JourneyPanes
-- _CreateDivider; tabs/Quests/JourneyTabBar), the list a ScrollBox that calls OnInitializedFrame after
-- the row's own initializer, as the game's does (Blizzard_SharedXML ScrollBoxListView.lua:397-411).
-- 1. The window wears the shell, its side tab is a tile.
-- 2. A list row: the picked one the accent, the hover white, also after Questie sets its art again on
--    enter; heading, name and note in Daylight UI's inks.
-- 3. The tabs over the quests: the picked one's edge lit, names in the inks.
-- 4. The line between the boxes in the accent.
-- 5. An older Questie (none of the modules): nothing changed, no error.
local out, fails, checks = {}, {}, 0
local FAILED = {}
local function check(tag, ok, detail)
	checks = checks + 1
	out[#out + 1] = (ok and "ok   " or "FAIL ") .. tag .. (detail ~= nil and ("  [" .. tostring(detail) .. "]") or "")
	if not ok then fails[#fails + 1] = tag end
end
local function finish()
	local errs = {}
	for i = 1, #ERRORS do errs[#errs + 1] = ERRORS[i]:sub(1, 400) end
	check("no Lua errors", #errs == 0, #errs)
	-- (A pack that fails is switched off quietly: ns.Fail.)
	check("no pack switched off by an error", #FAILED == 0, table.concat(FAILED, " | "))
	return table.concat(out, "\n") .. string.format("\n%s: %d checks, %d failed%s\n%s",
		#fails == 0 and "PASS" or "FAIL", checks, #fails, #fails > 0 and (" (" .. table.concat(fails, "; ") .. ")") or "",
		table.concat(errs, "\n--\n"))
end

-- The client, where the harness is simpler: draw layers, color textures, vertex colors.
do
	local mt = getmetatable(UIParent)
	local idx = mt.__index
	local function region(kind)
		return function(s, name, layer, font, sub)
			local r = idx(s, "Create" .. kind)(s, name)
			rawset(r, "__layer", layer or "ARTWORK")
			rawset(r, "__sub", sub or 0)
			if kind == "FontString" then rawset(r, "__fontobj", font) end
			return r
		end
	end
	local M = {
		CreateTexture = region("Texture"), CreateFontString = region("FontString"),
		GetDrawLayer = function(s) return rawget(s, "__layer") or "ARTWORK", rawget(s, "__sub") or 0 end,
		SetColorTexture = function(s, r, g, b, a) rawset(s, "__ctex", { r, g, b, a or 1 }) rawset(s, "__atlas", nil) end,
		SetAtlas = function(s, a) rawset(s, "__atlas", a) rawset(s, "__ctex", nil) end,
		SetGradient = function(s, o, lo, hi) rawset(s, "__grad", { o, lo, hi }) end,
		SetVertexColor = function(s, r, g, b, a) rawset(s, "__vcolor", { r, g, b, a }) end,
	}
	mt.__index = function(self, k)
		local m = M[k]
		if m then return m end
		return idx(self, k)
	end
end
local function Installed(...)
	local names = {}
	for _, n in ipairs({ ... }) do names[n] = true end
	local exists, state = C_AddOns.DoesAddOnExist, C_AddOns.GetAddOnEnableState
	C_AddOns.DoesAddOnExist = function(n) return names[n] or exists(n) end
	C_AddOns.GetAddOnEnableState = function(n, ...) if names[n] then return 2 end return state(n, ...) end
	local loaded = C_AddOns.IsAddOnLoaded
	C_AddOns.IsAddOnLoaded = function(n) if names[n] then return true, true end return loaded(n) end
end
local function WatchFails(ns)
	local orig = ns.Fail
	ns.Fail = function(key, err)
		FAILED[#FAILED + 1] = tostring(key) .. ": " .. tostring(err)
		return orig(key, err)
	end
end
local function Same(a, b)
	if type(a) ~= "table" or type(b) ~= "table" then return false end
	for i = 1, 3 do if math.abs((a[i] or 0) - (b[i] or 0)) > 0.01 then return false end end
	return true
end
local function Hidden(t) return rawget(t, "__shown") == false or (rawget(t, "__alpha") or 1) == 0 end
local function Wash(t, a)
	local c = rawget(t, "__ctex")
	return c ~= nil and Same(c, { 1, 1, 1 }) and (a == nil or math.abs(c[4] - a) < 0.005)
end
local function ShellOf(f)
	for _, c in ipairs({ f:GetChildren() }) do
		if MADE_BY[c] and MADE_BY[c]:find("Style.lua", 1, true) then return c end
	end
end

Installed("Questie")
Login()
RunTimers(5)
local ns = NSOF.DaylightAddonSkins
WatchFails(ns)
local function Pack(name)
	local fh = assert(io.open(ADDON_ROOT .. "/Packs/" .. name .. ".lua", "rb"))
	local src = fh:read("*a")
	fh:close()
	local fn, err = loadstring(src, "@DaylightAddonSkins/Packs/" .. name .. ".lua")
	if not fn then error(err) end
	fn("DaylightAddonSkins", ns)
end

-- ---- Questie's modules ----
local mods = {}
QuestieLoader = { ImportModule = function(_, name)
	mods[name] = mods[name] or { private = {} }
	return mods[name]
end }
mods.QuestieOptionsControls = { Create = function(parent) return CreateFrame("Frame", nil, parent) end }
-- 5. (first: an older Questie)
local okOld, errOld = pcall(function() Pack("Questie") Pack("QuestieJourney") end)
check("5. an older Questie: no error", okOld, errOld)

ScrollBoxListMixin = { Event = { OnInitializedFrame = "OnInitializedFrame", OnUpdate = "OnUpdate" } }
mods.JourneyScrollBox = { Create = function(parent, view)
	local bar = CreateFrame("EventFrame", nil, parent, "MinimalScrollBar")
	bar.Track, bar.Back, bar.Forward = CreateFrame("Frame", nil, bar), CreateFrame("Button", nil, bar), CreateFrame("Button", nil, bar)
	local box = CreateFrame("Frame", nil, parent, "WowScrollBoxList")
	local subs, rows = {}, {}
	box.RegisterCallback = function(_, event, fn, owner) subs[#subs + 1] = { event, fn, owner } end
	box.Fill = function(_, n)
		for i = 1, n do
			rows[i] = rows[i] or CreateFrame("Button", nil, box)
			view(rows[i], i)
			for _, s in ipairs(subs) do if s[1] == "OnInitializedFrame" then s[2](s[3], rows[i], i) end end
		end
		return rows
	end
	return box
end }
local function UpdateBackground(row)
	row.Background:SetShown(row.isSelected or row.isHovered or false)
	row.Background:SetAtlas(row.isSelected and "Options_List_Active" or "Options_List_Hover")
end
local DATA = { { heading = true }, { isSelected = true }, {} }
local function Initialize(row, i)
	if not rawget(row, "Label") then
		row.Background = row:CreateTexture(nil, "BACKGROUND")
		row.Toggle = row:CreateTexture(nil, "ARTWORK")
		row.Note = row:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
		row.Label = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
		row:SetScript("OnEnter", function() row.isHovered = true UpdateBackground(row) end)
		row:SetScript("OnLeave", function() row.isHovered = false UpdateBackground(row) end)
	end
	row.Toggle:SetShown(DATA[i].heading == true)
	row.Label:SetTextColor(1, 0.82, 0)
	row.Note:SetTextColor(0.5, 0.5, 0.5)
	row.isSelected = DATA[i].isSelected
	UpdateBackground(row)
end
mods.JourneyPanes = { Create = function(canvas)
	local panes = { list = CreateFrame("Frame", nil, canvas), details = CreateFrame("Frame", nil, canvas) }
	local divider = CreateFrame("Button", nil, canvas)
	-- (The client's: a button with no art has none; the harness makes one when asked.)
	divider.GetNormalTexture, divider.GetDisabledTexture = function() end, function() end
	panes.line = divider:CreateTexture(nil, "HIGHLIGHT")
	panes.line:SetColorTexture(1, 0.82, 0, 0.4)
	return panes
end }
mods.JourneyTabBar = { SetTabs = function(bar, tabs)
	bar.buttons = bar.buttons or {}
	for i, t in ipairs(tabs) do
		local b = bar.buttons[i] or CreateFrame("Button", nil, bar)
		bar.buttons[i] = b
		if not rawget(b, "Text") then
			for _, k in ipairs({ "Left", "Right", "Middle" }) do b[k] = b:CreateTexture(nil, "BACKGROUND") end
			b.Text, b.Label = b:CreateFontString(), b:CreateFontString()
		end
		b.tab = t
		b.Text:SetTextColor(1, 0.82, 0)
	end
end }
local panes, box, bar, rows, tab
mods.JourneyWindow = { Show = function()
	local f = CreateFrame("Frame", "QuestieJourneyFrame", UIParent, "PortraitFrameTemplate")
	f.CloseButton = CreateFrame("Button", nil, f)
	f.TitleContainer = CreateFrame("Frame", nil, f)
	f.TitleText = f.TitleContainer:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	f.canvasContainer = CreateFrame("Frame", nil, f)
	tab = CreateFrame("Frame", nil, f)
	tab.Background, tab.Icon = tab:CreateTexture(nil, "BACKGROUND"), tab:CreateTexture(nil, "ARTWORK")
	tab.Selected, tab.Highlight = tab:CreateTexture(nil, "OVERLAY"), tab:CreateTexture(nil, "HIGHLIGHT")
	tab.button = CreateFrame("Button", nil, tab)
	local canvas = CreateFrame("Frame", nil, f.canvasContainer)
	panes = mods.JourneyPanes.Create(canvas)
	box = mods.JourneyScrollBox.Create(panes.list, Initialize)
	rows = box:Fill(3)
	bar = CreateFrame("Frame", nil, canvas)
	mods.JourneyTabBar.SetTabs(bar, { { isSelected = true }, {} })
	f:Show()
end }
Pack("Questie")
Pack("QuestieJourney")
FireAddonLoaded("Questie")
Advance(1)
mods.JourneyWindow.Show()
RunTimers(1)
Advance(1)

local C = ns.Colors()
local ar, ag, ab = ns.AccentOf("Questie")
local accent = { ar, ag, ab }
local function TextIs(fs, ink) return Same({ fs:GetTextColor() }, C[ink]) end

check("1. the window wears Daylight UI's shell", ShellOf(QuestieJourneyFrame) ~= nil)
check("1. the side tab's art off", Hidden(tab.Background) and Hidden(tab.Highlight) and Hidden(tab.Selected))
local head, picked, plain = rows[1], rows[2], rows[3]
check("2. picked row: the accent", Same(rawget(picked.Background, "__ctex"), accent))
check("2. ... its name the value ink", TextIs(picked.Label, "VALUE"))
check("2. heading: the label ink", TextIs(head.Label, "LABEL"))
check("2. another row: text and off inks", TextIs(plain.Label, "TEXT") and TextIs(plain.Note, "OFF"))
plain.__scripts.OnEnter(plain)
check("2. under the mouse: a white wash over Questie's art", Wash(plain.Background, 0.06) and plain.Background:GetAtlas() == nil)
DATA[2].isSelected, DATA[3].isSelected = nil, true
box:Fill(3)
check("2. the pick moved: the accent follows", Same(rawget(plain.Background, "__ctex"), accent) and Wash(picked.Background, 0.06))
local t1, t2 = bar.buttons[1], bar.buttons[2]
check("3. the tabs' gold art off", Hidden(t1.Left) and Hidden(t1.Middle) and Hidden(t2.Right))
check("3. picked tab value ink, the other label ink", TextIs(t1.Text, "VALUE") and TextIs(t2.Text, "LABEL"))
check("4. the line between the boxes in the accent", Same(rawget(panes.line, "__ctex"), accent))
return finish()
