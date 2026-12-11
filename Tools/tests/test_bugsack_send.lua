-- luacheck: ignore 111 112 113 (the stand-in's globals, set and read here)
-- BugSack 12.1.11 (installed: BugSack\sack.lua:429-439) made Send a small icon button beside the X,
-- with no words, and anchored the "3/12" count to it (sack.lua:471) instead of to the close button.
-- Packs/BugSack.lua's own Dress, run on stand-ins shaped like 12.1.11's window:
-- 1. The wordless Send button is not handed to Kit.Button (whose art-off left an empty box) and is
--    skipped by the walk (Kit.Auto's skip); Previous, Next and Wipe (words) still are.
-- 2. The count anchored to the Send button gets the value ink; "Filter:" the label ink.
-- And the client's installed BugSack read, when present, to confirm the shape still holds.
local out, fails, checks = {}, {}, 0
local function check(tag, ok, detail)
	checks = checks + 1
	out[#out + 1] = (ok and "ok   " or "FAIL ") .. tag .. (detail ~= nil and ("  [" .. tostring(detail) .. "]") or "")
	if not ok then fails[#fails + 1] = tag end
end

local root = rawget(_G, "ADDON_ROOT") or "."
local f = assert(io.open(root .. "/Packs/BugSack.lua", "rb"))
local src = f:read("*a")
f:close()
local stop = src:find("\nlocal function Now()", 1, true)
check("BugSack.lua has Dress before Now", stop ~= nil)
src = src:sub(1, stop) .. "\nreturn Dress\n"

-- Stand-ins.
local function Region(kind, text, anchor)
	return { kind = kind, text = text, anchor = anchor,
		GetObjectType = function(self) return self.kind end,
		GetText = function(self) return self.text end,
		GetPoint = function(self) return "RIGHT", self.anchor, "LEFT", 0, 0 end,
		GetNumPoints = function() return 1 end,
		SetPoint = function() end }
end
local function Button(name, text)
	local fs = Region("FontString", text)
	local b = Region("Button")
	b.name = name
	-- (12.1.11's Send is a plain CreateFrame("Button"): no font string at all.)
	b.GetFontString = function() return text and fs or nil end
	return b
end
local close = Button("close", nil)
local send = Button("BugSackSendButton", nil)        -- 12.1.11: icon only, no words
local count = Region("FontString", "3/12", send)     -- anchored to Send (sack.lua:471)
local filter = Region("FontString", "Filter:", nil)
local tc = Region("Frame")
tc.GetChildren = function() return end
tc.GetRegions = function() return count, filter end
local frame = Region("Frame")
frame.TitleContainer, frame.CloseButton = tc, close

local G = setmetatable({
	BugSackSendButton = send,
	BugSackPrevButton = Button("BugSackPrevButton", "Previous"),
	BugSackNextButton = Button("BugSackNextButton", "Next"),
	BugSackWipeButton = Button("BugSackWipeButton", "Wipe saved bugs"),
}, { __index = _G })
G._G = G

local VALUE, LABEL = { 1, 1, 1 }, { 0.6, 0.6, 0.6 }
local ns = {
	ok = true,
	me = { On = function() end },
	Usable = function(x) return type(x) == "table" and type(x.GetObjectType) == "function" end,
	Once = function() return true end,
	Guard = function(fn, ...) return fn(...) end,
	Controls = function() return true end,
	Enabled = function() return true end,
	Colors = function() return { VALUE = VALUE, LABEL = LABEL } end,
	ScriptOnce = function() end, HookOnce = function() end, Dress = function() end, Shell = function() end,
	Kind = function(x) return type(x) == "table" and x.kind or nil end,
}
local buttoned, inked, autoSkip = {}, {}, nil
local Kit = {
	Window = function() end, EditBox = function() end, Tab = function() end,
	Button = function(b) buttoned[b] = true end,
	Font = function(fs, _, color) inked[fs] = color end,
	Auto = function(_, opts) autoSkip = opts and opts.skip end,
}

local fn = assert(loadstring(src, "@Packs/BugSack.lua"))
setfenv(fn, G)
local Dress = fn("DaylightAddonSkins", ns)
check("Dress returned", type(Dress) == "function")
if type(Dress) == "function" then
	Dress(frame, Kit)
	-- 1.
	check("1. the wordless Send button keeps BugSack's look (no Kit.Button)", not buttoned[send])
	check("1. ... and is skipped by the walk", autoSkip ~= nil and autoSkip[send] == true)
	check("1. Previous, Next and Wipe (words) are dressed", buttoned[G.BugSackPrevButton] and buttoned[G.BugSackNextButton]
		and buttoned[G.BugSackWipeButton] and true or false)
	-- 2.
	check("2. the count beside Send is in value ink", inked[count] == VALUE)
	check("2. Filter: is in label ink", inked[filter] == LABEL)
	-- 3. BugSack 12.1.12 (2026-12-11, sack.lua:497-516): with C_Intl.FoldCase (Forever has it:
	-- IntlDocumentation.lua) a SearchBoxTemplate box sits left of Send, the count anchors to that
	-- box, and the session line is a font string on the title row's LEFT; no "Filter:" label.
	local box = Region("EditBox")
	local count2 = Region("FontString", "3/12", box)
	local session = Region("FontString", "Session 4")
	tc.GetRegions = function() return count2, session end
	tc.GetChildren = function() return box end
	inked = {}
	Dress(frame, Kit)
	check("3. 12.1.12: the count anchored to the search box is in value ink", inked[count2] == VALUE)
	check("3. 12.1.12: the session line is in label ink", inked[session] == LABEL)
end

-- The installed BugSack: Send is still a wordless button and the count still anchors to it.
local sack = io.open("D:/World of Warcraft/_forever_/Interface/AddOns/BugSack/sack.lua", "rb")
if sack then
	local s = sack:read("*a")
	sack:close()
	check("installed BugSack: Send is a plain button (no template, no words)",
		s:find('CreateFrame("Button", "BugSackSendButton", window)', 1, true) ~= nil)
	-- (12.1.11: to Send; 12.1.12: to the search box, or Send without one.)
	check("installed BugSack: the count anchors to the Send button or the search box",
		s:find('countLabel:SetPoint("RIGHT", sendButton or window.CloseButton', 1, true) ~= nil
		or (s:find('countLabel:SetPoint("RIGHT", searchBox, "LEFT"', 1, true) ~= nil
			and s:find('countLabel:SetPoint("RIGHT", sendButton, "LEFT"', 1, true) ~= nil))
end

return table.concat(out, "\n") .. string.format("\n%s: %d checks, %d failed%s",
	#fails == 0 and "PASS" or "FAIL", checks, #fails, #fails > 0 and (" (" .. table.concat(fails, "; ") .. ")") or "")
