-- BetterFriendlist (Hayato2846; checked against 3.2.4, which lists Interface 16001 and runs its
-- mainline branch on Forever: Core.lua:21-57 BFL.IsForever / IsMainline, the [AllowLoadGameType
-- mainline] files, as the game's own Blizzard_FriendsFrame.toc on this client). Starts switched off
-- (caps.startOff): Addons grid > BetterFriendlist.
-- It replaces the game's friends window (Core.lua:1573 InstallFriendsFrameRedirects: the Social key
-- and every Toggle/Show friends call open BetterFriendsFrame; FriendsFrame is kept hidden). So
-- Daylight UI's Social skin of FriendsFrame has nothing to dress while it's on, and nothing of
-- either is switched off: no setting of BetterFriendlist's does a job Daylight UI's do (no
-- hand-over). Daylight UI itself never touches BetterFriendlist's frames.
-- BetterFriendlist has looks of its own (its Appearance theme: Dark, Custom, and ones for other
-- suites). This pack dresses only while that theme is "blizzard" (BFL:GetEffectiveTheme,
-- ThemeManager.lua:198, the game's look it starts on); with any other it leaves every window to
-- it. A theme change there takes hold here after a reload, as every switch does.
-- Dressed (the game's look only):
-- * The window (BetterFriendsFrame, ButtonFrameTemplate, BetterFriendlist.xml:1462, made at load):
--   Daylight UI's window shell and X, then the walk, again on each opening and as each tab's page
--   shows: its top and bottom tabs (PanelTopTabButtonTemplate / PanelTabButtonTemplate), dropdowns
--   (WowStyle1DropdownTemplate / WowStyle1FilterDropdownTemplate), search boxes, text buttons
--   (UIPanelButtonTemplate, SharedButtonTemplate), check boxes, sliders, insets and scroll bars
--   (MinimalScrollBar) of every tab: Contacts, Who, Raid, Quick Join, Recent Allies, Recruit a
--   Friend. Its inner windows (the ignore list, IgnoreListWindow; settings,
--   BetterFriendlistSettingsFrame; help, BetterFriendlistHelpFrame; raid tools,
--   BetterFriendlistRaidToolsFrame: each ButtonFrameTemplate) get a window shell of their own.
-- * The classic list's rows (BetterFriendsListButtonTemplate): the blue quest-log hover
--   (.highlight) and its selection mark (.selectionHighlight, FriendsList.lua:2343) as Daylight UI's
--   hover wash and a light accent, after each FriendsList:UpdateFriendButton (hooked on its module).
-- * Its other windows, each by its global name: saved instances (BetterSavedInstancesFrame), the
--   look chooser (BFLAppearanceOnboardingFrame), the quick-join role picker
--   (BetterQuickJoinRoleSelectionFrame), its input box (BFLInputDialog), export and import
--   (BetterFriendlistExportFrame / ImportFrame), and its tooltip (BFL_Tooltip) unless Daylight UI's
--   tooltip skin already took it.
-- Left as it draws them: the friend rows and cards themselves (online/offline/faction tints, class
-- colors, status and game icons, invite art: all mean something), group headers, the raid groups
-- and their member buttons (secure-adjacent: InsecureActionButtonTemplate rows and its secure
-- proxies; nothing there is walked), its settings center (BetterFriendlistConfigCenterFrame, a flat
-- look of its own), data-broker tooltips (its own LibQTip copy) and the game's friend tooltip.
-- Fast path: the window exists at load; its later windows are watched by name (the frame-made
-- hook finds each as it's made). Nothing polls.
local _, ns = ...
if not ns.ok then return end

local KEY = "BetterFriendlist"
local Usable, Guard, Kind = ns.Usable, ns.Guard, ns.Kind
local Once = ns.OnceFor(KEY)

-- Whether BetterFriendlist draws a look of its own (any theme but the game's).
local function OwnLook()
	local bfl = _G.BFL
	if type(bfl) ~= "table" or type(bfl.GetEffectiveTheme) ~= "function" then return false end
	local ok, theme = pcall(bfl.GetEffectiveTheme, bfl)
	return ok and type(theme) == "string" and theme ~= "blizzard"
end

local function Wash(tex, alpha)
	if Kind(tex) ~= "Texture" then return end
	tex:SetTexture("Interface\\Buttons\\WHITE8X8")
	tex:SetBlendMode("BLEND")
	tex:SetVertexColor(1, 1, 1, alpha)
end

-- One classic row: its hover and selection marks (made once per row, kept by the addon).
local function Row(button)
	if not Usable(button) then return end
	if Kind(button.highlight) == "Texture" and Once(button.highlight) then Wash(button.highlight, 0.08) end
	local sel = button.selectionHighlight
	if Kind(sel) == "Texture" and Once(sel) then
		sel:SetBlendMode("BLEND")
		ns.FillAccent(sel, 0.22, nil, KEY)
	end
end

-- The raid groups (and their member buttons): left out of the walk.
local function Skip(frame)
	local skip = {}
	local raid = Usable(frame.RaidFrame) and frame.RaidFrame
	if raid and Usable(raid.GroupsInset) then skip[raid.GroupsInset] = true end
	return skip
end

local INNER = { "BetterFriendlistSettingsFrame", "BetterFriendlistHelpFrame", "BetterFriendlistRaidToolsFrame" }

local function Inner(Kit, frame)
	local list = { frame.IgnoreListWindow }
	for _, name in ipairs(INNER) do list[#list + 1] = _G[name] end
	for _, f in ipairs(list) do
		if Usable(f) and Once(f) then Guard(Kit.Window, f) end
	end
end

local function Main(frame, Kit)
	if OwnLook() then return end
	Kit.Window(frame)
	Inner(Kit, frame)
	if not ns.Controls(KEY) then return end
	local again = ns.Walk(Kit, frame, { skip = Skip(frame), rows = false }, function(f, kit) Inner(kit, f) end, nil, KEY)
	-- The tabs' pages are shown by its own tab code: walked again as one shows.
	if again then
		for _, key in ipairs({ "ScrollFrame", "WhoFrame", "RaidFrame", "QuickJoinFrame", "RecentAlliesFrame",
			"RecruitAFriendFrame", "IgnoreListWindow" }) do
			if Usable(frame[key]) then ns.ScriptOnce(frame[key], "OnShow", again, KEY) end
		end
	end
	local get = _G.BFL and _G.BFL.GetModule
	local ok, list = false, nil
	if type(get) == "function" then ok, list = pcall(get, _G.BFL, "FriendsList") end
	if ok and type(list) == "table" and type(list.UpdateFriendButton) == "function" then
		-- (Its own module method, called for every row the list fills: FriendsList.lua:9848.)
		ns.HookOnce(list, "UpdateFriendButton", function(_, button) Row(button) end, KEY)
	end
end

local function Other(frame, Kit)
	if OwnLook() or not Once(frame) then return end
	if frame.GetBackdrop and frame:GetBackdrop() then
		ns.NoBackdrop(frame)
		ns.Shell(frame, { window = true }, KEY)
	else
		Kit.Window(frame)
	end
	if ns.Controls(KEY) then ns.Walk(Kit, frame, { rows = false }, nil, nil, KEY) end
end

local function Tip(tip, Kit)
	if OwnLook() or not Usable(tip) or tip:GetObjectType() ~= "GameTooltip" or not ns.ModuleOn("Tooltip") then return end
	if Kit and Kit.ShellOf and Kit.ShellOf(tip) then return end
	ns.SkinTip(tip)
end

local OTHERS = { "BetterSavedInstancesFrame", "BFLAppearanceOnboardingFrame", "BetterQuickJoinRoleSelectionFrame",
	"BFLInputDialog", "BetterFriendlistExportFrame", "BetterFriendlistImportFrame" }

ns.Pack(KEY, "BetterFriendlist", function()
	ns.Watch(KEY, "BetterFriendsFrame", Main)
	for _, name in ipairs(OTHERS) do ns.Watch(KEY, name, Other) end
	ns.Watch(KEY, "BFL_Tooltip", Tip)
end, { window = true, controls = true, startOff = true })

-- (For the tests.)
ns.BetterFriendlistParts = { OwnLook = OwnLook, Main = Main, Row = Row, Other = Other }
