-- dui: Skins
-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Kerzo Classic Quest Log 8 and Kerzo Quest Expansion 3.1 themselves (their own files, library and
-- xml included, read where KERZO_ADDONS points: a folder that holds both), on Daylight UI's real
-- Window Skins. Without that folder it only says so and passes (test_kerzo_v8_dui.lua has the
-- library's shared frames as stand-ins). The xml is read by the small reader below; game templates are their named
-- parts only.
local base = os.getenv("KERZO_ADDONS")
local function Read(p)
	local fh = io.open(p, "rb")
	if not fh then return nil end
	local s = fh:read("*a")
	fh:close()
	return (s:gsub("^\239\187\191", ""):gsub("\r\n", "\n"))
end
local KCQL, KQE = base and base .. "/Kerzo Classic Quest Log", base and base .. "/Kerzo Quest Expansion"
if not base or not Read(KCQL .. "/Kerzo Classic Quest Log.toc") then
	return "no Kerzo addons at KERZO_ADDONS: nothing to run\nPASS: 0 checks, 0 failed"
end
local out, fails, checks, FAILED, NOTES = {}, {}, 0, {}, {}
local function check(tag, ok, detail)
	checks = checks + 1
	out[#out + 1] = (ok and "ok   " or "FAIL ") .. tag .. (detail ~= nil and ("  [" .. tostring(detail) .. "]") or "")
	if not ok then fails[#fails + 1] = tag end
end

-- The client, where the harness is simpler.
local VERBS = { "Set", "Get", "Is", "Has", "Enable", "Disable", "Register", "Unregister", "Clear", "Create", "Show", "Hide",
	"Hook", "Start", "Stop", "Add", "Remove", "Raise", "Lower", "Play", "Click", "Lock", "Unlock", "Insert", "Highlight",
	"Toggle", "Adjust", "Can", "Does", "Update", "Append", "Num", "Execute", "Run", "Finish", "Restart", "Pause", "Reset",
	"SecureHook", "Propagate", "Desaturate", "Apply", "Max", "Copy", "Intersects", "Reset", "Rotate", "Generate", "Open", "Close", "Setup" }
do
	local mt = getmetatable(UIParent)
	local idx = mt.__index
	local function region(kind)
		return function(s, name, layer, _, sub)
			local r = idx(s, "Create" .. kind)(s, name)
			rawset(r, "__layer", layer or "ARTWORK")
			rawset(r, "__sub", sub or 0)
			return r
		end
	end
	local function slot(k)
		return function(s, t)
			if type(t) ~= "table" then
				local r = rawget(s, k)
				if not r then
					r = s:CreateTexture(nil, k == "__htex" and "HIGHLIGHT" or "ARTWORK")
					rawset(s, k, r)
				end
				if t ~= nil then r:SetTexture(t) end
			else
				rawset(s, k, t)
			end
		end
	end
	local M = {
		CreateTexture = region("Texture"), CreateFontString = region("FontString"),
		GetDrawLayer = function(s) return rawget(s, "__layer") or "ARTWORK", rawget(s, "__sub") or 0 end,
		SetDrawLayer = function(s, l, n) rawset(s, "__layer", l) rawset(s, "__sub", n or 0) end,
		SetColorTexture = function(s, r, g, b, a) rawset(s, "__ctex", { r, g, b, a or 1 }) rawset(s, "__atlas", nil) end,
		SetTexture = function(s, f) rawset(s, "__file", f) rawset(s, "__ctex", nil) rawset(s, "__atlas", nil) end,
		GetTexture = function(s) return rawget(s, "__file") end,
		SetAtlas = function(s, a) rawset(s, "__atlas", a) rawset(s, "__ctex", nil) end,
		GetAtlas = function(s) return rawget(s, "__atlas") end,
		SetVertexColor = function(s, r, g, b, a) rawset(s, "__vcolor", { r, g, b, a or 1 }) end,
		GetVertexColor = function(s) local c = rawget(s, "__vcolor") or { 1, 1, 1, 1 } return c[1], c[2], c[3], c[4] or 1 end,
		SetBackdrop = function(s, b) rawset(s, "__bd", b or false) end,
		GetBackdrop = function(s) return rawget(s, "__bd") or nil end,
		AddMaskTexture = function(s) rawset(s, "__masks", (rawget(s, "__masks") or 0) + 1) end,
		GetNumMaskTextures = function(s) return rawget(s, "__masks") or 0 end,
		SetBackdropColor = function(s, ...) rawset(s, "__bcolor", { ... }) end,
		SetBackdropBorderColor = function(s, ...) rawset(s, "__bborder", { ... }) end,
		SetNormalTexture = slot("__ntex"), SetPushedTexture = slot("__ptex"), SetHighlightTexture = slot("__htex"),
		SetDisabledTexture = slot("__dtex"),
		GetNormalTexture = function(s) return rawget(s, "__ntex") end, GetPushedTexture = function(s) return rawget(s, "__ptex") end,
		GetHighlightTexture = function(s) return rawget(s, "__htex") end, GetDisabledTexture = function(s) return rawget(s, "__dtex") end,
	}
	mt.__index = function(self, k)
		if M[k] then return M[k] end
		local v = idx(self, k)
		if type(v) == "function" and type(k) == "string" then
			for _, verb in ipairs(VERBS) do if k:sub(1, #verb) == verb then return v end end
			if k:find("^[A-Z]") or k:find("^_") then
				-- (A key no widget method starts like: a part this frame doesn't have.)
				if not ({ UseNone = 1 })[k] and not k:find("^At") and k ~= "ScrollToBottom" then return nil end
			end
		end
		return v
	end
end

-- ---- The xml reader ----
local TPL = {}
local function attrs(s)
	local a = {}
	for k, v in s:gmatch("([%w_:]+)%s*=%s*\"([^\"]*)\"") do a[k] = v:gsub("&quot;", '"'):gsub("&amp;", "&") end
	return a
end
local function parse(src)
	src = src:gsub("<!%-%-.-%-%->", "")
	local root = { tag = "root", kids = {} }
	local stack, pos = { root }, 1
	while true do
		local a, b, close, tag, rest, selfc = src:find("<(/?)([%w_]+)([^<>]-)(/?)>", pos)
		if not a then break end
		local top = stack[#stack]
		top.text = (top.text or "") .. src:sub(pos, a - 1)
		if close == "/" then
			table.remove(stack)
		else
			local n = { tag = tag, a = attrs(rest), kids = {} }
			top.kids[#top.kids + 1] = n
			if selfc ~= "/" then stack[#stack + 1] = n end
		end
		pos = b + 1
	end
	return root
end
local function child(n, tag) for _, k in ipairs(n.kids) do if k.tag == tag then return k end end end
local function unesc(s) return (s:gsub("&lt;", "<"):gsub("&gt;", ">"):gsub("&amp;", "&")) end
local GAME = {
	UIPanelButtonTemplate = { "Left", "Middle", "Right" }, MagicButtonTemplate = { "Left", "Middle", "Right" },
	InputBoxTemplate = { "Left", "Middle", "Right" },
}
local function parts(f, inherits)
	for name in (inherits or ""):gmatch("[%w_]+") do
		for _, k in ipairs(GAME[name] or {}) do rawset(f, k, f:CreateTexture(nil, "BACKGROUND")) end
		if name == "ButtonFrameTemplate" then
			for _, k in ipairs({ "NineSlice", "Inset", "TitleContainer", "PortraitContainer" }) do rawset(f, k, CREATE("Frame", nil, f)) end
			rawset(f, "CloseButton", CREATE("Button", nil, f))
			rawset(f.TitleContainer, "TitleText", f.TitleContainer:CreateFontString(nil, "OVERLAY"))
			rawset(f, "TitleText", f.TitleContainer.TitleText)
			rawset(f.PortraitContainer, "portrait", f.PortraitContainer:CreateTexture())
			rawset(f, "Bg", f:CreateTexture(nil, "BACKGROUND"))
			rawset(f.Inset, "NineSlice", CREATE("Frame", nil, f.Inset))
			rawset(f.Inset, "Bg", f.Inset:CreateTexture(nil, "BACKGROUND"))
		elseif name:find("^InsetFrameTemplate") then
			rawset(f, "NineSlice", CREATE("Frame", nil, f))
			rawset(f, "Bg", f:CreateTexture(nil, "BACKGROUND"))
		elseif name:find("ScrollFrameTemplate") then
			local bar = CREATE("Slider", f:GetName() and f:GetName() .. "ScrollBar" or nil, f)
			rawset(bar, "ScrollUpButton", CREATE("Button", nil, bar))
			rawset(bar, "ScrollDownButton", CREATE("Button", nil, bar))
			rawset(bar, "ThumbTexture", bar:CreateTexture())
			rawset(f, "ScrollBar", bar)
		elseif name == "WowStyle2DropdownTemplate" or name == "WowStyle1DropdownTemplate" then
			rawset(f, "Background", f:CreateTexture(nil, "BACKGROUND"))
			rawset(f, "Arrow", f:CreateTexture(nil, "OVERLAY"))
			rawset(f, "Text", f:CreateFontString(nil, "OVERLAY"))
		end
	end
end
CREATE = CreateFrame
local KINDS = { Frame = 1, Button = 1, CheckButton = 1, ScrollFrame = 1, EditBox = 1, EventScrollFrame = 1, Slider = 1, StatusBar = 1, GameTooltip = 1,
	PlayerModel = 1, DressUpModel = 1, Cooldown = 1, DropdownButton = 1, EventFrame = 1, EventButton = 1, ModelScene = 1, SimpleHTML = 1 }
local build
local function colorOf(n) local c = child(n, "Color") if c then return tonumber(c.a.r) or 0, tonumber(c.a.g) or 0, tonumber(c.a.b) or 0, tonumber(c.a.a) or 1 end end
local function sized(r, n)
	local s = child(n, "Size")
	if s then r:SetSize(tonumber(s.a.x) or 0, tonumber(s.a.y) or 0) end
end
local function fill(f, n, later)
	parts(f, n.a.inherits)
	for name in (n.a.inherits or ""):gmatch("[%w_]+") do if TPL[name] then fill(f, TPL[name], later) end end
	sized(f, n)
	for _, k in ipairs(n.kids) do
		if k.tag == "Layers" then
			for _, layer in ipairs(k.kids) do
				for _, r in ipairs(layer.kids) do
					local o
					if r.tag == "FontString" then
						o = f:CreateFontString(r.a.name, layer.a.level)
						if (r.a.inherits or ""):find("Normal") then o:SetTextColor(1, 0.82, 0) end
						if colorOf(r) then o:SetTextColor(colorOf(r)) end
					else
						o = f:CreateTexture(r.a.name, layer.a.level, nil, tonumber(layer.a.textureSubLevel))
						if r.a.file then o:SetTexture(r.a.file) elseif r.a.atlas then o:SetAtlas(r.a.atlas) elseif colorOf(r) then o:SetColorTexture(colorOf(r)) end
					end
					sized(o, r)
					if r.a.parentKey then rawset(f, r.a.parentKey, o) end
					if r.a.hidden == "true" then o:Hide() end
					if r.a.parentArray then
						local t = rawget(f, r.a.parentArray) or {}
						rawset(f, r.a.parentArray, t)
						t[#t + 1] = o
					end
				end
			end
		elseif k.tag == "Frames" then
			for _, c in ipairs(k.kids) do build(c, f, later) end
		elseif k.tag == "ScrollChild" then
			for _, c in ipairs(k.kids) do
				local s = build(c, f, later)
				if s and f.SetScrollChild then f:SetScrollChild(s) end
			end
		elseif k.tag == "KeyValues" then
			for _, v in ipairs(k.kids) do
				local x = v.a.value
				if v.a.type == "number" then x = tonumber(x) elseif v.a.type == "boolean" then x = x == "true" elseif v.a.type == "global" then x = _G[x] end
				rawset(f, v.a.key, x)
			end
		elseif k.tag == "NormalTexture" then f:SetNormalTexture(k.a.file or "n")
		elseif k.tag == "PushedTexture" then f:SetPushedTexture(k.a.file or "p")
		elseif k.tag == "HighlightTexture" then f:SetHighlightTexture(k.a.file or "h")
		elseif k.tag == "ButtonText" then
			local fs = f:CreateFontString(nil, "OVERLAY")
			rawset(f, "__fs", fs)
			if k.a.parentKey then rawset(f, k.a.parentKey, fs) end
		elseif k.tag == "Scripts" then
			for _, s in ipairs(k.kids) do
				local args = ({ OnEvent = "self, event, ...", OnSizeChanged = "self, width, height", OnUpdate = "self, elapsed",
					OnMouseWheel = "self, delta", OnClick = "self, button, down", OnVerticalScroll = "self, offset", OnTextChanged = "self, userInput" })[s.tag] or "self, ..."
				if (s.text or ""):find("%S") then f:SetScript(s.tag, assert(loadstring("return function(" .. args .. ") " .. unesc(s.text) .. "\nend", "@xml"))()) end
				if s.a.method then f:SetScript(s.tag, function(self, ...) return self[s.a.method](self, ...) end) end
				if s.tag == "OnLoad" and f:GetScript("OnLoad") then later[#later + 1] = f end
			end
		end
	end
end
build = function(n, parent, later)
	if not KINDS[n.tag] then return end
	if n.a.virtual == "true" then TPL[n.a.name] = n return end
	local p = parent
	if n.a.parent then p = _G end
	if n.a.parent then
		p = nil
		for part in n.a.parent:gmatch("[^%.]+") do if p then p = p[part] else p = _G[part] end end
	end
	local name = n.a.name and n.a.name:gsub("%$parent", p and p:GetName() or "")
	local f = CREATE(n.tag == "DropdownButton" and "Button" or n.tag == "EventScrollFrame" and "ScrollFrame" or n.tag, name, p)
	if n.a.parentKey and p then rawset(p, n.a.parentKey, f) end
	if n.a.parentArray and p then
		local t = rawget(p, n.a.parentArray) or {}
		rawset(p, n.a.parentArray, t)
		t[#t + 1] = f
	end
	if n.a.hidden == "true" then f:Hide() end
	fill(f, n, later)
	if n.a.id then f:SetID(tonumber(n.a.id)) end
	return f
end

-- ---- What both need of the client beyond the stand-in ----
CreateFrame = function(kind, name, parent, template, ...)
	local f = CREATE(kind, name, parent, template, ...)
	-- (Who made it, past this wrapper: the stand-in's own record names this file.)
	for level = 2, 12 do
		local info = debug.getinfo(level, "S")
		if not info then break end
		if not (info.source:find("stand_in.lua", 1, true) or info.source:find("wow.lua", 1, true)) then MADE_BY[f] = info.source break end
	end
	parts(f, template)
	local later = {}
	for t in (template or ""):gmatch("[%w_]+") do if TPL[t] then fill(f, TPL[t], later) end end
	for _, l in ipairs(later) do l:GetScript("OnLoad")(l) end
	return f
end
local function loadAddon(dir, name)
	local ns = {}
	local function lua(rel)
		local src = Read(dir .. "/" .. rel)
		if not src then NOTES[#NOTES + 1] = "missing " .. rel return end
		local f, e = loadstring(src, "@" .. name .. "/" .. rel)
		if not f then NOTES[#NOTES + 1] = e return end
		local ok, err = xpcall(function() f(name, ns) end, debug.traceback)
		if not ok then NOTES[#NOTES + 1] = rel .. ": " .. tostring(err):sub(1, 500) end
	end
	local function xml(rel)
		local folder = rel:match("^(.*/)") or ""
		for _, ui in ipairs(parse(Read(dir .. "/" .. rel)).kids) do
			for _, n in ipairs(ui.kids) do
				if n.tag == "Script" then
					lua(folder .. n.a.file:gsub("\\", "/"))
				else
					local later = {}
					local ok, err = xpcall(function() build(n, nil, later) end, debug.traceback)
					if not ok then NOTES[#NOTES + 1] = rel .. ": " .. tostring(err):sub(1, 500) end
					for _, l in ipairs(later) do
						ok, err = xpcall(function() l:GetScript("OnLoad")(l) end, debug.traceback)
						if not ok then NOTES[#NOTES + 1] = rel .. " OnLoad: " .. tostring(err):sub(1, 300) end
					end
				end
			end
		end
	end
	for line in (Read(dir .. "/" .. name .. ".toc") .. "\n"):gmatch("([^\n]*)\n") do
		line = line:gsub("%s+$", ""):gsub("\\", "/")
		if line ~= "" and line:sub(1, 1) ~= "#" then
			line = line:gsub("^%[.-%]%s*", "")
			if line:lower():find("%.lua$") then lua(line) elseif line:lower():find("%.xml$") then xml(line) end
		end
	end
	return ns
end
LibStub = nil   -- (the library brings its own)
function SmallMoneyFrame_OnLoad() end
function MoneyFrame_SetType() end
IsMouseButtonDown = IsMouseButtonDown or function() return false end
function UnitFullName() return "Player", "" end
GetBuildInfo = function() return "1.60.1", "71619", "Dec 28 2026", 16001 end

do
	local names = { ["Kerzo Quest Expansion"] = true, ["Kerzo Classic Quest Log"] = not KQE_ALONE }
	local exists, state, loaded = C_AddOns.DoesAddOnExist, C_AddOns.GetAddOnEnableState, C_AddOns.IsAddOnLoaded
	C_AddOns.DoesAddOnExist = function(n) return names[n] or exists(n) end
	C_AddOns.GetAddOnEnableState = function(n, ...) if names[n] then return 2 end return state(n, ...) end
	C_AddOns.IsAddOnLoaded = function(n) if names[n] then return true, true end return loaded(n) end
end
local ns = NSOF.DaylightAddonSkins
do
	local orig = ns.Fail
	ns.Fail = function(key, err) FAILED[#FAILED + 1] = tostring(key) .. ": " .. tostring(err) return orig(key, err) end
end
-- Its page in the game's Settings window.
local PAGES = {}
do
	Settings = Settings or {}
	local was = Settings.RegisterCanvasLayoutCategory
	Settings.RegisterCanvasLayoutCategory = function(f, n, ...)
		PAGES[n] = f
		if was then return was(f, n, ...) end
		return { GetID = function() return 1 end }
	end
	SettingsPanel.Container = SettingsPanel.Container or CreateFrame("Frame", nil, SettingsPanel)
	rawset(SettingsPanel.Container, "SettingsCanvas", CreateFrame("Frame", nil, SettingsPanel.Container))
end
local function try(what, fn)
	local ok, err = xpcall(fn, debug.traceback)
	if not ok then check("runs: " .. what, false, tostring(err):sub(1, 700)) end
end
local function settle() Advance(0.5) RunTimers(2) end
loadAddon(KQE, "Kerzo Quest Expansion")
if not KQE_ALONE then loadAddon(KCQL, "Kerzo Classic Quest Log") end
FireAddonLoaded("Kerzo Quest Expansion")
if not KQE_ALONE then FireAddonLoaded("Kerzo Classic Quest Log") end
Login()
Advance(2)
RunTimers(3)
check("its files load", #NOTES == 0, table.concat(NOTES, " | "))

-- What of the addon's own look is still to be seen in a window: a gold edge, gold words, a gold
-- plain texture. Its parchment notes and pictures aren't counted.
-- (Daylight UI's accent can be a warm color itself: not counted.)
local AR, AG, AB = ns.AccentOf("Kerzo Quest Expansion")
local function gold(r, g, b)
	if r and g and b and math.abs(r - AR) + math.abs(g - AG) + math.abs(b - AB) < 0.03 then return false end
	return r and g and b and r > 0.6 and g / r > 0.7 and g / r < 0.96 and b / r < 0.75
end
local function left(root)
	local seen, found = {}, {}
	local function look(f, path)
		if seen[f] or (rawget(f, "__alpha") or 1) == 0 or (MADE_BY[f] or ""):find("Daylight", 1, true) then return end
		seen[f] = true
		if rawget(f, "_cab") and rawget(f, "_filas") then return end
		local edge = rawget(f, "__bborder")
		if edge and f:GetBackdrop() and gold(unpack(edge)) then found[#found + 1] = path .. " edge" end
		for _, r in ipairs({ f:GetRegions() }) do
			if r:IsShown() and (rawget(r, "__alpha") or 1) > 0 then
				if r:GetObjectType() == "FontString" then
					local text = r:GetText()
					if text and text ~= "" and (gold(r:GetTextColor()) or tostring(text):lower():find("|cffffd200", 1, true)) then
						found[#found + 1] = path .. " words '" .. tostring(text):sub(1, 30) .. "'"
					end
				elseif r:GetNumMaskTextures() == 0 then
					local c, v, grad = rawget(r, "__ctex"), rawget(r, "__vcolor"), rawget(r, "__grad")
					if (c and gold(c[1], c[2], c[3]) and not grad) or (v and gold(v[1], v[2], v[3])) then
						found[#found + 1] = path .. " " .. r:GetDrawLayer() .. " texture"
					end
				end
			end
		end
		for _, c in ipairs({ f:GetChildren() }) do if c:IsShown() then look(c, path .. ">" .. tostring(rawget(c, "__name") or c:GetObjectType())) end end
	end
	look(root, "")
	return found
end
local function ShellOf(f)
	for _, c in ipairs({ f:GetChildren() }) do
		if MADE_BY[c] and MADE_BY[c]:find("Style.lua", 1, true) then return c end
	end
end
local function Clean(tag, f, shell)
	if not f or not f.IsShown or not f:IsShown() then check(tag .. " opens", false) return end
	if shell then check(tag .. ": the Daylight UI shell", ShellOf(f) ~= nil) end
	local l = left(f)
	check(tag .. ": none of its gold left", #l == 0, #l .. (l[1] and ": " .. table.concat(l, "; "):sub(1, 400) or ""))
end
local C = ns.Colors()
local function TextIs(fs, ink)
	local r, g, b = fs:GetTextColor()
	local c = C[ink]
	return math.abs(r - c[1]) + math.abs(g - c[2]) + math.abs(b - c[3]) < 0.03
end
local KIL = LibStub("KerzoInternalLibrary-1.0")

-- ---- The library's windows, each addon's ----
for _, id in ipairs(KQE_ALONE and { "KQE" } or { "KCQL", "KQE" }) do
	for _, w in ipairs({ { "Settings", "SettingsModal" }, { "WhatsNew", "WhatsNewModal" }, { "About", "AboutModal" }, { "Alts", "AltsModal" } }) do
		-- (Kerzo Quest Expansion has no settings of its own beside the quest log: nucleo/controlador.lua EsModoLibreria.)
		if w[1] ~= "Settings" or id == "KCQL" or KQE_ALONE then
			try(id .. " " .. w[1], function() KIL.UI[w[1]]:Open(id) settle() end)
			Clean(id .. " " .. w[1], _G["KIL_" .. id .. "_" .. w[2]], true)
		end
	end
end
do   -- every heading of the settings pressed: what's under it, and its own colors set again
	local id = KQE_ALONE and "KQE" or "KCQL"
	local f = _G["KIL_" .. id .. "_SettingsModal"]
	local function press(p)
		for _, c in ipairs({ p:GetChildren() }) do
			if c:GetObjectType() == "Button" and c:IsShown() and (c:GetHeight() or 0) == 30 and c:GetScript("OnClick") and not c:GetName() then pcall(c.Click, c) end
			press(c)
		end
	end
	try("settings headings", function() press(f) settle() press(f) settle() end)
	Clean(id .. " Settings, headings pressed", f)
	local boxes, dressed = 0, 0
	local function count(p)
		for _, c in ipairs({ p:GetChildren() }) do
			if c:GetObjectType() == "CheckButton" and rawget(c, "_texFondo") then
				boxes = boxes + 1
				if c._texFondo:GetNumMaskTextures() > 0 then dressed = dressed + 1 end
			end
			count(c)
		end
	end
	count(f)
	check(id .. " Settings: every checkbox the Daylight UI one", boxes > 0 and boxes == dressed, dressed .. " of " .. boxes)
	local page = PAGES[KQE_ALONE and "Kerzo Quest Expansion" or "Kerzo Classic Quest Log"]
	if page then
		try("game settings page", function()
			page:SetParent(SettingsPanel.Container.SettingsCanvas)
			local kids = rawget(SettingsPanel.Container.SettingsCanvas, "__kids")
			kids[#kids + 1] = page
			SettingsPanel:Show()
			page:Hide()
			page:Show()
			Fire("GLOBAL_MOUSE_UP", "LeftButton")
			settle()
			settle()
		end)
		Clean(id .. " page in the game's Settings", page)
		SettingsPanel:Hide()
	else
		check("its page in the game's Settings is registered", false)
	end
end
try("friends", function() KIL.UI.BNetFriends:Open(KQE_ALONE and "KQE" or "KCQL") settle() end)
Clean("Friends list", KIL_BNetFriendsModal, true)
try("copy box", function() KIL.UI.Widgets:CreateCopyDialog("Title", "text") settle() end)
Clean("Copy box", KIL_DialogoCopiar, true)
try("question", function() KIL.UI.Widgets:CreateConfirmDialog(KQE_ALONE and "KQE" or "KCQL", "x", { text = "Sure?", onAccept = function() end }) end)
Clean("Yes / no question", KIL_ConfirmDialog, true)
try("menu", function()
	KIL.UI.ContextMenu:Open(UIParent, { { text = "A", isTitle = true }, { text = "B", checked = true, onClick = function() end },
		{ text = "C", children = { { text = "D" } } } }, {})
end)
Clean("Menu, in the frame it opens", KIL_ContextMenu_Nivel1)
try("menu row", function()
	local picked, sub = KIL_ContextMenu_Nivel1._botones[2], KIL_ContextMenu_Nivel1._botones[3]
	picked:GetScript("OnEnter")(picked)
	sub:GetScript("OnEnter")(sub)
	Advance(0.5)
end)
Clean("Menu, a row under the mouse", KIL_ContextMenu_Nivel1)
if KIL_ContextMenu_Nivel2 then Clean("Menu, its second level", KIL_ContextMenu_Nivel2) end
try("menus shut", function() KIL.UI.ContextMenu:CloseAll() end)

-- ---- The quest log itself ----
if not KQE_ALONE then
	local kql = KerzosQuestLog
	kql.cfg.MostrarBotonHistorial = true
	try("open", function() kql:Show() kql:ActualizarPestanasLaterales() settle() end)
	Clean("Quest log", kql)
	local tabs = kql.ContenedorPestanasLaterales
	check("side tabs: their own art erased, the icon kept and bright", tabs and tabs.PestanaHistorial.FondoPestana:GetNumMaskTextures() > 0
		and tabs.PestanaPersonales.FondoPestana:GetNumMaskTextures() > 0 and tabs.PestanaHistorial.Icono:GetVertexColor() == 1)
	try("history", function() tabs.PestanaHistorial:Click() settle() end)
	local p = kql.PanelHistorial
	Clean("History", p)
	check("history: both wells' art erased, its headings the label ink", p.FondoIzq:GetNumMaskTextures() > 0 and TextIs(p.CabeceraCadenaHist, "LABEL")
		and TextIs(p.PanelEstadisticas.Titulo, "LABEL") and TextIs(p.DetalleTitulo, "TITLE"))
	check("history: its Order box flat", p.BotonOrden:GetBackdrop() and p.BotonOrden:GetBackdrop().edgeFile:find("WHITE8X8") ~= nil)
	try("history again", function() p:Refrescar() p.BotonOrden:GetScript("OnEnter")(p.BotonOrden) p.BotonOrden:GetScript("OnLeave")(p.BotonOrden) end)
	Clean("History after a refresh and a hover, in the same frame", p)
	try("map window", function() kql:AsegurarVentanaMapaLateral():Show() settle() kql:AsegurarVentanaMapaLateral() end)
	Clean("Map beside the log", KQLVentanaMapaLateral, true)
	-- The map on the detail panel's button.
	try("map", function()
		C_Map = setmetatable({ GetMapInfo = function() return { mapType = 3, name = "Zone", mapID = 1 } end,
			GetMapArtLayers = function() return { { layerWidth = 1002, layerHeight = 668, tileWidth = 256, tileHeight = 256 } } end,
			GetMapArtLayerTextures = function() local t = {} for i = 1, 12 do t[i] = i end return t end }, { __index = C_Map })
		kql.VisorDetalle:DibujarMiniMapa(1, 0.5, 0.5)
		local m = kql.VisorDetalle.ScrollFrame.Content.MarcoMapaZona
		local sep = m.BotonSepararMapa
		check("map button: flat, its picture the text ink", sep:GetBackdrop().edgeFile:find("WHITE8X8") ~= nil and not gold(unpack(rawget(sep, "__bborder")))
			and not gold(sep.Icono:GetVertexColor()))
		sep:GetScript("OnEnter")(sep)
		sep:GetScript("OnLeave")(sep)
		check("map button: ... after the mouse too", not gold(unpack(rawget(sep, "__bborder"))) and not gold(sep.Icono:GetVertexColor()))
	end)
	local b = kql.RegistroMisiones.BannerTemporizador
	if b then
		try("timer banner", function() b:Show() b:FijarLatidoUrgente(true) end)
		Clean("Timed quest banner", b)
		local flat = b:GetBackdrop() and b:GetBackdrop().edgeFile and b:GetBackdrop().edgeFile:find("WHITE8X8") ~= nil
		check("timed quest banner: flat, its edge the bright red in the last minute", flat and rawget(b, "__bborder")[1] == 1
			and math.abs(rawget(b, "__bborder")[2] - 0.3) < 0.01)
		b:FijarLatidoUrgente(false)
		b:Hide()
	else
		check("the timed quest banner is there", false)
	end
	try("minimize", function() KIL.UI.Windows:Minimize("KCQL", kql) settle() end)
	Clean("Minimized bar", KQL_BarraMinimizada, true)
	check("minimize button: its art erased", kql.BotonCompactar:GetNormalTexture():GetNumMaskTextures() > 0)
end

local errs = {}
for i = 1, #ERRORS do errs[i] = ERRORS[i]:sub(1, 400) end
check("no Lua errors", #errs == 0, table.concat(errs, " | "))
check("no pack switched off by an error", #FAILED == 0, table.concat(FAILED, " | "))
return table.concat(out, "\n") .. string.format("\n%s: %d checks, %d failed%s", #fails == 0 and "PASS" or "FAIL", checks, #fails,
	#fails > 0 and (" (" .. table.concat(fails, "; ") .. ")") or "")
