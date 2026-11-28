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
