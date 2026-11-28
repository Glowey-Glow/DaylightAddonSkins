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
-- for a secret; ns.SafeNumber(v, fallback) is a plain number or the fallback.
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
	if not ok then return true end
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

-- An error from reading a secret value in a fight: not the pack's fault, so it isn't put down as
-- a broken skin (the pack runs again as usual, and the fight's end lets the waiting work through).
function ns.SecretError(err)
	if not InCombatLockdown() or type(err) ~= "string" then return false end
	return err:find("secret", 1, true) ~= nil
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
	local loads = CreateFrame("Frame")
	loads:RegisterEvent("ADDON_LOADED")
	loads:SetScript("OnEvent", function(_, _, name)
		local list = byFolder[name]
		if not list or not InCombatLockdown() or not ns.Kit then return end
		for i = 1, #list do xpcall(list[i], geterrorhandler(), ns.Kit) end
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
