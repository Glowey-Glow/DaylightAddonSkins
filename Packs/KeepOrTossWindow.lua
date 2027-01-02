-- Keep or Toss 2.10.0 and later: its book and Minimal looks are retired (Core.lua:169-175 sets
-- KeepOrTossDB.looksRetired once and theme "blizzard"), and everything it shows is drawn with the
-- game's own templates and the Professions window's art (Native.lua). Read from 2.10.0. Before that
-- none of the frames below exist, and Packs/KeepOrToss.lua does the work.
-- Dressed here:
--   * The journal (KeepOrTossNativeWindow, a ButtonFrameTemplate frame inside KeepOrTossFrame,
--     built on the first opening): shell, title, X, the two wells, side tabs as clean tiles,
--     Review / All items tabs, search boxes, buttons, menus, checkboxes, scroll bars; the two
--     picture buttons' gold (set again on enter and leave) the text ink.
--   * Make Room beside the vendor (KeepOrTossMakeRoom and the frame drawn behind it, its
--     nativeChrome) and the loot card (KeepOrTossLootRoom and KeepOrTossLootRoomWindow).
--   * The Professions art on every row and heading: the picked row the accent wash, the row under
--     the mouse a white one, heading bars a quiet strip, gold dividers a faint line.
--   * Its boxes: the questions (the "Dialog" frame, Native.DialogFrame), the "are you sure" boxes
--     with the gold tooltip edge. (2.12.0) They can come with none of its windows open, from a bag
--     item's menu or the button below: the question is waited for by name.
--   * Its New marks (2.12.0): the word in your accent, the gold glow under it off.
--   * Its sell button on the vendor window (2.12.0, KeepOrTossMerchantSell): an item button like the
--     vendor's own, its gray slot edge off; its coin and count stay.
-- Left as they are: item slots and their quality colors, its marks and meanings, its inks for them,
-- its Field Notes look (2.11.0, a notebook drawn from its own art, like the book look before 2.10;
-- Packs/KeepOrToss.lua hands it over to the game look while skinned, so it shows only with that off),
-- its tab on the vendor window, the short gold flash where Show Me lands, and the secure covers over "use" rows (on UIParent, never touched).
-- Rows are drawn by functions private to it. The journal's list is a ScrollBox (the Kit follows
-- it); every other list is filled after a click or as the search is typed: the walk runs again the
-- frame after a click while one of its windows is open, and after the search changes.
local _, ns = ...
if not ns.ok then return end

local KEY = "KeepOrToss"
local Usable = ns.Usable
local IsTexture = ns.IsTexture
local On = ns.PackKit(KEY).On
local once = ns.OnceFor(KEY, Usable)

-- The one-time move to the Blizzard look, as it keeps it.
local function Retired()
	local db = _G.KeepOrTossDB
	return type(db) == "table" and db.looksRetired == true
end

