-- dui: Skins
-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- A controller on Addon Skins' Reload Interface buttons, on Daylight UI's REAL
-- options code (O3, 2026-12-09). A controller's A presses the focused button itself: no OnEnter, so
-- GloweyLib's secure "/reload" key is never laid over it, and today its own click only says "type
-- /reload". Now that click opens a small Reload Interface box (GloweyLib Guide.Note, main.reload):
-- the cursor starts on Reload, and A there is a secure padKeys entry that clicks the same key
-- (Daylight UI's own Ask box does this, Options/Widgets.lua:5845-5858). In a fight, or while another
-- box or a tour is up, the chat line stays. Proven against the harness's game only: Untested in game.
LOADED.Journey = true   -- (Journey "loaded": its pack's Guide tab shows)
Login()
-- (A fresh stand-in character: Daylight UI's setup guide would open on its own a moment after
-- login, and while it's up every plugin box waits, Guide.Note's DaylightBusy. Set up already, as the
-- owner's characters are, this version's guide seen.)
if DaylightUI.Installer and DaylightUI.Installer.Mark then
	DaylightUI.Installer.Mark("installed")
	DaylightUI.Installer.MarkSeen()
end
-- (Daylight UI 3.0: its What's New page opens 2 s after login in the same window, DaylightUIInstaller
-- (Welcome.lua:31, 592-596), and when a plugin's setup guide opened first (InstallerPlugins.lua:22, 1 s)
-- it waits and opens when that one closes (Welcome.lua:598-603), after the Hide below: then every
-- press here found Daylight UI busy. Seen already, as Welcome.Finish saves it (Welcome.lua:550).)
if DaylightUI.Welcome and DaylightUI.Welcome.VERSION and DaylightUI.DB and DaylightUI.DB.Root then
	DaylightUI.DB.Root().welcome = DaylightUI.Welcome.VERSION
end
-- (Daylight UI 3.6 asks once per account whether to try its Classic theme, 8 s after login, in its
-- question box (Gilt.lua Gilt.Ask), which ours waits behind too. Answered already.)
if DaylightUI.DB and DaylightUI.DB.Root then DaylightUI.DB.Root().classicAsked = true end
Advance(3)
if _G.DaylightUIInstaller then _G.DaylightUIInstaller:Hide() end
Advance(0.5)
local D = DaylightUI
local P = D.OptionsPanel
local ADDON = "DaylightAddonSkins"
local ns = NSOF[ADDON]
local out, fails, checks = {}, {}, 0
local function check(tag, ok, detail)
	checks = checks + 1
	out[#out + 1] = (ok and "ok   " or "FAIL ") .. tag .. (detail ~= nil and ("  [" .. tostring(detail) .. "]") or "")
	if not ok then fails[#fails + 1] = tag end
end
local function plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

-- Chat lines, to see the "type /reload" fallback.
local said = {}
local chat = _G.DEFAULT_CHAT_FRAME
if type(chat) == "table" then
	local add = chat.AddMessage
	chat.AddMessage = function(self, text, ...)
		said[#said + 1] = plain(text)
		if add then return add(self, text, ...) end
	end
end
local function SaidReload(from)
	for i = from + 1, #said do
		if said[i]:find("/reload", 1, true) then return true end
	end
	return false
end

-- Every frame under UIParent (the stand-in's children lists).
local function Walk(root, fn)
	local seen = {}
	local function walk(f)
		if type(f) ~= "table" or seen[f] then return end
		seen[f] = true
		fn(f)
		for _, k in ipairs(f.__kids or {}) do walk(k) end
	end
	walk(root)
end

-- The reload box shown now: a shown frame with a main button whose text is Reload and the reload
-- flag on (GloweyLib Guide.Note's card, local to Guide.lua: found on the screen as the player sees it).
local function Box()
	local found
	Walk(UIParent, function(f)
		if not found and type(f.main) == "table" and f.reloadMain ~= nil and f.IsShown and f:IsShown() then found = f end
	end)
	return found
end

-- (A new version on a fresh stand-in profile: Addon Skins' What's New opens in the same card a
-- moment after login. Read and closed first, as the player would.)
Advance(10)
do
	local up = Box()
	check("before: the What's New card came and is closed", up == nil or (up.close:Click("LeftButton") or not up:IsShown()),
		up and plain(up.title:GetText()))
	Advance(0.5)
end

local function Buttons(root)
	local found = {}
	Walk(root, function(f)
		if f.__kind == "Button" and f:IsVisible() then
			local t = f.text
			if type(t) == "table" and t.GetText and plain(t:GetText()) == "Reload Interface" then found[#found + 1] = f end
		end
	end)
	return found
end

local Pad = D.Pad
check("Daylight UI's Pad with Entries", type(Pad) == "table" and type(Pad.Entries) == "function")

-- One press without the mouse on b (a controller's A): the box opens, A reloads.
local function Press(b, tag)
	local reloads, blocked, from = RELOADS, #BLOCKED, #said
	b:Click("LeftButton")
	Advance(0.1)
	local box = Box()
	check(tag .. ": the press opens the Reload Interface box", box ~= nil)
	if not box then
		out[#out + 1] = "  why: installer " .. tostring(_G.DaylightUIInstaller and _G.DaylightUIInstaller:IsShown())
			.. ", tour " .. tostring(_G.DaylightUITour and _G.DaylightUITour:IsShown())
			.. ", tour ask " .. tostring(_G.DaylightUITourAsk and _G.DaylightUITourAsk:IsShown())
	end
	check(tag .. ": no 'type /reload' line instead", not SaidReload(from))
	if not box then return end
	check(tag .. ": the box's title reads Reload Interface", box.title and plain(box.title:GetText()) == "Reload Interface",
		box.title and plain(box.title:GetText()))
	check(tag .. ": its body says why", box.body and plain(box.body:GetText()) == "Some changes finish after a reload.",
		box.body and plain(box.body:GetText()))
	check(tag .. ": its main button reads Reload", plain(box.main.text:GetText()) == "Reload")
	check(tag .. ": its other button reads Not Now", box.other and box.other:IsShown() and plain(box.other.text:GetText()) == "Not Now")
	check(tag .. ": the cursor starts on Reload", type(box.padFirst) == "function" and box.padFirst() == box.main)
	local entryA
	if Pad and Pad.Entries then
		for _, e in ipairs(Pad.Entries(box)) do
			if e.key == "A" and (not e.when or e.when(box.main)) then entryA = e end
		end
	end
	check(tag .. ": A on Reload is a secure entry", entryA ~= nil and type(entryA.secure) == "function")
	local attrs = entryA and entryA.secure(box.main)
	local key = _G.GloweyReloadKey
	check(tag .. ": A clicks GloweyLib's secure /reload key", type(attrs) == "table" and attrs.type == "click"
		and attrs.clickbutton ~= nil and attrs.clickbutton == key)
	check(tag .. ": the key is a secure /reload macro", key ~= nil and key.__template == "SecureActionButtonTemplate"
		and key:GetAttribute("type") == "macro" and key:GetAttribute("macrotext") == "/reload")
	check(tag .. ": nothing reloaded before A", RELOADS == reloads)
	-- The game gives the box the controller (FocusGamepad, set by DUI's Pad.Popup) with the cursor
	-- on Reload: DUI's own bind() arms its secure A twin and binds the pad's A to it
	-- (Pad.lua bind/arm). A then clicks that twin, which clicks the key.
	local navWas, bindWas = _G.SmartNavigation, _G.SetOverrideBindingClick
	_G.SmartNavigation = { GetCurrentButton = function() return box.main end }
	local bound = {}
	_G.SetOverrideBindingClick = function(_, _, k, name, mb) bound[k] = { name = name, mb = mb } end
	check(tag .. ": the box takes the controller (FocusGamepad)", type(box.FocusGamepad) == "function")
	if box.FocusGamepad then box:FocusGamepad() end
	_G.SetOverrideBindingClick = bindWas
	local onA = bound[Pad.KeyOf("A")]
	local twin = onA and _G[onA.name]
	check(tag .. ": the pad's A is bound to Daylight UI's secure twin", twin ~= nil
		and onA.name == Pad.SECURE_BUTTON .. "A" and twin.__template == "SecureActionButtonTemplate",
		onA and onA.name)
	check(tag .. ": the twin is armed to click the key", twin ~= nil and twin:GetAttribute("type") == "click"
		and twin:GetAttribute("clickbutton") == key)
	if twin then twin:Click(onA.mb or "LeftButton") end
	if box.UnfocusGamepad then box:UnfocusGamepad() end
	_G.SmartNavigation = navWas
	check(tag .. ": A reloads", RELOADS == reloads + 1, RELOADS - reloads)
	check(tag .. ": with no blocked-action error", #BLOCKED == blocked, #BLOCKED - blocked)
	-- (The reload doesn't really happen in the stand-in: close the box for the next button.)
	box.close:Click("LeftButton")
	Advance(0.1)
	check(tag .. ": B / the X closes the box", not box:IsShown())
end

local function Open(pageId)
	P.Show(pageId)
	Advance(0.5)
	local pf = P.PageFrame(pageId)
	if pf and pf:GetParent() then pf:GetParent():SetSize(900, 700) end
	return pf
end

for _, page in ipairs({ { ADDON .. ".addons", "All Windows" }, { ADDON .. ".help", "Help (Status card)" } }) do
	local pf = Open(page[1])
	local list = pf and Buttons(pf) or {}
	check(page[2] .. ": a Reload Interface button shown", #list >= 1, #list)
	for i, b in ipairs(list) do
		if (b:GetWidth() or 0) < 4 then b:SetWidth(96) end
		if (b:GetHeight() or 0) < 4 then b:SetHeight(24) end
		Press(b, page[2] .. " #" .. i)
	end
end

-- The broken-skins line's Reload Interface (Grid.lua ns.BrokenLine, row.reload): shown while a skin
-- was tried again by hand and waits for a reload. One such skin put down, the All Windows page
-- opened again: that line's button opens the same box.
do
	local key = ns.targets and next(ns.targets)
	check("broken line: a target to mark", key ~= nil)
	if key then
		ns.retryPending[key] = true
		if P.Refresh then P.Refresh() end
		local pf = Open(ADDON .. ".addons")
		local list = pf and Buttons(pf) or {}
		local line
		for _, b in ipairs(list) do
			local p = b:GetParent()
			if p and p:GetParent() and p:GetParent().lineBand == p then line = b end
		end
		check("broken line: its Reload Interface button shown", line ~= nil, #list)
		if line then
			if (line:GetWidth() or 0) < 4 then line:SetWidth(96) end
			if (line:GetHeight() or 0) < 4 then line:SetHeight(24) end
			Press(line, "Broken-skins line")
		end
		ns.retryPending[key] = nil
	end
end

-- Journey's Guide tab: its button row's item, built() and func() on a Daylight UI button as
-- W.button does (DaylightUI Options/Widgets.lua:4553-4555), as test_reload_dui.lua does.
do
	local caps = ns.caps and ns.caps.Journey
	local groups = caps and type(caps.extra) == "function"
		and caps.extra("look.Journey.", function() return false end, function() return { type = "text", label = "" } end) or {}
	local item
	for _, g in ipairs(groups) do
		for _, it in ipairs(g.items or {}) do
			if it.type == "button" and plain(it.label) == "Reload Interface" then item = it end
		end
	end
	check("Journey: a Reload Interface row", item ~= nil and type(item.func) == "function")
	if item then
		local host = CreateFrame("Frame", nil, UIParent)
		host:SetSize(400, 40)
		local b = D.API.Button(host, "Reload Interface", 24)
		b:SetSize(96, 24)
		b:SetScript("OnClick", function() item.func() end)
		if item.built then item.built(b, host) end
		Press(b, "Journey")
	end
end

-- Another box already up (a tour, a plugin's question): no second box; the chat line says how.
do
	local pf = Open(ADDON .. ".help")
	local b = pf and Buttons(pf)[1]
	if b then
		b:Click("LeftButton")
		Advance(0.1)
		local first = Box()
		check("box up: the first press opened it", first ~= nil)
		local from = #said
		b:Click("LeftButton")
		check("box up: a second press says to type /reload", SaidReload(from))
		if first then first.close:Click("LeftButton") end
		Advance(0.1)
	end
end

-- A fight: no box, no key; the chat line says how.
do
	local pf = Open(ADDON .. ".help")
	local b = pf and Buttons(pf)[1]
	if b then
		Fire("PLAYER_REGEN_DISABLED")
		COMBAT = true
		local from, blocked = #said, #BLOCKED
		b:Click("LeftButton")
		Advance(0.1)
		check("in a fight: no box", Box() == nil)
		check("in a fight: no key shown", not (_G.GloweyReloadKey and _G.GloweyReloadKey:IsShown()))
		check("in a fight: the chat line says to type /reload", SaidReload(from))
		check("in a fight: no blocked-action error", #BLOCKED == blocked)
		COMBAT = false
		Fire("PLAYER_REGEN_ENABLED")
		Advance(0.1)
	end
end

check("never the blocked-action error", #BLOCKED == 0, #BLOCKED)
local errs = {}
for _, e in ipairs(ERRORS) do if not tostring(e):find("ADDON_ACTION_BLOCKED", 1, true) then errs[#errs + 1] = e end end
check("no Lua errors", #errs == 0, #errs > 0 and tostring(errs[1]):sub(1, 300) or #errs)

out[#out + 1] = (#fails == 0 and "PASS" or "FAIL") .. ": " .. checks .. " checks, " .. #fails .. " failed"
return table.concat(out, "\n")
