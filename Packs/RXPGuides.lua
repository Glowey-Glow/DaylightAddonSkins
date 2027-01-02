-- RestedXP Guides: its guide window docked to the quest tracker, a choice on its page (Guide):
--   * Off: the guide stays where you put it (the default).
--   * Under Tracker: the guide hangs under the quest list, as wide as it (as wide as the minimap's
--     panel, flush with its outer edges, when the tracker hangs under the minimap), and follows it as
--     the list grows, shrinks or is moved. When the list is too tall to leave room under it, the guide
--     goes back to its own spot until there is room again.
--   * Replace Tracker: the guide takes the tracker's place (its top edge and width; with Daylight
--     UI's box round the list, the box's outline, its top included) and the tracker
--     is put away, with its quest item column; set back to Off, the tracker comes back.
-- The tracker is Daylight UI's (DaylightUI.API GetFrame "questtracker"), else the game's
-- (ObjectiveTrackerFrame). The guide is RestedXP's new window (its "V2" interface, a beta setting:
-- addon.v2:GetGuideWindowAnchorFrame) when that's on, else its classic one (RXPFrame).
-- Docked, the window is RestedXP's own or, by a second choice, Glowey's Docker: a window of ours in
-- the tracker's look, drawn from RestedXP's steps (Packs/RXPDocker.lua). RestedXP's classic window
-- is then parked past the screen's edge, still on: hidden, it would stop its guide.
--
-- How: the guide is anchored to the tracker's frames by two points (its top corners), so it moves
-- and sizes with them by itself: nothing is watched over time. It is laid out again only when
-- something says it changed: this setting, the tracker's list or the guide changing size, showing
-- or hiding, RestedXP loading a position or its guide window, the UI scale, leaving combat. Where
-- the tracker is narrower than the guide's narrowest, the guide is scaled down to fit (down to 40% of
-- its own scale, enough for Daylight UI's smallest minimap: so it widens and narrows with the minimap,
-- which the tracker matches). Wider, it stretches to the tracker's width at its own scale.
-- RestedXP saves its windows' spots and sizes (addon.settings:SaveFramePositions, on logout and
-- after a drag). While the guide is docked, the spot, width and scale it had before are written
-- back over what that saved, so turning this off (or taking Addon Skins out) leaves it where you
-- had it. A drag of the docked guide puts it back on the tracker.
-- Only RestedXP's public objects are read (its AceAddon, its settings, its windows); none of its
-- code or art is copied. Daylight UI's tracker is read through its API's GetFrame and its two named
-- frames (DaylightUIQuestTracker, DaylightUIQuestItems); nothing of it is changed but whether its
-- parts are shown, out of combat (its item buttons are secure). Put away (Replace Tracker), its
-- holder stays shown where it is, as Daylight UI 2.5.6's watchdog checks: only what's inside it
-- goes (Stash below).
local _, ns = ...
if not ns.ok then return end
local L = ns.L

local KEY = "RXPGuides"
local PATH = "look." .. KEY .. ".dock"
local FADE_PATH = "look." .. KEY .. ".fade"
local WINDOW_PATH = "look." .. KEY .. ".window"
local GAP = 6              -- between the tracker's list and the guide
-- Of the guide's own scale, the smallest it's shrunk to fit. Low enough that the guide fits the
-- narrowest minimap Daylight UI allows (its Minimap Size slider starts at 120 px, the tracker matching
-- it; the guide's narrowest layout is 265 px, 220 for the classic window): it narrows with the
-- minimap all the way down instead of leaving the dock.
local MIN_SCALE = 0.4

ns.Target(KEY, "RestedXP Guides", { defaults = { dock = "off", window = "rxp", fade = true } })

-- The dock's setting, on the Guide Docks page in a section of its own (Options.lua), shown while
-- RestedXP Guides is loaded: a setting of what the guide does, not of its look, so not buried in
-- Look and Feel.
function ns.RXPGroup()
	-- (Daylight UI hides a card whose rows are all hidden; a group's own hidden isn't read.)
	return { label = L["RestedXP Guides"],
		items = {
			{ type = "dropdown", key = PATH, label = L["Guide Window"],
			  hidden = function()
				local A = C_AddOns
				return not (A and A.IsAddOnLoaded and A.IsAddOnLoaded("RXPGuides"))
			  end,
			  values = { off = L["Off"], under = L["Under Tracker"], replace = L["Replace Tracker"] },
			  order = { "off", "under", "replace" },
			  desc = string.format(L["%s: same width as the quest tracker. %s: tracker hidden. Off: stays where placed."], ns.Pop(L["Under Tracker"]), ns.Pop(L["Replace Tracker"]))
				.. " " .. string.format(L["Needs RestedXP Guides switched on in %s."], ns.Pop(L["All Windows"])) },
			{ type = "dropdown", key = WINDOW_PATH, label = L["Docked Window"],
			  hidden = function()
				local A = C_AddOns
				return not (A and A.IsAddOnLoaded and A.IsAddOnLoaded("RXPGuides"))
			  end,
			  values = { rxp = "RestedXP", docker = "Glowey's Docker" },
			  order = { "rxp", "docker" },
			  desc = string.format(L["%s: the guide redrawn like the quest tracker, at its text size. Needs RestedXP's classic window."], ns.Pop("Glowey's Docker")) },
			{ type = "toggle", key = FADE_PATH, label = L["Fade with the Quest Tracker"],
			  hidden = function()
				local A = C_AddOns
				return not (A and A.IsAddOnLoaded and A.IsAddOnLoaded("RXPGuides"))
			  end,
			  desc = L["RestedXP's guide and current-step panel fade with Daylight UI's quest tracker, docked or not."] },
		} }
end

local API = ns.API

-- ---------------------------------------------------------------------------------------------
-- The guide and the tracker
-- ---------------------------------------------------------------------------------------------

local function RXP()
	local ace = _G.LibStub and _G.LibStub("AceAddon-3.0", true)
	local ok, rxp = pcall(function() return ace and ace:GetAddon("RXPGuides", true) end)
	return ok and type(rxp) == "table" and rxp or nil
end

local function Mode()
	if not ns.Enabled(KEY) then return "off" end
	local v = ns.Setting(PATH)
	if v == "under" or v == "replace" then return v end
	return "off"
end

-- The guide's frame and the name RestedXP saves it under, or nil (hidden in its settings, or not
-- made yet).
local function Guide(rxp)
	local v2 = rxp.v2
	if type(v2) == "table" and type(v2.IsEnabled) == "function" and v2:IsEnabled() then
		local f = type(v2.GetGuideWindowAnchorFrame) == "function" and v2:GetGuideWindowAnchorFrame()
		if ns.Usable(f) then return f, "RXPV2GuideWindow", _G.RXPV2GuideWindow end
		return nil
	end
	local f = rxp.RXPFrame or _G.RXPFrame
	if ns.Usable(f) then return f, "RXPFrame" end
