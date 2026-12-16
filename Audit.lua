-- /skins audit (and Audit Open Windows on Help > Status): one look, on request only, at the windows
-- open right now that this plugin or Daylight UI dresses, listing the game's art still showing on
-- them (window frames, red/gold text buttons, tabs, scroll bars, check boxes, input and dropdown
-- borders, the gold/blue list highlights, tooltip borders) that no skin recolored, each with its frame's name. A
-- broken or half-done skin is then easy to find and report. Nothing watches anything: one pass per
-- request, bounded (WINDOWS, FRAMES), read only (no frame is changed, nothing hooked).
--
-- The windows looked at: every window a pack knows (found by its watch, or shelled: Core.lua
-- ns.KnownWindows), every game window this plugin dresses (Windows.lua ns.BLIZZ, by global name),
-- and every top window on UIParent that Daylight UI's Kit gave a shell (Kit.ShellOf,
-- DaylightUI_Skins/Kit.lua:2510). Only shown ones, of packs that are on.
--
-- A texture counts as left over when it shows (IsVisible, alpha above 0, its frame's effective alpha
-- above 0, no erasing mask: Daylight UI's Kit hides art with SetAlpha(0) (Kit.Hide / Kit.Strip,
-- Kit.lua:292, 327) or a transparent mask (Kit.Erase, "mask-none", Kit.lua:302)), and its atlas or
-- file is one of the game's chrome families below. Names checked against this client's own atlas
-- table (UiTextureAtlasMember) and file list (gamedata 1.60.1.71427). The read order (atlas, then
-- file path, then file ID) is the game's own GetTextureInfo (Blizzard_SharedXMLBase
-- TextureUtil.lua:3-26).
local _, ns = ...
if not ns.ok then return end

local L = ns.L

local WINDOWS = 60       -- windows looked at, at most
local FRAMES = 6000      -- frames visited in all, at most
local DEPTH = 12         -- how deep under a window
local SHOWN = 6          -- leftovers listed per window (the rest counted)

-- Kinds, in the words the list shows.
local KIND = {
	window = "Window Art", button = "Button Art", close = "Close Button Art", tab = "Tab Art",
	scroll = "Scroll Bar Art", check = "Check Box Art", input = "Input Box Art", dropdown = "Dropdown Art",
	highlight = "Game Highlight", border = "Game Border",
}

-- Atlas name starts (lower case) -> kind.
local ATLAS = {
	{ "ui-frame-", "window" }, { "_ui-frame-", "window" }, { "!ui-frame-", "window" },
	{ "ui-dialogbox-background", "window" }, { "ui-diamonddialogbox-", "window" },
	{ "ui-dialogbox-button-", "button" }, { "ui-dialogbox-goldbutton-", "button" },
	{ "128-redbutton-exit", "close" }, { "128-redbutton-", "button" }, { "128-goldredbutton-", "button" },
	{ "redbutton-", "close" },
	{ "uiframe-tab-", "tab" }, { "uiframe-activetab-", "tab" },
	{ "minimal-scrollbar-", "scroll" },
	{ "checkbox-minimal", "check" },
	{ "common-input-", "input" }, { "common-search-border-", "input" },
	{ "common-dropdown-a-button", "dropdown" }, { "common-dropdown-b-button", "dropdown" },
	{ "common-dropdown-c-button", "dropdown" }, { "common-dropdown-bg", "dropdown" }, { "common-dropdown-c-bg", "dropdown" },
	{ "common-dropdown-textholder", "dropdown" },
	{ "options_list_active", "highlight" }, { "options_list_hover", "highlight" },
}

