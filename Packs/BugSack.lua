-- BugSack: the sack window (BugSackFrame), made the first time it's opened, and everything in it:
-- the title row (the error's date, sender and session, the "3/12" count, and the filter box a
-- double-click opens), the error text and its scroll bar, the Previous / Send bugs / Next buttons,
-- the four tabs under the window (All bugs, Current session, Previous session, Options), and the
-- Options page (its checkboxes, the font size and sound dropdowns, and Wipe saved bugs), and
-- (v12.1.10) the "Send bugs" window of its own (its words, name box, Send and Close).
-- Left to DaylightUI: the minimap button (LibDBIcon, gathered by DaylightUI's drawer), tooltips and
-- the dropdowns' menus. Left as it is: the
-- speaker icon beside the sound dropdown that plays the picked sound (an icon, not chrome).
local _, ns = ...
if not ns.ok then return end

local KEY = "BugSack"

-- The title row's left edge. BugSack places its words past the portrait, which the window look
-- takes away; they start where DaylightUI's titles do instead.
local TITLE_X = 16
local function TitleLeft(frame, tc, region)
	if not ns.Usable(region) or not region.GetNumPoints then return end
	-- The title row's own offset from the window, so the words land TITLE_X from the window's edge.
	local tcX = 0
	for i = 1, tc:GetNumPoints() do
		local point, rel, _, x = tc:GetPoint(i)
		if point == "TOPLEFT" and (rel == frame or rel == nil) and type(x) == "number" then tcX = x end
	end
	for i = 1, region:GetNumPoints() do
		local point, rel, relPoint, _, y = region:GetPoint(i)
		-- (12.1.12's session line: LEFT on the title row, sack.lua:515.)
		if (point == "TOPLEFT" or point == "BOTTOMLEFT" or point == "LEFT") and rel == tc then
			region:SetPoint(point, tc, relPoint, TITLE_X - tcX, y)
		end
	end
end

-- The session line is a button whose words come from its font objects (plain, and brighter under
-- the mouse), so the look goes on its own copies of them. Its colored parts (who sent it, the
-- session number) are color codes in the text and stay. Made once and filled again when
-- DaylightUI's style or this window's look changes (the button keeps the same objects).
local titleFont, titleHover
local function FillTitleFonts()
	if not titleFont then return end
	local base = _G.GameFontNormalLeft
	local path, size, flags = base:GetFont()
	local face = ns.PlayerFace()
	face, size, flags = ns.FontFor(KEY, face or path, size, flags)
	local c = ns.Colors()
	titleFont:CopyFontObject(base)
	if face and size then titleFont:SetFont(face, size, flags or "") end
	local v = c.VALUE or { 1, 1, 1 }
	titleFont:SetTextColor(v[1], v[2], v[3])
	titleHover:CopyFontObject(titleFont)
	local t = c.TEXT or { 1, 1, 1 }
	titleHover:SetTextColor(t[1], t[2], t[3])
end

local function TitleFonts()
	if titleFont then return titleFont, titleHover end
	titleFont = CreateFont("DaylightAddonSkinsBugSackTitle")
	titleHover = CreateFont("DaylightAddonSkinsBugSackTitleHover")
	FillTitleFonts()
	return titleFont, titleHover
end

local function Refill()
	if titleFont then ns.Guard(FillTitleFonts) end
end
local function QueueRefill()
	if not titleFont then return end
	ns.Queue("BugSack:titleFonts", Refill, KEY)
end
ns.me.On("StyleChanged", QueueRefill)
ns.me.On("SettingChanged", function(scope, path)
	if scope ~= "DaylightAddonSkins" or type(path) ~= "string" then return end
	if path == "followDaylight" or string.sub(path, 1, 13) == "look.BugSack." then QueueRefill() end
end)

local function Ink(Kit, fs, role)
	if not ns.Usable(fs) then return end
	local c = ns.Colors()[role]
	ns.Guard(Kit.Font, fs, nil, type(c) == "table" and c or nil)
end

-- The title row's pieces, told apart by what they are: the session line (a button), the filter box
-- (an edit box), the count (anchored to the close button) and the "Filter:" label (the other
-- string; the template's own title text is left to the window look).
local function TitleRow(frame, Kit, skip)
	local tc = frame.TitleContainer
	if not ns.Usable(tc) then return end
	local titleText = tc.TitleText
	for _, child in ipairs({ tc:GetChildren() }) do
		local t = ns.Usable(child) and child:GetObjectType()
		if t == "Button" and child ~= frame.CloseButton and child.SetNormalFontObject then
			skip[child] = true
			TitleLeft(frame, tc, child)
			local normal, hover = TitleFonts()
			child:SetNormalFontObject(normal)
			child:SetHighlightFontObject(hover)
		elseif t == "EditBox" then
			skip[child] = true
			if ns.Controls(KEY) then ns.Guard(Kit.EditBox, child) end
			ns.Guard(Kit.Font, child)
		end
	end
	for _, region in ipairs({ tc:GetRegions() }) do
		if region ~= titleText and ns.Usable(region) and region:GetObjectType() == "FontString" then
			local _, rel = region:GetPoint(1)
			-- (BugSack 12.1.11 anchors the count to its small Send button beside the X; 12.1.12 to its
			-- search box where the client has C_Intl.FoldCase, as Forever does: sack.lua:497-512.)
			local onBox = ns.Usable(rel) and rel:GetObjectType() == "EditBox"
			if rel == frame.CloseButton or (rel ~= nil and rel == _G.BugSackSendButton) or onBox then
				Ink(Kit, region, "VALUE")    -- the count
			else
				TitleLeft(frame, tc, region)
				Ink(Kit, region, "LABEL")    -- "Filter:" (12.1.11), the session line (12.1.12)
			end
		end
	end
end

-- Its tabs are the game's PanelTabButtonTemplate, picked with PanelTemplates_SelectTab (which shows
-- their "active" art; the look only fades that art, so whether it's shown still says which is
-- picked). While a filter is typed none is picked.
local TABS = { "BugSackTabAll", "BugSackTabSession", "BugSackTabLast", "BugSackTabOptions" }
local function Picked(tab)
	local active = tab.LeftActive or tab.MiddleActive
	return ns.Usable(active) and active:IsShown() == true
end

-- The tabs' words in DaylightUI's tab font in every state. DaylightUI's tab look dresses a tab's
-- words when it's picked or unpicked, but the button also swaps its own font objects (the game's
-- small serif ones) as the mouse comes and goes and as it's enabled: a tab once pointed at went
-- back to the game's smaller font while the others kept DaylightUI's, and every click changed which
-- was which. All three font objects become one of ours made from what DaylightUI put on the words
-- (the game sets the picked tab's disabled one anew on each pick; the tab look dresses that one),
-- and the words are dressed again as the mouse comes and goes.
local tabFont
local function DUIStyle()
	local dui = _G.DaylightUI
	local Style = type(dui) == "table" and dui.Style
	if type(Style) == "table" and type(Style.DressText) == "function" and type(Style.SIZE) == "table" then return Style end
end

local function TabLabel(tab)
	local fs = tab.Text or (tab.GetFontString and tab:GetFontString())
	return ns.Kind(fs) == "FontString" and fs or nil
end

-- Our font object from the words as DaylightUI left them; nil where this client's letters aren't
-- in that face (a plain font object has no fallback alphabets: the game's objects stay).
local function FillTabFont(fs)
	local ok, path, size, flags = pcall(fs.GetFont, fs)
	if not ok or type(path) ~= "string" or type(size) ~= "number" or size <= 0 or not ns.SafeFace(path) then
		return nil
	end
	tabFont = tabFont or CreateFont("DaylightAddonSkinsBugSackTab")
	tabFont:SetFont(path, size, flags or "")
	local c = ns.Colors().LABEL
	if type(c) == "table" then tabFont:SetTextColor(c[1], c[2], c[3]) end
	return tabFont
end

local function TabWords(Kit, tab, over)
	if not ns.Enabled(KEY) then return end
	local fs, Style = TabLabel(tab), DUIStyle()
	if not (fs and Style) then return end
	Style.DressText(fs, Style.SIZE.body)
	local t = Kit.TabOf and Kit.TabOf(tab)
	if type(t) == "table" and type(t.Paint) == "function" then
		if over == nil then over = tab:IsMouseOver() == true end
		t.Paint(over)
	end
end

local function TabFonts(Kit, tab)
	local fs = TabLabel(tab)
	if not fs then return end
	TabWords(Kit, tab)
	local f = FillTabFont(fs)
	if f then
		tab:SetNormalFontObject(f)
		tab:SetHighlightFontObject(f)
		if tab:IsEnabled() then tab:SetDisabledFontObject(f) end
		-- (Setting them puts the object's own ink back on the words.)
		TabWords(Kit, tab)
	end
	ns.ScriptOnce(tab, "OnEnter", function(self) TabWords(Kit, self, true) end, KEY)
	ns.ScriptOnce(tab, "OnLeave", function(self) TabWords(Kit, self, false) end, KEY)
end

-- The player's font changed: the tab font object follows (DaylightUI dresses the words again).
local function RefillTabs()
	if not tabFont or not ns.Enabled(KEY) then return end
	ns.WithKit(function(Kit)
		local first = _G[TABS[1]]
		local fs = ns.Usable(first) and TabLabel(first)
		if not fs then return end
		TabWords(Kit, first)
		FillTabFont(fs)
		for _, name in ipairs(TABS) do
			local tab = _G[name]
			if ns.Usable(tab) then TabWords(Kit, tab) end
		end
	end)
end
ns.me.On("StyleChanged", function()
	if tabFont then ns.Queue("BugSack:tabFonts", RefillTabs, KEY) end
end)

-- The tab template sizes each tab on show with an 88 px cap, which cuts "Current session" and
-- "Previous session" short: sized again right after, to its whole name.
local TAB_PAD, TAB_MIN = 15, 36
local function Widen(tab)
	if type(PanelTemplates_TabResize) == "function" then
		ns.Guard(PanelTemplates_TabResize, tab, TAB_PAD, nil, TAB_MIN)
	end
end

-- The tabs hang below the window: a panel behind them, from the window's left edge to just past the
-- last tab, its top tucked under the window's bottom edge so the two read as one.
local function TabShelf(frame)
	local first, last = _G[TABS[1]], _G[TABS[#TABS]]
	if not (ns.Usable(first) and ns.Usable(last)) then return end
	local shelf = CreateFrame("Frame", nil, frame)
	shelf:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 0, 2)
	shelf:SetPoint("BOTTOMRIGHT", last, "BOTTOMRIGHT", 8, -2)
	-- Below the window (and so below the tabs, which sit on it).
	shelf:SetFrameLevel(math.max(0, frame:GetFrameLevel() - 1))
	shelf:EnableMouse(false)
	ns.Shell(shelf, nil, KEY)
end

local function Dress(frame, Kit)
	if not ns.Usable(frame) or not ns.Once(frame) then return end
	ns.Guard(Kit.Window, frame)
	local skip = {}
	TitleRow(frame, Kit, skip)

	for _, name in ipairs(TABS) do
		local tab = _G[name]
		if ns.Usable(tab) then
			-- (Not walked below: their three-piece art would read as a button's.)
			skip[tab] = true
			if ns.Controls(KEY) then
				ns.Guard(Kit.Tab, tab, Picked)
				ns.Guard(TabFonts, Kit, tab)
			end
			Widen(tab)
			ns.ScriptOnce(tab, "OnShow", function(self) if ns.Enabled(KEY) then Widen(self) end end, KEY)
		end
	end
	TabShelf(frame)
	if ns.Controls(KEY) then
		-- Previous, Send bugs, Next, Wipe saved bugs: the game's red SharedButtonTemplate.
		-- (BugSack 12.1.11 made Send a small icon button beside the X, no text: sack.lua:429-439. A
		-- red button's art off would leave an empty box there, so a button without words keeps
		-- BugSack's icon and is left out of the walk below.)
		for _, name in ipairs({ "BugSackPrevButton", "BugSackSendButton", "BugSackNextButton", "BugSackWipeButton" }) do
			local b = _G[name]
			if ns.Usable(b) then
				local fs = b.GetFontString and b:GetFontString()
				if fs and (fs:GetText() or "") ~= "" then
					ns.Guard(Kit.Button, b)
				else
					skip[b] = true
				end
			end
		end
		-- The rest by shape: the close button, the text's scroll bar, the Options page's checkboxes and
		-- dropdowns (that page is made hidden, and walked all the same), its gold labels inked.
		ns.Guard(Kit.Auto, frame, { rows = false, skip = skip })
	end

	-- The error text: the font size picked on the Options page is a font object it swaps in, so the
	-- look goes back on after each pick.
	local text = _G.BugSackScrollText
	if ns.Usable(text) then
		ns.Guard(Kit.Font, text)
		ns.HookOnce(text, "SetFontObject", function(self)
			if ns.Enabled(KEY) then ns.Guard(Kit.Font, self) end
		end, KEY)
	end

	-- The player's text look on the rest of the words (labels, checkbox names, tab names).
	-- (Its controls are done above.)
	ns.Dress(frame, { skip = skip, checks = false, scrollBars = false })
end

local function Now()
	local frame = _G.BugSackFrame
	if not ns.Usable(frame) or not ns.Enabled(KEY) then return end
	ns.WithKit(function(Kit) Dress(frame, Kit) end)
end

-- (v12.1.10) "Send bugs" opens a window of its own in place of the game's popup (sack.lua:214-311,
-- showSendPopup, a local): a PortraitFrameTexturedBaseTemplate frame with no name, its words, a name
-- box, Send and Close (SharedButtonTemplate). Made on the first click and kept; every show ends with
-- the name box taking the keyboard (sack.lua:309), which is how it's found right after the click:
-- the box's parent, a window on UIParent.
local sendPopup
local function SendPopup()
	if not ns.Enabled(KEY) then return end
	local popup = sendPopup
	if not popup then
		local focus = _G.GetCurrentKeyBoardFocus
		local box = type(focus) == "function" and focus()
		local parent = ns.Usable(box) and box:GetObjectType() == "EditBox" and box:GetParent()
		if not (ns.Usable(parent) and parent ~= _G.BugSackFrame and parent:GetParent() == UIParent) then return end
		popup = parent
		sendPopup = popup
	end
	if not ns.Once(popup) then return end
	ns.WithKit(function(Kit)
		ns.Guard(Kit.Window, popup)
		if ns.Controls(KEY) then ns.Guard(Kit.Auto, popup, { rows = false }) end
		ns.Dress(popup, { checks = false, scrollBars = false })
	end)
end

ns.Pack("BugSack", "BugSack", function()
	-- The window is made on its first opening, and every opening goes through BugSack:OpenSack
	-- (the minimap button's left click, /bugsack, and the sack popping up by itself on an error)
	-- or BugSack:OpenConfig (the right click): dressed straight after either, before it's drawn.
	-- The watch stays as a fallback (so a failing hook below can't keep it undressed).
	ns.Watch(KEY, "BugSackFrame", function(frame, Kit) Dress(frame, Kit) end)
	local addon = _G.BugSack
	if type(addon) ~= "table" then return end
	for _, method in ipairs({ "OpenSack", "OpenConfig" }) do
		if type(addon[method]) == "function" then
			ns.HookOnce(addon, method, function() ns.Guard(Now) end, KEY)
		end
	end
	-- (The Send bugs button is made with the window: hooked once it's there, after its own click.)
	local function HookSend()
		local send = _G.BugSackSendButton
		if ns.Usable(send) then ns.ScriptOnce(send, "OnClick", function() ns.Guard(SendPopup) end, KEY) end
	end
	HookSend()
	for _, method in ipairs({ "OpenSack", "OpenConfig" }) do
		if type(addon[method]) == "function" then ns.HookOnce(addon, method, HookSend, KEY, nil, "send") end
	end
end, { window = true, controls = true, text = true })
