-- What's Training? (Sveng, MIT; checked against 12.0.0, the Forever build: game type camelot,
-- Interface 16001). Starts switched off (caps.startOff): Addons grid > What's Training?.
-- Dressed (each window by its global name, made on its first opening):
-- * The /wt window (WhatsTrainingFloatingFrame, UIPanelDialogTemplate, FloatingFrame.lua:6, made by
--   /wt, the LDB launcher or the minimap button through wt.Open): Daylight UI's window shell, its X
--   ($parentClose), then the walk: both search boxes (SearchBoxTemplate), the weapon / grouping /
--   professions square buttons, the notice button, both scroll bars (FauxScrollFrameTemplate), the
--   professions filter (the addon's own dropdown, below). Its grouping popup ($parentSpellsGrouping
--   Popup, a BackdropTemplate frame with the game's dialog border, WhatsTrainingUI.lua:526): the
--   border off, a window shell, its radios, check boxes and Done button walked as it opens.
-- * Its settings (WhatsTrainingSettings, SettingsFrameTemplate, Forever/Settings.lua:248, made by
--   wt.OpenSettings: /wt options, the minimap button's right click): the metal frame off (its title,
--   NineSlice.Text, kept and lit), a window shell, the X (ClosePanelButton), Done, the page list
--   (the picked page's Options_List_Active in a light accent wash, the hover in Daylight UI's
--   hover), every check box (MinimalCheckboxTemplate), the dropdowns (below), the Ignored page's
--   inset, list scroll bar and Unignore buttons (the walk, again as each page shows).
-- * Its dropdowns (Forever/Menu.lua:544 createDropdown, plain Buttons): the filter kind's gold
--   "b-button" ground (its atlas set again on every enter/leave/press by the addon) faded once, so
--   it stays off whatever atlas it gets, and a control box drawn; the arrow kind's arrow grayed and
--   tinted to the text ink, its "textholder" ground (Settings.lua:137) off and an input box drawn.
-- * Its menus (Forever/Menu.lua:460, its own system: roots WhatsTrainingMenu<n>, submenus unnamed
--   under them): the gold dropdown ground and edge off, a window shell, the focus row's blue quest
--   highlight as Daylight UI's hover wash, gold titles in the value ink, the divider a plain line.
--   Each menu is found as it's made (a frame by that name made: Core.lua's frame-made hook), its
--   rows again after each Rebuild (the menu's own method, hooked on the menu) and each open.
-- * The recipe sources popup (WhatsTrainingRecipeSources, UIPanelDialogTemplate, Crafting/Recipe
--   Sources/Popup.lua:294): window shell, X, Close, the cog dropdown, its list's scroll bar.
-- * The trainer's Train All button (WhatsTrainingTrainAllButton, opt-in in its settings) and its
--   question (WhatsTrainingTrainAllConfirmation, Trainer.lua:184: the game's diamond dialog art off,
--   a window shell, Accept / Cancel as Daylight UI's buttons).
-- * Its tooltips (GameTooltipTemplate: WhatsTrainingTooltip, WhatsTrainingForeverTooltip,
--   WhatsTrainingMenuTooltip, WhatsTrainingCompareTooltip, WhatsTrainingTrainerTooltip) in Daylight
--   UI's tooltip look, unless Daylight UI's tooltip skin already took one.
-- Left as drawn, the addon's own content: the spellbook ledger and the professions page it lays
-- over the game's spellbook and profession window (its parchment page, with ink colors made for
-- parchment that it sets again on every refresh from a private theme: a dark ground under them
-- would leave brown text on black), its spell and recipe rows, prices, icons, the quest badge,
-- recipe source bands, the map pane and pins, and the pins window (an unnamed frame it keeps
-- private, already a dark panel of its own). Controller-only parts (pointers, input prompts) stay.
-- Fast path: each window is watched by its global name; the frame-made hook finds it the moment
-- it's made (no click needed for /wt or a keybind). Nothing polls.
local _, ns = ...
if not ns.ok then return end

local KEY = "WhatsTraining"
local Usable, Guard, Kind = ns.Usable, ns.Guard, ns.Kind
-- (Its own record: ns.Once is shared with the walks.)
local Once = ns.OnceFor(KEY)

local function Ink(fs, role)
	local c = ns.Colors()[role]
	if Kind(fs) == "FontString" and type(c) == "table" then fs:SetTextColor(c[1], c[2], c[3]) end
end

local function Wash(tex, alpha)
	if Kind(tex) ~= "Texture" then return end
	tex:SetTexture("Interface\\Buttons\\WHITE8X8")
	tex:SetBlendMode("BLEND")
	tex:SetVertexColor(1, 1, 1, alpha)
end

local function AtlasOf(tex)
	local ok, atlas = pcall(tex.GetAtlas, tex)
	return ok and ns.SafeString(atlas) or nil
end

-- A gray, text-inked arrow (the arrow dropdown's picture, kept: it's the button's only sign).
local function GrayArrow(Kit, tex)
	if Kind(tex) ~= "Texture" then return end
	tex:SetDesaturated(true)
	local c = Kit.TEXT or { 0.8, 0.8, 0.8 }
	tex:SetVertexColor(c[1], c[2], c[3], 1)
end

-- One of its own dropdowns (Forever/Menu.lua:544).
local function Dropdown(Kit, btn)
	if not Usable(btn) or not Once(btn) then return end
	if Kind(btn.Background) == "Texture" then
		-- The filter kind: the addon sets the ground's atlas on every enter, leave and press, never
		-- its alpha.
		Kit.Hide(btn.Background)
		Kit.Shell(btn, "control")
		if Kit.Light and Kind(btn.Text) == "FontString" then Kit.Light(btn.Text) end
		if Usable(btn.ResetButton) and Kit.ResetBadge then Guard(Kit.ResetBadge, btn.ResetButton) end
		return
	end
	for _, r in ipairs({ btn:GetRegions() }) do
		if Kind(r) == "Texture" and AtlasOf(r) == "common-dropdown-textholder" then
			Kit.Hide(r)
			Kit.Shell(btn, "input")
		end
	end
	GrayArrow(Kit, btn:GetNormalTexture())
	GrayArrow(Kit, btn:GetPushedTexture())
	GrayArrow(Kit, btn:GetHighlightTexture())
end

-- Its dropdowns under a frame (plain Buttons with its methods; none of the game's own).
local function Dropdowns(Kit, frame, depth)
	if not Usable(frame) or depth > 8 then return end
	for _, c in ipairs({ frame:GetChildren() }) do
		if Usable(c) and c:GetObjectType() == "Button" and type(c.SetupMenu) == "function" and type(c.GetMenu) == "function"
			and type(c.ValidateResetState) == "function" then
			Dropdown(Kit, c)
		else
			Dropdowns(Kit, c, depth + 1)
		end
	end
end

-- ---------------------------------------------------------------------------------------------
-- Menus
-- ---------------------------------------------------------------------------------------------

local function MenuRows(menu, Kit)
	for kind, pool in pairs(type(menu.pools) == "table" and menu.pools or {}) do
		for _, el in ipairs(pool) do
			if kind == "title" and Usable(el) then
				Ink(el.fontString, "VALUE")
			elseif kind == "divider" and Kind(el) == "Texture" and Once(el) then
				local n = Kit.ROW_BORDER or { 1, 1, 1, 0.12 }
				el:SetTexture("Interface\\Buttons\\WHITE8X8")
				el:SetVertexColor(n[1], n[2], n[3], 1)
				el:SetHeight(1)
			elseif Usable(el) and Kind(el.focus) == "Texture" and Once(el.focus) then
				-- (Set once at its making; the addon only shows and hides it after.)
				Wash(el.focus, 0.08)
			end
		end
	end
end

local function DressMenu(menu, Kit)
	if not Usable(menu) or type(menu.Rebuild) ~= "function" then return end
	if Once(menu) then
		Kit.Hide(menu.backing)
		ns.Shell(menu, { window = true }, KEY)
		ns.HookOnce(menu, "Rebuild", function(self) Guard(MenuRows, self, Kit) end, KEY)
		ns.HookOnce(menu, "OpenSubmenu", function(self) if Usable(self.submenu) then DressMenu(self.submenu, Kit) end end, KEY)
		ns.ScriptOnce(menu, "OnShow", function(self) Guard(MenuRows, self, Kit) end, KEY)
	end
	Guard(MenuRows, menu, Kit)
end

-- ---------------------------------------------------------------------------------------------
-- Windows
-- ---------------------------------------------------------------------------------------------

-- A UIPanelDialogTemplate window: its art (the gear-manager border, title and dialog grounds:
-- regions of the window) off, Daylight UI's window shell, its X.
local function Dialog(Kit, f)
	Kit.Window(f)
	local name = f:GetName()
	local x = name and _G[name .. "Close"]
	if Usable(x) and ns.Controls(KEY) then Guard(Kit.Close, x) end
	if Kind(f.Title) == "FontString" then Kit.Light(f.Title, ns.Colors().VALUE) end
end

local function Walk(Kit, f, after)
	if not ns.Controls(KEY) then return nil end
	return ns.Walk(Kit, f, nil, function(frame, kit)
		Dropdowns(kit, frame, 0)
		if after then after(frame, kit) end
	end, nil, KEY)
end

local function Floating(f, Kit)
	Dialog(Kit, f)
	local again = Walk(Kit, f)
	-- The grouping popup: the game's 32-px dialog border off, a window shell; walked as it opens.
	local spells = f.spellsPage
	local popup = Usable(spells) and spells.groupingPopup
	if Usable(popup) then
		ns.NoBackdrop(popup)
		ns.Shell(popup, { window = true }, KEY)
		if again then ns.ScriptOnce(popup, "OnShow", again, KEY) end
	end
end

-- The settings' page list: the picked page's mark (shown and hidden by SelectPage) and the hover.
local function Tabs(f)
	for _, tab in ipairs(type(f.tabs) == "table" and f.tabs or {}) do
		if Usable(tab) and Once(tab) then
			if Kind(tab.selected) == "Texture" then
				ns.FillAccent(tab.selected, 0.22, nil, KEY)
			end
			for _, r in ipairs({ tab:GetRegions() }) do
				if Kind(r) == "Texture" and r:GetDrawLayer() == "HIGHLIGHT" then Wash(r, 0.06) end
			end
		end
	end
end

local function Settings(f, Kit)
	Kit.Strip(f)
	if Usable(f.NineSlice) then Kit.Strip(f.NineSlice) end
	Kit.Hide(f.Bg)
	ns.Shell(f, { window = true }, KEY)
	local title = Usable(f.NineSlice) and f.NineSlice.Text
	if Kind(title) == "FontString" then Kit.Light(title, ns.Colors().VALUE) end
	Tabs(f)
	local again = Walk(Kit, f)
	-- Each page is shown by SelectPage: walked again then.
	if again then
		for _, page in ipairs(type(f.pages) == "table" and f.pages or {}) do
			if Usable(page) then ns.ScriptOnce(page, "OnShow", again, KEY) end
		end
	end
end

local function Sources(f, Kit)
	Dialog(Kit, f)
	Walk(Kit, f)
end

local function Confirmation(f, Kit)
	Kit.Strip(f)
	ns.Shell(f, { window = true }, KEY)
	if not ns.Controls(KEY) then return end
	for _, name in ipairs({ "WhatsTrainingTrainAllAccept", "WhatsTrainingTrainAllCancel" }) do
		local b = _G[name]
		if Usable(b) and Once(b) then Guard(Kit.Button, b) end
	end
end

local TIPS = { "WhatsTrainingTooltip", "WhatsTrainingForeverTooltip", "WhatsTrainingMenuTooltip",
	"WhatsTrainingCompareTooltip", "WhatsTrainingTrainerTooltip",
	"WhatsTrainingTomeSpellTooltip" }   -- (12.1.1: a warlock tome's spell, Classes/WarlockTomes.lua:313)

local function Tip(tip, Kit)
	if not Usable(tip) or tip:GetObjectType() ~= "GameTooltip" or not ns.ModuleOn("Tooltip") then return end
	if Kit and Kit.ShellOf and Kit.ShellOf(tip) then return end
	ns.SkinTip(tip)
end

ns.Pack(KEY, "What's Training?", function()
	ns.Watch(KEY, "WhatsTrainingFloatingFrame", Floating)
	ns.Watch(KEY, "WhatsTrainingSettings", Settings)
	ns.Watch(KEY, "WhatsTrainingRecipeSources", Sources)
	ns.Watch(KEY, "WhatsTrainingTrainAllConfirmation", Confirmation)
	ns.Watch(KEY, "WhatsTrainingTrainAllButton", function(b, Kit)
		if ns.Controls(KEY) and Once(b) then Guard(Kit.Button, b) end
	end)
	for _, name in ipairs(TIPS) do ns.Watch(KEY, name, Tip) end
	-- Its root menus (WhatsTrainingMenu<n>), dressed the frame after they're made (their rows and
	-- scripts come right after the CreateFrame).
	ns.OnFrameMade(function(_, name)
		if type(name) ~= "string" or not name:find("^WhatsTrainingMenu%d+$") or not ns.Enabled(KEY) then return end
		ns.Queue("WhatsTrainingMenu:" .. name, function()
			local menu = _G[name]
			if menu then ns.WithKit(function(Kit) DressMenu(menu, Kit) end) end
		end, KEY)
	end)
end, { window = true, controls = true, startOff = true })

-- (For the tests: the pieces above, on stand-ins.)
ns.WhatsTrainingParts = { Dropdown = Dropdown, DressMenu = DressMenu, Settings = Settings, Floating = Floating,
	Confirmation = Confirmation }