-- File path starts (lower case, backslashes, no extension) -> kind.
local FILE = {
	{ "interface\\framegeneral\\ui-frame", "window" },
	{ "interface\\paperdollinfoframe\\ui-gearmanager-border", "window" },
	{ "interface\\paperdollinfoframe\\ui-gearmanager-title-background", "window" },
	{ "interface\\dialogframe\\ui-dialogbox-border", "border" },
	{ "interface\\dialogframe\\ui-dialogbox-gold-border", "border" },
	{ "interface\\dialogframe\\ui-dialogbox-header", "window" },
	{ "interface\\dialogframe\\ui-dialogbox-gold-header", "window" },
	{ "interface\\dialogframe\\ui-dialogbox-background", "window" },
	{ "interface\\dialogframe\\ui-dialogbox-gold-background", "window" },
	{ "interface\\buttons\\ui-panel-minimizebutton-", "close" },
	{ "interface\\buttons\\ui-panel-button-", "button" },
	{ "interface\\buttons\\squarebuttontextures", "button" },
	{ "interface\\buttons\\ui-dialogbox-button-", "button" },
	{ "interface\\buttons\\ui-checkbox-", "check" },
	{ "interface\\buttons\\ui-scrollbar-", "scroll" },
	{ "interface\\buttons\\ui-sliderbar-", "scroll" },
	{ "interface\\paperdollinfoframe\\ui-character-activetab", "tab" },
	{ "interface\\paperdollinfoframe\\ui-character-inactivetab", "tab" },
	{ "interface\\optionsframe\\ui-optionsframe-activetab", "tab" },
	{ "interface\\optionsframe\\ui-optionsframe-inactivetab", "tab" },
	{ "interface\\common\\common-input-border", "input" },
	{ "interface\\questframe\\ui-questtitlehighlight", "highlight" },
	{ "interface\\questframe\\ui-questlogtitlehighlight", "highlight" },
	{ "interface\\friendsframe\\ui-friendsframe-highlightbar", "highlight" },
	{ "interface\\buttons\\ui-listbox-highlight", "highlight" },
	{ "interface\\tooltips\\ui-tooltip-border", "border" },
}

