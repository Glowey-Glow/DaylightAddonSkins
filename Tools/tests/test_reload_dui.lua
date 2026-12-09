-- dui: Skins
-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Every Reload Interface button of Addon Skins on Daylight UI's REAL options code reloads the way
-- this client allows: the 2026-12-08 bug ([ADDON_ACTION_BLOCKED] AddOn tried to call the protected
-- function 'Reload()') was ReloadUI from a plain button's OnClick; addon code can't reload here.
-- The harness's game (standalone-harness wow.lua) models it: ReloadUI / C_UI.Reload from addon code
-- is recorded in BLOCKED; only a secure button's "/reload" macro reloads (RELOADS). Each button
-- (All Windows' Addons card, Help's Status card, Journey's Guide tab) has GloweyLib's secure key
-- (Handover.Reload, ns.Handovers here) laid over it while the mouse is on it, and its own click
-- never calls ReloadUI.
LOADED.Journey = true   -- (Journey "loaded": its pack's Guide tab shows)
Login()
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

local HO = ns.Handovers
check("GloweyLib's Handover bound as ns.Handovers, with Reload", type(HO) == "table" and type(HO.Reload) == "function")

-- The shown buttons saying Reload Interface under a page.
local function Buttons(root)
	local found, seen = {}, {}
	local function walk(f)
		if type(f) ~= "table" or seen[f] then return end
		seen[f] = true
		if f.__kind == "Button" and f:IsVisible() then
			local t = f.text
			if type(t) == "table" and t.GetText and plain(t:GetText()) == "Reload Interface" then found[#found + 1] = f end
		end
		for _, k in ipairs(f.__kids or {}) do walk(k) end
	end
	walk(root)
	return found
end

local function Try(pageId, what)
	P.Show(pageId)
	Advance(0.5)
	local pf = P.PageFrame(pageId)
	check(what .. ": page open", pf ~= nil, pageId)
	-- (The stand-in places no frame by its anchors: the options' scroll view, sized only by
	-- anchors, is 0 x 0. It gets the window's size, as in the game, so the key's clip to it has
	-- something to cut to.)
	if pf and pf:GetParent() then pf:GetParent():SetSize(900, 700) end
	local list = pf and Buttons(pf) or {}
	check(what .. ": a Reload Interface button shown", #list >= 1, #list)
	for i, b in ipairs(list) do
		local tag = what .. " #" .. i
		if (b:GetWidth() or 0) < 4 then b:SetWidth(96) end
		if (b:GetHeight() or 0) < 4 then b:SetHeight(24) end
		-- Its own click (the key not there: keyboard, a controller): never ReloadUI.
		local reloads, blocked = RELOADS, #BLOCKED
		b:Click("LeftButton")
		check(tag .. ": its own click calls no ReloadUI (no blocked-action error)", #BLOCKED == blocked, #BLOCKED - blocked)
		check(tag .. ": and doesn't reload by itself", RELOADS == reloads)
		-- The mouse on it: the secure key over it; its click is the game's own /reload.
		MOUSE[b] = true
		local enter = b:GetScript("OnEnter")
		if enter then enter(b) end
		check(tag .. ": the secure /reload key over it", HO.ReloadOver(b) == true)
		local key = _G.GloweyReloadKey
		check(tag .. ": the key is a secure /reload macro", key ~= nil and key.__template == "SecureActionButtonTemplate"
			and key:GetAttribute("type") == "macro" and key:GetAttribute("macrotext") == "/reload")
		if key then key:Click("LeftButton") end
		check(tag .. ": a click on it reloads", RELOADS == reloads + 1, RELOADS - reloads)
		check(tag .. ": with no blocked-action error", #BLOCKED == blocked)
		MOUSE[b] = nil
		if key then key:GetScript("OnLeave")(key) end
		check(tag .. ": the mouse gone, the key put away", HO.ReloadOver(b) == false)
	end
end

Try(ADDON .. ".addons", "All Windows")
Try(ADDON .. ".help", "Help (Status card)")
-- Journey's Guide tab (Look and Feel, Extras, Journey picked): its button row's item hands Daylight
-- UI's button to `built` (DaylightUI Options/Widgets.lua:4553-4555, W.button). The row's item as
-- the pack gives it, its built() run on a Daylight UI button as W.button does.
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
	check("Journey: a Reload Interface row with built()", item ~= nil and type(item.built) == "function")
	if item then
		local host = CreateFrame("Frame", nil, UIParent)
		host:SetSize(400, 40)
		local b = D.API.Button(host, "Reload Interface", 24)
		b:SetSize(96, 24)
		b:SetScript("OnClick", function() item.func() end)
		item.built(b, host)
		local reloads, blocked = RELOADS, #BLOCKED
		b:Click("LeftButton")
		check("Journey: the row's own click calls no ReloadUI", #BLOCKED == blocked and RELOADS == reloads)
		MOUSE[b] = true
		b:GetScript("OnEnter")(b)
		check("Journey: the secure /reload key over the row's button", HO.ReloadOver(b) == true)
		_G.GloweyReloadKey:Click("LeftButton")
		check("Journey: a click on it reloads, no blocked-action error", RELOADS == reloads + 1 and #BLOCKED == blocked)
		MOUSE[b] = nil
		_G.GloweyReloadKey:GetScript("OnLeave")(_G.GloweyReloadKey)
	end
end
-- A fight: never placed in one.
P.Show(ADDON .. ".help")
Advance(0.5)
local b = Buttons(P.PageFrame(ADDON .. ".help"))[1]
if b then
	Fire("PLAYER_REGEN_DISABLED")
	COMBAT = true
	MOUSE[b] = true
	local enter = b:GetScript("OnEnter")
	if enter then enter(b) end
	check("in a fight: no key over the button", HO.ReloadOver(b) == false)
	local blocked = #BLOCKED
	b:Click("LeftButton")
	check("in a fight: its own click calls no ReloadUI", #BLOCKED == blocked)
	COMBAT = false
	MOUSE[b] = nil
end
check("never the blocked-action error", #BLOCKED == 0, #BLOCKED)
local errs = {}
for _, e in ipairs(ERRORS) do if not tostring(e):find("ADDON_ACTION_BLOCKED", 1, true) then errs[#errs + 1] = e end end
check("no Lua errors", #errs == 0, #errs > 0 and tostring(errs[1]):sub(1, 300) or #errs)

out[#out + 1] = (#fails == 0 and "PASS" or "FAIL") .. ": " .. checks .. " checks, " .. #fails .. " failed"
return table.concat(out, "\n")
