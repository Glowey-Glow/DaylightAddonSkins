-- dui: Skins,InfoPanel,ActionBars
-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Leatrix Plus 1.60.41 on Daylight UI's REAL code (Tools/tests/dui.py: the installed core, its
-- Window Skins, Info Panel and Action Bars, then Addon Skins' real Packs/LeatrixPlus.lua), with a
-- LeaPlusDB stand-in that has Enhance XP Bar and Hide Bag Bar on:
-- 1. Overlaps With Other Addons (GloweyLib Clash.lua, rows from Clashes.lua) shows "Enhanced XP
--    Bar" and "Hide the Bag Bar", each with Daylight UI as the pick (its "Use Daylight UI" button
--    picked, "Now: Daylight UI does it.").
-- 2. Hide Bag Bar is Daylight UI's only while Daylight UI's own Bag bar setting isn't "shown"
--    (DaylightUI_ActionBars Defaults.lua:53 / Options.lua:447): with it "shown" the row is gone.
-- 3. A Leatrix Plus list panel (a CreatePanel copy in UISpecialFrames, made "in" Leatrix_Plus, its
--    .tabAnchor list box holding the 3-bar Import and Export button, Leatrix_Plus.lua:28640-28660)
--    is dressed by the pack's real Dress / ListBox: the bars take the label ink (the `else
--    MenuBars(c)` branch), the value ink under the mouse, and after Leatrix Plus paints them gold
--    again a StyleChanged repaint puts the label ink back (Repaint).
-- 4. The Remove Transforms custom panel's Add button (Leatrix_Plus.lua:21035-21057): its gold plus
--    (two ARTWORK bars, 10 x 2 and 2 x 10, on an empty .icon) leaves gold for Daylight UI's text
--    ink, and with its words wider in the player's font the button is widened and the plus and
--    the words centered on it again.
LOADED.Leatrix_Plus = nil
do
	local exists, state = C_AddOns.DoesAddOnExist, C_AddOns.GetAddOnEnableState
	C_AddOns.DoesAddOnExist = function(n) if n == "Leatrix_Plus" then return true end return exists(n) end
	C_AddOns.GetAddOnEnableState = function(n, ...) if n == "Leatrix_Plus" then return 2 end return state(n, ...) end
end
-- (Its saved settings as it loads: both new switches on.)
LeaPlusDB = { EnhanceXPBar = "On", HideBagBar = "On" }

local out, fails, checks = {}, {}, 0
local function check(tag, ok, detail)
	checks = checks + 1
	out[#out + 1] = (ok and "ok   " or "FAIL ") .. tag .. (detail ~= nil and ("  [" .. tostring(detail) .. "]") or "")
	if not ok then fails[#fails + 1] = tag end
end
local function plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function finish()
	-- (Daylight UI's action buttons call the game's action API, which the stand-in hasn't got: its
	-- errors are the stand-in's gaps, left out. Any other error counts.)
	local errs, gaps = {}, 0
	for i = 1, #ERRORS do
		local first = ERRORS[i]:match("^[^\n]*")
		if first:find("DaylightUI_ActionBars/", 1, true) then gaps = gaps + 1 else errs[#errs + 1] = ERRORS[i]:sub(1, 400) end
	end
	check("no Lua errors (" .. gaps .. " from the stand-in's missing action API left out)", #errs == 0, #errs)
	return table.concat(out, "\n") .. string.format("\n%s: %d checks, %d failed%s\n%s",
		#fails == 0 and "PASS" or "FAIL", checks, #fails, #fails > 0 and (" (" .. table.concat(fails, "; ") .. ")") or "",
		table.concat(errs, "\n--\n"))
end

Login()
Advance(3)
if _G.DaylightUIInstaller then _G.DaylightUIInstaller:Hide() end
FireAddonLoaded("Leatrix_Plus")
Advance(3)
local D = DaylightUI
local ADDON = "DaylightAddonSkins"
local ns = NSOF[ADDON]
check("Addon Skins loaded on Daylight UI with its Overlaps window", ns.ok == true and type(ns.Clash) == "table"
	and type(ns.Clash.Open) == "function")
check("Daylight UI's Action Bars are on, Bag bar hidden (its default)", D:GetModule("ActionBars") ~= nil
	and ns.DaylightHas("ActionBars", "bagBar", function(v) return v == "hidden" end))
check("Daylight UI's experience bar is on", ns.DaylightHas("InfoPanel", "xp.enabled"))
if not (ns.ok and ns.Clash and ns.Kit) then return finish() end

-- ---- 0. The first-load choices (Choices.lua: ns.Conflicts(false), the unanswered live ones) ----
do
	local first = {}
	for _, c in ipairs(ns.Conflicts(false)) do
		if c.addon == "Leatrix_Plus" then first[c.item.key] = c.daylight end
	end
	check("first-load choices: Enhanced XP Bar asked, Daylight UI picked", first.EnhanceXPBar == true)
	check("first-load choices: Hide the Bag Bar asked, Daylight UI picked", first.HideBagBar == true)
end

-- ---- 1. Overlaps With Other Addons ----
local function Overlaps()
	ns.Clash.Close()
	Advance(0.5)
	ns.Clash.Open()
	Advance(0.5)
	local f = _G.GloweyClashWindow
	local lines, buttons = {}, {}
	if f then
		for _, fs in pairs(f.lines or {}) do
			if fs:IsVisible() then lines[#lines + 1] = { fs = fs, text = plain(fs:GetText()) } end
		end
		for _, b in ipairs(f.rows and f.rows.__buttons or {}) do
			if b:IsVisible() then
				local t = (type(b.text) == "table" and b.text:GetText()) or b:GetText()
				buttons[#buttons + 1] = { b = b, text = plain(t), y = b.__y }
			end
		end
	end
	return f, lines, buttons
end
-- The row of a label: its "Also does <label>" line, then its "Now:" line and its first button below.
local function Row(lines, buttons, label)
	local what
	for _, l in ipairs(lines) do
		if l.text:find(label, 1, true) then what = l end
	end
	if not what then return nil end
	local _, _, _, _, y = what.fs:GetPoint(1)
	y = -(y or 0)
	local now, nowY, use, useY
	for _, l in ipairs(lines) do
		local _, _, _, _, ly = l.fs:GetPoint(1)
		ly = -(ly or 0)
		if l.text:find("^Now:") and ly > y and (not nowY or ly < nowY) then now, nowY = l, ly end
	end
	for _, b in ipairs(buttons) do
		if b.text == "Use Daylight UI" and (b.y or 0) > y and (not useY or b.y < useY) then use, useY = b, b.y end
	end
	return what, now, use
end

local f, lines, buttons = Overlaps()
check("the Overlaps window shows", f ~= nil and f:IsVisible())
for _, label in ipairs({ "Enhanced XP Bar", "Hide the Bag Bar" }) do
	local what, now, use = Row(lines, buttons, label)
	check("Overlaps: \"" .. label .. "\" is shown", what ~= nil, what and what.text)
	check("Overlaps: \"" .. label .. "\": Daylight UI does it now", now ~= nil and now.text == "Now: Daylight UI does it.",
		now and now.text)
	check("Overlaps: \"" .. label .. "\": Use Daylight UI is the picked button", use ~= nil and use.b.__picked == true)
end

-- ---- 2. Hide Bag Bar: Daylight UI's only while its Bag bar isn't shown ----
D:Set("ActionBars", "bagBar", "shown")
Advance(1)
_, lines, buttons = Overlaps()
check("Bag bar shown in Daylight UI: \"Hide the Bag Bar\" is not an overlap", Row(lines, buttons, "Hide the Bag Bar") == nil)
check("... and Enhanced XP Bar still is", Row(lines, buttons, "Enhanced XP Bar") ~= nil)
local still = false
for _, c in ipairs(ns.Conflicts(true)) do
	if c.addon == "Leatrix_Plus" and c.item.key == "HideBagBar" then still = true end
end
check("Bag bar shown: HideBagBar out of the conflicts list", not still)
D:Set("ActionBars", "bagBar", "hidden")
Advance(1)
_, lines, buttons = Overlaps()
check("Bag bar hidden again: \"Hide the Bag Bar\" is back", Row(lines, buttons, "Hide the Bag Bar") ~= nil)
ns.Clash.Close()
Advance(0.5)

-- ---- 3 and 4. A list panel, dressed by the pack ----
-- Leatrix Plus's frames: made in its folder (region:GetSourceLocation), textures that keep their
-- draw layer and color (the stand-in's don't); no backdrop unless BackdropTemplate (the stand-in
-- answers 0 to any Get*, which the pack would take for a backdrop).
local SOURCE = "Interface/AddOns/Leatrix_Plus/Leatrix_Plus.lua:20620"
local function Lea(kind, parent, template)
	local fr = CreateFrame(kind, nil, parent, template)
	rawset(fr, "GetSourceLocation", function() return SOURCE end)
	if template ~= "BackdropTemplate" then rawset(fr, "GetBackdrop", function() return nil end) end
	return fr
end
local function Tex(parent, layer, w, h, r, g, b)
	local t = parent:CreateTexture(nil, layer)
	rawset(t, "__layer", layer)
	rawset(t, "GetDrawLayer", function(s) return rawget(s, "__layer") end)
	rawset(t, "SetColorTexture", function(s, cr, cg, cb, ca) rawset(s, "__color", { cr, cg, cb, ca or 1 }) end)
	if w then t:SetSize(w, h) end
	if r then t:SetColorTexture(r, g, b) end
	return t
end
local GOLD = { 1, 0.82, 0 }
local function Same(c, want)
	return type(c) == "table" and math.abs(c[1] - want[1]) < 0.01 and math.abs(c[2] - want[2]) < 0.01
		and math.abs(c[3] - want[3]) < 0.01
end
local function Ink(name) local c = ns.Colors()[name] return { c[1], c[2], c[3] } end

-- CreatePanel (Leatrix_Plus.lua): a frame with .f (its title), .c / .r / .b / .h buttons; a random
-- name in UISpecialFrames. 1.60.41's Remove Transforms custom panel (:20620-20628) on it.
local panel = Lea("Frame", UIParent)
panel:SetSize(570, 370)
panel:Hide()
local NAME = "F1A2B3C4D5E6F7A8B"
_G[NAME] = panel
UISpecialFrames[#UISpecialFrames + 1] = NAME
panel.f = panel:CreateFontString(nil, "ARTWORK")
panel.f:SetText("Remove transforms")
for _, k in ipairs({ "c", "r", "b", "h" }) do panel[k] = Lea("Button", panel, "UIPanelButtonTemplate") end
local eb = Lea("Frame", panel, "BackdropTemplate")
rawset(eb, "GetBackdrop", function() return { bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background" } end)
eb:SetSize(538, 204)
panel.tabAnchor = eb
-- CreateImportExport (:28640-28660): three 12 x 2 gold bars, a faint hover wash; its own scripts
-- paint the bars gold, white under the mouse.
local menuBtn = Lea("Button", eb)
menuBtn:SetSize(20, 20)
local bars = {}
for i, y in ipairs({ 4, 0, -4 }) do
	bars[i] = Tex(menuBtn, "ARTWORK", 12, 2, 1, 0.82, 0)
	bars[i]:SetPoint("CENTER", 0, y)
end
local hover = Tex(menuBtn, "BACKGROUND", nil, nil, 1, 1, 1)
local function SetHover(on) for _, bar in ipairs(bars) do bar:SetColorTexture(1, on and 1 or 0.82, on and 1 or 0) end end
menuBtn:SetScript("OnEnter", function() SetHover(true) end)
menuBtn:SetScript("OnLeave", function() SetHover(false) end)
menuBtn:SetScript("OnHide", function() SetHover(false) end)
-- The new spell row (:21007-21057): the Add button (CreateButton: UIPanelButtonTemplate, its words
-- on its font string, a sizing copy on .f), its plus two gold bars centered on an empty .icon, the
-- pair centered by hand from the words' width then.
local newRow = Lea("Frame", eb)
local add = Lea("Button", newRow, "UIPanelButtonTemplate")
for _, k in ipairs({ "Left", "Middle", "Right" }) do add[k] = add:CreateTexture(nil, "BACKGROUND") end
local addText = add:CreateFontString(nil, "ARTWORK")
add:SetFontString(addText)
addText:SetText("Add")
add.f = add:CreateFontString(nil, "ARTWORK")
add.f:SetText("Add")
add:SetHeight(20)
add.icon = Tex(add, "ARTWORK", 10, 10)
local plus = {}
for i, size in ipairs({ { 10, 2 }, { 2, 10 } }) do
	plus[i] = Tex(add, "ARTWORK", size[1], size[2], 1, 0.82, 0)
	plus[i]:SetPoint("CENTER", add.icon)
end
local gameWidth = addText:GetStringWidth()
add:SetWidth(math.ceil(10 + 5 + gameWidth + 20))
addText:ClearAllPoints()
local addLeft = math.floor((add:GetWidth() - (10 + 5 + gameWidth)) / 2 + 0.5)
add.icon:SetPoint("LEFT", add, "LEFT", addLeft, 0)
addText:SetPoint("LEFT", add.icon, "RIGHT", 5, 0)
-- (In the player's font its words come out wider: 2 x the game font's here.)
rawset(addText, "GetStringWidth", function(s) return 14 * #tostring(s:GetText() or "") end)
local gameW = add:GetWidth()

-- Leatrix Plus shows it (the pack's UISpecialFrames look found it on a click / its scan).
Fire("GLOBAL_MOUSE_UP", "LeftButton")
Advance(0.5)
panel:Show()
Advance(0.5)

local LABEL, VALUE, TEXT = Ink("LABEL"), Ink("VALUE"), Ink("TEXT")
check("3. the Import and Export bars leave gold for the label ink (ListBox's MenuBars)",
	Same(bars[1].__color, LABEL) and Same(bars[2].__color, LABEL) and Same(bars[3].__color, LABEL),
	table.concat(bars[1].__color, ","))
check("3. its hover wash is left as it is", Same(hover.__color, { 1, 1, 1 }))
MOUSE[menuBtn] = true
menuBtn:GetScript("OnEnter")(menuBtn)
check("3. under the mouse: the value ink, not its white", Same(bars[2].__color, VALUE), table.concat(bars[2].__color, ","))
MOUSE[menuBtn] = nil
menuBtn:GetScript("OnLeave")(menuBtn)
check("3. mouse gone: the label ink, not its gold", Same(bars[2].__color, LABEL), table.concat(bars[2].__color, ","))
-- Leatrix Plus paints them gold again without a script of its own (as SetHover does); a change of
-- look repaints them (StyleChanged -> Repaint).
SetHover(false)
check("3. (painted gold again by Leatrix Plus)", Same(bars[1].__color, GOLD))
D.Fire("StyleChanged")
Advance(0.5)
check("3. after StyleChanged: the label ink again (Repaint)", Same(bars[1].__color, LABEL) and Same(bars[3].__color, LABEL),
	table.concat(bars[1].__color, ","))

check("4. the Add button's plus leaves gold for the text ink", Same(plus[1].__color, TEXT) and Same(plus[2].__color, TEXT),
	table.concat(plus[1].__color, ","))
local words = addText:GetStringWidth()
local pairW = 10 + 5 + words
check("4. the Add button widened to its plus and words in the player's font", add:GetWidth() >= pairW + 20 and add:GetWidth() > gameW,
	gameW .. " -> " .. tostring(add:GetWidth()))
local _, rel, _, x = add.icon:GetPoint(1)
local left = x or 0
local right = add:GetWidth() - (left + pairW)
check("4. the plus and its words centered on the button", rel == add and math.abs(left - right) <= 1,
	string.format("left %s, right %s", tostring(left), tostring(right)))
local _, textRel = addText:GetPoint(1)
check("4. the words still follow the plus", textRel == add.icon)
-- A narrower font: never narrowed, still centered.
rawset(addText, "GetStringWidth", function(s) return 5 * #tostring(s:GetText() or "") end)
local wide = add:GetWidth()
D.Fire("StyleChanged")
Advance(0.5)
_, _, _, x = add.icon:GetPoint(1)
right = add:GetWidth() - (x + 10 + 5 + addText:GetStringWidth())
check("4. a narrower font: the width kept, the pair centered again", add:GetWidth() == wide and math.abs(x - right) <= 1,
	string.format("width %s, left %s, right %s", tostring(add:GetWidth()), tostring(x), tostring(right)))

return finish()
