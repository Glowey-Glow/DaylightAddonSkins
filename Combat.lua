-- Dressing in a fight. Like the other skinners, the looks (textures, colors, fonts, the Kit's
-- shells, new frames of ours) go on at once, fight or not; only what the game locks on its
-- protected frames in a fight waits for the fight's end:
--   on a protected frame (IsProtected's either return): SetPoint, SetAllPoints, ClearAllPoints,
--   ClearPoint, AdjustPointsOffset, SetSize / SetWidth / SetHeight, SetScale, Show / Hide /
--   SetShown, SetParent, SetFrameLevel / SetFrameStrata, Raise / Lower, SetToplevel,
--   SetClampedToScreen, SetHitRectInsets, SetID, EnableMouse / EnableMouseWheel / EnableKeyboard,
--   Enable / Disable / SetEnabled, RegisterForClicks, SetScrollChild and the scroll offsets;
--   and SetAttribute on any frame.
-- Re-anchoring a protected frame's own textures and strings is not locked, nor is anything on a
-- frame of ours anchored to it.
--
-- Secret values: in a fight the game can hand back a size, a scale, a position, a strata, an
-- alpha or a text as a secret, which no math or comparison may touch. ns.Safe(v) is v, or nil
-- for a secret; ns.SafeNumber(v, fallback) is a plain number or the fallback (SafeBool,
-- SafeString, SafeLevel, SafePoints the same for the rest). Secrets come outside fights too.
--
-- (Its own file: Core.lua's main chunk is at Lua 5.1's limit of locals.)
local _, ns = ...
if not ns.ok then return end

local InCombatLockdown, pcall, type = InCombatLockdown, pcall, type

local function Secret(v) return issecretvalue ~= nil and issecretvalue(v) == true end
ns.Secret = Secret

function ns.Safe(v)
	if Secret(v) then return nil end
	return v
end

function ns.SafeNumber(v, fallback)
	if type(v) ~= "number" or Secret(v) then return fallback end
	return v
end

-- frame[method](frame), read safely: nil when it errors or comes back secret.
function ns.Read(frame, method)
	if type(frame) ~= "table" then return nil end
	local fn = frame[method]
	if type(fn) ~= "function" then return nil end
	local ok, v = pcall(fn, frame)
	if not ok or Secret(v) then return nil end
	return v
end

-- Whether the game locks frame's geometry in a fight: protected, explicitly or by holding a
-- secure child. (A region asks its frame.)
function ns.Protected(frame)
	if type(frame) ~= "table" or type(frame.IsProtected) ~= "function" then return false end
	local ok, p, explicit = pcall(frame.IsProtected, frame)
	-- (An answer the game hides is taken as protected: the geometry waits rather than errors.)
	if not ok or Secret(p) or Secret(explicit) then return true end
	return (p and true or false) or (explicit and true or false)
end

-- Whether frame's geometry has to wait right now (a fight, and a protected frame).
function ns.Locked(frame)
	return InCombatLockdown() and ns.Protected(frame)
end

-- fn() now, unless the fight locks frame's geometry: then once when the fight ends (one wait per
-- key: asked again in the same fight, the first stays). key defaults to frame. Run for the pack
-- that asked (its look, its Broken skins record).
function ns.Geometry(frame, key, fn, pack)
	if type(fn) ~= "function" then return end
	pack = pack or ns.CurrentPack()
	if not ns.Locked(frame) then
		ns.RunFor(pack, fn)
		return
	end
	if key == nil then key = frame end
	ns.OutOfCombat(function() ns.RunFor(pack, fn) end, key)
end

-- Reads that never error: v as it is, or nil (or the fallback) when it's secret or not of the
-- kind asked for. SafeLevel is a frame level fit to hand back to SetFrameLevel (a whole number
-- from 0 on).
function ns.SafeBool(v, fallback)
	if Secret(v) then return fallback end
	if v == nil then return fallback end
	return v and true or false
end

function ns.SafeString(v, fallback)
	if type(v) ~= "string" or Secret(v) then return fallback end
	return v
end

function ns.SafeLevel(v, fallback)
	v = ns.SafeNumber(v)
	if not v or v < 0 then return fallback end
	return math.floor(v)
end

