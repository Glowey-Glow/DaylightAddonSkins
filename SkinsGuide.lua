-- Addon Skins' guide (the engine: GloweyLib's Guide.lua, loaded just before this file): a welcome
-- on first launch (as Glowey's Essentials': its main button opens the options) and, after an
-- update, the What's New note with a tour of what the release adds. No tour of its own besides
-- that: Retake Tour is left out of the options (Options.lua keeps only the What's New row).
-- Every step shows one of Daylight UI's options pages (Addon Skins' own, or Daylight UI's Tooltips
-- page) and lights a card or a row on it. Addon Skins carries no Host.lua, so the guide's
-- Guide.OpenOption / CloseOptions (which go through ns.Host) do nothing here: the pages are opened
-- through Daylight UI's OptionsPanel, as GloweyLib's Host.lua and Hub.lua open them, every call
-- checked and wrapped, and the tour puts the options back as it found them when it ends.
local ADDON, ns = ...
if not ns.ok then return end
local Guide = ns.Guide
if not Guide then return end
local L = ns.L
local Pop = Guide.Pop

-- ---------------------------------------------------------------------------------------------
-- Daylight UI's options window (its OptionsPanel, DaylightUI\Options\Panel.lua: Show :920,
-- IsShown :1167, Current :1168, PageFrame :1171; a page's cards and Find, Options\Widgets.lua
-- :4655, :4878, :5007). Not in its API.md: read with type checks, every call pcall'd.
-- ---------------------------------------------------------------------------------------------

local function Panel()
	local D = _G.DaylightUI
	local P = type(D) == "table" and rawget(D, "OptionsPanel")
	return type(P) == "table" and P or nil
end

local function Call(name, ...)
	local P = Panel()
	local fn = P and P[name]
	if type(fn) ~= "function" then return nil end
	local ok, got = pcall(fn, ...)
	if ok then return got end
	return nil
end

local function OptionsShown() return Call("IsShown") == true end

-- "/dui": opens or closes the options, as Daylight UI's own command does.
local function ToggleOptions()
	local cmd = _G.SlashCmdList and _G.SlashCmdList.DAYLIGHTUI
	if type(cmd) == "function" then pcall(cmd, "") end
end

-- A page shown: one of Addon Skins' ("<ADDON>.<id>"; under the "Glowey's" entry its pages are
-- listed once it's the open plugin: Hub.lua I.Open), or any page of Daylight UI's ("Tooltip.tooltip").
local function ShowPage(id)
	if id:sub(1, #ADDON + 1) == ADDON .. "." then
		local hub = rawget(_G, "GloweyHub")
		local impl = type(hub) == "table" and hub.impl
		if type(impl) == "table" and type(impl.Open) == "function" then pcall(impl.Open, ADDON) end
	end
	Call("Show", id)
end
local function Page(id) return ADDON .. "." .. id end

-- The page's frame, once it has been shown.
local function PageFrame(id)
	local pf = Call("PageFrame", id)
	return type(pf) == "table" and type(pf.cards) == "table" and pf or nil
end

-- A shown card of the page: the one whose group is labelled `label`, or the first shown.
local function Card(id, label)
	local pf = PageFrame(id)
	if not pf then return nil end
	for _, card in ipairs(pf.cards) do
		local g = card.group
		if type(g) == "table" and (label == nil or g.label == label) and card.IsVisible and card:IsVisible() then
			return card
		end
	end
	return nil
end

-- The card and row of a setting key on the page (Find answers visible or not).
local function Row(id, key)
	local pf = PageFrame(id)
	if not (pf and type(pf.Find) == "function") then return nil end
	local ok, card, row = pcall(pf.Find, key)
	if not ok then return nil end
	return card, row
end

-- The options page scrolled so frame's top shows (Daylight UI scrolls a page by its scroll frame,
-- Panel.Show's scroll:SetVerticalScroll).
local function Reveal(id, frame)
	local pf = PageFrame(id)
	local scroll = pf and pf.GetParent and pf:GetParent()
	if not (frame and scroll and scroll.SetVerticalScroll and scroll.GetVerticalScrollRange) then return end
	local top, ft = pf:GetTop(), frame.GetTop and frame:GetTop()
	if not (top and ft) then return end
	local okR, range = pcall(scroll.GetVerticalScrollRange, scroll)
	if not okR or type(range) ~= "number" then return end
	pcall(scroll.SetVerticalScroll, scroll, math.max(0, math.min(range, top - ft - 8)))
end

-- The part of frame inside the page's scroll view, as a frame of its own for the light (a tall card
-- runs past the window's bottom; the light stops at the view's edge). Nil while none of it shows.
local clip
local function Clipped(id, frame)
	if not (frame and frame.IsVisible and frame:IsVisible()) then return nil end
	local pf = PageFrame(id)
	local view = pf and pf.GetParent and pf:GetParent()
	if not (view and view.GetTop and view:GetTop()) then return frame end
	local ui = UIParent:GetEffectiveScale()
	local function edges(f)
		local s = f:GetEffectiveScale() / ui
		local l, b, w, h = f:GetLeft(), f:GetBottom(), f:GetWidth(), f:GetHeight()
		if not (l and b) then return nil end
		return l * s, b * s, (l + w) * s, (b + h) * s
	end
	local fl, fb, fr, ft = edges(frame)
	local vl, vb, vr, vt = edges(view)
	if not (fl and vl) then return frame end
	local l, b, r, t = math.max(fl, vl), math.max(fb, vb), math.min(fr, vr), math.min(ft, vt)
	if r - l < 4 or t - b < 4 then return nil end
	if not clip then clip = CreateFrame("Frame", nil, UIParent) end
	clip:ClearAllPoints()
	clip:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l, b)
	clip:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", r, t)
	clip:Show()
	return clip
