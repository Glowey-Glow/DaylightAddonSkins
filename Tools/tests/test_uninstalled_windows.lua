-- dui: Skins
-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- The windows the 2026-12-13 audit of addons not installed here found undressed, on Daylight UI's real
-- Window Skins. Each is a stand-in made of its addon's lines: Keep or Toss 2.10.0 (Native.lua,
-- NativeWindow.lua, NativeList.lua, NativeMakeRoom.lua), Kerzo Quest Expansion 3.0.0 (ventanaResumen.lua,
-- KerzoInternalLibrary), LFG Forever 3.8.0 (core/filterpanel.lua:420, filterpanel_search.lua:557).
-- 1. Keep or Toss: the journal's shell, wells and Professions art; the picture buttons' ink after its
--    own gold on leave; the question box; a row filled after a click; its look never set back to the
--    retired Minimal, and given back as "blizzard".
-- 2. Keep or Toss before 2.10: the Minimal look still asked for.
-- 3. Kerzo: the Summary's shell, its hover inks; a library window's shell, quiet edges, its checkbox's
--    art off; What's New's parchment cards left as they are.
-- 4. LFG Forever: the dungeon search box dressed; the distance dropdown widened for a wider font only.
-- 5. Curator 1.15.10: its letters beside the mailbox (Market.lua:7459), its gaming table,
--    poker, slots and souvenirs.
-- 6. Forever Fishing 0.9.330: the reset question and the auto loot notice (Settings.lua:347-420).
-- 7. Forever Leveling BiS 1.17.0: its tooltip editor and wish toast, in its Modern theme.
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

-- Text widths by font: the game's 7 px a byte, any other 9.
local GAME_FONT = "Fonts\\FRIZQT__.TTF"
do
	local mt = getmetatable(UIParent)
	local idx = mt.__index
	local function width(s)
		local f = rawget(s, "__font")
		local per = (f == nil or f[1] == nil or f[1] == GAME_FONT) and 7 or 9
		return per * #tostring(rawget(s, "__text") or "")
	end
	mt.__index = function(self, key)
		if key == "GetStringWidth" or key == "GetUnboundedStringWidth" then return width end
		return idx(self, key)
	end
end
Installed("KeepOrToss", "Kerzo Quest Expansion", "LFGForever", "Curator", "ForeverFishing", "ForeverLevelingBiS")
-- Before 2.10 (2.): an old record of its look, Minimal asked for at login.
KeepOrTossDB = { theme = "book", darkMode = false }
KeepOrTossFrame = CreateFrame("Frame", "KeepOrTossFrame", UIParent)
KeepOrTossFrame:Hide()
Login()
RunTimers(5)
local ns = NSOF.DaylightAddonSkins
WatchFails(ns)
for _, n in ipairs({ "KeepOrToss", "Kerzo Quest Expansion" }) do FireAddonLoaded(n) end
function LFGForever_ToggleWindow() if LFGForeverFrame then LFGForeverFrame:Show() end end
FireAddonLoaded("LFGForever")
FireAddonLoaded("Curator")
Advance(2)
RunTimers(2)
local C = ns.Colors()
local function TextIs(fs, ink) return Same({ fs:GetTextColor() }, C[ink]) end
local function Tinted(t, ink) return Same(rawget(t, "__vcolor"), C[ink]) end

check("2. before 2.10: its Minimal dark look asked for", KeepOrTossDB.theme == "minimal" and KeepOrTossDB.darkMode == true, KeepOrTossDB.theme)

-- ---- Keep or Toss 2.10 ----
local function Template(f)   -- ButtonFrameTemplate's parts
	f.NineSlice, f.Inset = CreateFrame("Frame", nil, f), CreateFrame("Frame", nil, f)
	f.CloseButton = CreateFrame("Button", nil, f)
	f.TitleContainer = CreateFrame("Frame", nil, f)
	f.TitleText = f.TitleContainer:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	f.Bg = f:CreateTexture(nil, "BACKGROUND")
	return f
end
local function TextButton(parent)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b.Left, b.Middle, b.Right = b:CreateTexture(), b:CreateTexture(), b:CreateTexture()
	b:SetSize(26, 22)
	return b
