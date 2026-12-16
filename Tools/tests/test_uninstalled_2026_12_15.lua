-- luacheck: ignore 111 112 113 (the stand-in's globals, set and read here)
-- The 2026-12-15 audit of addons not installed here, from their CurseForge files (read only). Each
-- part runs the pack's real lines on stand-ins named from the addon's own source, and fails on the
-- code before the audit:
-- 1. Guildy 1.33.0: the Events tab's Sign-up hint box (UI/TabEvents.lua UI.EditEventHint, a W.Box
--    named _G.GuildyEventHintBox like Set main's) is watched by name and dressed as a dialog.
-- 2. Kerzo Classic Quest Log 7.2.0: the bulk bar's new Pin button (paneles/registroMisiones.lua,
--    barraMasiva.BotonFijar, UIPanelButtonTemplate) is dressed with Close, Hide and Abandon.
-- 3. Keep or Toss 2.11.0: its Field Notes look (KeepOrTossDB.look "notes", FieldNotes.lua's chooser)
--    is left as drawn: the journal, Make Room, the loot card and its question get no shell. The
--    game's-own-windows look is still dressed.
-- 4. ALL THE THINGS 5.5.6: the "Ignore in Tooltip Fillers" box, made after the options pass (its
--    Fill.DefinedSettings handler, Interface - Fillers.lua), is dressed the frame after its page shows.
local out, fails, checks = {}, {}, 0
local function check(tag, ok, detail)
	checks = checks + 1
	out[#out + 1] = (ok and "ok   " or "FAIL ") .. tag .. (detail ~= nil and ("  [" .. tostring(detail) .. "]") or "")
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
local function Env(vars)
	local env = setmetatable(vars, { __index = _G })
	env._G = env
	return env
end
local function Run(code, env, name, ...)
	if not code then return nil end
	local fn, err = loadstring(code, "@" .. name)
	check(name .. " compiles", fn ~= nil, err)
	if not fn then return nil end
	setfenv(fn, env)
	local ok, got = pcall(fn, ...)
	check(name .. " runs", ok, not ok and got or nil)
	return ok and got or nil
end

local function Frame(kind, parent)
	local f = { scripts = {}, shown = true, kind = kind or "Frame", kids = {}, parent = parent }
	if parent then table.insert(parent.kids, f) end
	function f.GetObjectType(self) return self.kind end
	function f.GetChildren(self) return unpack(self.kids) end
	function f.GetParent(self) return self.parent end
	function f.HookScript(self, s, fn) self.scripts[s] = self.scripts[s] or {} table.insert(self.scripts[s], fn) end
	function f.Fire(self, s, ...) for _, fn in ipairs(self.scripts[s] or {}) do fn(self, ...) end end
	function f.IsShown(self) return self.shown end
	function f.IsVisible(self) return self.shown and (not self.parent or self.parent:IsVisible()) end
	function f.SetColorTexture() end
	return f
end
local function Usable(x) return type(x) == "table" and type(x.GetObjectType) == "function" end
local function Kind(x) return Usable(x) and x:GetObjectType() or nil end
local function IsTexture(x) return Kind(x) == "Texture" end

-- 1. Guildy ----------------------------------------------------------------------------------------
do
	local packs, watched, dialogs = {}, {}, {}
	local ns = { Pack = function(_, _, fn) packs[#packs + 1] = fn end,
		Watch = function(_, name, fn) if type(name) == "string" then watched[name] = fn end end,
		WatchNow = function() end, OnLoad = function() end, HookOnce = function() return true end,
		ScriptOnce = function() return true end, me = { On = function() end } }
	local env = Env({ ns = ns, KEY = "Guildy", Usable = Usable, On = function() return true end,
		Guard = function(fn, ...) return fn(...) end, Dialog = function(f) dialogs[f] = true end,
		Window = function() end, Ding = function() end, Away = function() end, RepaintSoon = function() end,
		Clear = function() end, Embedded = function() return true end, SafeBool = function(v) return v end,
		SafeNumber = function(v) return v end, C_Timer = { After = function() end } })
	Run(Cut("Packs/Guildy.lua", 'ns.Pack(KEY, "Guildy", function(K)', "\nend, CAPS)", "\nend, CAPS)"), env, "Guildy.lua(Pack)")
	if packs[1] then packs[1]({}) end
	check("1. Guildy: the Sign-up hint box watched by name", type(watched.GuildyEventHintBox) == "function")
	local box = Frame()
	if watched.GuildyEventHintBox then watched.GuildyEventHintBox(box, {}) end
	check("1. Guildy: ... and dressed as its other boxes are", dialogs[box] == true)
	check("1. Guildy: Set main still watched", type(watched.GuildyMyMainBox) == "function")
end

-- 2. Kerzo Classic Quest Log ----------------------------------------------------------------------
do
	local buttons = {}
	local ns = { Once = function() return false end }
	local nop = function() end
	local env = Env({ ns = ns, Usable = Usable, On = function() return true end, EraseNine = nop, Erase = nop,
		Track = nop, ListRow = nop, Tint = nop, Wash = nop, Ink = nop,
		TextButton = function(b) if b then buttons[b] = true end end })
	local List = Run(Cut("Packs/KerzoClassicQuestLog.lua", "local function List(kql, Kit)", "\nlocal function Search(kql, Kit)",
		"\nreturn List"), env, "KerzoClassicQuestLog.lua(List)")
	local p = Frame()
	p.BarraMasiva = Frame("Frame", p)
	for _, k in ipairs({ "BotonCerrar", "BotonOcultar", "BotonAbandonar", "BotonFijar" }) do
		p.BarraMasiva[k] = Frame("Button", p.BarraMasiva)
	end
	if List then List({ RegistroMisiones = p }, {}) end
	check("2. KCQL 7.2: the bulk bar's Pin button dressed", buttons[p.BarraMasiva.BotonFijar] == true)
	check("2. KCQL: ... with Close, Hide and Abandon", buttons[p.BarraMasiva.BotonCerrar] and buttons[p.BarraMasiva.BotonOcultar]
		and buttons[p.BarraMasiva.BotonAbandonar] and true or false)
end

-- 3. Keep or Toss ---------------------------------------------------------------------------------
local function KeepOrToss(db)
	KeepOrTossDB = db
	local watched, kit = {}, { windows = {} }
	function kit.Window(f) kit.windows[f] = true end
	function kit.Inset() end
	local ns = { ok = true, Usable = Usable, IsTexture = IsTexture,
		PackKit = function() return { On = function() return true end } end,
		OnceFor = function() local seen = {} return function(f, k) local key = tostring(f) .. k if seen[key] then return false end seen[key] = true return true end end,
		Watch = function(_, what, fn) watched[#watched + 1] = { what, fn } end,
		Controls = function() return false end, Kit = kit, Shell = function(f) kit.windows[f] = true end,
		NoBackdrop = function() end, ScriptOnce = function() return true end, HookOnce = function() return true end,
		Clicks = function() end, Queue = function(_, fn) fn() end, Guard = function(fn, ...) return fn(...) end,
		SafeBool = function(v) return v end, me = { On = function() end } }
	local env = Env({ UIParent = Frame() })
	Run(Read("Packs/KeepOrTossWindow.lua"), env, "KeepOrTossWindow.lua", "DaylightAddonSkins", ns)
	if ns.KeepOrTossNative then ns.KeepOrTossNative.Start() end
	local function Fn(name)
		for _, w in ipairs(watched) do if w[1] == name then return w[2] end end
	end
	local shell, card = Frame(), Frame()
	local journal, loot = Fn("KeepOrTossNativeWindow"), Fn("KeepOrTossLootRoomWindow")
	if journal then journal(shell, kit) end
	if loot then loot(card, kit) end
	-- Make Room: the watch's own test of its frame.
	local room = Frame()
	room.nativeChrome = Frame()
	env.KeepOrTossMakeRoom = room
	local roomFound
	for _, w in ipairs(watched) do if type(w[1]) == "function" then roomFound = w[1]() end end
	return kit.windows[shell] == true, kit.windows[card] == true, roomFound ~= nil
end
do
	local j, c, r = KeepOrToss({ theme = "blizzard", looksRetired = true, look = "notes" })
	check("3. Keep or Toss Field Notes: the journal left as drawn", j == false)
	check("3. Keep or Toss Field Notes: the loot card left as drawn", c == false)
	check("3. Keep or Toss Field Notes: Make Room not looked for", r == false)
	j = KeepOrToss({ theme = "blizzard", looksRetired = true, trialLook = "notes" })
	check("3. Keep or Toss: a tester's trial Field Notes too", j == false)
	j, c, r = KeepOrToss({ theme = "blizzard", looksRetired = true })
	check("3. Keep or Toss game's look: the journal dressed", j == true)
	check("3. Keep or Toss game's look: the loot card dressed", c == true)
	check("3. Keep or Toss game's look: Make Room found", r == true)
	j = KeepOrToss({ theme = "blizzard", looksRetired = true, look = "blizzard" })
	check("3. Keep or Toss: the game's look picked again: dressed", j == true)
end

-- 4. ALL THE THINGS -------------------------------------------------------------------------------
do
	local queued, boxes = {}, {}
	local kit = { EditBox = function(f, host) boxes[f] = host end, ScrollBar = function() end, BareButton = function() end }
	local ns = { Kit = kit, Enabled = function() return true end, IsScrollBar = function() return false end,
		Slider = function() end, OldDropdown = function() end,
		ScriptOnce = function(frame, script, fn) frame:HookScript(script, fn) return true end,
		Queue = function(name, fn) queued[name] = fn end }
	local panel = Frame()
	local settings = { Objects = {} }
	local env = Env({ ns = ns, KEY = "AllTheThings", Usable = Usable, Kind = Kind, IsTexture = IsTexture,
		dressed = setmetatable({}, { __mode = "k" }), On = function() return true end, Controls = function() return true end,
		ModeArrow = function() return false end, App = function() return { Settings = settings } end,
		SettingsPanel = panel, InCombatLockdown = function() return false end })
	local OptionsPages = Run(Cut("Packs/AllTheThings.lua", "local function Part(Kit, f, host, depth)",
		"\n-- ---------------------------------------------------------------------------------------------\n-- The Information page",
		"\nreturn OptionsPages"), env, "AllTheThings.lua(OptionsPages)")
	local function Box(parent)
		local b = Frame("EditBox", parent)
		b.Left, b.Right = Frame("Texture"), Frame("Texture")
		return b
	end
	local page = Frame("Frame", panel)
	page.category = {}
	local content = Frame("Frame", page)
	local early = Box(content)
	settings.Objects[1] = page
	if OptionsPages then OptionsPages() end
	check("4. ATT: a page's box there at load dressed (as before)", boxes[early] == panel)
	-- 5.5.6's Fillers box, made by Fill.DefinedSettings after that pass.
	local late = Box(content)
	page.shown = false
	page.shown = true
	page:Fire("OnShow")
	for _, fn in pairs(queued) do fn() end
	check("4. ATT 5.5.6: the Fillers page's late box dressed after the page shows", boxes[late] == panel)
	local n = 0
	kit.EditBox = function() n = n + 1 end
	page:Fire("OnShow")
	for _, fn in pairs(queued) do fn() end
	check("4. ATT: no box dressed twice", n == 0, n)
end

return table.concat(out, "\n") .. string.format("\n%s: %d checks, %d failed%s",
	#fails == 0 and "PASS" or "FAIL", checks, #fails, #fails > 0 and (" (" .. table.concat(fails, "; ") .. ")") or "")