end

-- The narrowest the guide is laid out at.
local function MinWidth(name, window)
	if name == "RXPV2GuideWindow" and type(window) == "table" and type(window.GetMinimumWidth) == "function" then
		local ok, w = pcall(window.GetMinimumWidth, window)
		w = ok and ns.SafeNumber(w)
		if w and w > 0 then return w end
		return 265
	end
	return 220
end

-- RestedXP's current-step panel ("Step 1": the step you're on), pinned by RestedXP just above the
-- guide window (or just below it, with its Anchor set to the bottom), and which side, or nil while
-- it isn't showing. The dock leaves room for it so it doesn't sit over the minimap or the list.
local function Steps(rxp)
	local f
	local v2 = rxp.v2
	if type(v2) == "table" and type(v2.IsEnabled) == "function" and v2:IsEnabled() then
		local me = type(rxp.player) == "table" and rxp.player.name
		local mine = me and type(v2.state) == "table" and type(v2.state.player) == "table" and v2.state.player[me]
		local w = type(mine) == "table" and mine.activeStepFrame
		f = type(w) == "table" and w.frame
	else
		f = type(rxp.RXPFrame) == "table" and rxp.RXPFrame.CurrentStepFrame
	end
	if not (ns.Usable(f) and ns.SafeBool(f:IsShown())) then return nil end
	local profile = type(rxp.settings) == "table" and rxp.settings.profile
	local below = type(profile) == "table" and profile.anchorOrientation == "bottom"
	return f, below
end