end
-- Its first 2.10 start (Core.lua:172-175), then our login pass.
KeepOrTossDB.themeWas, KeepOrTossDB.theme, KeepOrTossDB.looksRetired = KeepOrTossDB.theme, "blizzard", true
ns.Choose("KeepOrToss", "none", true)
Advance(2)
RunTimers(2)
check("1. from 2.10: left in its Blizzard look", KeepOrTossDB.theme == "blizzard", KeepOrTossDB.theme)
DaylightUI:Set("DaylightAddonSkins", "look.KeepOrToss.minimal", false)
Advance(2)
RunTimers(2)
check("1. ... and the old look never given back over it", KeepOrTossDB.theme == "blizzard", KeepOrTossDB.theme)
DaylightUI:Set("DaylightAddonSkins", "look.KeepOrToss.minimal", true)
Advance(2)
RunTimers(2)
check("1. ... nor Minimal taken again", KeepOrTossDB.theme == "blizzard", KeepOrTossDB.theme)

local shell = Template(CreateFrame("Frame", "KeepOrTossNativeWindow", KeepOrTossFrame, "ButtonFrameTemplate"))
shell.listWell = CreateFrame("Frame", nil, shell, "InsetFrameTemplate")
shell.sheetWell = shell.Inset
local GOLD = { 1, 0.82, 0 }
local function Picture()
	local b = TextButton(shell)
	b.icon = b:CreateTexture(nil, "OVERLAY")
	b.icon:SetVertexColor(1, 0.82, 0)
	b:SetScript("OnEnter", function(self) self.icon:SetVertexColor(1, 1, 1) end)
	b:SetScript("OnLeave", function(self) self.icon:SetVertexColor(1, 0.82, 0) end)
	return b
end
shell.sort, shell.layout, shell.lookupLayout = Picture(), Picture(), Picture()
shell.sideTabs = {}
for i = 1, 2 do
	local t = CreateFrame("CheckButton", nil, shell, "LargeSideTabButtonTemplate")
	t.Icon, t.SelectedTexture, t.ground = t:CreateTexture(nil, "ARTWORK"), t:CreateTexture(nil, "OVERLAY"), t:CreateTexture(nil, "BACKGROUND")
	t.Icon:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
	t:SetChecked(i == 1)
	shell.sideTabs[i] = t
end
local function Row(parent)
	local row = CreateFrame("Frame", nil, CreateFrame("Button", nil, parent))
	local function tex(atlas) local t = row:CreateTexture(nil, "BACKGROUND") t:SetAtlas(atlas) return t end
	row.active, row.hover = tex("Professions_Recipe_Active"), tex("Professions_Recipe_Hover")
	row.slot, row.left = tex("Professions-Slot-Frame"), tex("Professions-recipe-header-left")
	row.line = tex("Options_HorizontalDivider")
	return row
end
local r1 = Row(shell.listWell)
local ask = CreateFrame("Frame", nil, shell, "BackdropTemplate")
ask.dialogSliced, ask.dialogBack = true, ask:CreateTexture(nil, "BACKGROUND")
KeepOrTossFrame:Show()
Advance(1)
RunTimers(1)
check("1. the journal wears the shell", ShellOf(shell) ~= nil)
check("1. its picked row: no Professions gold", r1.active:GetAtlas() == nil and rawget(r1.active, "__ctex") ~= nil)
check("1. its hover row a white wash", Wash(r1.hover, 0.06))
check("1. heading bar and divider quiet", Wash(r1.left) and Wash(r1.line))
check("1. the item slot's frame kept", r1.slot:GetAtlas() == "Professions-Slot-Frame")
check("1. picture button in the text ink", Tinted(shell.sort.icon, "TEXT"))
shell.sort.__scripts.OnLeave(shell.sort)
check("1. ... still after its gold on leave", Tinted(shell.sort.icon, "TEXT") and not Same(rawget(shell.sort.icon, "__vcolor"), GOLD))
check("1. side tabs: their art off", Hidden(shell.sideTabs[1].ground) and Hidden(shell.sideTabs[2].SelectedTexture))
check("1. its question box wears the shell", ShellOf(ask) ~= nil and Hidden(ask.dialogBack))
local r2 = Row(shell.sheetWell)
Fire("GLOBAL_MOUSE_UP", "LeftButton")
Advance(1)
RunTimers(1)
check("1. a row filled after a click: dressed", Wash(r2.hover, 0.06))
-- Make Room beside the vendor: its frame is drawn behind it, on UIParent.
local room = CreateFrame("Frame", "KeepOrTossMakeRoom", UIParent)
room.nativeChrome = Template(CreateFrame("Frame", nil, UIParent, "ButtonFrameTemplate"))
room.nativeChrome.well = CreateFrame("Frame", nil, room.nativeChrome)
local r3 = Row(room)
Fire("GLOBAL_MOUSE_UP", "LeftButton")
Advance(1)
RunTimers(1)
check("1. Make Room: its frame and rows dressed", ShellOf(room.nativeChrome) ~= nil and Wash(r3.hover, 0.06))

