-- Simple Addon Manager (Eliote; checked against v1.71, which lists Interface 16001). Starts
-- switched off (caps.startOff): Addons grid > Simple Addon Manager.
-- Dressed:
-- * Its window (the global SimpleAddonManager, ButtonFrameTemplate, Core.lua:10, made at load;
--   everything in it is built on its first opening by SAM:Initialize from its own OnShow): Daylight
--   UI's window shell and X (Kit.Window), then the walk, again on each opening and after each
--   SAM:Update (hooked on the window): its text buttons (Cancel / OK-Reload UI, Enable All, Disable
--   All, Profiles, the category list's New / Select All / Clear), the character dropdown
--   (WowStyle1DropdownTemplate), the search box (SearchBoxTemplate), both list scroll bars
--   (HybridScrollBarTemplate) and the resize grip. The three square buttons (options cog, search
--   results, show categories: UIPanelSquareButton) as Daylight UI's icon buttons.
-- * Its list rows (SimpleAddonManagerAddonItem / CategoryItem, made by HybridScrollFrame_Create
--   Buttons, more of them after a resize): left out of the walk. Their enable boxes (raw
--   CheckButtons with the game's check box files, AddonItem.xml:30) keep their marks, which mean
--   something (the green tick = on for some characters, the gray one = not this character, set by
--   Checkbox_SetAddonState on every update); only the box behind is grayed to the text ink.
-- * Its menus (the bundled ElioteDropDownMenu-1.0: ElioteDDM_DropDownList1..n, made as a menu first
--   needs another level or row, lib.UIDropDownMenu_CreateFrames, hooked on the library): both
--   backdrops off (the game's dialog and tooltip borders), a window shell, each row's blue quest
--   highlight as Daylight UI's hover wash.
-- * Its tooltip (SAM_ADDON_LIST_TOOLTIP, GameTooltipTemplate) in Daylight UI's tooltip look,
--   unless Daylight UI's tooltip skin already took it.
-- Left as it draws them: the name, version, status and dependency colors (yellow, red, green, gray:
-- what loads, what's missing), the CPU numbers and their colors, the lock and tree icons, the
-- row highlight (a neutral atlas), the minimap button (LibDBIcon) and the shared confirm popup (the
-- game's StaticPopup, dressed with the game's popups).
-- Fast path: the window exists at load (dressed at once); its contents are dressed on its first
-- opening (its OnShow, then SAM:Update). Nothing polls.
local _, ns = ...
if not ns.ok then return end

local KEY = "SimpleAddonManager"
local Usable, Guard, Kind = ns.Usable, ns.Guard, ns.Kind
local Once = ns.OnceFor(KEY)

local function Wash(tex, alpha)
	if Kind(tex) ~= "Texture" then return end
	tex:SetTexture("Interface\\Buttons\\WHITE8X8")
	tex:SetBlendMode("BLEND")
	tex:SetVertexColor(1, 1, 1, alpha)
end

-- The rows' boxes: gray in the text ink, the tick (CheckedTexture) left as the addon colors it.
local function Box(Kit, cb)
	if not Usable(cb) or not Once(cb) then return end
	local c = Kit.TEXT or { 0.8, 0.8, 0.8 }
	for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture" }) do
		local t = cb[get] and cb[get](cb)
		if Kind(t) == "Texture" then
			t:SetDesaturated(true)
			t:SetVertexColor(c[1], c[2], c[3], get == "GetHighlightTexture" and 0.35 or 1)
		end
	end
end

-- The two lists' scroll children: the rows under them are the addon's (left out of the walk).
local function Lists(sam)
	local out = {}
	for _, part in ipairs({ sam.AddonListFrame, sam.CategoryFrame }) do
		local sf = Usable(part) and part.ScrollFrame
		local child = Usable(sf) and sf.scrollChild
		if Usable(child) then out[#out + 1] = { frame = sf, child = child } end
	end
	return out
end

local function Rows(sam, Kit)
	for _, l in ipairs(Lists(sam)) do
		for _, row in ipairs(type(l.frame.buttons) == "table" and l.frame.buttons or { l.child:GetChildren() }) do
			if Usable(row) then Box(Kit, row.EnabledButton) end
		end
	end
end

local function Squares(sam, Kit)
	for _, k in ipairs({ "ConfigButton", "ResultOptionsButton", "CategoryButton" }) do
		local b = sam[k]
		if Usable(b) and Once(b) and Kit.IconButton then Guard(Kit.IconButton, b, 4) end
	end
end

local function Window(sam, Kit)
	Kit.Window(sam)
	if not ns.Controls(KEY) then return end
	-- Rows (and so their insides) are skipped: whatever sits on a list's scroll child.
	local skip = setmetatable({}, { __index = function(_, f)
		if type(f) ~= "table" or type(f.GetParent) ~= "function" then return nil end
		local ok, parent = pcall(f.GetParent, f)
		if not ok then return nil end
		for _, l in ipairs(Lists(sam)) do
			if parent == l.child then return true end
		end
		return nil
	end })
	local again = ns.Walk(Kit, sam, { skip = skip }, function(f, kit)
		Squares(f, kit)
		Rows(f, kit)
	end, nil, KEY)
	if again then ns.HookOnce(sam, "Update", again, KEY) end
end

-- ElioteDropDownMenu's lists.
local PREFIX = "ElioteDDM_DropDownList"
local function List(list)
	if not Usable(list) then return end
	local name = list:GetName()
	if not name then return end
	if Once(list) then
		for _, part in ipairs({ _G[name .. "Backdrop"], _G[name .. "MenuBackdrop"] }) do
			if Usable(part) then part:SetAlpha(0) end
		end
		ns.Shell(list, { window = true }, KEY)
	end
	for j = 1, 512 do
		local btn = _G[name .. "Button" .. j]
		if not Usable(btn) then break end
		if Once(btn) then Wash(btn.Highlight or _G[name .. "Button" .. j .. "Highlight"], 0.08) end
	end
end

local function Menus()
	for i = 1, 32 do
		local list = _G[PREFIX .. i]
		if not list then break end
		List(list)
	end
end

local function Tip(tip, Kit)
	if not Usable(tip) or tip:GetObjectType() ~= "GameTooltip" or not ns.ModuleOn("Tooltip") then return end
	if Kit and Kit.ShellOf and Kit.ShellOf(tip) then return end
	ns.SkinTip(tip)
end

ns.Pack(KEY, "Simple Addon Manager", function()
	ns.Watch(KEY, "SimpleAddonManager", Window)
	ns.Watch(KEY, "SAM_ADDON_LIST_TOOLTIP", Tip)
	ns.Watch(KEY, PREFIX .. "1", function()
		Menus()
		local lib = type(LibStub) == "table" and LibStub("ElioteDropDownMenu-1.0", true)
		if type(lib) == "table" and type(lib.UIDropDownMenu_CreateFrames) == "function" then
			-- (Called through the library's field when a menu needs another level or row,
			-- ElioteDropDownMenu-1.0.lua:331; its first lists are made at load, :1826.)
			ns.HookOnce(lib, "UIDropDownMenu_CreateFrames", function()
				ns.WithKit(Menus)
			end, KEY)
		end
	end)
end, { window = true, controls = true, startOff = true })

-- (For the tests.)
ns.SimpleAddonManagerParts = { Window = Window, Rows = Rows, List = List, Box = Box }
