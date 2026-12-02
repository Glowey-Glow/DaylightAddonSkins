-- luacheck: ignore 111 112 113 121 212 432 (the stand-ins: globals set and read here, methods without self)
-- The What's New tour of 1.22.0 (SkinsGuide.lua) on stand-ins of Daylight UI's options window: every
-- step's when() gates as meant (Guide Docks with a guide addon loaded, Polestar with Polestar, the
-- Tooltips step with Daylight UI's Tooltips page), its open() shows its page, its target() finds a
-- shown frame there (a card or a row, cut to the page's view), the tour puts the options back as
-- it found them; every step has a title, text and a key point (10-90 letters, a period at the end,
-- not said again in the text); and every line SkinsGuide.lua and the guide engine (GloweyLib
-- Guide.lua) ask for is in all six language files.
local out, fails, checks = {}, {}, 0
local function check(tag, ok, detail)
	checks = checks + 1
	out[#out + 1] = (ok and "ok   " or "FAIL ") .. tag .. (detail and ("  [" .. tostring(detail) .. "]") or "")
	if not ok then fails[#fails + 1] = tag end
end
local ROOT = rawget(_G, "ADDON_ROOT") or "."
local function read(path)
	local f = io.open(path, "rb")
	if not f then return nil end
	local s = f:read("*a")
	f:close()
	return s
end

-- ---------------------------------------------------------------------------------------------
-- Stand-ins: frames, the options window and its pages
-- ---------------------------------------------------------------------------------------------
local ADDON = "DaylightAddonSkins"

local function Frame(l, b, w, h, parent)
	local f = { shown = true, l = l, b = b, w = w, h = h, parent = parent, kids = {} }
	function f:IsVisible()
		local p = self
		while p do
			if not p.shown then return false end
			p = p.parent
		end
		return true
	end
	function f:IsShown() return self.shown end
	function f:Show() self.shown = true end
	function f:Hide() self.shown = false end
	-- (rel: placed from its parent's bottom left, so a scrolled page moves its cards.)
	function f:GetLeft() return self.rel and (self.parent:GetLeft() + self.l) or self.l end
	function f:GetBottom() return self.rel and (self.parent:GetBottom() + self.b) or self.b end
	function f:GetWidth() return self.w end
	function f:GetHeight() return self.h end
	function f:GetTop() local b = self:GetBottom() return b and (b + self.h) end
	function f:GetEffectiveScale() return 1 end
	function f:GetParent() return self.parent end
	function f:GetObjectType() return "Frame" end
	function f:ClearAllPoints() self.points = {} end
	function f:SetPoint(...) self.points[#self.points + 1] = { ... } end
	function f:RegisterEvent() end
	function f:UnregisterAllEvents() end
	function f:SetScript(name, fn) self[name] = fn end
	return f
end

UIParent = Frame(0, 0, 1920, 1080)
function CreateFrame() return Frame(nil, nil, 0, 0, UIParent) end
C_Timer = { After = function(_, fn) fn() end }
local loaded = {}
C_AddOns = { IsAddOnLoaded = function(name) return loaded[name] == true end }

-- The options window: a view (the scroll frame) 400..1000 high; each page a child of it.
local shownOpts, current, toggles = false, nil, 0
local view = Frame(300, 200, 800, 600, UIParent)
view.scroll = 0
function view:GetVerticalScrollRange() return 2000 end
function view:SetVerticalScroll(v)
	self.scroll = v
	for _, pf in pairs(pageFramesOf()) do pf.b = pf.base + v end
end
local pageFrames, pages = {}, {}
function pageFramesOf() return pageFrames end

-- A page: its cards stacked from the view's top, each { label, height }; rows by key in `rows`.
local function MakePage(id, cards, rows)
	pages[id] = { cards = cards, rows = rows or {} }
end
local function Build(id)
	local def = pages[id]
	local pf = Frame(300, 200 - 1400, 800, 2000, view)
	pf.base = pf.b
	pf.cards = {}
	local top = 2000
	for _, c in ipairs(def.cards) do
		local card = Frame(10, top - c[2], 780, c[2], pf)
		card.rel = true
		card.group = { label = c[1] }
		card.shown = c.hidden ~= true
		card.labels = c.cells
		pf.cards[#pf.cards + 1] = card
		top = top - c[2] - 10
	end
	function pf.Find(key)
		local at = def.rows[key]
		if not at then return nil end
		local card = pf.cards[at]
		if not card.row then
			card.row = Frame(0, card.h - 40, card.w, 30, card)
			card.row.rel = true
		end
		return card, card.row
	end
	return pf
end

DaylightUI = {
	OptionsPanel = {
		Show = function(id)
			if not pages[id] then error("no page " .. tostring(id)) end
			pageFrames[id] = pageFrames[id] or Build(id)
			current = id
			shownOpts = true
			-- (Panel.Show: scroll:SetVerticalScroll(0), DaylightUI\Options\Panel.lua:944.)
			view:SetVerticalScroll(0)
		end,
		IsShown = function() return shownOpts end,
		Current = function() return current end,
		PageFrame = function(id) return pageFrames[id or current] end,
	},
	Options = { GetPage = function(id) return pages[id] end },
}
SlashCmdList = { DAYLIGHTUI = function()
	toggles = toggles + 1
	shownOpts = not shownOpts
end }

local L = setmetatable({}, { __index = function(_, k) return k end })
MakePage(ADDON .. ".addons", { { "", 0, hidden = true }, { L["Addons"], 300, cells = { "Polestar", "Questie" } },
	{ L["Blizzard"], 400 } })
MakePage(ADDON .. ".docks", { { L["RestedXP Guides"], 120 } })
-- (Help: Status is tall, past the view's bottom; Daylight UI Override is the last card, out of view.)
MakePage(ADDON .. ".help", { { L["Status"], 900 }, { L["Overlaps With Other Addons"], 200 }, { L["Updates"], 100 },
	{ L["Daylight UI Override"], 120 } })
MakePage("Tooltip.tooltip", { { "Style", 150 } }, { style = 1 })

-- ---------------------------------------------------------------------------------------------
-- SkinsGuide.lua, on a stand-in guide that keeps its spec
-- ---------------------------------------------------------------------------------------------
local spec
local Guide = {
	Pop = function(t) return "<" .. tostring(t) .. ">" end,
	Setup = function(s) spec = s end,
	-- (A shown frame under root holding the text: a card's cells here.)
	FindText = function(root, label)
		for i, name in ipairs(root.labels or {}) do
			if name == label then
				root.cells = root.cells or {}
				if not root.cells[i] then
					root.cells[i] = Frame(10 + (i - 1) * 150, root.h - 40, 140, 24, root)
					root.cells[i].rel = true
				end
				return root.cells[i]
			end
		end
	end,
}
local ns = { ok = true, L = L, Guide = Guide, targets = { Polestar = "Polestar" } }
local src = read(ROOT .. "/SkinsGuide.lua")
check("SkinsGuide.lua is there", src ~= nil)
local chunk = assert(loadstring(src, "@SkinsGuide.lua"))
chunk(ADDON, ns)
check("Guide.Setup called", type(spec) == "table")
local news = spec.news and spec.news[1]
check("the newest news entry is 1.22.0", news and news.version == "1.22.0", news and news.version)
check("1.22.0 has lines", news and type(news.lines) == "table" and #news.lines >= 5, news and #news.lines)
local tour = news and news.tour
check("1.22.0 has a tour with start, finished and steps", type(tour) == "table" and type(tour.start) == "function"
	and type(tour.finished) == "function" and type(tour.steps) == "table")
check("the welcome's main button opens the options", type(spec.main) == "table" and type(spec.main.fn) == "function")
check("existing(): saved data besides the guide's", (function()
	DaylightAddonSkinsDB = { guide = {} }
	local a = spec.existing()
	DaylightAddonSkinsDB = { guide = {}, blizzSplit = true }
	local b = spec.existing()
	DaylightAddonSkinsDB = nil
	return a == false and b == true and spec.existing() == false
end)())

-- Each step: title, text, key point.
local function Eval(v) if type(v) == "function" then return v() end return v end
for i, step in ipairs(tour.steps) do
	local title, text, key = Eval(step.title), Eval(step.text), Eval(step.key)
	check("step " .. i .. " has a title", type(title) == "string" and title ~= "", title)
	check("step " .. i .. " has text", type(text) == "string" and text ~= "", text)
	local plain = type(key) == "string" and key:gsub("<", ""):gsub(">", "") or ""
	check("step " .. i .. " key point: 10-90 letters, ends with a period", #plain >= 10 and #plain <= 90 and plain:sub(-1) == ".", key)
	check("step " .. i .. " key point not said again in the text", type(text) == "string" and not text:find(plain, 1, true))
	check("step " .. i .. " has open() and target()", type(step.open) == "function" and type(step.target) == "function")
end

-- ---------------------------------------------------------------------------------------------
-- A run: each step as the engine runs it (when, open, target, close), then finished
-- ---------------------------------------------------------------------------------------------
local function Run()
	local shown = {}
	tour.start()
	for _, step in ipairs(tour.steps) do
		local yes = true
		if step.when then yes = step.when() end
		if yes then
			local ok, err = pcall(step.open)
			local okT, target = pcall(step.target)
			local p = okT and type(target) == "table" and target.points
			shown[#shown + 1] = { title = Eval(step.title), ok = ok and okT, err = err or (not okT and target) or nil,
				target = okT and target or nil, page = current, scroll = view.scroll,
				visible = okT and type(target) == "table" and target:IsVisible(),
				bl = p and p[1] and { p[1][4], p[1][5] }, tr = p and p[2] and { p[2][4], p[2][5] } }
			if step.close then step.close() end
		end
	end
	tour.finished("done")
	return shown
end
local function Titles(shown)
	local t = {}
	for _, s in ipairs(shown) do t[#t + 1] = s.title end
	return table.concat(t, ", ")
end

-- Nothing extra loaded, no Tooltips page: All Windows, Status, Choice Window.
local tipPage = pages["Tooltip.tooltip"]
pages["Tooltip.tooltip"] = nil
local shown = Run()
check("no guide, no Polestar, no Tooltips page: three steps", #shown == 3, Titles(shown))
pages["Tooltip.tooltip"] = tipPage
check("options closed before: closed after", shownOpts == false)

-- Everything there: six steps, each on its page, each target shown.
loaded.RXPGuides, loaded.Polestar = true, true
shown = Run()
check("a guide, Polestar and the Tooltips page: six steps", #shown == 6, Titles(shown))
local want = { ADDON .. ".addons", ADDON .. ".docks", ADDON .. ".help", ADDON .. ".help", "Tooltip.tooltip", ADDON .. ".addons" }
for i, s in ipairs(shown) do
	check("step " .. i .. " (" .. tostring(s.title) .. ") ran without error", s.ok, s.err)
	check("step " .. i .. " on its page", s.page == want[i], s.page)
	check("step " .. i .. " target shown", s.visible, s.target)
	-- (The target as the light sees it: inside the view, 300..1100 x 200..800.)
	local bl, tr = s.bl, s.tr
	check("step " .. i .. " target cut to the view", bl and tr and bl[1] >= 300 and bl[2] >= 200 and tr[1] <= 1100 and tr[2] <= 800,
		bl and tr and (bl[1] .. "," .. bl[2] .. " .. " .. tr[1] .. "," .. tr[2]))
end
check("Choice Window: the page scrolled to its card", shown[4] and shown[4].scroll > 0, shown[4] and shown[4].scroll)
check("Status: the tall card lit only inside the view", shown[3] and shown[3].bl and shown[3].bl[2] == 200,
	shown[3] and shown[3].bl and shown[3].bl[2])

-- Opened from the options (the What's New row): left open after, back on the page they were on.
DaylightUI.OptionsPanel.Show(ADDON .. ".help")
toggles = 0
Run()
check("options open before: still open after", shownOpts == true)
check("and back on Help", current == ADDON .. ".help", current)
check("not toggled", toggles == 0, toggles)

-- The welcome's main button: All Windows.
shownOpts, current = false, nil
spec.main.fn()
check("Open Options: All Windows", shownOpts and current == ADDON .. ".addons", current)

-- ---------------------------------------------------------------------------------------------
-- Every line asked for, in all six languages
-- ---------------------------------------------------------------------------------------------
local keys, seen = {}, {}
local function Keys(text, fromW)
	for k in text:gmatch('L%["(.-)"%]') do
		if not seen[k] then
			seen[k] = true
			keys[#keys + 1] = k
		end
	end
	-- (The engine's reworded lines, W("new", "old"): the new key.)
	if fromW then
		for k in text:gmatch('W%("(.-)",') do
			if not seen[k] then
				seen[k] = true
				keys[#keys + 1] = k
			end
		end
	end
end
Keys(src)
local engine = read(ROOT .. "/Libs/GloweyLib/Guide.lua")
check("GloweyLib's Guide.lua is in Libs", engine ~= nil)
if engine then Keys(engine, true) end
local options = read(ROOT .. "/Options.lua")
Keys(options:match("%-%- %(What's New, from the guide.-help%[#help %+ 1%] = updates") or "")
check("lines collected", #keys > 40, #keys)
for _, lang in ipairs({ "deDE", "esES", "frFR", "koKR", "ruRU", "zhCN" }) do
	local file = read(ROOT .. "/Locales/" .. lang .. ".lua") or ""
	local missing = {}
	for _, k in ipairs(keys) do
		if not file:find('L["' .. k .. '"] =', 1, true) then missing[#missing + 1] = k end
	end
	check(lang .. ": every guide line", #missing == 0, #missing > 0 and table.concat(missing, " | ") or nil)
end

out[#out + 1] = (#fails == 0 and "PASS" or "FAIL") .. ": " .. checks .. " checks, " .. #fails .. " failed"
return table.concat(out, "\n")