-- ---- Kerzo Quest Expansion 3.0 ----
local sum = Template(CreateFrame("Frame", "KQEVentanaResumen", UIParent, "ButtonFrameTemplate"))
sum.BotonCerrarX = sum.CloseButton
sum.Subtitulo, sum.Desc = sum:CreateFontString(), sum:CreateFontString()
sum.Subtitulo:SetTextColor(1, 0.82, 0)
sum.VistaExpansiones, sum.VistaNavegador = CreateFrame("Frame", nil, sum), CreateFrame("Frame", nil, sum)
local cab = CreateFrame("Frame", nil, sum.VistaExpansiones)
local col = CreateFrame("Button", nil, cab)
col.Texto = col:CreateFontString()
col.Texto:SetTextColor(1, 0.82, 0)
col:SetScript("OnLeave", function(self) self.Texto:SetTextColor(1, 0.82, 0) end)
local tot = CreateFrame("Button", nil, sum)
sum.TextoTotal = tot:CreateFontString()
tot:SetScript("OnLeave", function() sum.TextoTotal:SetTextColor(1, 0.82, 0) end)
local nav = CreateFrame("Button", nil, sum.VistaNavegador)
nav.Fondo, nav.hl = nav:CreateTexture(nil, "BACKGROUND"), nav:CreateTexture(nil, "HIGHLIGHT")
nav.hl:SetColorTexture(1, 0.82, 0, 0.14)
nav.ID, nav.Estado = nav:CreateFontString(), nav:CreateFontString()
nav.Estado:SetTextColor(0.25, 0.9, 0.35)
sum.Contenido, sum.filasCreadas = CreateFrame("Frame", nil, sum.VistaExpansiones), {}
Fire("GLOBAL_MOUSE_UP", "LeftButton")
Advance(1)
RunTimers(1)
check("3. Summary wears the shell, its gold line the value ink", ShellOf(sum) ~= nil and TextIs(sum.Subtitulo, "VALUE"))
col.__scripts.OnLeave(col)
tot.__scripts.OnLeave(tot)
check("3. heading and total keep their inks after the mouse", TextIs(col.Texto, "LABEL") and TextIs(sum.TextoTotal, "VALUE"))
check("3. a quest row: white hover, its status green kept", Wash(nav.hl, 0.06) and Same({ nav.Estado:GetTextColor() }, { 0.25, 0.9, 0.35 }))

local new = CreateFrame("Frame", "KIL_KQE_WhatsNewModal", UIParent, "BackdropTemplate")
local band = CreateFrame("Frame", nil, new)
local bandBack, rule = band:CreateTexture(nil, "BACKGROUND"), band:CreateTexture(nil, "ARTWORK")
rule:SetColorTexture(0.62, 0.5, 0.26, 0.62)
rule:SetHeight(1)
local boxed = CreateFrame("Frame", nil, new)
boxed._kilBordes = { top = boxed:CreateTexture(nil, "BORDER") }
boxed._kilBordes.top:SetColorTexture(0.75, 0.58, 0.2, 0.78)
local cb = CreateFrame("CheckButton", nil, boxed)
cb:SetSize(26, 26)
cb._texFondo, cb._texHigh = cb:CreateTexture(nil, "BACKGROUND"), cb:CreateTexture(nil, "BORDER")
local card = CreateFrame("Frame", nil, boxed)
card._cab, card._filas = card:CreateFontString(), {}
card._cab:SetTextColor(0.24, 0.14, 0.04)
local ground = card:CreateTexture(nil, "BACKGROUND")
Fire("GLOBAL_MOUSE_UP", "LeftButton")
Advance(1)
RunTimers(1)
check("3. What's New wears the shell, its band and gold rule quiet", ShellOf(new) ~= nil and Hidden(bandBack) and Wash(rule))
check("3. ... its boxes' gold edges too", Wash(boxed._kilBordes.top))
check("3. ... its checkbox's own art off", Hidden(cb._texFondo) and Hidden(cb._texHigh))
check("3. a parchment card: paper and dark ink kept", not Hidden(ground) and Same({ card._cab:GetTextColor() }, { 0.24, 0.14, 0.04 }))