-- 2.11.0's Field Notes look (KeepOrTossDB.look "notes"; testers' KeepOrTossDB.trialLook before it
-- was offered): a notebook of its own, paper, ink and handwriting, left as drawn. It's taken as
-- Keep or Toss loads (FieldNotes.lua's chooser, ADDON_LOADED) and its windows keep it until a
-- reload (Native.lua:28-35), so it's read once here as the pack starts (Start, below).
local notebook = false
local function ReadLook()
	local db = _G.KeepOrTossDB
	local look = type(db) == "table" and (db.look or db.trialLook) or nil
	notebook = look == "notes"
end

-- Its game's-own-windows look, the one dressed here.
local function Dressed()
	return Retired() and not notebook
end

-- ---------------------------------------------------------------------------------------------
-- The Professions art
-- ---------------------------------------------------------------------------------------------

local ART = {
	["professions_recipe_active"] = "picked",
	["professions_recipe_hover"] = "hover",
	["professions-recipe-header-left"] = "heading",
	["professions-recipe-header-middle"] = "heading",
	["professions-recipe-header-right"] = "heading",
	["options_horizontaldivider"] = "line",
}
local painted = setmetatable({}, { __mode = "k" })   -- texture -> what it became

local function Paint(tex, kind)
	if kind == "picked" then
		ns.FillAccent(tex, 0.18, nil, KEY)
	elseif kind == "hover" then
		tex:SetColorTexture(1, 1, 1, 0.06)
	elseif kind == "heading" then
		tex:SetColorTexture(1, 1, 1, 0.05)
	else
		tex:SetColorTexture(1, 1, 1, 0.08)
	end
end

local function Art(frame)
	if not frame.GetRegions then return end
	for _, r in ipairs({ frame:GetRegions() }) do
		if IsTexture(r) and r.GetAtlas then
			local ok, atlas = pcall(r.GetAtlas, r)
			local kind = ok and type(atlas) == "string" and ART[string.lower(atlas)] or nil
			if kind then
				painted[r] = kind
				Paint(r, kind)
			end
		end
	end
end

-- The accent changed: the picked rows follow.
local function Repaint()
	for tex, kind in pairs(painted) do
		if kind == "picked" then Paint(tex, kind) end
	end
	for words in pairs(ns.KeepOrTossNative.news) do words:SetTextColor(ns.AccentOf(KEY)) end
end

-- ---------------------------------------------------------------------------------------------
-- Pieces
-- ---------------------------------------------------------------------------------------------

local function Ink(tex, name)
	local c = ns.Colors()[name]
	if c and IsTexture(tex) then tex:SetVertexColor(c[1], c[2], c[3]) end
end

-- A picture button (Native.IconButton, the loot card's cog): its picture gold, white under the
-- mouse, gold again as it leaves.
local function PictureButton(b)
	if not Usable(b) or not IsTexture(rawget(b, "icon")) or not once(b, "picture") then return end
	Ink(b.icon, "TEXT")
	ns.ScriptOnce(b, "OnEnter", function() if On() then Ink(b.icon, "VALUE") end end, KEY)
	ns.ScriptOnce(b, "OnLeave", function() if On() then Ink(b.icon, "TEXT") end end, KEY)
end

-- The side tabs (LargeSideTabButtonTemplate): its art off, the picture on a clean tile.
local function SideTabs(shell)
	local tabs = rawget(shell, "sideTabs")
	if type(tabs) ~= "table" then return end
	for _, tab in ipairs(tabs) do
		if Usable(tab) and IsTexture(tab.Icon) and not tab.plain and once(tab, "side") then
			for _, r in ipairs({ tab:GetRegions() }) do
				if IsTexture(r) and r ~= tab.Icon then ns.Kit.Erase(r) end
			end
			ns.SideTile(tab, { icon = tab.Icon, key = KEY, picked = function(t) return t:GetChecked() == true end })
			-- (Shell.Refresh checks them after a click and when a page is opened any other way.)
			ns.HookOnce(tab, "SetChecked", ns.SideTilesPaintSoon, KEY)
		end
	end
end

-- A box of its own: the shell in place of its frame. Its question frame is the game's "Dialog"
-- pieces and a dark tile kept in dialogBack; the others a backdrop.
local function Box(f)
	if not Usable(f) or not once(f, "box") then return end
	if rawget(f, "dialogSliced") ~= nil then
		ns.Kit.Backdrop(f)
		for _, key in ipairs({ "dialogBack", "solid" }) do
			if IsTexture(rawget(f, key)) then ns.Kit.Erase(f[key]) end
		end
	end
	ns.NoBackdrop(f)
	ns.Shell(f, { window = true }, KEY)
end

-- A New mark (2.12.0, Native.lua NewMark): a gold word on the game's gold glow.
local news = setmetatable({}, { __mode = "k" })   -- its word -> true
local function NewMark(mark)
	local words, glow = rawget(mark, "words"), rawget(mark, "glow")
	if not (Usable(words) and words.GetText and IsTexture(glow)) or not once(mark, "new") then return end
	ns.Kit.Erase(glow)
	news[words] = true
	words:SetTextColor(ns.AccentOf(KEY))
end

-- Every frame a walk passes.
local function Each(f)
	Art(f)
	NewMark(f)
	if rawget(f, "dialogSliced") then Box(f) end
	local ask = rawget(f, "nativeAsk") or rawget(f, "ask")
	if type(ask) == "table" and Usable(ask) and ask.SetBackdrop then Box(ask) end
	local cog = rawget(f, "cog")
	if type(cog) == "table" then PictureButton(cog) end
end

-- ---------------------------------------------------------------------------------------------
-- The windows
-- ---------------------------------------------------------------------------------------------

local walks = {}   -- window -> its walk, asked for again

local function Walked(f, Kit)
	if walks[f] or not ns.Walk then return end
	walks[f] = ns.Walk(Kit, f, nil, nil, Each, KEY) or function() end
end

local function Again()
	if not On() then return end
	for f, queue in pairs(walks) do
		if ns.SafeBool(f:IsVisible()) then queue() end
	end
end

-- Its own questions: one unnamed frame on UIParent, made the first time it asks (Dialog.lua:59).
local dialog
local function FindDialog()
	if dialog or not Dressed() then return end
	for _, f in ipairs({ UIParent:GetChildren() }) do
		if Usable(f) and rawget(f, "dialogSliced") and rawget(f, "blocker") and rawget(f, "detailsWell") then
			dialog = f
			local Kit = ns.Kit
			if Kit then
				Box(f)
				Walked(f, Kit)
			end
			return
		end
	end
end

local CLICKS = "KeepOrToss:window"
local function Clicked()
	ns.Queue("KeepOrToss.window", function()
		FindDialog()
		Again()
	end, KEY)
end
-- Clicks are heard only while one of its windows is open.
local function Listen()
	local open = false
	for f in pairs(walks) do
		if ns.SafeBool(f:IsVisible()) then open = true end
	end
	ns.Clicks(CLICKS, open and Clicked or nil, KEY)
end

local function Follow(f)
	ns.ScriptOnce(f, "OnShow", function()
		FindDialog()
		Listen()
	end, KEY)
	ns.ScriptOnce(f, "OnHide", Listen, KEY)
	Listen()
end

local function Journal(shell, Kit)
	if not Dressed() or not once(shell, "journal") then return end
	Kit.Window(shell)
	if not ns.Controls(KEY) then return end
	if Usable(rawget(shell, "listWell")) then Kit.Inset(shell.listWell) end
	for _, name in ipairs({ "sort", "layout", "lookupLayout" }) do PictureButton(rawget(shell, name)) end
	SideTabs(shell)
	Walked(shell, Kit)
	Follow(shell)
	for _, name in ipairs({ "listSearch", "lookupSearch", "settingsSearch" }) do
		local box = rawget(shell, name)
		if Usable(box) then ns.ScriptOnce(box, "OnTextChanged", Clicked, KEY) end
	end
end

local function MakeRoom(panel, Kit)
	if not Dressed() then return end
	local chrome = rawget(panel, "nativeChrome")
	if Usable(chrome) and once(chrome, "chrome") then
		Kit.Window(chrome)
		if Usable(rawget(chrome, "well")) then Kit.Inset(chrome.well) end
	end
	if not ns.Controls(KEY) then return end
	Walked(panel, Kit)
	Follow(panel)
end

local function LootCard(window, Kit)
	if not Dressed() or not once(window, "card") then return end
	Kit.Window(window)
	local card = _G.KeepOrTossLootRoom
	if not ns.Controls(KEY) or not Usable(card) then return end
	Walked(card, Kit)
	Follow(card)
end

-- ---------------------------------------------------------------------------------------------

-- Its question: named since 2.11, so found with none of its windows open. (Made, given the game's
-- frame and shown in one call, Dialog.lua ns.Ask: it has that frame when it's found.)
local function Question(f, Kit)
	if dialog or not Dressed() or not rawget(f, "dialogSliced") then return end
	dialog = f
	Box(f)
	Walked(f, Kit)
end

-- (2.12.0) One click sells what Keep or Toss would toss: a button on the vendor window, in the row of
-- the game's repair buttons, made at the first vendor. It sizes its edge and coin each time; the
-- edge's picture is only set once.
local function SellButton(button, Kit)
	if not ns.Controls(KEY) then return end
	for _, key in ipairs({ "ground", "edge" }) do
		if IsTexture(rawget(button, key)) then Kit.Erase(button[key]) end
	end
	Kit.Item(button)
	local wash, down = button:GetHighlightTexture(), button:GetPushedTexture()
	if IsTexture(wash) then
		wash:SetColorTexture(1, 1, 1, 0.12)
		wash:SetBlendMode("BLEND")
	end
	if IsTexture(down) then down:SetColorTexture(0, 0, 0, 0.35) end
	local mark = rawget(button, "newMark")
	if Usable(mark) then NewMark(mark) end
end

ns.KeepOrTossNative = { Retired = Retired, news = news }

-- (Run by Packs/KeepOrToss.lua's pack: one pack may answer for an addon.)
function ns.KeepOrTossNative.Start()
	ReadLook()
	ns.Watch(KEY, "KeepOrTossNativeWindow", Journal)
	-- (The frame behind the vendor's list is made the first time it docks: after the list itself.)
	ns.Watch(KEY, function()
		local panel = _G.KeepOrTossMakeRoom
		return Dressed() and Usable(panel) and Usable(rawget(panel, "nativeChrome")) and panel or nil
	end, MakeRoom)
	ns.Watch(KEY, "KeepOrTossLootRoomWindow", LootCard)
	ns.Watch(KEY, "KeepOrTossDialog", Question)
	ns.Watch(KEY, "KeepOrTossMerchantSell", SellButton)
	ns.me.On("StyleChanged", function() ns.Guard(Repaint) end)
end