-- Each point of frame, read safely: { point, relativeTo, relativePoint, x, y } in a list, or nil
-- when any part of any point comes back secret (nothing to re-apply then: keep what's there).
function ns.SafePoints(frame)
	local n = ns.Read(frame, "GetNumPoints")
	if type(n) ~= "number" then return nil end
	local out = {}
	for i = 1, n do
		local ok, p, rel, rp, x, y = pcall(frame.GetPoint, frame, i)
		if not ok or Secret(p) or Secret(rel) or Secret(rp) or Secret(x) or Secret(y) then return nil end
		out[i] = { p, rel, rp, x, y }
	end
	return out
end

-- An error from a secret value (a size, a text, a position the game hides from addons: in a
-- fight, on a restricted map, in a PvP match, with chat locked down, or a frame's written
-- aspect): not the pack's fault, so it's never put down as a broken skin nor said in chat; the
-- work is done again when the restriction ends (ns.AfterSecret) or the next time it's asked.
-- The game's own words are "... (a secret value)" / "secret number value" and so on; an error
-- whose very text is secret counts too. On a build without secret values, never.
function ns.SecretError(err)
	if Secret(err) then return true end
	if type(err) ~= "string" then return false end
	local S = _G.C_Secrets
	if S and type(S.HasSecretRestrictions) == "function" then
		local ok, has = pcall(S.HasSecretRestrictions)
		if ok and has == false then return false end
	end
	return err:find("secret", 1, true) ~= nil
end

-- fn() again once the game may hand the value back: as a fight ends (PLAYER_REGEN_ENABLED) or an
-- addon restriction lifts (ADDON_RESTRICTION_STATE_CHANGED to Inactive). One wait per key and
-- sub (a function and the frame it was given, say), so every frame stopped gets its own retry;
-- a repeat ask while it waits is dropped. Events only: a value still hidden then waits for the
-- next such event, never a poll.
do
	local NONE = {}
	local waiting = {}            -- key -> { [sub] = true }
	local list = {}
	local function Flush()
		if #list == 0 then return end
		local run = list
		list, waiting = {}, {}
		for i = 1, #run do xpcall(run[i], geterrorhandler()) end
	end
	function ns.AfterSecret(fn, key, sub)
		if type(fn) ~= "function" then return end
		if key == nil or Secret(key) then key = fn end
		if sub == nil or Secret(sub) then sub = NONE end
		local set = waiting[key]
		if not set then
			set = {}
			waiting[key] = set
		end
		-- (Bounded: a work asked with a new closure each time can't pile up past a few hundred
		-- before the next such event; its own next call tries again anyway.)
		if set[sub] or #list >= 300 then return end
		set[sub] = true
		list[#list + 1] = fn
	end
	local ends = CreateFrame("Frame")
	ends:RegisterEvent("PLAYER_REGEN_ENABLED")
	-- (Not on every build: asked safely.)
	pcall(ends.RegisterEvent, ends, "ADDON_RESTRICTION_STATE_CHANGED")
	ends:SetScript("OnEvent", function(_, event, _, state)
		if event == "ADDON_RESTRICTION_STATE_CHANGED" then
			local E = _G.Enum and _G.Enum.AddOnRestrictionState
			if Secret(state) or state ~= (E and E.Inactive or 0) then return end
		end
		-- (After this event's dispatch: the game sends it mid-change.)
		if #list > 0 then C_Timer.After(0, Flush) end
	end)
end

-- A pack's skin whose addon loads in a fight: run at once (DaylightUI's own call, which waits for
-- the fight's end, then finds it done: ns.Pack). Only once DaylightUI has handed over its Kit.
do
	local byFolder = {}
	function ns.InFightLoad(folder, skin)
		if type(folder) ~= "string" or type(skin) ~= "function" then return end
		local list = byFolder[folder]
		if not list then
			list = {}
			byFolder[folder] = list
		end
		list[#list + 1] = skin
	end
	-- (Through the same secret handling as every pack's work: a secret value stops it without a
	-- broken skin or a chat line, and it runs again as the restriction ends; the skin itself only
	-- dresses once.)
	local missed
	local function LoadError(err)
		if ns.SecretError(err) then
			missed = true
			return
		end
		geterrorhandler()(err)
	end
	local function Load(skin)
		missed = false
		xpcall(skin, LoadError, ns.Kit)
		if missed then
			missed = false
			ns.AfterSecret(function() if ns.Kit then Load(skin) end end, skin)
		end
	end
	local loads = CreateFrame("Frame")
	loads:RegisterEvent("ADDON_LOADED")
	loads:SetScript("OnEvent", function(_, _, name)
		local list = byFolder[name]
		if not list or not InCombatLockdown() or not ns.Kit then return end
		for i = 1, #list do Load(list[i]) end
	end)
end

-- A pass that found the Kit still walking its window: asked again a moment later (delay, default
-- 0.1 s), or, in a fight, once it's over (the Kit pauses its walks in a fight, so asking again
-- every moment until then would be a poll). id: one wait per id in a fight.
function ns.AfterWalk(id, fn, delay)
	if type(fn) ~= "function" then return end
	if InCombatLockdown() then
		ns.OutOfCombat(fn, id)
	else
		C_Timer.After(delay or 0.1, fn)
	end
end