-- ---- LFG Forever 3.8 ----
local f = CreateFrame("Frame", "LFGForeverFrame", UIParent)
f.Content = CreateFrame("Frame", nil, f)
local fp = CreateFrame("Frame", nil, f.Content)
f.Content.FilterPanel, fp.FilterSections = fp, {}
local dd = CreateFrame("DropdownButton", nil, fp, "WowStyle1DropdownTemplate")
dd.Text = dd:CreateFontString(nil, "ARTWORK")
dd.Text:SetText("Within 3 zones")
dd:SetWidth(34 + 7 * 20)
fp.DungeonDistanceDropdown = dd
fp.DungeonSearchBox = CreateFrame("EditBox", nil, UIParent, "SearchBoxTemplate")
for _, k in ipairs({ "Left", "Middle", "Right" }) do fp.DungeonSearchBox[k] = fp.DungeonSearchBox:CreateTexture() end
LFGForever_ToggleWindow()
Advance(1)
RunTimers(1)
check("4. the dungeon search box: its art off", Hidden(fp.DungeonSearchBox.Left) and Hidden(fp.DungeonSearchBox.Middle))
check("4. the distance dropdown fits its longest choice in the new font", dd:GetWidth() >= 34 + 9 * 20, dd:GetWidth())
local w = dd:GetWidth()
f:Hide()
f:Show()
Advance(1)
RunTimers(1)
check("4. ... and doesn't grow again", dd:GetWidth() == w, dd:GetWidth())

-- ---- 5. Curator ----
local post = CreateFrame("Frame", "CuratorPostPanel", UIParent, "BackdropTemplate")
local letter = CreateFrame("Button", nil, post)
letter.subject, letter.detail = letter:CreateFontString(), letter:CreateFontString()
letter.hl = letter:CreateTexture(nil, "HIGHLIGHT")
letter.hl:SetColorTexture(1, 0.85, 0.5, 0.14)
Fire("GLOBAL_MOUSE_UP", "LeftButton")
Advance(1)
RunTimers(1)
check("5. Curator's letters wear the shell, the row's hover white", ShellOf(post) ~= nil and Wash(letter.hl))

-- Its 1.15.10 windows (UI/Wheel.lua, UI/Souvenir.lua).
local function Own(name)
	local win = Template(CreateFrame("Frame", name, UIParent, "PortraitFrameTemplate"))
	win.Inset = nil
	return win
end
local function ListRow(parent)   -- S.ListButton (Skin.lua:488)
	local b = CreateFrame("Button", nil, parent)
	b.bg, b.sel, b.hl = b:CreateTexture(nil, "BACKGROUND"), b:CreateTexture(nil, "BACKGROUND"), b:CreateTexture(nil, "HIGHLIGHT")
	b.sel:SetColorTexture(1, 0.82, 0, 0.18)
	b.SetSelected = function(self, on) self.sel:SetShown(on and true or false) end
	return b
