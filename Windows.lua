-- The skin switches: what the options page's two grids list (Options.lua), and what the Blizzard
-- packs ask before they dress a window.
--   Addons: every addon target (ns.Target), its switch the target's own key, as it always was.
--     An addon that isn't installed gets a "Get Addon" link to its CurseForge page (LINKS below).
--   Blizzard: the game's windows this plugin dresses, one switch each ("blizz.<id>"), plus the
--     Blizzard target that already had a switch of its own (the settings window). Every window the Blizzard packs dress belongs to one id: by its
--     global name (frames below), or an id handed over by the pack itself. A name not listed here
--     falls under "misc".
-- A switch takes hold after a reload, as the addon switches always have.
local _, ns = ...
if not ns.ok then return end

local L = ns.L

-- CurseForge pages, by addon key (a link is only shown for an addon that isn't installed).
ns.LINKS = {
	["AllTheThings"] = "https://www.curseforge.com/wow/addons/all-the-things",
	["Altoholic"] = "https://www.curseforge.com/wow/addons/altoholic",
	["AtlasLootContinued"] = "https://www.curseforge.com/wow/addons/atlasloot-continued",
	["Auctionator"] = "https://www.curseforge.com/wow/addons/auctionator",
	["BetterFriendlist"] = "https://www.curseforge.com/wow/addons/betterfriendlist",
	["BugSack"] = "https://www.curseforge.com/wow/addons/bugsack",
	["CampingKit"] = "https://www.curseforge.com/wow/addons/camping-kit",
	["Curator"] = "https://www.curseforge.com/wow/addons/curator",
	["Details"] = "https://www.curseforge.com/wow/addons/details",
	["DialogueUI"] = "https://www.curseforge.com/wow/addons/dialogueui",
	["DoesItDie"] = "https://www.curseforge.com/wow/addons/does-it-die",
	["ForeverDungeonJournal"] = "https://www.curseforge.com/wow/addons/dungeonjournal",
	["ForeverFishing"] = "https://www.curseforge.com/wow/addons/forever-fishing",
	["ForeverLevelingBiS"] = "https://www.curseforge.com/wow/addons/forever-leveling-bis",
	["Guildy"] = "https://www.curseforge.com/wow/addons/guildy",
	["HighFidelityWorldMap"] = "https://www.curseforge.com/wow/addons/hfwm",
	["Journey"] = "https://www.curseforge.com/wow/addons/journey",
	["KeepOrToss"] = "https://www.curseforge.com/wow/addons/keep-or-toss-forever",
	["Kerzo Classic Quest Log"] = "https://www.curseforge.com/wow/addons/kerzo-classic-quest-log",
	["Kerzo Quest Expansion"] = "https://www.curseforge.com/wow/addons/kerzo-quest-expansion",
	["LayerSwap"] = "https://www.curseforge.com/wow/addons/layer",
	["Leatrix_Plus"] = "https://www.curseforge.com/wow/addons/leatrix-plus",
	["LFGForever"] = "https://www.curseforge.com/wow/addons/lfg-forever",
	["LootTriage"] = "https://www.curseforge.com/wow/addons/loot-triage",
	["OneForAll"] = "https://www.curseforge.com/wow/addons/oneforall-forever",
	["OpenMap"] = "https://www.curseforge.com/wow/addons/openmap",
	["OpenXP"] = "https://www.curseforge.com/wow/addons/openxp-free-leveling-guides-for-wow-forever",
	["Pawn"] = "https://www.curseforge.com/wow/addons/pawn",
	["Polestar"] = "https://www.curseforge.com/wow/addons/polestar-guides",
	["Questie"] = "https://www.curseforge.com/wow/addons/questie",
	["RareScanner"] = "https://www.curseforge.com/wow/addons/rarescanner",
	["RXPGuides"] = "https://www.curseforge.com/wow/addons/restedxp-guide",
	["ShortestPathForever"] = "https://www.curseforge.com/wow/addons/shortest-path-forever",
	["SimpleAddonManager"] = "https://www.curseforge.com/wow/addons/simple-addon-manager",
	["Spoken"] = "https://www.curseforge.com/wow/addons/spoken",
	["totalRP3"] = "https://www.curseforge.com/wow/addons/total-rp-3",
	["TrueshotLodge"] = "https://www.curseforge.com/wow/addons/trueshotlodge",
	["UnrealWorld"] = "https://www.curseforge.com/wow/addons/unrealworld",
	["WhatsTraining"] = "https://www.curseforge.com/wow/addons/whats-training",
}

-- The addons above with a retail release (their CurseForge files, 2026-12-27). On retail only these
-- are listed, and any other that is installed all the same.
local ON_RETAIL = {}
for _, key in ipairs({ "AllTheThings", "Altoholic", "Auctionator", "BetterFriendlist", "BugSack", "Details",
	"DialogueUI", "Kerzo Classic Quest Log", "Kerzo Quest Expansion", "Leatrix_Plus", "LootTriage", "OpenMap",
	"Pawn", "RareScanner", "RXPGuides", "SimpleAddonManager", "Spoken", "totalRP3" }) do
	ON_RETAIL[key] = true
end

-- Whether `key` belongs in this game's lists (the grids, Look and Feel, the status report).
function ns.Listed(key)
	if not ns.RETAIL then return true end
	if ns.IsGameTarget(key) then return false end
	if ON_RETAIL[key] then return true end
	for _, folder in ipairs(ns.Folders(key)) do
		if ns.AddonExists(folder) then return true end
	end
	return false
end

-- The game's windows: id, the label in the grid, the global names of the frames in it.
ns.BLIZZ = {
	{ id = "alerts", label = L["Alerts"], frames = { "EventToastManagerFrame", "VoiceChatPromptActivateChannel",
		"VoiceChatChannelActivatedNotification" } },
	{ id = "auction", label = L["Auctions"], frames = { "AuctionHouseFrame", "AuctionHouseMultisellProgressFrame" } },
	{ id = "bags", label = L["Bags"], frames = { "ContainerFrame1", "ContainerFrame2", "ContainerFrame3", "ContainerFrame4",
		"ContainerFrame5", "ContainerFrame6", "ContainerFrame7", "ContainerFrameCombinedBags" } },
	{ id = "bank", label = L["Bank"], frames = { "BankFrame", "BankCleanUpConfirmationPopup" } },
	{ id = "battlefieldmap", label = L["Battleground Map"], frames = { "BattlefieldMapFrame" } },
	{ id = "calendar", label = L["Calendar"], frames = { "CalendarFrame" } },
	{ id = "channels", label = L["Channels"], frames = { "ChannelFrame", "CreateChannelPopup" } },
	{ id = "character", label = L["Character"], frames = { "CharacterFrame", "GearManagerPopupFrame" } },
	{ id = "chatsettings", label = L["Chat Settings"], frames = { "ChatConfigFrame" } },
	{ id = "clickcasting", label = L["Click Casting"], frames = { "ClickBindingFrame" } },
	{ id = "collections", label = L["Collections"], frames = { "CollectionsJournal" } },
	{ id = "colorpicker", label = L["Color Picker"], frames = { "ColorPickerFrame", "OpacityFrame" } },
	{ id = "communities", label = L["Communities"], frames = { "CommunitiesSettingsDialog", "CommunitiesTicketManagerDialog",
		"CommunitiesAvatarPickerDialog" } },
	{ id = "cooldowns", label = L["Cooldown Manager"], frames = { "CooldownViewerSettings", "CooldownViewerSettingsEditAlert",
		"GroupBuffFilterEditVisualAlert" } },
	{ id = "damagemeter", label = L["Damage Meter"], frames = { "DamageMeter" } },
	{ id = "deathrecap", label = L["Death Recap"], frames = { "DeathRecapFrame", "GhostFrame" } },
	{ id = "dropdowns", label = L["Dropdown Menus"], frames = { "DropDownList1" } },
	{ id = "friends", label = L["Friends"], frames = { "SocialUIFrame", "FriendsFrame", "AddFriendFrame",
		"BattleNetInviteFrame", "FriendsFriendsFrame" } },
	{ key = "BlizzardSettings", label = L["Game Settings"] },
	{ id = "gmchat", label = L["Game Master Chat"], frames = { "GMChatFrame", "GMChatStatusFrame", "TicketStatusFrame" } },
	{ id = "gossip", label = L["Gossip"], frames = { "GossipFrame" } },
	{ id = "groupfinder", label = L["Group Finder"], frames = { "LFGInvitePopup", "QuickJoinRoleSelectionFrame",
		"QueueStatusFrame", "LFGBrowseSearchEntryTooltip", "RolePollPopup" } },
	{ id = "guild", label = L["Guild"], frames = { "GuildInviteFrame", "GuildRenameFrame", "GuildControlUI" } },
	{ id = "guildbank", label = L["Guild Bank"], frames = { "GuildBankFrame", "GuildBankPopupFrame" } },
	{ id = "help", label = L["Help"], frames = { "HelpFrame", "BrowserSettingsTooltip", "WowSurveyStatusFrame" } },
	{ id = "keybinds", label = L["Key Bindings"], frames = { "QuickKeybindFrame" } },
	{ id = "loot", label = L["Loot"], frames = { "MasterLooterFrame", "GroupLootHistoryFrame" } },
	{ id = "macros", label = L["Macros"], frames = { "MacroPopupFrame" } },
	{ id = "mail", label = L["Mail"], frames = { "MailFrame", "OpenMailFrame" } },
	{ id = "merchant", label = L["Vendor"], frames = { "MerchantFrame" } },
	{ id = "misc", label = L["Other Windows"], frames = { "AddonDialog", "BasicMessageDialog", "CoinPickupFrame",
		"ModelPreviewFrame", "MovePadFrame", "AutoCompleteBox", "IMECandidatesFrame", "InstanceAbandonPopup",
		"QuestSessionManager", "SubscriptionInterstitialFrame", "ExternalDefensivesFrame" } },
	{ id = "objectives", label = L["Objectives"], frames = { "ObjectiveTrackerFrame", "QuestTimerFrame" } },
	{ id = "professions", label = L["Professions"], frames = { "ProfessionsFrame" } },
	{ id = "pvp", label = L["Player vs. Player"], frames = { "PVPReadyDialog", "PVPRoleCheckPopup", "PVPFramePopup",
		"PVPReadyPopup", "PVPMatchScoreboard", "PVPMatchResults" } },
	{ id = "quest", label = L["Quests"], frames = { "QuestFrame", "QuestLogPopupDetailFrame" } },
	{ id = "raid", label = L["Raid"], frames = { "RaidInfoFrame", "RaidParentFrame" } },
	{ id = "readycheck", label = L["Ready Check"], frames = { "ReadyCheckFrame" } },
	{ id = "report", label = L["Reporting"], frames = { "ReportFrame", "ReportCheatingDialog",
		"BehavioralMessagingTray", "BehavioralMessagingDetails" } },
	{ id = "spellbook", label = L["Spells and Talents"], frames = { "PlayerSpellsFrame" } },
	{ id = "popups", label = L["Popups"], frames = { "StaticPopup1", "StaticPopup2", "StaticPopup3", "StaticPopup4" } },
	{ id = "widgets", label = L["Status Widgets"], frames = { "UIWidgetTopCenterContainerFrame",
		"UIWidgetBelowMinimapContainerFrame" } },
	{ id = "stopwatch", label = L["Stopwatch"], frames = { "StopwatchFrame" } },
	{ id = "trainer", label = L["Trainer"], frames = { "ClassTrainerFrame" } },
	{ id = "tutorials", label = L["Tutorials"], frames = { "TutorialFrame", "NamePlatesTutorial", "HelpPlateTooltip",
		"TutorialKeyboardMouseFrame_Frame", "TutorialMainFrame_Frame", "TutorialSingleKey_Frame",
		"TutorialDoubleKey_Frame", "TutorialWalk_Frame" } },
	{ id = "worldmap", label = L["World Map"], frames = { "WorldMapFrame" } },
}

-- Each entry's settings key; a frame's id.
local idOf = {}
for _, w in ipairs(ns.BLIZZ) do
	if w.id then
		w.key = "blizz." .. w.id
		for _, name in ipairs(w.frames) do idOf[name] = w.id end
	end
end

-- The id a Blizzard frame name belongs to ("misc" for one not listed).
function ns.BlizzIdOf(name)
	if type(name) ~= "string" then return "misc" end
	return idOf[name] or "misc"
end

-- Whether the game window `id` is to be dressed (its switch; on unless turned off).
function ns.BlizzOn(id)
	if ns.RETAIL then return false end
	return ns.Setting("blizz." .. (id or "misc")) ~= false
end

-- Before these switches there was one "Game windows" switch (key "Blizzard") for all of them. A
-- player who had it off gets every window's switch off once, and the old switch (no longer
-- shown) back on, so the windows' own switches decide from now on. The old switch is kept in each
-- Daylight UI profile, so it is that profile's mark too: off, the profile is still to be converted;
-- back on, it is done. (Another profile takes a reload, so each gets its login.) blizzSplit, account
-- wide, only says this ran once: SkinsGuide.lua takes it as the sign of an existing player.
ns.me.On("Login", function()
	local db = _G.DaylightAddonSkinsDB
	if type(db) ~= "table" then
		db = {}
		_G.DaylightAddonSkinsDB = db
	end
	db.blizzSplit = true
	local ok, old = pcall(ns.API.GetSetting, "DaylightAddonSkins", "Blizzard")
	if not ok or old ~= false then return end
	local DUI = _G.DaylightUI
	ns.Guard(function()
		for _, w in ipairs(ns.BLIZZ) do
			if w.id then DUI:Set("DaylightAddonSkins", w.key, false) end
		end
		DUI:Set("DaylightAddonSkins", "Blizzard", true)
	end)
end)