-- The same files by exact path, for a texture that reports only its file ID (each present in this
-- client's file list; ns.FileIDs learns their IDs once, on the first audit).
local EXACT = {
	["Interface\\Buttons\\UI-Panel-Button-Up"] = "button", ["Interface\\Buttons\\UI-Panel-Button-Down"] = "button",
	["Interface\\Buttons\\UI-Panel-Button-Highlight"] = "button", ["Interface\\Buttons\\UI-Panel-Button-Disabled"] = "button",
	["Interface\\Buttons\\UI-Panel-MinimizeButton-Up"] = "close", ["Interface\\Buttons\\UI-Panel-MinimizeButton-Down"] = "close",
	["Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight"] = "close",
	["Interface\\Buttons\\SquareButtonTextures"] = "button",
	["Interface\\Buttons\\UI-DialogBox-Button-Up"] = "button", ["Interface\\Buttons\\UI-DialogBox-Button-Down"] = "button",
	["Interface\\Buttons\\UI-DialogBox-Button-Highlight"] = "button",
	["Interface\\Buttons\\UI-CheckBox-Up"] = "check", ["Interface\\Buttons\\UI-CheckBox-Down"] = "check",
	["Interface\\Buttons\\UI-CheckBox-Highlight"] = "check", ["Interface\\Buttons\\UI-CheckBox-Check"] = "check",
	["Interface\\Buttons\\UI-ScrollBar-ScrollUpButton-Up"] = "scroll", ["Interface\\Buttons\\UI-ScrollBar-ScrollDownButton-Up"] = "scroll",
	["Interface\\Buttons\\UI-ScrollBar-Knob"] = "scroll",
	["Interface\\Buttons\\UI-SliderBar-Border"] = "scroll", ["Interface\\Buttons\\UI-SliderBar-Button-Horizontal"] = "scroll",
	["Interface\\DialogFrame\\UI-DialogBox-Border"] = "border", ["Interface\\DialogFrame\\UI-DialogBox-Gold-Border"] = "border",
	["Interface\\DialogFrame\\UI-DialogBox-Header"] = "window", ["Interface\\DialogFrame\\UI-DialogBox-Background"] = "window",
	["Interface\\DialogFrame\\UI-DialogBox-Background-Dark"] = "window",
	["Interface\\FrameGeneral\\UI-Frame"] = "window",
	["Interface\\PaperDollInfoFrame\\UI-GearManager-Border"] = "window",
	["Interface\\PaperDollInfoFrame\\UI-GearManager-Title-Background"] = "window",
	["Interface\\PaperDollInfoFrame\\UI-Character-ActiveTab"] = "tab", ["Interface\\PaperDollInfoFrame\\UI-Character-InActiveTab"] = "tab",
	["Interface\\OptionsFrame\\UI-OptionsFrame-ActiveTab"] = "tab", ["Interface\\OptionsFrame\\UI-OptionsFrame-InActiveTab"] = "tab",
	["Interface\\Common\\Common-Input-Border"] = "input",
	["Interface\\QuestFrame\\UI-QuestTitleHighlight"] = "highlight",
	["Interface\\QuestFrame\\UI-QuestLogTitleHighlight"] = "highlight",
	["Interface\\FriendsFrame\\UI-FriendsFrame-HighlightBar"] = "highlight",
	["Interface\\Buttons\\UI-Listbox-Highlight"] = "highlight",
	["Interface\\Tooltips\\UI-Tooltip-Border"] = "border",
}
local byID -- file ID -> kind, learned on the first audit

local function Call(obj, method, ...)
	local fn = obj and obj[method]
	if type(fn) ~= "function" then return nil end
	local ok, a, b, c, d = pcall(fn, obj, ...)
	if not ok then return nil end
	return a, b, c, d
end

local function Starts(list, s)
	for _, e in ipairs(list) do
		if s:sub(1, #e[1]) == e[1] then return e[2] end
	end
end

-- The kind of game art a texture shows, and what it is (atlas or file), or nil.
local function ArtOf(tex)
	local atlas = ns.SafeString(Call(tex, "GetAtlas"))
	if atlas and atlas ~= "" then
		local kind = Starts(ATLAS, atlas:lower())
		return kind, kind and atlas
	end
	local path = ns.SafeString(Call(tex, "GetTextureFilePath"))
	if path and path ~= "" then
		local p = path:lower():gsub("/", "\\"):gsub("%.blp$", "")
		local kind = Starts(FILE, p)
		return kind, kind and path
	end
	local id = Call(tex, "GetTextureFileID") or Call(tex, "GetTexture")
	if type(id) == "number" and not ns.Secret(id) and byID then
		local kind = byID[id]
		return kind, kind and tostring(id)
	elseif type(id) == "string" and not ns.Secret(id) then
		local p = id:lower():gsub("/", "\\"):gsub("%.blp$", "")
		local kind = Starts(FILE, p)
		return kind, kind and id
	end
end

-- Hidden by Daylight UI's Kit.Erase: a mask of its "mask-none" image on the texture.
local function Erased(tex)
	local n = ns.SafeNumber(Call(tex, "GetNumMaskTextures"), 0)
	for i = 1, n do
		local mask = Call(tex, "GetMaskTexture", i)
		local file = mask and ns.SafeString(Call(mask, "GetTextureFilePath") or Call(mask, "GetTexture"))
		if file and file:lower():find("mask-none", 1, true) then return true end
	end
	return false
end

-- Every value a method returns, as a list ({} when it fails).
local function All(obj, method)
	local fn = obj and obj[method]
	if type(fn) ~= "function" then return {} end
	local out = { pcall(fn, obj) }
	if not out[1] then return {} end
	table.remove(out, 1)
	return out
end

-- Art a skin already took over by recoloring it (desaturated, or any channel well under white):
-- dressed, not left over (Addon Skins keeps some game art that way, tinted). Not the game's
-- highlights: the game tints those itself (the blue list highlight), only gray ones count.
local function Tinted(tex, kind)
	if ns.SafeBool(Call(tex, "IsDesaturated"), false) then return true end
	if kind == "highlight" then return false end
	local r, g, b = Call(tex, "GetVertexColor")
	r, g, b = ns.SafeNumber(r, 1), ns.SafeNumber(g, 1), ns.SafeNumber(b, 1)
	return r < 0.9 or g < 0.9 or b < 0.9
end

local function Showing(region)
	if not ns.SafeBool(Call(region, "IsVisible"), false) then return false end
	local a = ns.SafeNumber(Call(region, "GetAlpha"), 1)
	return a > 0.01
end

local function NameOf(obj)
	local name = ns.SafeString(Call(obj, "GetDebugName"))
		or ns.SafeString(Call(obj, "GetName"))
	return name or tostring(obj)
end

-- The leftovers under one window: a list of { name, kind, what }.
local function Look(window, budget)
	local found, seen = {}, {}
	local function walk(frame, depth)
		if budget.left <= 0 or depth > DEPTH or seen[frame] or not ns.Usable(frame) then return end
		seen[frame] = true
		budget.left = budget.left - 1
		if depth > 0 and not ns.SafeBool(Call(frame, "IsVisible"), false) then return end
		if ns.SafeNumber(Call(frame, "GetEffectiveAlpha"), 1) <= 0.01 then return end
		for _, r in ipairs(All(frame, "GetRegions")) do
			if ns.Kind(r) == "Texture" and Showing(r) and not Erased(r) then
				local kind, what = ArtOf(r)
				if kind and not Tinted(r, kind) then
					found[#found + 1] = { name = NameOf(r), kind = kind, what = what }
				end
			end
		end
		for _, c in ipairs(All(frame, "GetChildren")) do walk(c, depth + 1) end
	end
	walk(window, 0)
	return found
end

-- The windows to look at: { frame, label }, shown ones only, at most WINDOWS.
local function Windows()
	local list, seen = {}, {}
	local function add(frame, label)
		if #list >= WINDOWS or seen[frame] or not ns.Usable(frame) then return end
		if not ns.SafeBool(Call(frame, "IsVisible"), false) then return end
		seen[frame] = true
		list[#list + 1] = { frame = frame, label = label }
	end
	for frame, key in pairs(ns.KnownWindows and ns.KnownWindows() or {}) do
		if not key or ns.Enabled(key) then
			add(frame, key and ns.targets[key] or L["Game Windows"])
		end
	end
	for _, w in ipairs(ns.BLIZZ or {}) do
		if w.id and ns.BlizzOn(w.id) then
			for _, name in ipairs(w.frames) do add(_G[name], w.label) end
		end
	end
	local Kit = ns.Kit
	if Kit and type(Kit.ShellOf) == "function" then
		for _, f in ipairs({ UIParent:GetChildren() }) do
			if ns.Usable(f) and Call(Kit, "ShellOf", f) then add(f, "Daylight UI") end
		end
	end
	return list
end

-- One audit: { windows = n looked at, rows = { { window, label, found } } with leftovers }.
function ns.Audit()
	if not byID and ns.FileIDs then
		local ok, got = pcall(ns.FileIDs, EXACT)
		byID = ok and got or {}
	end
	local budget = { left = FRAMES }
	local out = { windows = 0, rows = {}, cut = false }
	for _, w in ipairs(Windows()) do
		out.windows = out.windows + 1
		local found = Look(w.frame, budget)
		if #found > 0 then
			out.rows[#out.rows + 1] = { name = NameOf(w.frame), label = w.label, found = found }
		end
		if budget.left <= 0 then
			out.cut = true
			break
		end
	end
	table.sort(out.rows, function(a, b) return a.name < b.name end)
	return out
end

-- The audit as plain text (the copy box).
function ns.AuditText(res)
	local lines = { L["Addon Skins Audit"],
		string.format(L["Windows checked: %d. With game art left: %d."], res.windows, #res.rows) }
	if res.cut then lines[#lines + 1] = L["Stopped at the frame limit; close some windows and run it again."] end
	for _, row in ipairs(res.rows) do
		lines[#lines + 1] = ""
		lines[#lines + 1] = string.format(L["%s (%s): %d left"], row.name, row.label, #row.found)
		for i, f in ipairs(row.found) do
			if i > SHOWN then
				lines[#lines + 1] = "    " .. string.format(L["%d more"], #row.found - SHOWN)
				break
			end
			lines[#lines + 1] = "    " .. string.format("%s: %s (%s)", f.name, L[KIND[f.kind]], f.what)
		end
	end
	return table.concat(lines, "\n")
end

-- /skins audit and the Status card's button: chat says how it went; any leftovers open in the copy box.
function ns.RunAudit()
	local ok, res = pcall(ns.Audit)
	if not ok then
		ns.Say(string.format(L["Audit failed: %s"], tostring(res)))
		return
	end
	if #res.rows == 0 then
		ns.Say(string.format(L["Open windows checked: %d. No game art left."], res.windows))
		return
	end
	ns.Say(string.format(L["Game art left on %d of %d open windows; list in the copy box."], #res.rows, res.windows))
	if ns.ShowCopy then
		ns.ShowCopy(L["Addon Skins Audit"], L["Ctrl+C copies the list; paste it where you ask for help."], ns.AuditText(res), true)
	end
end

-- (The kinds' words, read through L above: listed here so every one has a line in each Locales file.)
local _ = { L["Window Art"], L["Button Art"], L["Close Button Art"], L["Tab Art"], L["Scroll Bar Art"],
	L["Check Box Art"], L["Input Box Art"], L["Dropdown Art"], L["Game Highlight"], L["Game Border"] }