-- The tracker: { holder (the frame put away), items (its item column, or nil), list (the frame
-- whose bottom the guide hangs from), top (whose top edge it takes the place of), box (Daylight
-- UI's box round the list, when shown: its border is drawn inside the box's own edges,
-- DaylightUI_Quests/Tracker.lua FitBox), own (Daylight UI's) }, or nil.
-- keptAway: the asking dock has the tracker put away itself (Replace Tracker), or only wants its
-- frames to watch. Otherwise a holder Daylight UI hid itself (its tracker turned off for Questie's,
-- put away in an instance by its Hide in Instances) is nothing to dock to: the guide goes back to
-- its own spot rather than hang from a frame that isn't there.
local Kids
local function Tracker(keptAway)
	local ok, holder = pcall(API.GetFrame, "questtracker")
	if ok and ns.Usable(holder) then
		if not keptAway and not ns.SafeBool(holder:IsShown(), true) then return nil end
		local list, view, up, boxed
		local kids = Kids(holder)
		for _, kid in ipairs(kids) do
			if kid:IsObjectType("ScrollFrame") then
				view, list = kid, kid
				-- (Growing up from the holder's bottom: the holder's bottom is the list's.)
				up = ns.SafeString(kid:GetPoint(1)) == "BOTTOMRIGHT"
				-- Its box, when shown, is hung round the list by two corners, TOPLEFT first (the filter
				-- buttons hang from the list's corner too, by one, and are no box).
				for _, box in ipairs(kids) do
					local points = box ~= kid and ns.SafeBool(box:IsShown()) and ns.SafePoints(box)
					if points and #points >= 2 then
						-- (Its top-left on the list's top-left: Daylight UI's thin scroll bar hangs by two
						-- corners too, but its top-left on the list's top-right, 4 px wide, unseen.)
						local p, rel, rp = points[1][1], points[1][2], points[1][3]
						if p == "TOPLEFT" and rel == view and rp == "TOPLEFT" then
							boxed = box
							break
						end
					end
				end
				break
			end
		end
		-- (The holder is a mover of a fixed size; the list is as wide as the tracker is set to, at
		-- the holder's right edge. Growing up, the bare list's bottom is the holder's; its box's is
		-- under that.)
		local hang = boxed or ((up or not list) and holder or list)
		return { holder = holder, items = _G.DaylightUIQuestItems, list = hang,
			top = (not up and view) or holder, box = boxed, own = true }
	end
	-- The game's tracker, unless it's left empty and see-through: Daylight UI keeps it at alpha 0
	-- once it took its place (DaylightUI_Quests/Blizzard.lua Mute), also after a reload with its
	-- own tracker turned off for Questie's, when its holder is never made.
	local f = _G.ObjectiveTrackerFrame
	if ns.Usable(f) and (keptAway or (ns.SafeBool(f:IsVisible(), true) and (ns.SafeNumber(f:GetAlpha(), 1) or 1) > 0)) then
		return { holder = f, list = f, top = f }
	end
end

-- Whether Daylight UI still wants its tracker shown, for a dock giving it back: not once it's turned
-- off for Questie's (DaylightUI_Quests/Tracker.lua Wanted: Quests > tracker, read through the API,
-- with Questie loaded), which hides it itself; showing it then would put both on screen.
local function TrackerWanted()
	local ok, v = pcall(API.GetSetting, "Quests", "tracker")
	if not ok or v ~= false then return true end
	local A = C_AddOns
	return not (A and A.IsAddOnLoaded and A.IsAddOnLoaded("Questie"))
end

-- ---------------------------------------------------------------------------------------------
-- Docking
-- ---------------------------------------------------------------------------------------------

local state = {
	frame = nil,    -- the guide docked now
	name = nil,     -- its name in RestedXP's saved spots
	home = nil,     -- { points = { {...}, ... }, width, scale }: where it was before
	away = nil,     -- the tracker put away: { holder, items }
	ours = false,   -- that guide is parked off the screen, Glowey's Docker in its place
	clamped = nil,  -- whether RestedXP kept it on the screen, while parked
	pending = false,
}

-- (nil when the game hides any of them: the guide isn't docked then, so nothing secret is kept
-- or put back.)
local function Points(f)
	return ns.SafePoints(f)
end

-- ---------------------------------------------------------------------------------------------
-- Putting Daylight UI's tracker away (Replace Tracker), shared by every guide dock
-- ---------------------------------------------------------------------------------------------
-- Daylight UI 2.5.6 checks its tracker at calm moments (DaylightUI/Watchdog.lua, the check in
-- DaylightUI_Quests/Blizzard.lua): a hidden holder is shown again, and the third time in a session
-- it tells the player another addon is in the way. So the holder is never hidden here: what's
-- inside it (the list, its box, the filter buttons, the row glow) moves into a hidden frame of
-- Addon Skins' own, the stash, and comes back as it was, each part keeping its own shown or hidden
-- state (Daylight UI's own choices hold meanwhile). Under a hidden parent nothing draws or takes
-- a click, whatever its alpha or mouse; a part Daylight UI adds while it's put away goes the next
-- time a dock looks. The item column (DaylightUIQuestItems, secure buttons) is hidden as before:
-- the check doesn't ask for it. All of it out of combat only.
local stash
local stashed = { holder = nil, kids = {} }   -- kids: { frame, its frame level }

local function Unstash()
	local h = stashed.holder
	-- (In the order they were taken, so the holder lists its parts as before.)
	for _, k in ipairs(stashed.kids) do
		local f, level = k[1], k[2]
		if ns.Usable(f) and ns.Usable(h) and f:GetParent() == stash then
			f:SetParent(h)
			if level then pcall(f.SetFrameLevel, f, level) end
		end
	end
	wipe(stashed.kids)
	stashed.holder = nil
end

local function Stash(h)
	if stashed.holder ~= h then Unstash() end
	if not stash then
		stash = CreateFrame("Frame", nil, UIParent)
		stash:Hide()
	end
	-- (The holder's strata and level: its parts keep theirs while in the stash.)
	pcall(stash.SetFrameStrata, stash, h:GetFrameStrata())
	pcall(stash.SetFrameLevel, stash, h:GetFrameLevel())
	stashed.holder = h
	for _, f in ipairs({ h:GetChildren() }) do
		if not ns.Locked(f) then
			local level = ns.SafeNumber(f:GetFrameLevel())
			stashed.kids[#stashed.kids + 1] = { f, level }
			f:SetParent(stash)
			if level then pcall(f.SetFrameLevel, f, level) end
		end
	end
end

-- The holder's parts, also while they're in the stash.
function Kids(holder)
	local out = { holder:GetChildren() }
	if stashed.holder == holder then
		for _, k in ipairs(stashed.kids) do
			if k[1]:GetParent() == stash then out[#out + 1] = k[1] end
		end
	end
	return out
end

-- The tracker put away. Returns what GiveBack needs, or nil during a fight (ask after it).
-- prev: what an earlier call returned, while still put away.
local function PutAway(t, prev)
	if InCombatLockdown() then return nil end
	if t.own then
		Stash(t.holder)
	elseif ns.SafeBool(t.holder:IsShown(), true) then
		-- (The game's own tracker, Daylight UI's being off: hidden, as before.)
		t.holder:Hide()
	end
	local hid = false
	if ns.Usable(t.items) and ns.SafeBool(t.items:IsShown(), true) then
		t.items:Hide()
		hid = true
	end
	if prev and prev.hidItems and prev.items == t.items then hid = true end
	return { holder = t.holder, items = t.items, own = t.own, hidItems = hid }
end

-- The tracker given back. Returns false during a fight (ask after it).
local function GiveBack(a)
	if not a then return true end
	if InCombatLockdown() then return false end
	if not a.own then
		if ns.Usable(a.holder) then a.holder:Show() end
		if ns.Usable(a.items) then a.items:Show() end
		return true
	end
	Unstash()
	-- (The item column only if it was hidden here and Daylight UI still shows its tracker: put
	-- away by Daylight UI itself meanwhile, in an instance or turned off for Questie's, it stays as
	-- Daylight UI left it.)
	if a.hidItems and ns.Usable(a.items) and ns.Usable(a.holder) and ns.SafeBool(a.holder:IsShown(), false)
		and TrackerWanted() then
		a.items:Show()
	end
	return true
end

-- The tracker back, out of combat (its item buttons are secure).
local function TrackerBack()
	if not state.away then return end
	if not GiveBack(state.away) then
		state.pending = true
		return
	end
	state.away = nil
end

local function TrackerAway(t)
	local a = PutAway(t, state.away)
	if not a then
		state.pending = true
		return
	end
	state.away = a
end

-- RestedXP's party steps window starts beside its own window (GuideWindow.lua:2763), and its saved spot
-- names that window too: with it parked, off the screen. Beside ours meanwhile; one the player moved
-- hangs from the screen and is left alone. Called on every dock, so also once it is made or loaded
-- (LoadFramePosition, hooked below).
local party = nil   -- { frame, points, win }: that window while beside ours, and its own points
local function PartyBeside()
	if not (party and ns.Usable(party.frame)) then return false end
	local have = ns.SafePoints(party.frame)
	return have ~= nil and #have == 1 and have[1][2] == party.win
end
local function PartyOut(rxp, win)
	if PartyBeside() then return end
	party = nil
	local v2 = rxp.v2
	local w = type(v2) == "table" and type(v2.state) == "table" and v2.state.activePartyStepFrame
	local p = type(w) == "table" and w.frame
	if not ns.Usable(p) or ns.Locked(p) then return end
	local points = ns.SafePoints(p)
	local first = points and points[1]
	local rel = first and first[2]
	if type(rel) == "string" then rel = _G[rel] end
	if not rel or rel ~= state.frame then return end
	local N = ns.SafeNumber
	local left, px, wide, scale = N(win:GetLeft()), N(win:GetEffectiveScale()), N(p:GetWidth()), N(p:GetEffectiveScale())
	local right = left and px and wide and scale and left * px < (wide + GAP) * scale
	party = { frame = p, points = points, win = win }
	p:ClearAllPoints()
	if right then p:SetPoint("TOPLEFT", win, "TOPRIGHT", GAP, 0) else p:SetPoint("TOPRIGHT", win, "TOPLEFT", -GAP, 0) end
end
local function PartyHome()
	if PartyBeside() then
		party.frame:ClearAllPoints()
		for _, p in ipairs(party.points) do pcall(party.frame.SetPoint, party.frame, unpack(p, 1, 5)) end
	end
	party = nil
end

local function Undock()
	local f, home, clamped = state.frame, state.home, state.clamped
	state.frame, state.name, state.home, state.across, state.scale = nil, nil, nil, nil, nil
	state.ours, state.clamped, state.reload = false, nil, false
	PartyHome()
	if ns.RXPDocker then ns.RXPDocker.Hide(RXP()) end
	if not (ns.Usable(f) and home) then return end
	f:SetScale(home.scale)
	f:ClearAllPoints()
	for _, p in ipairs(home.points) do pcall(f.SetPoint, f, unpack(p, 1, 5)) end
	if #home.points == 0 then f:SetPoint("LEFT", UIParent, "LEFT", 0, 35) end
	f:SetWidth(home.width)
	if clamped then f:SetClampedToScreen(true) end
end

-- ---------------------------------------------------------------------------------------------
-- Fading with the UI
-- ---------------------------------------------------------------------------------------------
-- The guide and its current-step panel join Daylight UI's fade (me.RegisterFade) by the quest
-- tracker's own choices: Daylight UI's tracker (Quests > fade), else the game's tracker under the
-- minimap (InfoPanel > tracker.fade). So they fade, wait and come back on mouseover with the tracker,
-- and hush with everything else (a flight path, a campfire). A frame inside another one listed is
-- left out (it would fade twice). The list is made again in Apply (on the events that can change
-- it), not each time the fade asks. A window let go is put back to full.
local fadeList, fadeFrom = {}, nil
local function FadeSource()
	local ok, own = pcall(API.GetFrame, "questtracker")
	if ok and ns.Usable(own) then return "Quests", "fade" end
	return "InfoPanel", "tracker.fade"
end
local function Inside(f, list)
	local p = f.GetParent and f:GetParent()
	while p do
		for _, g in ipairs(list) do if g == p then return true end end
		p = p.GetParent and p:GetParent()
	end
	return false
end
local function FollowFade(rxp)
	local want = {}
	if rxp and ns.Enabled(KEY) and ns.Setting(FADE_PATH) ~= false then
		local f = Guide(rxp)
		local steps = Steps(rxp)
		-- (Each checked on its own: one that isn't there leaves no hole in the list.)
		local all = { rxp.RXPFrame or _G.RXPFrame or false, f or false, steps or false, ns.RXPDocker and ns.RXPDocker.Frame() or false }
		for _, c in ipairs(all) do
			if c and ns.Usable(c) then
				local dup = false
				for _, g in ipairs(want) do if g == c then dup = true end end
				if not dup then want[#want + 1] = c end
			end
		end
		for i = #want, 1, -1 do
			if Inside(want[i], want) then table.remove(want, i) end
		end
	end
	-- Let go: back to full (the engine only paints what's on its list).
	for _, g in ipairs(fadeList) do
		local kept = false
		for _, c in ipairs(want) do if c == g then kept = true end end
		if not kept and ns.Usable(g) then g:SetAlpha(1) end
	end
	wipe(fadeList)
	for i, c in ipairs(want) do fadeList[i] = c end
	local me = ns.me
	if not (me and type(me.RegisterFade) == "function") then return end
	local scope, path = FadeSource()
	local from = scope .. ">" .. path
	if from == fadeFrom then return end
	fadeFrom = from
	pcall(me.RegisterFade, { key = "rxpGuide", frames = function() return fadeList end, scope = scope, path = path })
end

local Apply

-- The minimap's panel (Daylight UI's, its border and data texts included: API.GetFrame
-- "infopanel"), left and right edges in screen pixels, when the tracker is under it (below its
-- bottom, its middle within the panel), and whether it lies within the panel's width too (as
-- Daylight UI's list does, lined up with the map picture under the minimap). nil when the tracker
-- is somewhere else (or there's no panel).
-- Daylight UI's damage meter slides out of the minimap's panel to one side and the panel's border
-- takes it in: the guide widened with it, and everything docked under it with the guide. Only the
-- minimap's part counts: on the meter's side the edge is put back the minimap's own border width
-- (the panel's edge on the other side to the minimap's) from the minimap. Screen pixels.
-- Daylight UI's own word for the minimap's box (its padding and border, not the meter): the edges
-- its tracker lines up with (DaylightUI_InfoPanel Tracker.MapSpan, DUI.MinimapSpan), in screen
-- pixels. nil without it (an older Daylight UI): the edges are worked out instead.
local function MapBox()
	local D = rawget(_G, "DaylightUI")
	local f = type(D) == "table" and rawget(D, "MinimapSpan")
	if type(f) ~= "function" then return nil end
	local ok, l, r = pcall(f)
	local us = UIParent and UIParent.GetEffectiveScale and UIParent:GetEffectiveScale()
	if not (ok and type(l) == "number" and type(r) == "number" and type(us) == "number" and r > l) then return nil end
	if issecretvalue and (issecretvalue(l) or issecretvalue(r) or issecretvalue(us)) then return nil end
	return l * us, r * us
end

local function WithoutMeter(pl, pr)
	-- (Daylight UI's own word first, whatever the meter does: since Daylight UI 2.5.6 the "meter"
	-- frame is only the meter's detached window, hidden while the meter sits in the panel, so the
	-- docked meter sliding out can't be seen from it. The map's box is centered in the panel, so
	-- the smaller of its two margins is the panel's own edge; the meter's side gets the same.)
	local bl, br = MapBox()
	if bl and br > bl and bl >= pl - 1 and br <= pr + 1 then
		local m = math.max(0, math.min(bl - pl, pr - br))
		return math.max(pl, bl - m), math.min(pr, br + m)
	end
	local okM, meter = pcall(API.GetFrame, "meter")
	local okN, map = pcall(API.GetFrame, "minimap")
	if not (okM and okN and ns.Usable(meter) and ns.Usable(map)) then return pl, pr end
	if not ns.SafeBool(meter:IsVisible()) then return pl, pr end
	local N = ns.SafeNumber
	local ms, ns2 = N(meter:GetEffectiveScale()), N(map:GetEffectiveScale())
	local ml, mr, nl2, nr = N(meter:GetLeft()), N(meter:GetRight()), N(map:GetLeft()), N(map:GetRight())
	if not (ms and ns2 and ml and mr and nl2 and nr) then return pl, pr end
	ml, mr, nl2, nr = ml * ms, mr * ms, nl2 * ns2, nr * ns2
	-- (An older Daylight UI without MinimapSpan: the shown meter frame says which side it's out.)
	if mr <= nl2 + 1 and ml < nl2 - 1 then
		return math.max(pl, nl2 - math.max(0, pr - nr)), pr
	elseif ml >= nr - 1 and mr > nr + 1 then
		return pl, math.min(pr, nr + math.max(0, nl2 - pl))
	end
	return pl, pr
end

local function PanelSpan(anchor)
	local ok, panel = pcall(API.GetFrame, "infopanel")
	if not (ok and ns.Usable(panel) and ns.SafeBool(panel:IsVisible())) then return nil end
	local N = ns.SafeNumber
	local ps, as = N(panel:GetEffectiveScale()), N(anchor:GetEffectiveScale())
	local pl, pr, pb = N(panel:GetLeft()), N(panel:GetRight()), N(panel:GetBottom())
	local al, ar, at = N(anchor:GetLeft()), N(anchor:GetRight()), N(anchor:GetTop())
	if not (ps and as and pl and pr and pb and al and ar and at and pr > pl) then return nil end
	pl, pr, pb, al, ar, at = pl * ps, pr * ps, pb * ps, al * as, ar * as, at * as
	pl, pr = WithoutMeter(pl, pr)
	local mid = (al + ar) / 2
	if mid < pl or mid > pr or at > pb + 2 then return nil end
	return pl, pr, al >= pl - 1 and ar <= pr + 1
end

-- v (in the units of a frame of effective scale es) in whole screen pixels, as Daylight UI's
-- DUI.Pixel.Snap rounds it: the gap under the tracker is the same at any UI scale.
local function SnapPx(es, v)
	local _, h = GetPhysicalScreenSize()
	if not (type(h) == "number" and h > 0 and es and es > 0) then return v end
	local unit = 768 / h / es
	return math.max(1, math.floor(v / unit + 0.5)) * unit
end

-- Whether f is anchored exactly by these points already (so nothing is set again: re-anchoring a
-- frame that is where it should be is what kept it busy).
local function Anchored(f, want)
	-- (Points the game hides: taken as where they should be, so nothing is set over them.)
	local have = ns.SafePoints(f)
	if not have then return true end
	if #have ~= #want then return false end
	for i, w in ipairs(want) do
		local p, rel, rp, x, y = unpack(have[i], 1, 5)
		if p ~= w[1] or rel ~= w[2] or rp ~= w[3] or math.abs((x or 0) - w[4]) > 0.01 or math.abs((y or 0) - w[5]) > 0.01 then
			return false
		end
	end
	return true
end

-- One guide on the tracker at a time: RestedXP's, OpenXP's card or Polestar's window, whichever
-- docked first holds it (Claim) until it lets go (Release); the others wait and are asked again
-- then (their Soon, given to Claim).
local dockOwner
local dockWaiting = {}   -- key -> its Soon
local function Claim(key, soon)
	if dockOwner == nil or dockOwner == key then
		dockOwner = key
		dockWaiting[key] = nil
		return true
	end
	if soon then dockWaiting[key] = soon end
	return false
end
local function Release(key)
	if dockOwner ~= key then
		dockWaiting[key] = nil
		return
	end
	dockOwner = nil
	for k, soon in pairs(dockWaiting) do
		dockWaiting[k] = nil
		pcall(soon)
	end
end

-- A guide taking the tracker's place hangs from Daylight UI's tracker holder, never from the list
-- or box it covers: those are put away into Addon Skins' stash (PutAway), and an addon that asks
-- what hangs off the tracker (Glowey's Essentials' XP Bar: its first point on the holder, the list,
-- or a frame inside the holder) no longer finds a frame in the stash there, and put its box under
-- the empty holder, over the guide. The same spot, measured from the holder: each point's offset
-- grows by how far the anchor's corner is from the holder's top-left, in the guide's units (px:
-- the guide's effective scale). The game's tracker (no holder of Daylight UI's): left as it is.
local function OnHolder(want, t, px)
	local holder = t and t.own and t.holder
	if not (ns.Usable(holder) and px and px > 0) then return want end
	local N = ns.SafeNumber
	local hl, ht, hs = N(holder:GetLeft()), N(holder:GetTop()), N(holder:GetEffectiveScale())
	if not (hl and ht and hs) then return want end
	local out = {}
	for i, w in ipairs(want) do
		local a = w[2]
		if a == holder then
			out[i] = w
		else
			local al, ar, at, ab, as = N(a:GetLeft()), N(a:GetRight()), N(a:GetTop()), N(a:GetBottom()), N(a:GetEffectiveScale())
			if not (al and ar and at and ab and as) then return want end
			local rp = w[3]
			local x = (rp:find("RIGHT") and ar or al) * as
			local y = (rp:find("BOTTOM") and ab or at) * as
			out[i] = { w[1], holder, "TOPLEFT", w[4] + (x - hl * hs) / px, w[5] + (y - ht * hs) / px }
		end
	end
	return out
end

-- Daylight UI 2.8's experience bar steps aside at the level cap with no reputation watched
-- (InfoPanel xp.hideEmpty, on by default), and the minimap glides up into its room
-- (DaylightUI_InfoPanel Panel.lua:950-993; back down when the bar returns). A docked guide hangs
-- from frames that move with the map, but the room under it was weighed where it stood: weighed
-- again when the bar comes or goes, at once and when the glide is over. Events only: the check
-- (XPBar.lua XP.Read's own rule) acts only when its answer flips.
local function XPEmpty()
	-- (GetMaxPlayerLevel: this client has no IsPlayerAtEffectiveMaxLevel, in its API docs or code.)
	local max = type(GetMaxPlayerLevel) == "function" and GetMaxPlayerLevel()
	local capped = type(max) == "number" and (UnitLevel("player") or 0) >= max
	if not capped then return false end
	local get = C_Reputation and C_Reputation.GetWatchedFactionData
	local rep = type(get) == "function" and get()
	return not (type(rep) == "table" and rep.name)
end
local mapFollowers, mapWatch, lastEmpty = {}, nil, nil
local function MapMoved()
	for _, fn in ipairs(mapFollowers) do fn() end
	local D = rawget(_G, "DaylightUI")
	local speed = type(D) == "table" and type(D.API) == "table" and type(D.API.Speed) == "table" and D.API.Speed.NORMAL
	C_Timer.After((type(speed) == "number" and speed or 0.4) + 0.15, function()
		for _, fn in ipairs(mapFollowers) do fn() end
	end)
end
-- fn: a dock's Soon, run when the minimap moves for the experience bar.
local function FollowMap(fn)
	mapFollowers[#mapFollowers + 1] = fn
	if mapWatch then return end
	mapWatch = CreateFrame("Frame")
	for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_LEVEL_UP", "PLAYER_XP_UPDATE", "UPDATE_FACTION" }) do
		mapWatch:RegisterEvent(e)
	end
	mapWatch:SetScript("OnEvent", function()
		local ok, empty = pcall(XPEmpty)
		if not ok or empty == lastEmpty then return end
		local first = lastEmpty == nil
		lastEmpty = empty
		if not first then MapMoved() end
	end)
	if ns.me and type(ns.me.On) == "function" then
		ns.me.On("SettingChanged", function(scope, path)
			if scope == "InfoPanel" and type(path) == "string" and path:sub(1, 3) == "xp." then MapMoved() end
		end)
	end
end

-- The tracker helpers above, for the other guide docks (Packs/OpenXP.lua, Packs/PolestarDock.lua):
-- none of them keeps state of RestedXP's.
ns.TrackerDock = { Tracker = Tracker, TrackerWanted = TrackerWanted, PutAway = PutAway, GiveBack = GiveBack, Kids = Kids,
	PanelSpan = PanelSpan, SnapPx = SnapPx, Anchored = Anchored, OnHolder = OnHolder,
	FadeSource = FadeSource, Inside = Inside, Claim = Claim, Release = Release, FollowMap = FollowMap }

-- The docked guide's edges: how wide it is, and how far its left, right and top lie from the
-- anchor's, all in screen pixels.
local function Edges(t, mode, anchor, left, right, aScale)
	local N = ns.SafeNumber
	local across = (right - left) * aScale
	-- Edge to edge with the tracker: Daylight UI's box keeps its own edges (on the minimap's when
	-- it's lined up under it; a box elsewhere below the minimap is never pulled to the panel's
	-- width). Taking the list's place, the guide takes the box's edges (their distance out from the
	-- list's, read off the box's own corners: put away, it may not measure). Only the bare list
	-- lined up inside the minimap's panel, or the game's tracker under it, take the panel's edges.
	-- Its top is the box's too (the box stands above the list), so the guide sits where the box was.
	-- (Distances from the anchor's edges in screen pixels, turned into the guide's units once its
	-- scale is known.)
	local padL, padR, padT = 0, 0, 0
	local box = t.box
	if box then
		local bp = mode == "replace" and ns.SafePoints(box)
		local bs = N(box:GetEffectiveScale())
		if bp and bs and bp[1] and bp[1][2] == anchor then
			local bl, bt = bp[1][4], bp[1][5]
			local br = bp[2] and bp[2][4]
			if type(bl) == "number" and type(br) == "number" then
				padL, padR = bl * bs, br * bs
				across = across - padL + padR
			end
			if type(bt) == "number" and bt > 0 then padT = bt * bs end
		end
	else
		local spanL, spanR, inside = PanelSpan(anchor)
		if spanL and (inside or not t.own) then
			padL, padR = spanL - left * aScale, spanR - right * aScale
			across = spanR - spanL
		end
	end
	return across, padL, padR, padT
end

-- The guide on the tracker. Returns false when it doesn't fit, worked out before anything moves:
-- the guide is never put there to be measured and taken back (that swing resized it, which asked
-- for another try, every frame). Its height doesn't follow its width, so the answer holds.
local function Dock(f, name, window, t, mode, steps, stepsBelow)
	local anchor = mode == "replace" and t.top or t.list
	-- (A size, scale or spot the game hides: nothing measured from it; a guide docked already
	-- stays as it is, one that isn't waits.)
	local N = ns.SafeNumber
	local left, right, top, bottom = N(anchor:GetLeft()), N(anchor:GetRight()), N(anchor:GetTop()), N(anchor:GetBottom())
	-- (Put away, the tracker's frames may not measure: a guide docked on them stays.)
	if not (left and right and top and bottom and right > left) then return state.frame == f and state.away ~= nil end
	local home = (state.frame == f and state.home) or { points = Points(f), width = N(f:GetWidth()), scale = N(f:GetScale()) }
	if not (home.points and home.width and home.scale) then return false end
	local fScale, fEffective, fHeight = N(f:GetScale()), N(f:GetEffectiveScale()), N(f:GetHeight())
	if not (fScale and fEffective and fHeight and fScale > 0) then return state.frame == f end
	-- Wide enough: the tracker's width in the guide's own units, at most its own scale. The scale is
	-- kept while the tracker's width is the same (the guide's narrowest width follows its title,
	-- which is laid out at the width it gets).
	local aScale = N(anchor:GetEffectiveScale())
	if not aScale then return state.frame == f end
	local across, padL, padR, padT = Edges(t, mode, anchor, left, right, aScale)
	local parent = fEffective / fScale
	local scale
	if state.frame == f and state.across and math.abs(state.across - across) < 0.5 then
		scale = state.scale
	else
		scale = math.min(home.scale, across / (parent * MinWidth(name, window)))
	end
	if scale < home.scale * MIN_SCALE then return false end
	-- The current-step panel above the guide: the guide goes down by its height, so the panel takes
	-- the spot the guide's top would have had. Below the guide, it needs room under it too.
	local px = parent * scale
	local gap = SnapPx(px, GAP)   -- in the guide's own units
	local stepsPx = 0
	if steps then
		local h, es = N(steps:GetHeight()), N(steps:GetEffectiveScale())
		if h and es and h > 0 then stepsPx = h * es + 5 * px end
	end
	local above = stepsBelow and 0 or stepsPx
	-- Room for the whole guide (and the panel) below where its top would go: in the tracker's place,
	-- from the box's top when it has one (the panel above the guide then starts there too).
	local topAt = (mode == "replace" and top * aScale + padT or bottom * aScale - gap * px) - above
	local ground = N(UIParent:GetBottom(), 0) * N(UIParent:GetEffectiveScale(), 1)
	if topAt - fHeight * px - (stepsBelow and stepsPx or 0) < ground then return false end
	local drop = above / px   -- in the guide's own units
	if state.frame and state.frame ~= f then Undock() end
	if not state.frame then
		state.frame, state.name, state.home = f, name, home
	end
	state.across, state.scale = across, scale
	if math.abs(fScale - scale) > 0.001 then f:SetScale(scale) end
	local want
	local xl, xr, yt = padL / px, padR / px, padT / px
	if mode == "replace" then
		want = OnHolder({ { "TOPLEFT", anchor, "TOPLEFT", xl, yt - drop }, { "TOPRIGHT", anchor, "TOPRIGHT", xr, yt - drop } }, t, px)
	else
		want = { { "TOPLEFT", anchor, "BOTTOMLEFT", xl, -gap - drop }, { "TOPRIGHT", anchor, "BOTTOMRIGHT", xr, -gap - drop } }
	end
	if not Anchored(f, want) then
		f:ClearAllPoints()
		for _, w in ipairs(want) do f:SetPoint(w[1], w[2], w[3], w[4], w[5]) end
	end
	return true
end

-- Glowey's Docker on the tracker: the tracker's own scale, so its text is the tracker's at any UI
-- scale and minimap size, as wide as a docked guide is and as tall as it needs, down to the
-- screen's edge or the tracker's height limit (then it scrolls). RestedXP's window is parked.
-- Returns false when there's no room for it.
local PARK = 400
local function DockOurs(rxp, f, name, t, mode)
	local D = ns.RXPDocker
	local anchor = mode == "replace" and t.top or t.list
	local N = ns.SafeNumber
	local left, right, top, bottom = N(anchor:GetLeft()), N(anchor:GetRight()), N(anchor:GetTop()), N(anchor:GetBottom())
	local px, ui = N(anchor:GetEffectiveScale()), N(UIParent:GetEffectiveScale())
	if not (left and right and top and bottom and right > left and px and ui) then return state.ours and state.away ~= nil end
	-- (In a fight that locks RestedXP's window it stays where it is, and ours, no secure frame, goes
	-- on following the guide.)
	local locked = ns.Locked(f)
	if locked and not (state.ours and state.frame == f) then
		state.pending = true
		return false
	end
	local across, padL, padR, padT = Edges(t, mode, anchor, left, right, px)
	local gap = SnapPx(px, GAP)
	local topAt = mode == "replace" and top * px + padT or bottom * px - gap * px
	local room = (topAt - N(UIParent:GetBottom(), 0) * ui) / px - GAP
	if room < D.MIN_HEIGHT then return false end
	local okL, limit = pcall(API.GetSetting, "Quests", "maxHeight")
	if okL and type(limit) == "number" and limit > 0 then room = math.min(room, math.max(limit, D.MIN_HEIGHT)) end
	if state.frame and not (state.ours and state.frame == f) then Undock() end
	if not state.frame then
		local home = { points = Points(f), width = N(f:GetWidth()), scale = N(f:GetScale()) }
		if not (home.points and home.width and home.scale) then return false end
		state.frame, state.name, state.home, state.ours = f, name, home, true
		-- (Kept on the screen, it couldn't be parked.)
		if state.clamped == nil then state.clamped = ns.SafeBool(f:IsClampedToScreen(), true) end
	end
	local out = { { "TOPRIGHT", UIParent, "BOTTOMLEFT", -PARK, 0 } }
	if state.reload then
		state.reload = false
		-- (With no spot saved for it, RestedXP left it parked: the spot known stays.)
		local points, width, scale = Points(f), N(f:GetWidth()), N(f:GetScale())
		if points and #points > 0 and width and scale and not Anchored(f, out) then
			state.home = { points = points, width = width, scale = scale }
		end
	end
	local win = D.Place(rxp, across / px, room, px / ui, px)
	local want
	if mode == "replace" then
		want = OnHolder({ { "TOPLEFT", anchor, "TOPLEFT", padL / px, padT / px }, { "TOPRIGHT", anchor, "TOPRIGHT", padR / px, padT / px } }, t, px)
	else
		want = { { "TOPLEFT", anchor, "BOTTOMLEFT", padL / px, -gap }, { "TOPRIGHT", anchor, "BOTTOMRIGHT", padR / px, -gap } }
	end
	if not Anchored(win, want) then
		win:ClearAllPoints()
		for _, w in ipairs(want) do win:SetPoint(w[1], w[2], w[3], w[4], w[5]) end
	end
	if locked then
		state.pending = state.pending or not Anchored(f, out)
	elseif not Anchored(f, out) then
		f:SetClampedToScreen(false)
		f:ClearAllPoints()
		f:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", -PARK, 0)
	end
	D.Show(rxp)
	PartyOut(rxp, win)
	return true
end

-- Whether the docked window is Glowey's Docker.
local function Ours(rxp)
	return ns.RXPDocker ~= nil and ns.Setting(WINDOW_PATH) == "docker" and ns.RXPDocker.Can(rxp)
end

local function ApplyDock(rxp)
	local mode = rxp and Mode() or "off"
	local f, name, window
	if rxp then f, name, window = Guide(rxp) end
	local t = mode ~= "off" and f and Tracker(state.away ~= nil)
	if not (t and ns.SafeBool(f:IsShown())) or not Claim(KEY, ns.RXPDockSoon) then
		Undock()
		TrackerBack()
		Release(KEY)
		return
	end
	local docked
	if Ours(rxp) then
		docked = DockOurs(rxp, f, name, t, mode)
	else
		if state.ours then Undock() end
		local steps, stepsBelow = Steps(rxp)
		docked = Dock(f, name, window, t, mode, steps, stepsBelow)
	end
	if not docked then
		Undock()
		TrackerBack()
		Release(KEY)
		return
	end
	if mode == "replace" then TrackerAway(t) else TrackerBack() end
end

function Apply()
	state.pending = false
	local rxp = RXP()
	ApplyDock(rxp)
	-- (After it: Glowey's Docker is made as it is first docked.)
	FollowFade(rxp)
end

-- Once per burst: several of the hooks below fire for one change.
local queued = false
local function Soon()
	if queued then return end
	queued = true
	C_Timer.After(0, function()
		queued = false
		ns.Guard(Apply)
	end)
end
ns.RXPDockSoon = Soon

-- What RestedXP saves while the guide is docked: the spot, width and scale it had before.
local function Saved(points)
	local saved = {}
	for i, p in ipairs(points) do
		local rel = p[2]
		if type(rel) == "table" then rel = rel.GetName and rel:GetName() or nil end
		saved[i] = { p[1], rel, p[3], p[4], p[5] }
	end
	return saved
end
local function KeepHome(rxp)
	local f, home, name = state.frame, state.home, state.name
	local profile = rxp.settings and rxp.settings.profile
	if not (f and home and name and type(profile) == "table") then return end
	if type(profile.framePositions) == "table" then
		profile.framePositions[name] = Saved(home.points)
		if PartyBeside() and profile.framePositions.RXPActivePartyStepsFrame then
			profile.framePositions.RXPActivePartyStepsFrame = Saved(party.points)
		end
	end
	local sizes = profile.frameSizes
	if type(sizes) == "table" and type(sizes[name]) == "table" then
		sizes[name] = { home.width, sizes[name][2] or ns.SafeNumber(f:GetHeight()) }
	end
end

-- ---------------------------------------------------------------------------------------------
-- Hooks: everything that can move the guide or the tracker
-- ---------------------------------------------------------------------------------------------

-- (Out of a fight only, for a protected frame: Frame:HookScript is refused on one then, and Daylight
-- UI's quest item column, DaylightUIQuestItems, holds secure buttons. Asked again as the fight
-- ends, as Packs/BlizzardHandBack.lua does.)
local hookedFrames = setmetatable({}, { __mode = "k" })
local watchLater = false
local function Watch(f)
	if not ns.Usable(f) or hookedFrames[f] then return end
	if ns.Locked(f) then
		watchLater = true
		return
	end
	hookedFrames[f] = true
	f:HookScript("OnShow", Soon)
	f:HookScript("OnHide", Soon)
	f:HookScript("OnSizeChanged", Soon)
end

-- The tracker's frames: shown again by its own code while put away, it goes away again.
local function WatchTracker()
	local t = Tracker(true)
	if not t then return end
	for _, f in ipairs({ t.holder, t.list, t.items }) do
		if ns.Usable(f) and not hookedFrames[f] and ns.Locked(f) then
			watchLater = true
		elseif ns.Usable(f) and not hookedFrames[f] then
			hookedFrames[f] = true
			f:HookScript("OnSizeChanged", Soon)
			-- (Shown again by its own code while put away: it goes away again. Shown or hidden by
			-- Daylight UI itself, an instance or its tracker switch: docked again, or let go.)
			f:HookScript("OnShow", Soon)
			f:HookScript("OnHide", Soon)
		end
	end
	if t.own then
		-- (Its box showing or hiding moves the list's bottom.)
		for _, kid in ipairs(Kids(t.holder)) do Watch(kid) end
	end
	-- (The minimap's panel resized: the guide takes its new width.)
	local okP, panel = pcall(API.GetFrame, "infopanel")
	if okP then Watch(panel) end
	-- (The meter sliding out or back: the panel's part under the map is the guide's width.)
	local okM, meter = pcall(API.GetFrame, "meter")
	if okM then Watch(meter) end
end

local function WatchGuide(rxp)
	local f = Guide(rxp)
	Watch(f)
	-- (The step panel grows and shrinks with each step, and shows and hides with it.)
	local v2 = rxp.v2
	local me = type(rxp.player) == "table" and rxp.player.name
	local mine = me and type(v2) == "table" and type(v2.state) == "table" and type(v2.state.player) == "table" and v2.state.player[me]
	local w = type(mine) == "table" and mine.activeStepFrame
	Watch(type(w) == "table" and w.frame or nil)
	Watch(type(rxp.RXPFrame) == "table" and rxp.RXPFrame.CurrentStepFrame or nil)
	if ns.Usable(f) and not hookedFrames["drag:" .. tostring(f)] then
		hookedFrames["drag:" .. tostring(f)] = true
		-- A drag of the docked guide: back on the tracker.
		hooksecurefunc(f, "StopMovingOrSizing", function() if state.frame == f then Soon() end end)
	end
end

ns.Pack(KEY, nil, function()
	local rxp = RXP()
	if not rxp then return false end
	local settings = rxp.settings
	if type(settings) == "table" then
		if type(settings.SaveFramePositions) == "function" then
			hooksecurefunc(settings, "SaveFramePositions", function() ns.Guard(KeepHome, rxp) end)
		end
		-- RestedXP put a window where it saved it (a profile change, a reset): docked again.
		if type(settings.LoadFramePosition) == "function" then
			hooksecurefunc(settings, "LoadFramePosition", function()
				local f, home = state.frame, state.home
				if f and home then pcall(f.SetScale, f, home.scale) end
				-- (Parked for Glowey's Docker: it is parked again, and the new spot is the one to go back to.)
				if state.ours then
					state.reload = true
					Soon()
					return
				end
				state.frame, state.home, state.name, state.across, state.scale = nil, nil, nil, nil, nil
				Soon()
			end)
		end
	end
	local v2 = rxp.v2
	if type(v2) == "table" and type(v2.UpdateGuideWindow) == "function" then
		-- (Its window is made on its first draw, and its narrowest width follows the guide's title.)
		hooksecurefunc(v2, "UpdateGuideWindow", function()
			WatchGuide(rxp)
			Soon()
		end)
	end
	-- RestedXP placing its step panel again (made, a setting changed): watched, docked again.
	if type(v2) == "table" and type(v2.SetActiveStepsFrameAnchor) == "function" then
		hooksecurefunc(v2, "SetActiveStepsFrameAnchor", function()
			WatchGuide(rxp)
			Soon()
		end)
	end
	Watch(rxp.RXPFrame or _G.RXPFrame)
	WatchGuide(rxp)

	local events = CreateFrame("Frame")
	events:RegisterEvent("PLAYER_ENTERING_WORLD")
	events:RegisterEvent("PLAYER_REGEN_ENABLED")
	events:RegisterEvent("UI_SCALE_CHANGED")
	events:RegisterEvent("DISPLAY_SIZE_CHANGED")
	events:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_REGEN_ENABLED" and not state.pending and not watchLater then return end
		watchLater = false
		WatchTracker()
		WatchGuide(rxp)
		Soon()
	end)

	ns.me.On("SettingChanged", function(scope, path)
		if scope == "DaylightAddonSkins" and (path == PATH or path == WINDOW_PATH or path == FADE_PATH or path == KEY) then
			WatchTracker()
			Soon()
		elseif scope == "Quests" then
			-- (Daylight UI's tracker turned on or off, or grown the other way.)
			WatchTracker()
			Soon()
		end
	end)
	FollowMap(Soon)
	if ns.RXPDocker and ns.Usable(rxp.RXPFrame) then ns.Guard(ns.RXPDocker.Hook, rxp) end
	WatchTracker()
	Soon()
end)
