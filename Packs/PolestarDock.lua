-- Polestar (GPL-3): its guide window docked to the quest tracker, the way RestedXP's guide is
-- (Packs/RXPGuides.lua), a choice on the Guide Docks page (Polestar, Guide Window):
--   * Off: the window stays where you put it (the default).
--   * Under Tracker: it hangs under the quest list at the list's width (the minimap panel's under
--     the minimap), and follows it as the list grows, shrinks or moves.
--   * Replace Tracker: it takes the tracker's place, the tracker put away.
-- Checked against Polestar 0.4.3.1. Only its public table is used (the global Polestar: Get, Set,
-- GetStored, UI.GuideFrame, Theme.Refresh) and its guide window (PolestarGuideFrame).
--
-- How: the window is hung by its two top corners, so its width is the tracker's; Polestar lays it
-- out at the width it has (UI/GuideFrameLayout.lua GF.Layout reads F:GetWidth()), laid out again
-- here whenever that width changes. It's scaled so that your own Width (ui.width, never under
-- Polestar's narrowest, UI.MIN_WIDTH 260) is the tracker's: everything in it, text included, is
-- drawn smaller to fit rather than wrapped and cut short at a narrower width (to 40% of its own
-- Scale at the least). Its height stays Polestar's: Automatic fills the room under the tracker,
-- Fixed is capped by it.
-- With Glowey's Docker as Polestar's skin nothing is scaled to fit: the window has the tracker's
-- scale and width, and its lines wrap.
-- What stands above or below the window goes with it: a layout's cards stacked over its top edge
-- (Polestar_Skins' Atlas: banner notices, While you're here, Along the way, Optional, Training due
-- and the party line on PolestarGuideFrameCards; the Journey card joined under its foot), the edge
-- tabs, and Polestar's class heads-up card (PolestarClassToast) above or below it. The window
-- goes down by the height of what's above, so those cards start under the tracker instead of
-- over the minimap, and Glowey's Essentials' XP bar hangs under what's below. Polestar sets its scale (ui.scale) and its spot
-- (ui.pos) again on a profile or setting change: while docked, the docked scale and spot stay.
-- Polestar saves the spot after a drag and the width after its grip (ns.Set "ui.pos",
-- "ui.width"): while docked, the values it had before are written straight back, so turning the
-- dock off (or taking Addon Skins out) leaves the window where and as wide as you had it.
-- No Fade with the Quest Tracker here: Polestar fades its window itself (its Opacity, its fade
-- while the pointer is away, its combat fade) and the two would fight over its alpha.
-- One guide on the tracker at a time (ns.TrackerDock Claim): RestedXP's, OpenXP's or this.
local _, ns = ...
if not ns.ok then return end
local L = ns.L

local KEY = "Polestar"
local PATH = "look." .. KEY .. ".dock"
local GAP = 6
local MIN_SCALE = 0.4       -- of its own scale
local LOWEST = 0.25         -- never under this (Polestar takes a window under 0.2 for one held out of sight)
local MIN_W, MIN_H = 260, 200   -- Polestar's UI.MIN_WIDTH and UI.MIN_HEIGHT (read from it when there)

local D = ns.TrackerDock

local function Loaded()
	local A = C_AddOns
	return A and A.IsAddOnLoaded and A.IsAddOnLoaded("Polestar") and true or false
end

function ns.PolestarGroup()
	return { label = "Polestar",
		items = {
			{ type = "dropdown", key = PATH, label = L["Guide Window"], hidden = function() return not Loaded() end,
			  values = { off = L["Off"], under = L["Under Tracker"], replace = L["Replace Tracker"] },
			  order = { "off", "under", "replace" },
			  desc = string.format(L["%s: same width as the quest tracker. %s: tracker hidden. Off: stays where placed."], ns.Pop(L["Under Tracker"]), ns.Pop(L["Replace Tracker"])) },
		} }
end

local function P()
	local p = _G.Polestar
	if type(p) == "table" and type(p.Get) == "function" and type(p.Set) == "function" then return p end
	return nil
end

local function GF()
	local p = P()
	local g = p and type(p.UI) == "table" and p.UI.GuideFrame
	return type(g) == "table" and g or nil
end

local function Frame()
	local f = _G.PolestarGuideFrame
	return ns.Usable(f) and f or nil
end

local function Mode()
	if not ns.Enabled(KEY) then return "off" end
	local v = ns.Setting(PATH)
	if v == "under" or v == "replace" then return v end
	return "off"
end

