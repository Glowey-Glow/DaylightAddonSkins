-- luacheck: ignore 111 112 113 (the stand-in's globals, set and read here)
-- The game's own signals in place of hooks on the game's functions (owner, 2026-12-08). Each part
-- runs the real lines of a file (cut out between two markers both the old and the new code have)
-- on stand-ins that record every hooksecurefunc / ns.HookOnce, then plays the game's signal and
-- checks the dressing still runs:
--   Core.lua            ShowUIPanel             -> EventRegistry "UIParentPanelManager.ShowUIPanel"
--   Core.lua            map:RefreshOverlayFrames -> EventRegistry "MapCanvas.MapSet" (+ OnShow)
--   BlizzardExtras.lua  StaticPopup_Show        -> PopupEventManager "PopupOpened"
--   BlizzardCharacter   ToggleCharacter         -> each CHARACTERFRAME_SUBFRAMES page's OnShow
--   BlizzardCharacter   preview:UpdateResultsDisplay -> the preview's OnShow + its search box
--   Blizzard.lua        ToggleDropDownMenu      -> EventRegistry "UIDropDownMenu.Show"
--   Blizzard.lua        ChatConfig_Create*      -> category panels' OnShow + channel events
--   BlizzardFallbacks   QuestInfoItem_OnClick   -> each reward button's OnClick
-- Every part fails on the old code: the old hook is recorded (and the new signal isn't heard).
local out, fails, checks = {}, {}, 0
local function check(tag, ok, detail)
	checks = checks + 1
	out[#out + 1] = (ok and "ok   " or "FAIL ") .. tag .. (detail and ("  [" .. tostring(detail) .. "]") or "")
	if not ok then fails[#fails + 1] = tag end
end

local ROOT = rawget(_G, "ADDON_ROOT") or "."
local function Read(rel)
	local f = assert(io.open(ROOT .. "/" .. rel, "rb"))
	local s = f:read("*a")
	f:close()
	return (s:gsub("\r\n", "\n"))
end
-- The text from `first` (kept) up to `last` (left out), plus `tail` (a return of a local).
local function Cut(rel, first, last, tail)
	local src = Read(rel)
	local a = src:find(first, 1, true)
	local b = a and src:find(last, a + #first, true)
	check(rel .. ": cut " .. first:sub(1, 30), a ~= nil and b ~= nil)
	if not (a and b) then return nil end
	return src:sub(a, b - 1) .. (tail or "")
end

-- Stand-ins -------------------------------------------------------------------------------------
local HOOKED
local function Hooks() HOOKED = {} end
local function Hooked(name)
	for _, h in ipairs(HOOKED) do if h[2] == name then return true end end
	return false
end

local function Registry()
	local r = { cb = {} }
	function r.RegisterCallback(self, e, fn, owner)
		owner = owner or {}
		self.cb[e] = self.cb[e] or {}
		self.cb[e][owner] = fn
		return owner
	end
	function r.TriggerEvent(self, e, ...)
		for o, fn in pairs(self.cb[e] or {}) do fn(o, ...) end
	end
	function r.Heard(self, e) return next(self.cb[e] or {}) ~= nil end
	return r
end

local function Frame(kind)
	local f = { scripts = {}, shown = false, kind = kind or "Frame", events = {} }
	function f.GetObjectType(self) return self.kind end
	function f.HookScript(self, s, fn) self.scripts[s] = self.scripts[s] or {} table.insert(self.scripts[s], fn) end
	function f.SetScript(self, s, fn) self.scripts[s] = { fn } end
	function f.HasScript() return true end
	function f.IsProtected() return false end
	function f.Fire(self, s, ...) for _, fn in ipairs(self.scripts[s] or {}) do fn(self, ...) end end
	function f.Show(self) if not self.shown then self.shown = true self:Fire("OnShow") end end
	function f.Hide(self) if self.shown then self.shown = false self:Fire("OnHide") end end
	function f.IsShown(self) return self.shown end
	function f.IsVisible(self) return self.shown end
	function f.RegisterEvent(self, e) self.events[e] = true end
	function f.CreateTexture() return Frame("Texture") end
	function f.SetAllPoints() end
	f.RefreshOverlayFrames = function() end
	return f
end

local function Usable(x) return type(x) == "table" and type(x.GetObjectType) == "function" end

-- A fresh environment for one cut: the stand-ins given, the rest from the real globals.
local function Env(vars)
	local env = setmetatable(vars, { __index = _G })
	env._G = env
	env.hooksecurefunc = env.hooksecurefunc or function(a, b) HOOKED[#HOOKED + 1] = { a, type(a) == "string" and a or b } end
	return env
end
local function NS(extra)
	local ns = {
		HookOnce = function(obj, method) HOOKED[#HOOKED + 1] = { obj or "global", method } return true end,
		ScriptOnce = function(frame, script, fn) frame:HookScript(script, fn) return true end,
		RunFor = function(_, fn, ...) return fn(...) end,
		Queue = function(_, fn) fn() end,
		Kit = {},
		Enabled = function() return true end,
	}
	for k, v in pairs(extra or {}) do ns[k] = v end
	return ns
end
local function Run(code, env, name)
	if not code then return nil end
	local fn, err = loadstring(code, "@" .. name)
	check(name .. " compiles", fn ~= nil, err)
	if not fn then return nil end
	setfenv(fn, env)
	local ok, got = pcall(fn)
	check(name .. " runs", ok, not ok and got or nil)
	return ok and got or nil
end
local function Guard(fn, ...) return fn(...) end

-- 1. Core.lua: a window the game's panel manager opens ---------------------------------------------
do
	Hooks()
	local reg, bursts = Registry(), 0
	local env = Env({ EventRegistry = reg, ShowUIPanel = function() end, triggers = {}, Burst = function() bursts = bursts + 1 end })
	Run(Cut("Core.lua", "-- A window the game's panel manager opens", "-- A frame made:"), env, "Core.lua(ShowUIPanel)")
	check("Core: no hook on the game's ShowUIPanel", not Hooked("ShowUIPanel"))
	check("Core: listens to \"UIParentPanelManager.ShowUIPanel\"", reg:Heard("UIParentPanelManager.ShowUIPanel"))
	reg:TriggerEvent("UIParentPanelManager.ShowUIPanel", Frame())
	check("Core: a panel shown starts the looks", bursts == 1, bursts)
end

-- 2. Core.lua: the map's corner rings -------------------------------------------------------------
do
	Hooks()
	local reg, rings = Registry(), 0
	local map = Frame()
	local ns = NS({ MapRings = function() rings = rings + 1 end })
	local env = Env({ EventRegistry = reg, WorldMapFrame = map, ns = ns, Guard = Guard, Usable = Usable })
	Run(Cut("Core.lua", "local ringKeys = {}", "local function IsPanelButton"), env, "Core.lua(rings)")
	if type(ns.FollowMapRings) == "function" then ns.FollowMapRings("TestPack") end
	check("Core rings: no hook on WorldMapFrame:RefreshOverlayFrames", not Hooked("RefreshOverlayFrames"))
	check("Core rings: listens to \"MapCanvas.MapSet\"", reg:Heard("MapCanvas.MapSet"))
	map:Show()
	check("Core rings: the map's showing looks the corner over", rings == 1, rings)
	reg:TriggerEvent("MapCanvas.MapSet", 1453)
	check("Core rings: a map change looks the corner over", rings == 2, rings)
end

-- 3. BlizzardExtras.lua: the game's popups --------------------------------------------------------
do
	Hooks()
	local pem, texts = Registry(), {}
	local up, down = Frame(), Frame()
	up:Show()
	local env = Env({ PopupEventManager = pem, StaticPopup_Show = function() end, Entry = function() end,
		DaylightPack = function() return true end, PopupExtras = function() end, popups = { up, down },
		Guard = Guard, PopupText = function(_, f) texts[#texts + 1] = f end, On = function() return true end,
		ns = NS(), KEY = "Blizzard" })
	Run(Cut("Packs/BlizzardExtras.lua", 'for i = 1, 4 do\n\tEntry("StaticPopup"', "-- The item's quality"), env, "BlizzardExtras.lua(popups)")
	check("Popups: no hook on the game's StaticPopup_Show", not Hooked("StaticPopup_Show"))
	check("Popups: listens to PopupEventManager \"PopupOpened\"", pem:Heard("PopupOpened"))
	pem:TriggerEvent("PopupOpened", up)
	check("Popups: the shown box's words dressed (only it)", #texts == 1 and texts[1] == up, #texts)
end

-- 4. BlizzardCharacter.lua: the character window's pages ------------------------------------------
do
	Hooks()
	local reg, soon = Registry(), 0
	local pages = { "PaperDollFrame", "ReputationFrame", "TokenFrame", "PVPRankFrame", "SkillsFrame", "StatisticsFrame" }
	local env = Env({ EventRegistry = reg, CharacterFrame = Frame(), CHARACTERFRAME_SUBFRAMES = pages,
		ToggleCharacter = function() end, Usable = Usable, On = function() return true end,
		CharacterSoon = function() soon = soon + 1 end, CharacterOnScreen = function() return false end,
		ns = NS(), KEY = "Blizzard" })
	for _, n in ipairs(pages) do env[n] = Frame() end
	local start = Run(Cut("Packs/BlizzardCharacter.lua", "local charOwner = {}", "-- The currency transfer window",
		"\nreturn CharacterStart"), env, "BlizzardCharacter.lua(CharacterStart)")
	if type(start) == "function" then start() end
	check("Character: no hook on the game's ToggleCharacter", not Hooked("ToggleCharacter"))
	reg:TriggerEvent("CharacterFrame.Show")
	check("Character: the window's showing dresses it", soon == 1, soon)
	env.ReputationFrame:Show()   -- (a page picked with the window open: ShowSubFrame)
	check("Character: a page shown dresses it again", soon == 2, soon)
	env.SkillsFrame:Show()
	check("Character: every page of CHARACTERFRAME_SUBFRAMES followed", soon == 3, soon)
end

-- 5. BlizzardCharacter.lua: the spell search preview ----------------------------------------------
do
	Hooks()
	local rows = 0
	local env = Env({ Usable = Usable, dressed = {}, QUIET = {}, SpellsOn = function() return true end,
		Guard = Guard, PreviewRows = function() rows = rows + 1 end, ns = NS({ Kit = {} }), KEY = "Blizzard" })
	local Kit = { Strip = function() end, Shell = function() end }
	local preview = Run(Cut("Packs/BlizzardCharacter.lua", "local function SearchPreview(", "-- The spellbook's page contents",
		"\nreturn SearchPreview"), env, "BlizzardCharacter.lua(SearchPreview)")
	local c, box = Frame(), Frame("EditBox")
	c.UpdateResultsDisplay = function() end
	if type(preview) == "function" then preview(Kit, c, box) end
	local first = rows
	check("Preview: no hook on the preview's UpdateResultsDisplay", not Hooked("UpdateResultsDisplay"))
	box:Fire("OnTextChanged")
	check("Preview: typing in its search box looks the rows over", rows == first + 1, rows - first)
	box:Fire("OnEditFocusGained")
	check("Preview: the box taking focus looks the rows over", rows == first + 2, rows - first)
	c:Show()
	check("Preview: the preview's showing looks the rows over", rows == first + 3, rows - first)
end

-- 6. Blizzard.lua: the old dropdown menus ---------------------------------------------------------
do
	Hooks()
	local reg, opened = Registry(), {}
	local entries = {}
	local list = Frame("Button")
	local env = Env({ EventRegistry = reg, Entry = function(name, fn) entries[name] = fn end,
		EachList = function() end, MenuList = function() end, lists = { [list] = true }, Usable = Usable,
		On = function() return true end, Guard = Guard, Opened = function(l) opened[#opened + 1] = l end,
		Controls = function() return true end, ShownMarks = function() end,
		ToggleDropDownMenu = function() end, UIDropDownMenu_CreateFrames = function() end,
		UIDropDownMenu_Refresh = function() end, UIDropDownMenu_RefreshAll = function() end,
		DropDownList1 = list, ns = NS(), KEY = "Blizzard" })
	Run(Cut("Packs/Blizzard.lua", 'Entry("DropDownList1"', "-- Queue status and ticket status"), env, "Blizzard.lua(DropDownList1)")
	if entries.DropDownList1 then entries.DropDownList1(list, {}) end
	check("Menus: no hook on the game's ToggleDropDownMenu", not Hooked("ToggleDropDownMenu"))
	check("Menus: listens to \"UIDropDownMenu.Show\"", reg:Heard("UIDropDownMenu.Show"))
	list:Show()
	reg:TriggerEvent("UIDropDownMenu.Show", list)
	check("Menus: a list opened is set under its shell", opened[1] == list, #opened)
end

-- 7. Blizzard.lua: the chat settings' boxes -------------------------------------------------------
do
	Hooks()
	local entries, walks = {}, 0
	local made = {}
	local cats = { "ChatConfigChatSettings", "ChatConfigCombatSettings", "ChatConfigChannelSettings", "ChatConfigOtherSettings",
		"ChatConfigTextToSpeechSettings", "ChatConfigTextToSpeechMessageSettingsScroll", "ChatConfigTextToSpeechChannelSettings" }
	local f = Frame()
	local env = Env({ Entry = function(name, fn) entries[name] = fn end, DialogArt = function() end,
		CategoryRow = function() end, On = function() return true end, Controls = function() return true end,
		Usable = Usable, CombatTabs = function() end, ChatWindowTabs = function() end, PaintTabs = function() end,
		combatTabs = {}, windowTabs = {}, windowTabSet = {}, CombatTabPicked = function() end,
		WindowTabPicked = function() end, ChatBox = function() end, Kind = function() return nil end,
		IsTexture = function() return false end, Guard = Guard, CHAT_CONFIG_CATEGORIES = cats,
		Walk = function() return function() walks = walks + 1 end end,
		CreateFrame = function() local x = Frame() made[#made + 1] = x return x end,
		ChatConfig_CreateCheckboxes = function() end, ChatConfig_CreateColorSwatches = function() end,
		ChatConfig_CreateTieredCheckboxes = function() end, ChatConfig_UpdateCombatTabs = function() end,
		FCFTab_UpdateColors = function() end, ns = NS(), KEY = "Blizzard" })
	for _, n in ipairs(cats) do env[n] = Frame() end
	Run(Cut("Packs/Blizzard.lua", 'Entry("ChatConfigFrame"', "-- Channels ----"), env, "Blizzard.lua(ChatConfigFrame)")
	if entries.ChatConfigFrame then entries.ChatConfigFrame(f, { Window = function() end }) end
	for _, fn in ipairs({ "ChatConfig_CreateCheckboxes", "ChatConfig_CreateColorSwatches", "ChatConfig_CreateTieredCheckboxes" }) do
		check("Chat settings: no hook on the game's " .. fn, not Hooked(fn))
	end
	f:Show()
	local before = walks
	env.ChatConfigChannelSettings:Show()
	check("Chat settings: the channel list's panel shown walks it", walks == before + 1, walks - before)
	env.ChatConfigTextToSpeechChannelSettings:Show()
	check("Chat settings: the speech channel list's panel shown walks it", walks == before + 2, walks - before)
	local events
	for _, x in ipairs(made) do if x.events.CHAT_REGIONAL_STATUS_CHANGED then events = x end end
	check("Chat settings: channel changes heard (CHANNEL_UI_UPDATE, CHAT_REGIONAL_STATUS_CHANGED)",
		events and events.events.CHANNEL_UI_UPDATE)
	if events then events:Fire("OnEvent", "CHAT_REGIONAL_STATUS_CHANGED") end
	check("Chat settings: a channel change with the window up walks it", walks == before + 3, walks - before)
	f:Hide()
	if events then events:Fire("OnEvent", "CHANNEL_UI_UPDATE") end
	check("Chat settings: not with the window closed", walks == before + 3, walks - before)
end

-- 8. BlizzardFallbacks.lua: a quest reward picked -------------------------------------------------
do
	Hooks()
	local refills = {}
	local qf = Frame()
	local env = Env({ Usable = Usable, picks = {}, QuestFrame = qf, PaintPicks = function() end,
		Refill = function(f, fn) refills[#refills + 1] = { f, fn } end, ns = NS(), KEY = "Blizzard" })
	local reward = Run(Cut("Packs/BlizzardFallbacks.lua", "local function RewardButton", "local function QuestText",
		"\nreturn RewardButton"), env, "BlizzardFallbacks.lua(RewardButton)")
	local b = Frame("Button")
	if type(reward) == "function" then reward({ Item = function() end }, b) end
	b:Fire("OnClick", "LeftButton")
	check("Rewards: a reward clicked repaints the picks", refills[1] and refills[1][1] == qf and refills[1][2] == env.PaintPicks, #refills)
	local src = Read("Packs/BlizzardFallbacks.lua")
	check("Rewards: no hook on the game's QuestInfoItem_OnClick", not src:find('"QuestInfoItem_OnClick"', 1, true))
end

-- 9. Guildy.lua: the game's guild window ------------------------------------------------------------
do
	Hooks()
	local packs, watched, looks = {}, {}, 0
	local host = Frame()
	local ns = NS({ Pack = function(_, _, fn) packs[#packs + 1] = fn end,
		Watch = function(_, name) watched[name] = true end,
		WatchNow = function() looks = looks + 1 end,
		OnLoad = function(_, fn) fn() end,
		me = { On = function() end } })
	local env = Env({ ns = ns, KEY = "Guildy", CommunitiesFrame = host, Usable = Usable, On = function() return true end,
		Guard = Guard, Clear = function() end, Embedded = function() return true end,
		SafeBool = function(v) return v end, SafeNumber = function(v) return v end,
		C_Timer = { After = function() end }, ToggleGuildFrame = function() end, ToggleCommunitiesFrame = function() end,
		SlashCmdList = { GUILDY = function() end }, RepaintSoon = function() end })
	Run(Cut("Packs/Guildy.lua", 'ns.Pack(KEY, "Guildy", function(K)', "\nend, CAPS)", "\nend, CAPS)"), env, "Guildy.lua(Pack)")
	if packs[1] then packs[1]({}) end
	check("Guildy: no hook on the game's ToggleGuildFrame", not Hooked("ToggleGuildFrame"))
	check("Guildy: no hook on the game's ToggleCommunitiesFrame", not Hooked("ToggleCommunitiesFrame"))
	check("Guildy: GuildyFrame watched by name (found as it's made)", watched.GuildyFrame == true)
	host:Show()
	check("Guildy: the game's guild window showing starts the looks", looks == 1, looks)
	host:Hide()
	host:Show()
	check("Guildy: and on every opening", looks == 2, looks)
end

-- Every event and callback name used, in the client's own Interface (the local export, when here).
local EXPORT = "E:/daylight/gamedata/1.60.1.71309/interface/addons/"
local function Has(rel, text)
	local f = io.open(EXPORT .. rel, "rb")
	if not f then return nil end
	local s = f:read("*a")
	f:close()
	return s:find(text, 1, true) ~= nil
end
local NAMES = {
	{ "blizzard_uiparentpanelmanager/shared/uiparentpanelmanager.lua", 'TriggerEvent("UIParentPanelManager.ShowUIPanel"' },
	{ "blizzard_mapcanvas/mapcanvas_scrollcontainermixin.lua", 'TriggerEvent("MapCanvas.MapSet"' },
	{ "blizzard_staticpopup/staticpopup.lua", 'PopupEventManager:TriggerEvent("PopupOpened"' },
	{ "blizzard_uipanels_game/camelot/characterframe.lua", 'TriggerEvent("CharacterFrame.Show")' },
	{ "blizzard_uipanels_game/camelot/characterframeconstants.lua", "CHARACTERFRAME_SUBFRAMES = {" },
	{ "blizzard_sharedxml/mainline/uidropdownmenu.lua", 'TriggerEvent("UIDropDownMenu.Show"' },
	{ "blizzard_chatframe/mainline/chatconfigframe.lua", "CHAT_CONFIG_CATEGORIES = {" },
	{ "blizzard_chatframe/mainline/chatconfigframe.lua", 'event == "CHAT_REGIONAL_STATUS_CHANGED"' },
	{ "blizzard_spellsearch/blizzard_spellsearchtemplates.lua", "function SpellSearchBoxMixin:OnTextChanged()" },
	{ "blizzard_uipanels_game/mainline/questinfo.lua", "function QuestInfoRewardItemMixin:OnClick(button)" },
}
local seen = 0
for _, n in ipairs(NAMES) do
	local got = Has(n[1], n[2])
	if got ~= nil then
		seen = seen + 1
		check("client export: " .. n[2], got)
	end
end
if seen == 0 then out[#out + 1] = "skip client export checks (no export on this machine)" end

out[#out + 1] = (#fails == 0 and "PASS: " or "FAIL: ") .. checks .. " checks, " .. #fails .. " failed"
return table.concat(out, "\n")
