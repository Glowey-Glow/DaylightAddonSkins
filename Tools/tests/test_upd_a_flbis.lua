-- dui: Skins
-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Forever Leveling BiS 1.24.2's Best Buys on the Auction House (AuctionButton.lua and the
-- ForeverLevelingBiS_Auction addon), on Daylight UI's real Window Skins. Stand-ins with its parts' fields:
-- 1. The tab, put up after the Auction House opens: no brown and gold; the accent edge while open.
-- 2. The page its click makes: solid ground, wells, gold words inked, the slot picked in the accent, its
--    Scan button and filter X; what each draw adds (slots, rows) dressed in that draw; meanings kept.
-- 3. A menu's lines made as it opens; a number's - back in the ink after the mouse leaves.
-- 4. On the game's own art (its tab and page draw the game's pieces): left alone.
-- 5. Its compare boxes (Tip.lua): Daylight UI's tooltip look, the header's art off.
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

local function Accented(t, key)
	local r, g, b = NSOF.DaylightAddonSkins.AccentOf(key)
	return rawget(t, "__grad") ~= nil or Same(rawget(t, "__ctex"), { r, g, b })
end
local function Settle(n)
	Advance(1)
	RunTimers(n or 2)
end
local WHITE8 = "Interface\\Buttons\\WHITE8X8"
local GOLD, EDGE = { 1, 0.82, 0 }, { 0.353, 0.267, 0.137 }
-- A box as the addon's: a ground, four edges, Paint(edge) and BoxShown.
local function Box(f, edge)
	local ground, lines = f:CreateTexture(nil, "BACKGROUND"), {}
	for i = 1, 4 do lines[i] = f:CreateTexture(nil, "BORDER") end
	f.ground, f.line = ground, lines[1]
	function f.Paint(e)
		ground:SetTexture(WHITE8)
		ground:SetColorTexture(0.17, 0.13, 0.09, 1)
		for _, l in ipairs(lines) do l:SetVertexColor(e[1], e[2], e[3], 1) end
	end
	function f.BoxShown() end
	f.Paint(edge)
	return f
end
local function Text(f, c)
	local fs = f:CreateFontString(nil, "OVERLAY")
	fs:SetTextColor(c[1], c[2], c[3])
	return fs
end
local function Shine(f)
	local t = f:CreateTexture(nil, "HIGHLIGHT")
	t:SetColorTexture(1, 0.82, 0, 0.12)
	return t
end

Installed("ForeverLevelingBiS")
ForeverLevelingBiSDB = { display = { theme = "classic" } }   -- (this page ignores its theme)
Login()
RunTimers(5)
local ns = NSOF.DaylightAddonSkins
WatchFails(ns)
-- (The pack starts only with its addon loaded: started here, as at login.)
do
	local fh = assert(io.open(ADDON_ROOT .. "/Packs/ForeverLevelingBiS.lua", "rb"))
	local src = fh:read("*a")
	fh:close()
	assert(loadstring(src, "@DaylightAddonSkins/Packs/ForeverLevelingBiS.lua"))("DaylightAddonSkins", ns)
end
FireAddonLoaded("ForeverLevelingBiS")
Settle()
local C = ns.Colors()
local function TextIs(fs, ink) return Same({ fs:GetTextColor() }, C[ink]) end
local function AccentEdge(f) return Same(rawget(f.line, "__vcolor"), { ns.AccentOf("ForeverLevelingBiS") }) end
local function Quiet(f) return Same(rawget(f.line, "__vcolor"), ns.Kit.CONTROL_BORDER) end

