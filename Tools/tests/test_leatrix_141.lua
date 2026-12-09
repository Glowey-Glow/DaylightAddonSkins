-- luacheck: ignore 111 112 113 (the stand-in's globals, set and read here)
-- Leatrix Plus 1.60.41 (Packs/LeatrixPlus.lua):
-- 1. Its Import and Export button (LeaPlusLC:CreateImportExport: a bare button of three 12 x 2
--    gold bars that its own OnEnter / OnLeave / OnHide recolor with SetColorTexture) shows the
--    label ink, and the value ink under the mouse, after its own scripts ran (MenuBars). Buttons
--    of another shape are left alone.
-- 2. Its new Enhance XP Bar and Hide Bag Bar switches are in the hand-over list, against
--    Daylight UI's experience bar (InfoPanel xp.enabled) and its action bars' Bag bar setting
--    (bagBar), with both labels in all six languages; and, with Daylight UI on this machine,
--    xp.enabled and bagBar are still its settings. (On Daylight UI's real code, with the
--    Overlaps window, the list panel and the Add button: test_leatrix_dui.lua.)
local out, fails, checks = {}, {}, 0
local function check(tag, ok, detail)
	checks = checks + 1
	out[#out + 1] = (ok and "ok   " or "FAIL ") .. tag .. (detail and ("  [" .. tostring(detail) .. "]") or "")
	if not ok then fails[#fails + 1] = tag end
end

local ROOT = rawget(_G, "ADDON_ROOT") or "."
local function Read(path)
	local f = io.open(path, "rb")
	if not f then return nil end
	local s = f:read("*a")
	f:close()
	return s
end

local src = assert(Read(ROOT .. "/Packs/LeatrixPlus.lua"))
local a = src:find("-- (1.60.41) The Import and Export button", 1, true)
local b = a and src:find("-- A list box of 1.60.38", a, true)
check("LeatrixPlus.lua has the MenuBars block", a and b)
local chunk = src:sub(a, b - 1) .. "\nreturn MenuBars"

local LABEL, VALUE, GOLD = { 0.6, 0.6, 0.6 }, { 0.95, 0.95, 0.95 }, { 1, 0.82, 0 }

-- A texture stand-in: its color as SetColorTexture last set it.
local function Tex(w, h, layer)
	local t = { color = GOLD }
	function t.GetObjectType() return "Texture" end
	function t.GetDrawLayer() return layer end
	function t.GetWidth() return w end
	function t.GetHeight() return h end
	function t.SetColorTexture(_, r, g, bb) t.color = { r, g, bb } end
	return t
end

-- Leatrix Plus's button: its own scripts recolor the bars gold / white; HookScript runs after.
local function Button(regions, text)
	local btn = { scripts = {}, hooks = {}, over = false }
	function btn.GetObjectType() return "Button" end
	function btn.GetFontString() return text end
	function btn.GetRegions() return unpack(regions) end
	function btn.IsMouseOver() return btn.over end
	function btn.Fire(_, script)
		if btn.scripts[script] then btn.scripts[script](btn) end
		for _, fn in ipairs(btn.hooks[script] or {}) do fn(btn) end
	end
	local bars = {}
	for _, r in ipairs(regions) do if r.GetDrawLayer() == "ARTWORK" then bars[#bars + 1] = r end end
	local function SetHover(on)
		for _, bar in ipairs(bars) do bar:SetColorTexture(1, on and 1 or 0.82, on and 1 or 0) end
	end
	btn.scripts.OnEnter = function() SetHover(true) end
	btn.scripts.OnLeave = function() SetHover(false) end
	btn.scripts.OnHide = function() SetHover(false) end
	return btn
end

local env = setmetatable({
	ns = {
		Colors = function() return { LABEL = LABEL, VALUE = VALUE } end,
		SafeNumber = function(v) return v end,
		ScriptOnce = function(frame, script, fn)
			frame.hooks[script] = frame.hooks[script] or {}
			table.insert(frame.hooks[script], fn)
			return true
		end,
	},
	On = function() return true end,
	Kind = function(x) return type(x) == "table" and x.GetObjectType and x.GetObjectType() or nil end,
	IsTexture = function(x) return type(x) == "table" and x.GetObjectType and x.GetObjectType() == "Texture" end,
	looked = setmetatable({}, { __mode = "k" }),
	Each_ = function(fn, ...) for i = 1, select("#", ...) do fn((select(i, ...))) end end,
	KEY = "Leatrix_Plus",
}, { __index = _G })
local fn = assert(loadstring(chunk, "@LeatrixPlus.lua(MenuBars)"))
setfenv(fn, env)
local MenuBars = fn()

local function Same(c, want) return c[1] == want[1] and c[2] == want[2] and c[3] == want[3] end

local bars = { Tex(12, 2, "ARTWORK"), Tex(12, 2, "ARTWORK"), Tex(12, 2, "ARTWORK") }
local hover = Tex(20, 20, "BACKGROUND")
local btn = Button({ bars[1], bars[2], bars[3], hover })
MenuBars(btn)
check("the bars take the label ink at once", Same(bars[1].color, LABEL) and Same(bars[3].color, LABEL))
btn.over = true
btn:Fire("OnEnter")
check("under the mouse: the value ink, not its white", Same(bars[2].color, VALUE), table.concat(bars[2].color, ","))
btn.over = false
btn:Fire("OnLeave")
check("mouse gone: the label ink, not its gold", Same(bars[2].color, LABEL), table.concat(bars[2].color, ","))
btn:Fire("OnHide")
check("hidden: the label ink", Same(bars[1].color, LABEL))
check("its hover wash is left as it is", Same(hover.color, GOLD))

-- Another shape: two bars, or a button with words, keeps its own colors and gets no hooks.
local two = { Tex(12, 2, "ARTWORK"), Tex(12, 2, "ARTWORK") }
local other = Button(two)
MenuBars(other)
check("a two-bar button is left alone", Same(two[1].color, GOLD) and next(other.hooks) == nil)
local three = { Tex(12, 2, "ARTWORK"), Tex(12, 2, "ARTWORK"), Tex(12, 2, "ARTWORK") }
local worded = Button(three, {})
MenuBars(worded)
check("a button with words is left alone", Same(three[1].color, GOLD) and next(worded.hooks) == nil)

-- 2. The hand-over list.
check("Enhance XP Bar is handed over against Daylight UI's experience bar",
	src:find('C%("EnhanceXPBar", L%["Enhanced XP Bar"%].-has%("InfoPanel", "xp%.enabled"%)') ~= nil)
check("Hide Bag Bar is handed over against Daylight UI's Bag bar setting",
	src:find('C%("HideBagBar", L%["Hide the Bag Bar"%].-has%("ActionBars", "bagBar"') ~= nil)
for _, loc in ipairs({ "deDE", "esES", "frFR", "koKR", "ruRU", "zhCN" }) do
	local l = Read(ROOT .. "/Locales/" .. loc .. ".lua") or ""
	local ok = true
	for _, key in ipairs({ "Enhanced XP Bar", "Hide the Bag Bar", "its bag bar", "its experience bar with banked quest XP" }) do
		if not l:find('L["' .. key .. '"] = "', 1, true) then ok = false end
	end
	check(loc .. " has all four strings", ok)
end
local dui = Read("D:/World of Warcraft/_forever_/Interface/AddOns/DaylightUI_InfoPanel/Defaults.lua")
if dui then
	check("Daylight UI's InfoPanel still has xp.enabled", dui:find("xp = { enabled =", 1, true) ~= nil)
end
local barsSrc = Read("D:/World of Warcraft/_forever_/Interface/AddOns/DaylightUI_ActionBars/Defaults.lua")
if barsSrc then
	check("Daylight UI's Action Bars still has bagBar = \"hidden\" | \"shown\"",
		barsSrc:find('bagBar = "hidden"', 1, true) ~= nil and barsSrc:find('"shown"', 1, true) ~= nil)
end

out[#out + 1] = (#fails == 0 and "PASS" or "FAIL") .. ": " .. checks .. " checks, " .. #fails .. " failed"
return table.concat(out, "\n")