end

local function Loaded(folder)
	local A = rawget(_G, "C_AddOns")
	if not (A and A.IsAddOnLoaded) then return false end
	local ok, on = pcall(A.IsAddOnLoaded, folder)
	return ok and on == true
end

-- ---------------------------------------------------------------------------------------------
-- The What's New tour of 1.22.0
-- ---------------------------------------------------------------------------------------------

local TOOLTIP_PAGE = "Tooltip.tooltip"   -- (DaylightUI_Tooltip\Module.lua:9, Options.lua:118)
local GUIDES = { "RXPGuides", "OpenXP", "Polestar" }   -- (Options.lua: the Guide Docks page)

-- A step's open(): the page, then (once laid out) scrolled to what it lights.
local function Open(id, find)
	return function()
		ShowPage(id)
		if find then C_Timer.After(0.1, function() Reveal(id, find()) end) end
	end
end

-- What the tour found and put back: the options open or not, and their page, as it started.
local before = {}

local TOUR = {
	start = function()
		before.open = OptionsShown()
		before.page = before.open and Call("Current") or nil
	end,
	finished = function()
		if clip then clip:Hide() end
		if before.open then
			if type(before.page) == "string" then ShowPage(before.page) end
		elseif OptionsShown() then
			ToggleOptions()
		end
	end,
	steps = {
		-- All Windows: the switches only; a broken skin's card says so.
		{ title = L["All Windows"],
		  text = function() return string.format(L["Switches only. %s on the Addons card applies them."], Pop(L["Reload Interface"])) end,
		  key = L["A broken skin shows Error and Try Again on its card."],
		  open = Open(Page("addons")),
		  target = function() return Clipped(Page("addons"), Card(Page("addons"), L["Addons"])) end },
		-- Guide Docks: shown only while one of the three guides is loaded (the page's own hidden).
		{ title = L["Guide Docks"],
		  text = L["RestedXP, OpenXP or Polestar guide under the quest tracker or in its place."],
		  key = L["Off puts the guide back where it was."],
		  when = function()
			for _, folder in ipairs(GUIDES) do
				if Loaded(folder) then return true end
			end
			return false
		  end,
		  open = Open(Page("docks")),
		  target = function() return Clipped(Page("docks"), Card(Page("docks"))) end },
		-- Help: the Status card first.
		{ title = L["Status"],
		  text = L["First on Help: each addon's state, and why one isn't dressed."],
		  key = L["Copy Report here when a skin breaks."],
		  open = Open(Page("help"), function() return Card(Page("help"), L["Status"]) end),
		  target = function() return Clipped(Page("help"), Card(Page("help"), L["Status"])) end },
		-- The choice window, opened from Help's last card.
		{ title = L["Choice Window"],
		  text = function() return string.format(L["%s opens it: each shared feature picks Daylight UI or the addon."], Pop(L["Show the Choices Again"])) end,
		  key = L["Change a pick later: Look and Feel, Extras tab."],
		  open = Open(Page("help"), function() return Card(Page("help"), L["Daylight UI Override"]) end),
		  target = function() return Clipped(Page("help"), Card(Page("help"), L["Daylight UI Override"])) end },
		-- Daylight UI's Tooltip Style (Very simple from 2.5.5): the addon tooltips dressed here follow it.
		{ title = L["Very Simple Tooltips"],
		  text = L["Addon tooltips dressed by Addon Skins follow this setting."],
		  key = L["Very Simple: thin plain border, colored line along the top."],
		  when = function()
			local O = type(_G.DaylightUI) == "table" and rawget(_G.DaylightUI, "Options")
			if not (type(O) == "table" and type(O.GetPage) == "function") then return false end
			local ok, page = pcall(O.GetPage, TOOLTIP_PAGE)
			return ok and page ~= nil
		  end,
		  open = Open(TOOLTIP_PAGE, function() return (Row(TOOLTIP_PAGE, "style")) end),
		  target = function()
			local card, row = Row(TOOLTIP_PAGE, "style")
			return Clipped(TOOLTIP_PAGE, row or card)
		  end },
		-- Polestar: the Freedoom window in one frame, its minimap menu, Daylight UI's window color.
		{ title = "Polestar",
		  text = function() return string.format(L["%s window in one Daylight UI frame; its minimap menu dressed too."], Pop("Freedoom")) end,
		  key = L["Polestar's windows take Daylight UI's window color."],
		  when = function() return Loaded("Polestar") end,
		  open = Open(Page("addons"), function()
			local card = Card(Page("addons"), L["Addons"])
			return card and Guide.FindText(card, ns.targets.Polestar or "Polestar")
		  end),
		  target = function()
			local card = Card(Page("addons"), L["Addons"])
			return Clipped(Page("addons"), card and Guide.FindText(card, ns.targets.Polestar or "Polestar"))
		  end },
	},
}

-- 1.22.0's lines, keywords in the accent (Guide.Pop): made as the file loads and again at login,
-- when the look's accent is known (the same table, refilled).
local lines122 = {}
local function NewsLines()
	for k in pairs(lines122) do lines122[k] = nil end
	local lines = {
		string.format(L["Options in four pages: %s, %s, %s, %s."], Pop(L["All Windows"]), Pop(L["Guide Docks"]),
			Pop(L["Look and Feel"]), Pop(L["Help"])),
		string.format(L["Broken skins stay on their card: %s tag, %s link."], Pop(L["Error"]), Pop(L["Try Again"])),
		string.format(L["%s card first on Help: each addon's state, %s."], Pop(L["Status"]), Pop(L["Copy Report"])),
		string.format(L["Plainer choice window: %s; each row names both sides."], Pop(L["Show the Choices Again"])),
		string.format(L["Dressed addon tooltips follow Daylight UI's %s style."], Pop(L["Very Simple"])),
		string.format(L["Polestar: %s in one frame, minimap menu dressed, Daylight UI's window color."], Pop("Freedoom")),
		string.format(L["Auctionator's vendor price line: Daylight UI's by default (%s)."], Pop(L["Overlaps With Other Addons"])),
		L["Fixed: guide docks keep the minimap's width; Replace Tracker no longer brings the tracker back."],
	}
	for k, line in ipairs(lines) do lines122[k] = line end
	return lines122
end

-- The welcome's list, keywords in the accent (asked as it shows).
local function Takes()
	return {
		string.format(L["%s: one switch per addon and game window. Reload to apply."], Pop(L["All Windows"])),
		string.format(L["%s: font, colors and window look per addon."], Pop(L["Look and Feel"])),
		string.format(L["%s: each addon's state, broken skins, which addon does what."], Pop(L["Help"])),
	}
end

do
	local f = CreateFrame("Frame")
	f:RegisterEvent("PLAYER_LOGIN")
	f:SetScript("OnEvent", function(self)
		self:UnregisterAllEvents()
		NewsLines()
	end)
end

-- What changed, newest first: shown once after an update (What's New on Help > Updates shows it
-- again, with its tour).
local NEWS = {
	{ version = "1.22.0", lines = NewsLines(), tour = TOUR },
}
ns.GuideNews = NEWS   -- (for the tests: Tools/tests/test_newstour.lua)

Guide.Setup({
	name = L["Addon Skins"],
	db = function() return _G.DaylightAddonSkinsDB end,
	-- (A player from before the guide: anything saved besides the guide's own. Every login since
	-- the game-window switches split writes blizzSplit: Windows.lua.)
	existing = function()
		local db = _G.DaylightAddonSkinsDB
		if type(db) ~= "table" then return false end
		for k in pairs(db) do
			if k ~= "guide" and k ~= "updateCheck" then return true end
		end
		return false
	end,
	intro = L["Other addons' windows, and game windows Daylight UI leaves bare, in the Daylight UI look."],
	heading = L["What It Adds:"],
	takes = Takes,
	news = NEWS,
	main = { label = L["Open Options"], fn = function() ShowPage(Page("addons")) end },
	decline = { label = L["Okay"], fn = function() end },
})