local function Limits()
	local p = P()
	local ui = p and p.UI
	local w = type(ui) == "table" and tonumber(ui.MIN_WIDTH) or MIN_W
	local h = type(ui) == "table" and tonumber(ui.MIN_HEIGHT) or MIN_H
	return w, h
end

-- Its own scale (ui.scale, kept inside Polestar's bounds as Polestar does).
local function HomeScale()
	local p = P()
	local v = p and tonumber(p.Get("ui.scale")) or 1
	return math.min(2, math.max(0.5, v))
end

local state = {
	docked = false,
	scale = nil, across = nil,
	home = nil,      -- { pos = ..., width = ... }: Polestar's stored values before (nil = its default)
	away = nil,
	pending = false,
}
local busy, writing = false, false

local function Copy(v)
	if type(v) ~= "table" then return v end
	local c = {}
	for k, x in pairs(v) do c[k] = x end
	return c
end

local function ReadHome(p)
	state.home = { pos = Copy(p.GetStored and p.GetStored("ui.pos")), width = p.GetStored and p.GetStored("ui.width") }
end

-- (Put away and given back the way Daylight UI's watchdog accepts: Packs/RXPGuides.lua PutAway.)
local function TrackerBack()
	if not state.away then return end
	if not D.GiveBack(state.away) then
		state.pending = true
		return
	end
	state.away = nil
end

local function TrackerAway(t)
	local a = D.PutAway(t, state.away)
	if not a then
		state.pending = true
		return
	end
	state.away = a
end

local function Repaint(scaled)
	local g = GF()
	if g and type(g.Layout) == "function" then pcall(g.Layout) end
	local p = P()
	if scaled and p and type(p.Theme) == "table" and type(p.Theme.Refresh) == "function" then pcall(p.Theme.Refresh) end
end

-- Back where Polestar keeps it: its scale, its spot (GF.ApplyPosition) and its width (GF.ApplyWidth).
local function Undock()
	if not state.docked then return end
	state.docked, state.scale, state.across, state.home, state.fitW = false, nil, nil, nil, nil
	local f, g = Frame(), GF()
	if not f then return end
	busy = true
	f:SetScale(HomeScale())
	if g and type(g.ApplyPosition) == "function" then pcall(g.ApplyPosition) end
	busy = false
	if g and type(g.ApplyWidth) == "function" then pcall(g.ApplyWidth) end
	Repaint(true)
end

-- How far the window's own shown parts reach past its top and bottom edges (a layout's cards, the
-- Journey card, the edge tabs), and the class heads-up card when it sits above or below it, in
-- screen pixels. A part beside the window (the step browser, a heads-up card at its side) counts
-- for neither.
local function Reach(f)
	local N = ns.SafeNumber
	local fs = N(f:GetEffectiveScale())
	local top, bottom, l, r = N(f:GetTop()), N(f:GetBottom()), N(f:GetLeft()), N(f:GetRight())
	if not (fs and top and bottom and l and r) then return 0, 0 end
	top, bottom, l, r = top * fs, bottom * fs, l * fs, r * fs
	local hi, lo = top, bottom
	local function take(c)
		if not (ns.Usable(c) and ns.SafeBool(c:IsVisible())) then return end
		local cs = N(c:GetEffectiveScale())
		local ct, cb, cl, cr = N(c:GetTop()), N(c:GetBottom()), N(c:GetLeft()), N(c:GetRight())
		if not (cs and ct and cb and cl and cr) or ct - cb < 2 then return end
		local mid = (cl + cr) / 2 * cs
		if mid < l or mid > r then return end
		hi = math.max(hi, ct * cs)
		lo = math.min(lo, cb * cs)
	end
	for i = 1, select("#", f:GetChildren()) do take((select(i, f:GetChildren()))) end
	take(_G.PolestarClassToast)
	return hi - top, bottom - lo
end
ns.PolestarReach = Reach

-- The width Polestar lays the window out at: your own (ui.width), never under its narrowest.
local function FitWidth(minW)
	local p = P()
	local w = p and tonumber(p.Get("ui.width")) or 340
	return math.max(minW, w)
end

local function Dock(f, t, mode)
	-- (A window the game protects is never moved in a fight: looked at again after it.)
	if InCombatLockdown() and ns.Protected(f) then
		state.pending = true
		return state.docked
	end
	local N = ns.SafeNumber
	local anchor = mode == "replace" and t.top or t.list
	local left, right, top, bottom = N(anchor:GetLeft()), N(anchor:GetRight()), N(anchor:GetTop()), N(anchor:GetBottom())
	if not (left and right and top and bottom and right > left) then return state.docked and state.away ~= nil end
	local fScale, fEffective = N(f:GetScale()), N(f:GetEffectiveScale())
	local aScale = N(anchor:GetEffectiveScale())
	if not (fScale and fEffective and aScale and fScale > 0) then return state.docked end
	local across = (right - left) * aScale
	-- Edge to edge with the tracker, as the RestedXP dock does (its box's edges, else the minimap
	-- panel's for the bare list under it or the game's tracker). Screen pixels.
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
		local spanL, spanR, inside = D.PanelSpan(anchor)
		if spanL and (inside or not t.own) then
			padL, padR = spanL - left * aScale, spanR - right * aScale
			across = spanR - spanL
		end
	end
	local minW, minH = Limits()
	local parent = fEffective / fScale
	local home = HomeScale()
	-- Glowey's Docker (Packs/PolestarDocker.lua) is laid out like the tracker: at the tracker's own scale
	-- and real width, however narrow. (state.fitW tells a change of either: below 0, the tracker's scale.)
	local own = ns.PolestarDocker and ns.PolestarDocker()
	local fitW = own and -aScale or FitWidth(minW)
	local scale
	if own then
		scale = aScale / parent
	elseif state.docked and state.across and math.abs(state.across - across) < 0.5 and state.fitW == fitW then
		scale = state.scale
	else
		scale = math.min(home, across / (parent * fitW))
	end
	if not own and scale < home * MIN_SCALE or scale < LOWEST then return false end
	local px = parent * scale
	local gap = D.SnapPx(px, GAP)
	-- What stands above the window takes the top of the room: the window goes down by its height.
	local above, below = Reach(f)
	local drop = above / px
	-- Room for its smallest, and what's above and below it, under where its top goes (Polestar fits
	-- its height to the rest).
	local topAt = mode == "replace" and top * aScale + padT or bottom * aScale - gap * px
	local ground = N(UIParent:GetBottom(), 0) * N(UIParent:GetEffectiveScale(), 1)
	if topAt - above - minH * px - below < ground then return false end
	if not state.docked then
		ReadHome(P())
		state.docked = true
	end
	local widthChanged = not state.across or math.abs(state.across - across) >= 0.5 or state.fitW ~= fitW
	local scaled = math.abs(fScale - scale) > 0.001
	state.across, state.scale, state.fitW = across, scale, fitW
	busy = true
	if scaled then f:SetScale(scale) end
	local xl, xr, yt = padL / px, padR / px, padT / px
	local want
	if mode == "replace" then
		want = D.OnHolder({ { "TOPLEFT", anchor, "TOPLEFT", xl, yt - drop }, { "TOPRIGHT", anchor, "TOPRIGHT", xr, yt - drop } }, t, px)
	else
		want = { { "TOPLEFT", anchor, "BOTTOMLEFT", xl, -gap - drop }, { "TOPRIGHT", anchor, "BOTTOMRIGHT", xr, -gap - drop } }
	end
	local moved = not D.Anchored(f, want)
	if moved then
		f:ClearAllPoints()
		for _, w in ipairs(want) do f:SetPoint(w[1], w[2], w[3], w[4], w[5]) end
	end
	busy = false
	if widthChanged or scaled or moved then Repaint(scaled) end
	return true
end

local PolestarSoon   -- below
-- Docked only while the window is seen: "Hide Polestar" hides its layer (PolestarUIParent, Polestar
-- Core/Init.lua applyLayer: layer:SetShown(not hidden)) and the window under it keeps its own shown
-- flag, so IsShown stays true. Not seen (that, closed, a fight, a dungeon, a flight or a pause:
-- UI/GuideFrameWindow.lua GF.ApplyVisibility, F:SetShown), it goes home and the tracker comes back
-- (in a fight only once it ends: put away and given back out of combat, PLAYER_REGEN_ENABLED);
-- seen again, docked again. While the whole UI is hidden (Alt-Z: UIParent) nothing changes.
local function Apply()
	state.pending = false
	if not ns.SafeBool(UIParent:IsVisible(), true) then return end
	local f = Frame()
	local mode = f and P() and Mode() or "off"
	local t = mode ~= "off" and D.Tracker(state.away ~= nil)
	if not (t and ns.SafeBool(f:IsVisible())) or not D.Claim(KEY, PolestarSoon) then
		Undock()
		TrackerBack()
		D.Release(KEY)
		return
	end
	if not Dock(f, t, mode) then
		Undock()
		TrackerBack()
		D.Release(KEY)
		return
	end
	if mode == "replace" then TrackerAway(t) else TrackerBack() end
end

local queued = false
local function Soon()
	if queued then return end
	queued = true
	C_Timer.After(0, function()
		queued = false
		ns.Guard(Apply)
	end)
end
PolestarSoon = Soon

-- ---------------------------------------------------------------------------------------------
-- Hooks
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

local function WatchTracker()
	local t = D.Tracker(true)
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
		for _, kid in ipairs(D.Kids(t.holder)) do Watch(kid) end
	end
	local okP, panel = pcall(ns.API.GetFrame, "infopanel")
	if okP then Watch(panel) end
	local okM, meter = pcall(ns.API.GetFrame, "meter")
	if okM then Watch(meter) end
end

local windowHooked = false
local function HookWindow()
	-- (What stands above or below it: a layout's card stack and Polestar's heads-up card, each
	-- watched once it's there.)
	Watch(_G.PolestarGuideFrameCards)
	Watch(_G.PolestarClassToast)
	local f = Frame()
	if not f or windowHooked then return end
	windowHooked = true
	Watch(f)
	-- Seen or hidden (its own SetShown, or its layer's: the client fires a child's OnShow and OnHide
	-- with its parent's): docked or given back at once, never drawn a frame in the wrong spot.
	f:HookScript("OnShow", function() ns.Guard(Apply) end)
	f:HookScript("OnHide", function() ns.Guard(Apply) end)
	-- Every layout of the window (a card came or went, the Journey folded, a step's length): what
	-- stands above it may have changed. (GF.Layout is called through its table: hooked there.)
	local g = GF()
	if g and type(g.Layout) == "function" then hooksecurefunc(g, "Layout", Soon) end
	-- Polestar setting its scale again (a profile, its settings): the docked one stays.
	hooksecurefunc(f, "SetScale", function(self, v)
		if busy or not state.docked or not state.scale then return end
		if type(v) == "number" and math.abs(v - state.scale) > 0.001 then
			busy = true
			self:SetScale(state.scale)
			busy = false
		end
	end)
	-- Polestar placing it itself (its saved spot, the grip's start): docked again at once, before
	-- it's drawn there.
	hooksecurefunc(f, "SetPoint", function()
		if busy or not state.docked then return end
		ns.Guard(Apply)
	end)
end

ns.Pack(KEY, nil, function()
	local p = P()
	if not p then return false end
	-- What Polestar saves while docked (a drag's spot, the grip's width): its own value put back.
	hooksecurefunc(p, "Set", function(path)
		if writing or not state.docked or not state.home then return end
		local key = (path == "ui.pos" and "pos") or (path == "ui.width" and "width") or nil
		if not key then return end
		writing = true
		pcall(p.Set, path, Copy(state.home[key]))
		writing = false
		Soon()
	end)
	-- Another Polestar profile in use, or its settings replaced or reset (SETTING_CHANGED "", or "ui"
	-- for that section: Core/Profiles.lua changed, Core/Init.lua ResetSettings): the spot and width to
	-- keep are the new settings' own, read before a drag can write over them.
	if type(p.On) == "function" then
		p.On("SETTING_CHANGED", function(path)
			if (path == "" or path == "ui") and state.docked then
				ReadHome(p)
				Soon()
			end
		end)
	end
	HookWindow()
	-- (Its window is made once Polestar's ready: hooked then.)
	ns.OnFrameMade(function(_, name)
		if name == "PolestarGuideFrame" or name == "PolestarGuideFrameCards" or name == "PolestarClassToast" then
			C_Timer.After(0, function()
				HookWindow()
				Soon()
			end)
		end
	end)

	local events = CreateFrame("Frame")
	events:RegisterEvent("PLAYER_ENTERING_WORLD")
	events:RegisterEvent("PLAYER_REGEN_ENABLED")
	events:RegisterEvent("UI_SCALE_CHANGED")
	events:RegisterEvent("DISPLAY_SIZE_CHANGED")
	events:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_REGEN_ENABLED" and not state.pending and not watchLater then return end
		watchLater = false
		WatchTracker()
		HookWindow()
		Soon()
	end)

	ns.me.On("SettingChanged", function(scope, path)
		if scope == "DaylightAddonSkins" and (path == PATH or path == KEY) then
			WatchTracker()
			Soon()
		elseif scope == "Quests" then
			WatchTracker()
			Soon()
		end
	end)
	if D.FollowMap then D.FollowMap(Soon) end
	WatchTracker()
	Soon()
end)