end
local bets, poker, slots, souv = Own("CuratorBetTable"), Own("CuratorPoker"), Own("CuratorSlots"), Own("CuratorSouvenirs")
bets.form = CreateFrame("Frame", nil, bets)
local betRow = ListRow(bets.form)
poker.list = CreateFrame("Frame", nil, poker)
local cardRow = ListRow(poker.list)
poker.result = poker:CreateFontString()
poker.result:SetTextColor(1, 0.82, 0.3)   -- (won: Wheel.lua:1786)
slots.machine = CreateFrame("Frame", nil, slots, "BackdropTemplate")
slots.machine.plate = CreateFrame("Frame", nil, slots.machine)
slots.machine.plate.text = slots.machine.plate:CreateFontString()
slots.machine.plate.text:SetTextColor(1, 0.82, 0)
slots.banner, slots.fx = CreateFrame("Frame", nil, slots), CreateFrame("Frame", nil, slots)
souv.ground = souv:CreateTexture(nil, "BACKGROUND")
souv.ground:SetColorTexture(0.05, 0.035, 0.03, 0.96)
souv.pages = { packs = CreateFrame("Frame", nil, souv), cards = CreateFrame("Frame", nil, souv) }
souv.pages.packs.list = CreateFrame("Frame", nil, souv.pages.packs)
local pack = CreateFrame("Button", nil, souv.pages.packs.list)
pack.bg, pack.sel = pack:CreateTexture(nil, "BACKGROUND"), pack:CreateTexture(nil, "BORDER")
local chip = CreateFrame("Button", nil, souv.pages.cards)
chip.bg, chip.on = chip:CreateTexture(nil, "BACKGROUND"), chip:CreateTexture(nil, "BORDER")
Fire("GLOBAL_MOUSE_UP", "LeftButton")
Advance(1)
RunTimers(2)
-- (ns.FillAccent: white under a gradient of the accent's two ends, or the one color.)
local ar, ag, ab = ns.AccentOf("Curator")
local function Accented(t) return rawget(t, "__grad") ~= nil or Same(rawget(t, "__ctex"), { ar, ag, ab }) end
check("5. its gaming table, poker, slots and souvenirs wear the shell",
	ShellOf(bets) ~= nil and ShellOf(poker) ~= nil and ShellOf(slots) ~= nil and ShellOf(souv) ~= nil)
check("5. a picked bet and card: the accent", Accented(betRow.sel) and Accented(cardRow.sel) and Wash(betRow.hl))
check("5. the poker result and the jackpot keep Curator's gold",
	Same({ poker.result:GetTextColor() }, { 1, 0.82, 0.3 }) and Same({ slots.machine.plate.text:GetTextColor() }, GOLD))
check("5. souvenirs: the brown ground off, the picked package and grade in the accent",
	Hidden(souv.ground) and Accented(pack.sel) and Accented(chip.on))

-- ---- 6, 7. packs that start only with their addon loaded: started here, as at login ----
local function Pack(name)
	local fh = assert(io.open(ADDON_ROOT .. "/Packs/" .. name .. ".lua", "rb"))
	local src = fh:read("*a")
	fh:close()
	local fn, err = loadstring(src, "@DaylightAddonSkins/Packs/" .. name .. ".lua")
	if not fn then error(err) end
	fn("DaylightAddonSkins", ns)
end
ForeverFishing = {}
Pack("ForeverFishing")
local shield = CreateFrame("Frame", nil, UIParent)
shield.resetDialog = CreateFrame("Frame", nil, shield)
local fill, edge = shield.resetDialog:CreateTexture(nil, "BACKGROUND"), shield.resetDialog:CreateTexture(nil, "BORDER")
ForeverFishing.fishingResetConfirmation = shield
local notice = CreateFrame("Frame", nil, shield, "BackdropTemplate")
notice.title, notice.subtitle, notice.message = notice:CreateFontString(), notice:CreateFontString(), notice:CreateFontString()
notice.title:SetTextColor(1, 0.82, 0)
notice.dismiss = TextButton(notice)
ForeverFishing.fishingAutoLootNoticePanel = notice
Fire("GLOBAL_MOUSE_UP", "LeftButton")
Advance(1)
RunTimers(1)
check("6. Forever Fishing's reset question: shell, no bronze", ShellOf(shield.resetDialog) ~= nil and Hidden(fill) and Hidden(edge))
check("6. its auto loot notice: shell, inks, button", ShellOf(notice) ~= nil and TextIs(notice.title, "VALUE") and ns.Kit.ButtonOf(notice.dismiss) ~= nil)

Pack("ForeverLevelingBiS")
local editor = CreateFrame("Frame", "ForeverLevelingBiSTooltipEditor", UIParent, "BackdropTemplate")
editor:SetSize(700, 520)
local toast = CreateFrame("Button", "ForeverLevelingBiSWishToast", UIParent, "BackdropTemplate")
toast:SetSize(260, 50)
Fire("GLOBAL_MOUSE_UP", "LeftButton")
Advance(1)
RunTimers(1)
check("7. Forever Leveling BiS's tooltip editor and toast wear the shell", ShellOf(editor) ~= nil and ShellOf(toast) ~= nil)
return finish()