AuctionHouseFrame = AuctionHouseFrame or CreateFrame("Frame", "AuctionHouseFrame", UIParent)
local holder = CreateFrame("Frame", nil, AuctionHouseFrame)
local tab, view, list, slots, menu
local function Slot()
	local b = Box(CreateFrame("Button", nil, slots), EDGE)
	b.lit, b.text = b:CreateTexture(nil, "ARTWORK"), Text(b, GOLD)
	b.lit:SetColorTexture(1, 0.82, 0, 0.18)
	b.hl = Shine(b)
	function b.Paint() end
	slots.rows[#slots.rows + 1] = b
	return b
end
local function Row()
	local r = CreateFrame("Button", nil, list.child)
	r.coins, r.hl, r.gain = {}, Shine(r), Text(r, { 0.2, 1, 0.6 })
	r.edge = r:CreateTexture(nil, "BORDER")
	r.edge:SetColorTexture(0, 0.44, 0.87, 1)
	list.rows[#list.rows + 1] = r
	return r
end
local function Page(game)
	local v = CreateFrame("Frame", nil, AuctionHouseFrame)
	v.game = game
	v.floor = v:CreateTexture(nil, "BACKGROUND")
	v.floor:SetColorTexture(0.14, 0.1, 0.06, 1)
	v.money = Box(CreateFrame("Frame", nil, v), EDGE)
	v.money.text = Text(v.money, { 1, 1, 1 })
	return v
end
tab = Box(CreateFrame("Button", nil, holder), EDGE)
tab.game, tab.side = false, false
tab.icon, tab.text, tab.hl = tab:CreateTexture(nil, "ARTWORK"), Text(tab, GOLD), Shine(tab)
tab:SetScript("OnClick", function()
	if not view then
		view = Page(false)
		slots = Box(CreateFrame("Frame", nil, view), EDGE)
		slots.rows = {}
		list = Box(CreateFrame("Frame", nil, view), EDGE)
		list.rows, list.header = {}, CreateFrame("Frame", nil, list)
		list.progress = list.header:CreateTexture(nil, "OVERLAY")
		list.progress:SetColorTexture(1, 0.82, 0, 1)
		list.scroll = CreateFrame("ScrollFrame", nil, list)
		list.child = CreateFrame("Frame", nil, list.scroll)
		list.empty = Text(list, GOLD)
		view.scan = CreateFrame("Button", nil, view, "UIPanelButtonTemplate")
		view.scan.Left, view.scan.Middle, view.scan.Right = view.scan:CreateTexture(), view.scan:CreateTexture(), view.scan:CreateTexture()
		view.reset = CreateFrame("Button", nil, view, "UIPanelCloseButton")
		local face = view.reset:CreateTexture(nil, "ARTWORK")
		face:SetAtlas("RedButton-Exit")
		view.reset.GetNormalTexture = function() return face end
		view.reset.face = face
		view.drop = Box(CreateFrame("Button", nil, view), EDGE)
		view.drop.caret = view.drop:CreateTexture(nil, "ARTWORK")
		view.drop.caret:SetVertexColor(1, 0.82, 0)
		menu = Box(CreateFrame("Frame", nil, view), EDGE)
		menu.head = Text(menu, GOLD)
		function menu.Fit() end
		function menu.Toggle()
			if not menu.tick then
				menu.tick = CreateFrame("Button", nil, menu)
				menu.tick.box = Box(CreateFrame("Frame", nil, menu.tick), EDGE)
				menu.tick.check = menu.tick.box:CreateTexture(nil, "OVERLAY")
				menu.tick.check:SetVertexColor(1, 0.82, 0)
				menu.minus = CreateFrame("Button", nil, menu)
				menu.minus:SetSize(18, 20)
				menu.bar = menu.minus:CreateTexture(nil, "ARTWORK")
				menu.bar:SetSize(8, 2)
				menu.bar:SetColorTexture(1, 0.82, 0)
			end
			menu.Fit()
		end
		Slot()
		Row()
	end
	tab.Paint(GOLD)
	tab.text:SetTextColor(1, 1, 1)
end)
Fire("AUCTION_HOUSE_SHOW")
Settle(4)
check("1. the tab's edge is quiet, its word inked", Quiet(tab) and TextIs(tab.text, "TEXT"))
check("1. its hover a white wash", Wash(tab.hl))
tab:Click()
check("1. open: the accent edge, its white word kept", AccentEdge(tab) and Same({ tab.text:GetTextColor() }, { 1, 1, 1 }))
local back = ns.BackColor()
check("2. the page's ground is Daylight UI's, solid", Same(rawget(view.floor, "__ctex"), back) and rawget(view.floor, "__ctex")[4] == 1)
check("2. its boxes' edges quiet", Quiet(view.money) and Quiet(list) and Quiet(slots) and Quiet(view.drop))
check("2. its gold words inked", TextIs(list.empty, "TEXT") and TextIs(slots.rows[1].text, "TEXT"))
check("2. the slot picked and the scan's line in the accent",
	Accented(slots.rows[1].lit, "ForeverLevelingBiS") and Accented(list.progress, "ForeverLevelingBiS"))
check("2. a menu button's arrow in the text ink", Same(rawget(view.drop.caret, "__vcolor"), C.TEXT))
check("2. Scan is Daylight UI's button", ns.Kit.ButtonOf(view.scan) ~= nil)
check("2. the filter's X: the game's red one off", Hidden(view.reset.face))
slots.rows[1].text:SetTextColor(1, 1, 1)
slots.rows[1].text:SetTextColor(1, 0.82, 0)
check("2. a slot's gold as the mouse leaves: inked again", TextIs(slots.rows[1].text, "TEXT"))
local s2, r2 = Slot(), Row()
list.child:SetHeight(50)
check("2. a slot and a row a draw adds: dressed in it", TextIs(s2.text, "TEXT") and Wash(s2.hl) and Wash(r2.hl))
check("2. a row's gain and quality edge kept",
	Same({ r2.gain:GetTextColor() }, { 0.2, 1, 0.6 }) and Same(rawget(r2.edge, "__ctex"), { 0, 0.44, 0.87 }))
view.drop.Paint({ 0.788, 0.635, 0.153 })
check("3. an open menu's button: the accent edge", AccentEdge(view.drop))
menu.Toggle()
check("3. its heading in the label ink", TextIs(menu.head, "LABEL"))
check("3. a line made as it opens: its tick in the accent, its box quiet",
	Same(rawget(menu.tick.check, "__vcolor"), { ns.AccentOf("ForeverLevelingBiS") }) and Quiet(menu.tick.box))
menu.bar:SetColorTexture(1, 1, 1)
menu.bar:SetColorTexture(1, 0.82, 0)
check("3. a number's - after the mouse: the text ink", Same(rawget(menu.bar, "__ctex"), C.TEXT))

local stock = Page(true)
tab:Click()
check("4. a page on the game's own art left alone", Same(rawget(stock.floor, "__ctex"), { 0.14, 0.1, 0.06 }) and Same(rawget(stock.money.line, "__vcolor"), EDGE))

local moduleOn = ns.ModuleOn
ns.ModuleOn = function(name) return name == "Tooltip" or moduleOn(name) end
local tip = CreateFrame("GameTooltip", "ForeverLevelingBiSCompareTooltip1", GameTooltip, "ShoppingTooltipTemplate")
tip.NineSlice = CreateFrame("Frame", nil, tip)
tip.CompareHeader = CreateFrame("Frame", nil, tip)
local art = tip.CompareHeader:CreateTexture(nil, "BACKGROUND")
tip.CompareHeader.Label = Text(tip.CompareHeader, GOLD)
Settle()
check("5. its compare box: the shell, the game's border off", ShellOf(tip) ~= nil and tip.NineSlice:GetAlpha() == 0)
check("5. its header: art off, label inked", Hidden(art) and ShellOf(tip.CompareHeader) ~= nil and TextIs(tip.CompareHeader.Label, "LABEL"))
return finish()
