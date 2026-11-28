-- Addon Skins: services the packs share, each watching something once for every pack that asks
-- (loaded right after Core.lua, whose main chunk is at Lua 5.1's limit of locals).
--
--   ns.OnAce(method, fn, pack)
--     fn(AceGUI, ...) after each AceGUI:method(...) (post-hook). AceGUI is shared and a newer copy
--     may replace it when another addon loads (its functions made again in the same table, under
--     a higher minor version): hooked once per AceGUI minor, again only when that changes. (Told by
--     the version, not by the function: DaylightUI's Ace3 look post-hooks the same functions, so a
--     function that isn't the one hooked here is most often its wrapper round ours, and hooking
--     that again on every addon load would pile the wrappers up.) Runs whichever packs are on,
--     the Ace3 inks' included; each fn run for its `pack` (skipped while it's off, an error
--     switching it off: Core.lua's Broken skins). pack = nil: run always, still guarded.
--   ns.OnAceWidget(fn, pack)   RegisterAsWidget and RegisterAsContainer (each widget as it's made)
--   ns.OnAceRelease(fn, pack)  Release (a widget handed back to its pool)
--   ns.OnAceReady(fn, pack)    fn(AceGUI) once, the first time AceGUI is there (now, or as the
--                              addon carrying it loads)
--
--   ns.Clicks(id, fn, pack, down)
--     fn(button) on each mouse button let go anywhere (the game's GLOBAL_MOUSE_UP; down = true:
--     GLOBAL_MOUSE_DOWN, pressed), until ns.Clicks(id, nil) (or nil, down) takes it off again.
--     id = anything (a string, a frame); a second fn for the same id replaces the first. One
--     event frame for every listener, the event registered only while one is on. Each fn runs
--     at once (in the event, as a frame of its own did), for its `pack` (Core.lua's Broken skins);
--     pack = nil: always.
local _, ns = ...
if not ns.ok then return end

local type, ipairs, pairs = type, ipairs, pairs
local RunFor = ns.RunFor

-- ---------------------------------------------------------------------------------------------
-- AceGUI
-- ---------------------------------------------------------------------------------------------

local aceFns = {}        -- method -> { { fn, pack }, ... }
local aceRunners = {}    -- method -> the one hook function on it
local aceHooked = {}     -- method -> the AceGUI minor its hook is on
local aceReady = {}      -- { { fn, pack }, ... } still waiting for AceGUI
local aceLoads

local function AceGUI()
	if type(LibStub) ~= "table" then return nil end
	return LibStub("AceGUI-3.0", true)
end

local function Runner(method)
	local runner = aceRunners[method]
	if runner then return runner end
	runner = function(...)
		local list = aceFns[method]
		for i = 1, #list do
			local e = list[i]
			RunFor(e[2], e[1], ...)
		end
	end
	aceRunners[method] = runner
	return runner
end

local function AceHook()
	local AG, minor = AceGUI()
	if type(AG) ~= "table" then return end
	for method in pairs(aceFns) do
		if aceHooked[method] ~= minor and type(AG[method]) == "function" then
			aceHooked[method] = minor
			hooksecurefunc(AG, method, Runner(method))
		end
	end
	if #aceReady > 0 then
		local list = aceReady
		aceReady = {}
		for _, e in ipairs(list) do RunFor(e[2], e[1], AG) end
	end
end

local function AceListen()
	if aceLoads then return end
	aceLoads = CreateFrame("Frame")
	aceLoads:RegisterEvent("ADDON_LOADED")
	aceLoads:SetScript("OnEvent", AceHook)
end

function ns.OnAce(method, fn, pack)
	if type(method) ~= "string" or type(fn) ~= "function" then return end
	local list = aceFns[method]
	if not list then
		list = {}
		aceFns[method] = list
	end
	list[#list + 1] = { fn, pack }
	AceListen()
	AceHook()
end

function ns.OnAceWidget(fn, pack)
	ns.OnAce("RegisterAsWidget", fn, pack)
	ns.OnAce("RegisterAsContainer", fn, pack)
end

function ns.OnAceRelease(fn, pack)
	ns.OnAce("Release", fn, pack)
end

function ns.OnAceReady(fn, pack)
	if type(fn) ~= "function" then return end
	aceReady[#aceReady + 1] = { fn, pack }
	AceListen()
	AceHook()
end

-- ---------------------------------------------------------------------------------------------
-- Clicks
-- ---------------------------------------------------------------------------------------------

local clickSubs = { GLOBAL_MOUSE_UP = {}, GLOBAL_MOUSE_DOWN = {} }   -- event -> { id -> entry }
local clickOrder = { GLOBAL_MOUSE_UP = {}, GLOBAL_MOUSE_DOWN = {} }  -- event -> { entry, ... }
local clickScratch = {}
local clickFrame

local function ClickEvent(_, event, button)
	local order = clickOrder[event]
	local subs = clickSubs[event]
	if not order then return end
	-- (A copy: a listener may take itself, or another, off as it runs.)
	local n = #order
	for i = 1, n do clickScratch[i] = order[i] end
	for i = 1, n do
		local e = clickScratch[i]
		clickScratch[i] = nil
		if subs[e[1]] == e then RunFor(e[3], e[2], button) end
	end
end

function ns.Clicks(id, fn, pack, down)
	if id == nil then return end
	local event = down and "GLOBAL_MOUSE_DOWN" or "GLOBAL_MOUSE_UP"
	local subs, order = clickSubs[event], clickOrder[event]
	local old = subs[id]
	if type(fn) == "function" then
		if old then
			old[2], old[3] = fn, pack
			return
		end
		local e = { id, fn, pack }
		subs[id] = e
		order[#order + 1] = e
		if not clickFrame then
			clickFrame = CreateFrame("Frame")
			clickFrame:SetScript("OnEvent", ClickEvent)
		end
		if #order == 1 then clickFrame:RegisterEvent(event) end
	elseif old then
		subs[id] = nil
		for i = #order, 1, -1 do
			if order[i] == old then table.remove(order, i) break end
		end
		if #order == 0 and clickFrame then clickFrame:UnregisterEvent(event) end
	end
end

-- The look-out for new windows (Core.lua's triggers): a burst of looks after every click.
if type(ns.ClickBurst) == "function" then ns.Clicks("Core:burst", ns.ClickBurst) end
