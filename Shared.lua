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
--     pack left out: the pack being dressed as it's called (as ns.HookOnce), else none: always.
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
	if pack == nil and ns.CurrentPack then pack = ns.CurrentPack() end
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

-- ---------------------------------------------------------------------------------------------
-- The helpers most packs open with (each was a local copy in every pack)
--
--   ns.Kind(x)        x's object type, nil for anything not ns.Usable
--   ns.IsTexture(x)   a usable Texture
--   ns.Pixel(tex, h)  a height in whole screen pixels (PixelUtil, when the game has it)
--   ns.FontOf(Kit, fs) Kit.Font(fs) on a FontString or EditBox that has a font already
--   ns.SV()           this plugin's saved table (made when it's missing): Core.lua's
--   ns.PackKit(key) -> kit, one per key:
--     kit.On()                  ns.Enabled(key)
--     kit.Controls()            ns.Controls(key)
--     kit.Ink(fs, name)         a FontString in DaylightUI's ink `name`
--     kit.Wash(tex, alpha)      a texture as a flat white wash
--     kit.Tint(tex, ink)        a texture's own shape, gray, in an ink (the text ink)
--     kit.Near(r, g, b, c, tol) r, g, b within tol (0.03) of c
-- ---------------------------------------------------------------------------------------------

local Usable = ns.Usable
local abs = math.abs

local function Kind(x) return Usable(x) and x:GetObjectType() or nil end
ns.Kind = Kind

local function IsTexture(x) return Kind(x) == "Texture" end
ns.IsTexture = IsTexture

function ns.Pixel(tex, h)
	if PixelUtil and PixelUtil.SetHeight then PixelUtil.SetHeight(tex, h) else tex:SetHeight(h) end
end
local Pixel = ns.Pixel

function ns.FontOf(Kit, fs)
	local k = Kind(fs)
	if k ~= "FontString" and k ~= "EditBox" then return end
	local ok, _, size = pcall(fs.GetFont, fs)
	if ok and type(size) == "number" and size > 0 then Kit.Font(fs) end
end

local function KitInk(fs, name)
	if Kind(fs) ~= "FontString" then return end
	local c = ns.Colors()[name]
	if c then fs:SetTextColor(c[1], c[2], c[3]) end
end

local function KitWash(tex, alpha)
	if not IsTexture(tex) then return end
	tex:SetColorTexture(1, 1, 1, alpha)
	tex:SetBlendMode("BLEND")
end

local function KitTint(tex, ink)
	if not IsTexture(tex) then return end
	tex:SetDesaturated(true)
	local c = ns.Colors()[ink or "TEXT"]
	if c then tex:SetVertexColor(c[1], c[2], c[3]) end
end

local function KitNear(r, g, b, c, tol)
	tol = tol or 0.03
	return type(r) == "number" and abs(r - c[1]) <= tol and abs(g - c[2]) <= tol and abs(b - c[3]) <= tol
end

--   ns.OnceFor(key, usable) -> once, set
--     A pack's own "done once" list (weak keys), apart from ns.Once's shared one: once(x) is true
--     the first time for x, false after (and for x = nil / false; usable = true: for anything not
--     ns.Usable). once(x, what): once per x and what (no test of x). set is the list itself, for
--     the pack to read (or mark) directly. key only names whose it is: every call makes a new
--     list, two packs with one key keep two.
function ns.OnceFor(_key, usable)
	local set = setmetatable({}, { __mode = "k" })
	local function once(x, what)
		if what ~= nil then
			local d = set[x]
			if not d then
				d = {}
				set[x] = d
			end
			if d[what] then return false end
			d[what] = true
			return true
		end
		if usable then
			if not Usable(x) or set[x] then return false end
		elseif not x or set[x] then
			return false
		end
		set[x] = true
		return true
	end
	return once, set
end

local packKits = {}
function ns.PackKit(key)
	local kit = packKits[key]
	if kit then return kit end
	kit = {
		On = function() return ns.Enabled(key) end,
		Controls = function() return ns.Controls(key) end,
		Ink = KitInk, Wash = KitWash, Tint = KitTint, Near = KitNear,
	}
	packKits[key] = kit
	return kit
end

-- ---------------------------------------------------------------------------------------------
-- Pieces of the DaylightUI look the packs draw the same way
-- ---------------------------------------------------------------------------------------------

