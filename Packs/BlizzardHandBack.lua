-- Game windows, part four: the windows Daylight UI's own Window Skins dress, when they come up in
-- a fight. Those skins hold all their work until the fight is over (DaylightUI_Skins\Engine.lua,
-- Engine.Try and a window's pass, through DUI.AfterCombat), so a game window that first shows in a
-- fight stayed as the game draws it until then:
--   * a window Daylight UI hands back to the game as a fight starts (its own window stands in for
--     the game's out of combat: DaylightUI\Windows\Follow.lua, Follow.Unpark from
--     PLAYER_REGEN_DISABLED, which fires "GameWindowBack"): the spellbook and talents (with the
--     controller UI on), the Auction House, the profession window, inspect, mail, the group
--     finder, the social window and the rest;
--   * a window whose Blizzard addon loads in a fight (inspect, achievements, collections, the
--     trainer, professions, socketing, macros).
-- Such a window, really on screen in a fight and not dressed by Daylight UI yet, gets Daylight UI's
-- own window look through its Kit (DaylightUI.Skins.Kit): Kit.Window (the art faded, the window
-- shell, the title's font, the X), the art Daylight UI's skin hides for it, and the game's gold and
-- dark text in Daylight UI's inks. Textures, fonts and shells only: no control of the window is
-- dressed (Daylight UI's own pass does those once the fight is over), nothing of the window itself
-- is moved, sized or shown. Being Daylight UI's own Kit.Window, it's the same look, and Daylight
-- UI's pass later finds it done (Kit.Window dresses a window once) instead of drawing it twice.
-- Only while Daylight UI's Window Skins dress that window (its pack on in Daylight UI's Window
-- Skins) and this plugin's Game Windows are on. A window Daylight UI or DaylightMogul keeps out of
-- sight under its own is never touched.
--
-- Taint: post-hooks only (HookScript on the window's OnShow, the work itself a frame later, outside
-- the game's Show), no field of the game's written, nothing protected called.
local _, ns = ...
if not ns.ok then return end

local KEY = "Blizzard"
local Usable, Guard = ns.Usable, ns.Guard
local ipairs, pairs, type, pcall = ipairs, pairs, type, pcall

local function On() return ns.Enabled(KEY) end

local function Flag(name)
	local D = _G.DaylightUI
	return type(D) == "table" and D[name] == true
end

-- The art Daylight UI's skin hides on the spellbook and talents (DaylightUI_Skins\Packs\Game\
-- Spellbook.lua: its window's hide list), by the game's own keys.
local SPELLS_ART = {
	{ "SpellBookFrame", "BookBGLeft" }, { "SpellBookFrame", "BookBGRight" }, { "SpellBookFrame", "BookBGHalved" },
	{ "SpellBookFrame", "TopBar" }, { "SpellBookFrame", "BookCornerFlipbook" },
	{ "SpecFrame", "BlackBG" }, { "SpecFrame", "Background" },
	{ "TalentsFrame", "Background" }, { "TalentsFrame", "BackgroundBorder" },
	{ "TalentsFrame", "DividerHorizontalLeft" }, { "TalentsFrame", "DividerHorizontalRight" },
	{ "TalentsFrame", "DividerVerticalLeft" }, { "TalentsFrame", "DividerVerticalRight" },
}

-- The game's windows Daylight UI's Window Skins dress: its pack for each (the Window Skins
-- switch that has it), Kit.Window's options as Daylight UI gives them, art it hides, and windows
-- that belong to DaylightMogul when it's in use.
local WINDOWS = {
	PlayerSpellsFrame = { pack = "system", switch = "spellbook", art = SPELLS_ART },
	AuctionHouseFrame = { pack = "system", switch = "auction", mogul = "ahMogul" },
	ProfessionsFrame = { pack = "system", switch = "professions", mogul = "craftMogul" },
	ProfessionsBookFrame = { pack = "system", switch = "professionsbook" },
	InspectFrame = { pack = "system", switch = "inspect" },
	ItemSocketingFrame = { pack = "system", switch = "socketing" },
	MacroFrame = { pack = "system", switch = "macros", window = { quiet = true } },
	CharacterFrame = { pack = "system", switch = "character" },
	AchievementFrame = { pack = "collections", switch = "achievements" },
	CollectionsJournal = { pack = "collections", switch = "collections" },
	LegacySystemFrame = { pack = "collections", switch = "legacy" },
	ClassTrainerFrame = { pack = "npc", switch = "trainer", trainer = true },
	MailFrame = { pack = "social", switch = "mail" },
	OpenMailFrame = { pack = "social", switch = "mail" },
	LFGParentFrame = { pack = "social", switch = "groupfinder" },
	SocialUIFrame = { pack = "social", switch = "friends" },
}

local hooked = setmetatable({}, { __mode = "k" })   -- window -> its entry, OnShow hooked
local covered = setmetatable({}, { __mode = "k" })  -- window -> true: dressed here in a fight
local soon = setmetatable({}, { __mode = "k" })     -- window -> a look next frame is asked for

-- The Kit's parts this needs (Daylight UI 2.x).
local function KitReady(Kit)
	return type(Kit) == "table" and type(Kit.Window) == "function" and type(Kit.TopLineOf) == "function"
		and type(Kit.Hide) == "function" and type(Kit.InkGameText) == "function"
end

-- Really on screen as itself: shown under a shown parent, and neither it nor its parent faded to
-- nothing (Daylight UI and DaylightMogul park the windows they stand in for under a hidden frame,
-- or a see-through one).
local function Really(f)
	if not Usable(f) or not ns.SafeBool(f:IsVisible()) then return false end
	local own = ns.SafeNumber(f:GetAlpha())
	if own and own < 0.01 then return false end
	local p = f:GetParent()
	if Usable(p) and p ~= UIParent and p.GetEffectiveAlpha then
		local a = ns.SafeNumber(p:GetEffectiveAlpha())
		if a and a < 0.01 then return false end
	end
	return true
end

-- Daylight UI's NPC window lends the game's trainer back only for Beast Training; a class
-- trainer's window stays its (DaylightUI_Skins\Packs\NPC.lua, the trainer skin's skip).
local function TrainerOurs()
	local D = _G.DaylightUI
	local N = type(D) == "table" and D.Npc
	if type(N) ~= "table" then return false end
	if N.trainerLent then return true end
	local W = N.Window
	if not (type(W) == "table" and type(W.Covers) == "function") then return false end
	local ok, covers = pcall(W.Covers, "trainer")
	return ok and covers ~= true
end

local function Wanted(f, e)
	if not On() or not ns.DaylightDressesGame(e.pack, e.switch) then return false end
	if e.mogul and Flag(e.mogul) then return false end
	if e.trainer and not TrainerOurs() then return false end
	return Really(f)
end

-- The game's gold and dark words in Daylight UI's inks and the NineSlice art off, on the window
-- and the parts of it that show (what Daylight UI's walk does to every frame it passes).
local function Inks(Kit, frame, depth)
	if depth > 6 or not Usable(frame) then return end
	if depth > 0 and not ns.SafeBool(frame:IsShown()) then return end
	if Usable(frame.NineSlice) then Kit.Hide(frame.NineSlice) end
	Kit.InkGameText(frame)
	if frame.GetChildren then
		for _, c in ipairs({ frame:GetChildren() }) do Inks(Kit, c, depth + 1) end
	end
end

local function Dress(f)
	soon[f] = nil
	local Kit, e = ns.Kit, hooked[f]
	-- (Not hooked: a protected window that came in the fight. Its entry by its name.)
	if not e then
		local okN, name = pcall(f.GetName, f)
		e = okN and type(name) == "string" and WINDOWS[name] or nil
	end
	if not e or not InCombatLockdown() or not KitReady(Kit) then return end
	-- (Dressed by Daylight UI already, or by this a moment ago: its top line is there.)
	if Kit.TopLineOf(f) or not Wanted(f, e) then return end
	covered[f] = true
	Kit.Window(f, e.window)
	if e.art then
		for _, path in ipairs(e.art) do
			local part = f[path[1]]
			if Usable(part) then Kit.Hide(part[path[2]]) end
		end
	end
	Inks(Kit, f, 0)
end

-- (A frame later, outside the game's own Show.)
local function Later(f)
	if soon[f] or not InCombatLockdown() then return end
	soon[f] = true
	C_Timer.After(0, function() ns.RunFor(KEY, Dress, f) end)
end

local function Hook(f, e)
	if ns.RETAIL then return end   -- (never dressed there: Core.lua, ns.RETAIL)
	if hooked[f] or not Usable(f) or not f.HookScript then return end
	-- (A protected window can't be hooked in a fight: Frame:HookScript is blocked there. HookAll
	-- asks again as the fight ends.)
	if ns.Locked(f) then return end
	hooked[f] = e
	f:HookScript("OnShow", Later)
end

local function HookAll()
	if ns.RETAIL then return end   -- (never dressed there: Core.lua, ns.RETAIL)
	for name, e in pairs(WINDOWS) do
		local f = _G[name]
		if type(f) == "table" and not hooked[f] then Hook(f, e) end
	end
end

-- Whether the window was dressed here in a fight (for /skins status and tests).
function ns.CombatCovered(f) return covered[f] == true end

-- At login (the always-loaded windows), and as each Blizzard addon loads (a fight too: that's when
-- it matters). A window that's on screen as its addon loads in a fight is looked at at once.
local loads = CreateFrame("Frame")
loads:RegisterEvent("PLAYER_LOGIN")
loads:RegisterEvent("ADDON_LOADED")
loads:RegisterEvent("PLAYER_REGEN_ENABLED")
loads:SetScript("OnEvent", function(_, event, name)
	if event == "ADDON_LOADED" and (type(name) ~= "string" or string.sub(name, 1, 9) ~= "Blizzard_") then return end
	-- (Windows that came in a fight, protected and so not hooked then: hooked now.)
	HookAll()
	if event ~= "PLAYER_REGEN_ENABLED" and InCombatLockdown() then
		-- (Every window of the list on screen, hooked or not: one loaded in a fight can't be hooked.)
		for wname in pairs(WINDOWS) do
			local f = _G[wname]
			if Usable(f) and ns.SafeBool(f:IsShown()) then Later(f) end
		end
	end
end)

-- Daylight UI's word that it gave a window back (internal, so looked for and called guarded).
-- Given back as a fight starts, a window is still closed then: its OnShow brings it here. One
-- already open (and any window of the list not hooked yet) is looked at now.
do
	local D = _G.DaylightUI
	if type(D) == "table" and type(D.On) == "function" then
		pcall(D.On, "GameWindowBack", function(_, _, g)
			if type(g) ~= "table" or (g.IsForbidden and g:IsForbidden()) then return end
			local name = g.GetName and g:GetName()
			local e = type(name) == "string" and WINDOWS[name]
			if not e then return end
			if not hooked[g] then Hook(g, e) end
			-- (Looked at now whether or not it could be hooked: a protected one can't be in a fight.)
			Later(g)
		end)
	end
end

ns.me.On("Login", function() Guard(HookAll) end)