--   ns.SliderLook(slider, pack, opts) -> s
--     DaylightUI's slider drawn from plain textures (its own art isn't ours to use): a thin track,
--     the accent fill up to a round masked knob (on the game's thumb, so it follows the value by
--     itself) that grows under the mouse. Once per slider and pack; s (the slider's look, made
--     now or before) = { track, fill, knob, thumb, paint }, nil for a slider that has no thumb.
--     s.paint() puts the accent on the fill again (and dims the knob while grayed, unless dim =
--     false). opts (all optional):
--       slider = true    only a Slider (by its object type)
--       backdrop = true  its backdrop off first
--       hide = "kill" | "alpha"  its other textures (its own track) out of sight: ns.Kill, or
--                        only see-through
--       thumb = false    the game's thumb left as it is (the default makes it see-through)
--       track = false    no track and no fill: the knob alone
--       pixel = false    heights set plainly (the default: in whole pixels)
--       bare = true      drawn only: no paint now and no scripts hooked (the pack paints s from
--                        a pass of its own)
--       dim = false      s.paint() only fills, and isn't hooked to OnEnable / OnDisable
--       size, hover      the knob's size, and under the mouse (12, 14)
--   ns.SliderPaintAll(pack)  s.paint() for every slider of pack's
local function PlainHeight(tex, h) tex:SetHeight(h) end

local KNOB_MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local sliderLooks = {}   -- pack -> { slider -> s } (weak)
local NO_OPTS = {}

function ns.SliderLook(slider, pack, opts)
	opts = opts or NO_OPTS
	local looks = sliderLooks[pack or false]
	if not looks then
		looks = setmetatable({}, { __mode = "k" })
		sliderLooks[pack or false] = looks
	end
	if looks[slider] then return looks[slider] end
	if not ns.Usable(slider) or (opts.slider and slider:GetObjectType() ~= "Slider") then return end
	local thumb = slider.GetThumbTexture and slider:GetThumbTexture()
	if not IsTexture(thumb) then return end
	local s = { thumb = thumb }
	looks[slider] = s
	if opts.backdrop and slider.GetBackdrop and slider:GetBackdrop() then ns.NoBackdrop(slider) end
	if opts.hide then
		local kill = opts.hide == "kill"
		for i = 1, slider:GetNumRegions() do
			local r = select(i, slider:GetRegions())
			if r ~= thumb and IsTexture(r) then
				if kill then ns.Kill(r) else r:SetAlpha(0) end
			end
		end
	end
	if opts.thumb ~= false then thumb:SetAlpha(0) end
	local Height = opts.pixel == false and PlainHeight or Pixel
	if opts.track ~= false then
		local track = slider:CreateTexture(nil, "ARTWORK")
		track:SetColorTexture(1, 1, 1, 0.14)
		track:SetPoint("LEFT", slider, "LEFT", 0, 0)
		track:SetPoint("RIGHT", slider, "RIGHT", 0, 0)
		Height(track, 4)
		local fill = slider:CreateTexture(nil, "ARTWORK", nil, 1)
		fill:SetPoint("LEFT", track, "LEFT", 0, 0)
		fill:SetPoint("RIGHT", thumb, "CENTER", 0, 0)
		Height(fill, 4)
		s.track, s.fill = track, fill
	end
	local size, hover = opts.size or 12, opts.hover or 14
	local knob = slider:CreateTexture(nil, "OVERLAY")
	knob:SetColorTexture(1, 1, 1, 1)
	knob:SetSize(size, size)
	knob:SetPoint("CENTER", thumb, "CENTER", 0, 0)
	local mask = slider:CreateMaskTexture()
	mask:SetTexture(KNOB_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:SetAllPoints(knob)
	knob:AddMaskTexture(mask)
	s.knob = knob
	local dim = opts.dim ~= false
	function s.paint()
		if s.fill then ns.FillAccent(s.fill, 1, nil, pack) end
		if dim then
			knob:SetVertexColor(1, 1, 1, (not slider.IsEnabled or slider:IsEnabled()) and 1 or 0.4)
		end
	end
	if opts.bare then return s end
	s.paint()
	ns.ScriptOnce(slider, "OnEnter", function() knob:SetSize(hover, hover) end, pack)
	ns.ScriptOnce(slider, "OnLeave", function() knob:SetSize(size, size) end, pack)
	ns.ScriptOnce(slider, "OnShow", s.paint, pack)
	if dim then
		ns.ScriptOnce(slider, "OnEnable", s.paint, pack)
		ns.ScriptOnce(slider, "OnDisable", s.paint, pack)
	end
	return s
end

function ns.SliderPaintAll(pack)
	local looks = sliderLooks[pack or false]
	if not looks then return end
	for _, s in pairs(looks) do s.paint() end
end
