-- OpenXP (GPL-3): its windows in DaylightUI's look, and its guide card docked to the quest tracker
-- the way RestedXP's guide is (Packs/RXPGuides.lua). Checked against OpenXP 2.0.10.
--
-- The look. OpenXP keeps its namespace private (Core/Init.lua: "never through globals"), so
-- nothing of its own style table can be fed, as Polestar's theme is: its frames are dressed from
-- outside. Every OpenXP box is a BackdropTemplate frame with a 1 px backdrop (UI/Style.lua
-- Style.Backdrop); its backdrop goes and DaylightUI's shell goes on. OpenXP repaints backdrops
-- on every skin change and hover (Style.PaintBackdrop, the buttons' OnEnter / OnLeave), all
-- through SetBackdropColor / SetBackdropBorderColor, which do nothing on a frame with no backdrop
-- (Blizzard_SharedXML/Backdrop.lua:406-439); it sets one again only on its framed frames when its
-- skin's border art comes or goes (2.0.10 Style.lua SetEdge, its Bronze skin), and it's put away
-- again then (KeepBare).
--   * Windows (Style.Window: OpenXPSettings, OpenXPGuides, OpenXPWelcome, OpenXPFeedback,
--     OpenXPImportNote): the window shell; OpenXP's header band, its accent stripe and its own
--     shadow frame put away; its close button DaylightUI's X; its footer's band put away.
--   * Popups (OpenXPMenu, OpenXPDropdownList, OpenXPConfirm), the step list beside the card
--     (OpenXPSteps) and the targets box (OpenXPTargets): the window shell.
--   * The guide card (OpenXPCard): the window shell at OpenXP's own Background (cardOpacity); none
--     with its Minimal skin or the Background at 0, as OpenXP draws none then. Its size grip in
--     DaylightUI's grip look.
--   * Controls: OpenXP's dialog buttons (Style.Button) in DaylightUI's button look (its red
--     "danger" ones and its borderless "ghost" ones stay its own), its dropdowns (Style.Dropdown)
--     and boxes (Style.SearchBox, the feedback box) in DaylightUI's input look, the game's scroll
--     bar in the Welcome window in DaylightUI's. OpenXP's own art stays: its flat icon and text
--     buttons, switches, sliders, step badges, pills, thin scroll bars, its arrow and its accent
--     (the skin picked in OpenXP's own settings).
--   * Text: the player's font for OpenXP (this page's Text) on every string, kept there: OpenXP
--     sets its font again on every refresh of the card (Core/Fonts.lua Fonts.Apply), so each
--     string's SetFont is followed.
-- Found on the fast path: the frames made at load (the card, the targets box, the item button,
-- the flight bar) when the pack runs; the windows OpenXP makes later, the moment they're made
-- (ns.OnFrameMade, a table lookup by name), dressed in their first OnShow, before they're drawn,
-- and again on every show for rows made since. The card's lines, made as steps come, are dressed
-- after each layout (the card's own SetSize call, which every Card.Refresh makes).
--
-- The dock (a choice on the Guide Docks page, under OpenXP): Off; Under Tracker (the card hangs
-- under the quest list at its width, as wide as the minimap's panel when the tracker hangs under
-- the minimap); Replace Tracker (the card takes the tracker's place, the tracker put away). The
-- card sizes itself and puts its own size back whenever it changes (UI/Card.lua OnSizeChanged), so
-- it's never stretched: it's hung by its top-left corner and scaled to the tracker's width
-- (40% to 200% of its own Card Scale). Card.Refresh sets its scale back on every refresh, so its
-- scale is followed while docked. OpenXP saves the card's spot only when you drag it or its grip
-- (Card.lua SavePosition, into OpenXPDB.settings.cardPos): while docked, the spot it had before is
-- written back right after, so turning the dock off (or taking Addon Skins out) leaves the card
-- where you had it. Its item button and targets box, which OpenXP sets beside the card (unless you
-- moved them) and never anchors to it (a secure button would protect the card), are set beside it
-- again as it docks and undocks, out of combat. The tracker helpers are the RestedXP dock's
-- (ns.TrackerDock).
-- Fade with the Quest Tracker: the card and its step list join DaylightUI's fade by the quest
-- tracker's own choices, docked or not.
-- Hand-over (the rule for every pack: DaylightUI's copy wins, asked once at first load, each one
-- switched back on its page's DaylightUI tab): OpenXP's automation and extras DaylightUI also has,
-- each only while DaylightUI's own is on (OpenXPDB.settings, read live by OpenXP:
-- UI/Automation.lua On(), UI/Timers.lua, UI/Tooltips.lua). Its auto accept and turn in of the
-- guide's quests (its reward pick and "any other completed quest" ride on its turn in), its gossip
-- pick, selling junk, its flight timer, its quest marks on nameplates, and its farther camera
-- (both write the game's camera distance; DaylightUI's only while its Max Camera Distance isn't
-- 100%, QoL/Camera.lua). Left out: its other guide-only work DaylightUI has no copy of (its
-- tooltips' guide lines, the item and target buttons, the hearth reminder, junk deleting, taking
-- the step's flight), and its auto loot (the game's own setting; DaylightUI's Faster Looting only
-- speeds it up).
local _, ns = ...
if not ns.ok then return end
local L = ns.L

local KEY = "OpenXP"
local PATH = "look." .. KEY .. ".dock"
local FADE_PATH = "look." .. KEY .. ".fade"
local GAP = 6              -- between the tracker's list and the card
local MIN_SCALE, MAX_SCALE = 0.4, 2   -- of the card's own scale, the narrowest and widest it's fitted to

ns.Target(KEY, "OpenXP", { window = true, controls = true, text = true, font = "daylight",
	defaults = { dock = "off", fade = true },
	extraTab = "DaylightUI", extra = function() return { ns.HandoverGroup(KEY) } end })

local function Loaded()
	local A = C_AddOns
	return A and A.IsAddOnLoaded and A.IsAddOnLoaded("OpenXP") and true or false
end

-- The dock's settings, on the Guide Docks page in a section of their own (Options.lua), shown while
-- OpenXP is loaded.
function ns.OpenXPGroup()
	return { label = "OpenXP",
		items = {
			{ type = "dropdown", key = PATH, label = L["Guide Card"], hidden = function() return not Loaded() end,
			  values = { off = L["Off"], under = L["Under Tracker"], replace = L["Replace Tracker"] },
			  order = { "off", "under", "replace" },
			  desc = L["Docks OpenXP's guide card to the quest tracker: under it at its width, or in its place with the tracker put away. Off, the card stays where you put it."] },
			{ type = "toggle", key = FADE_PATH, label = L["Fade with the Quest Tracker"], hidden = function() return not Loaded() end,
			  desc = L["OpenXP's guide card and its step list fade out and back with Daylight UI's quest tracker, by the tracker's fade choices, docked or not."] },
		} }
end

local function On() return ns.Enabled(KEY) end

do
	local has = ns.DaylightHas
	local function notOne(v) return type(v) == "number" and math.abs(v - 1) > 0.001 end
	ns.Handover(KEY, {
		ready = function()
			local db = _G.OpenXPDB
			return type(db) == "table" and type(db.settings) == "table"
		end,
		get = function(key) return _G.OpenXPDB.settings[key] end,
		set = function(key, value) _G.OpenXPDB.settings[key] = value end,
		list = {
			{ key = "autoAccept", label = L["Accept the Guide's Quests Automatically"],
			  daylight = ns.In(L["auto accept"], "Quality of Life"),
			  ours = function() return has("QoL", "questAccept") end },
			{ key = "autoTurnIn", label = L["Turn in the Guide's Quests Automatically"],
			  daylight = ns.In(L["auto turn in"], "Quality of Life"),
			  ours = function() return has("QoL", "questTurnIn") end },
			{ key = "skipGossip", label = L["Pick an NPC's Only Gossip Option"],
			  daylight = ns.In(L["skip gossip"], "Quality of Life"),
			  ours = function() return has("QoL", "skipGossip") end },
			{ key = "autoSellJunk", label = L["Sell Junk at Vendors"], daylight = ns.In(L["sell junk"], "Bags"),
			  ours = function() return has("Bags", "sellJunk") end },
			{ key = "flightTimer", label = L["Flight Timer"], daylight = ns.In(L["the flight timer"], "Quality of Life"),
			  ours = function() return has("QoL", "flightTimer") end },
			{ key = "nameplates", label = L["Quest Marks on Nameplates"],
			  daylight = ns.In(L["quest marks on its nameplates"], "Nameplates"),
			  ours = function() return has("Nameplates", "quest") end },
			{ key = "maxCamera", label = L["Farther Camera Zoom"], daylight = ns.In(L["camera distance"], "Quality of Life"),
			  ours = function() return has("QoL", "cameraZoom", notOne) end, reload = true },
		},
	})
end

local function DB()
	local db = _G.OpenXPDB
	local s = type(db) == "table" and db.settings
	return type(s) == "table" and s or nil
end

-- ---------------------------------------------------------------------------------------------
-- Text: the player's font, kept through OpenXP's own SetFont calls
-- ---------------------------------------------------------------------------------------------

local fontBusy = false
local followed = setmetatable({}, { __mode = "k" })

local function OnSetFont(fs, path, size, flags)
	if fontBusy or not On() then return end
	fontBusy = true
	pcall(ns.SetFont, KEY, fs, path, size, flags)
	fontBusy = false
end

-- Every followed string again (the player's font, or this page's Text, changed).
local function Refont()
	for fs in pairs(followed) do
		local ok, path, size, flags = pcall(fs.GetFont, fs)
		if ok and path and type(size) == "number" and size > 0 then OnSetFont(fs, path, size, flags) end
	end
end

local function Follow(fs)
	if followed[fs] then return end
	followed[fs] = true
	hooksecurefunc(fs, "SetFont", OnSetFont)
	local ok, path, size, flags = pcall(fs.GetFont, fs)
	if ok and path and type(size) == "number" and size > 0 then OnSetFont(fs, path, size, flags) end
end

-- ---------------------------------------------------------------------------------------------
-- OpenXP's own controls (UI/Style.lua), told apart by what Style made them with
-- ---------------------------------------------------------------------------------------------

local function HasBackdrop(f)
	return f.GetBackdrop and f:GetBackdrop() ~= nil
end

-- Style.Button: a backdrop button with .label, .kind and its own SetEnabled. Its "ghost" kind (no
-- ground, no edge) and its "danger" kind stay as OpenXP draws them. Danger is told by its words'
-- color, { 1, 0.9, 0.9 } (Style.lua BUTTON_KINDS), which no skin changes: its ground's red is
-- close to the Ember skin's accent, which primary buttons are drawn in.
local function DialogButton(b)
	if not (b.label and type(b.kind) == "table" and type(b.SetEnabled) == "function" and HasBackdrop(b)) then return false end
	local bg, ink = b.kind.bg, b.kind.text
	if type(bg) == "table" and (bg[4] or 1) <= 0.01 then return true end
	if type(ink) == "table" and ink[1] == 1 and math.abs((ink[2] or 0) - 0.9) < 0.001 and math.abs((ink[3] or 0) - 0.9) < 0.001 then
		return true
	end
	ns.NoBackdrop(b)
	ns.Guard(ns.Kit.Button, b)
	return true
end

-- Style.Dropdown: a backdrop button with .text, .arrow and :Open.
local function Dropdown(d)
	if not (d.text and d.arrow and type(d.Open) == "function" and HasBackdrop(d)) then return false end
	ns.NoBackdrop(d)
	-- (Kit.Dropdown reads its label as .Text: OpenXP calls it .text.)
	if d.Text == nil then d.Text = d.text end
	ns.Guard(ns.Kit.Dropdown, d)
	return true
end

-- Style.SearchBox and the feedback box: an edit box with a backdrop.
local function Box(eb)
	if not HasBackdrop(eb) then return false end
	ns.NoBackdrop(eb)
	ns.Guard(ns.Kit.EditBox, eb)
	return true
end

-- The game's size grabber (the card's grip).
local function Grip(b)
	if ns.IsGrip(b) then ns.Guard(ns.Grip, b) return true end
	return false
end

local dressed = setmetatable({}, { __mode = "k" })

-- Every string under f followed; OpenXP's controls dressed (once each).
local function Walk(f, controls, depth)
	if depth > 12 or not ns.Usable(f) then return end
	if f.GetRegions then
		for i = 1, select("#", f:GetRegions()) do
			local r = select(i, f:GetRegions())
			if ns.Usable(r) and r:GetObjectType() == "FontString" then Follow(r) end
		end
	end
	if not f.GetChildren then return end
	for i = 1, select("#", f:GetChildren()) do
		local c = select(i, f:GetChildren())
		if ns.Usable(c) and not (c.IsForbidden and c:IsForbidden()) then
			local kind = c:GetObjectType()
			if kind == "EditBox" then
				Follow(c)
				if controls and not dressed[c] then
					dressed[c] = true
					Box(c)
				end
			elseif kind == "Button" and controls and not dressed[c] then
				dressed[c] = true
				local _ = DialogButton(c) or Dropdown(c) or Grip(c)
			end
			if kind ~= "Cooldown" and kind ~= "Model" then Walk(c, controls, depth + 1) end
		end
	end
end

-- ---------------------------------------------------------------------------------------------
-- Shells
-- ---------------------------------------------------------------------------------------------

local BARE = { noBorder = true, noBackground = true, noBevel = true }
local POPUP = { window = true, bgAlpha = 0.98 }
local WINDOW = { window = true }
local shellSig = setmetatable({}, { __mode = "k" })

-- OpenXP 2.0.10 sets a framed frame's backdrop again when its skin's border art comes or goes
-- (UI/Style.lua SetEdge, run on every skin change: its Bronze skin; the windows, the card, the
-- step list, the targets box): put away again while on. (ns.NoBackdrop passes nil: no loop. A
-- plain hooksecurefunc: OpenXPTargets holds secure row buttons, which ns.HookOnce refuses.)
local bareHooked = setmetatable({}, { __mode = "k" })
local function KeepBare(f)
	ns.NoBackdrop(f)
	if bareHooked[f] or type(f.SetBackdrop) ~= "function" then return end
	bareHooked[f] = true
	hooksecurefunc(f, "SetBackdrop", function(self, info)
		if info ~= nil and On() then ns.NoBackdrop(self) end
	end)
end

local function Shell(f, opts, sig)
	if shellSig[f] == sig then return end
	shellSig[f] = sig
	ns.Shell(f, opts, KEY)
end

-- Its own pieces a DaylightUI window has no use for: the header band and accent stripe, the shadow
-- frame (Style.Shadow, a frame of its own under the window), the footer's band.
local function Pieces(f)
	if ns.Usable(f.shadow) then
		ns.Kill(f.shadow)
		ns.HookOnce(f.shadow, "Show", function(self) if On() then self:Hide() end end, KEY)
	end
	if ns.Usable(f.header) and f.header.GetObjectType and f.header:GetObjectType() == "Texture" then ns.Kill(f.header) end
	if ns.Usable(f.accent) and f.accent.GetObjectType and f.accent:GetObjectType() == "Texture" then ns.Kill(f.accent) end
	if ns.Usable(f.footer) and ns.Usable(f.footer.bg) then ns.Kill(f.footer.bg) end
end

local WINDOWS = { OpenXPSettings = "window", OpenXPGuides = "window", OpenXPWelcome = "window",
	OpenXPFeedback = "window", OpenXPImportNote = "window",
	OpenXPMenu = "popup", OpenXPDropdownList = "popup", OpenXPConfirm = "popup",
	OpenXPSteps = "popup", OpenXPTargets = "popup" }

local function Window(f, kind)
	if not On() or not ns.Usable(f) or not ns.Kit then return end
	local controls = ns.Controls(KEY)
	if not dressed[f] then
		dressed[f] = true
		KeepBare(f)
		Pieces(f)
		if controls and kind == "window" and ns.Usable(f.close) and f.close:GetObjectType() == "Button" then
			ns.Guard(ns.Kit.Close, f.close)
		end
	end
	Shell(f, kind == "window" and WINDOW or POPUP, kind)
	-- (The game's templates inside: the Welcome window's scroll bar.)
	ns.Dress(f, nil, 0, KEY)
	Walk(f, controls, 0)
end

-- The card's shell follows OpenXP's own Background and Minimal skin (read from its saved settings,
-- on each layout of the card: a change to either lays the card out again).
local function CardShell(f)
	local s = DB()
	local alpha = s and type(s.cardOpacity) == "number" and s.cardOpacity or 1
	if (s and s.skin == "minimal") or alpha <= 0.001 then
		Shell(f, BARE, "bare")
	elseif alpha < 0.999 then
		local a = math.floor(alpha * 100 + 0.5) / 100
		Shell(f, { window = true, bgAlpha = 0.92 * a }, "a" .. a)
	else
		Shell(f, WINDOW, "window")
	end
end

local function Card()
	local f = _G.OpenXPCard
	return ns.Usable(f) and f or nil
end

local function DressCard()
	local f = Card()
	if not f or not On() or not ns.Kit then return end
	if not dressed[f] then
		dressed[f] = true
		KeepBare(f)
	end
	CardShell(f)
	Walk(f, ns.Controls(KEY), 0)
end

-- The item button (a secure one: dressed out of combat) and the flight bar.
local function DressItem()
	local b = _G.OpenXPItemButton
	if not ns.Usable(b) or dressed[b] or not On() then return end
	ns.OutOfCombat(function()
		if dressed[b] or not On() then return end
		dressed[b] = true
		ns.NoBackdrop(b)
		if ns.Kit then ns.Guard(ns.Kit.Shell, b, "outline") end
		Walk(b, false, 0)
	end, "openxp:item")
end

local function DressFlightBar()
	local bar = _G.OpenXPFlightBar
	if not ns.Usable(bar) or not On() then return end
	if not dressed[bar] then
		dressed[bar] = true
		-- (Its own dark ground under the shell's: put away.)
		if ns.Usable(bar.bg) then ns.Kill(bar.bg) end
		if ns.Kit then ns.Guard(ns.Kit.Shell, bar, "bar") end
	end
	Walk(bar, false, 0)
end

-- A window OpenXP makes later: dressed in its first OnShow (it's built by then) and on every show.
-- now: it's built already (made before this pack ran), so dressed at once if it shows. (Not for a
-- window just made: a new frame counts as shown, and its backdrop isn't on it yet.)
local function Watched(f, kind, now)
	if not ns.Usable(f) then return end
	ns.ScriptOnce(f, "OnShow", function(self)
		Window(self, kind)
		-- (Rows filled in right after the show.)
		ns.Queue("openxp:" .. tostring(self), function() Window(self, kind) end, KEY)
	end, KEY)
	if now and ns.SafeBool(f:IsShown()) then Window(f, kind) end
end

ns.OnFrameMade(function(_, name)
	local kind = name and WINDOWS[name]
	if not kind then return end
	-- (Made now: its global is set; it's filled in before its first show.)
	local f = _G[name]
	if ns.Usable(f) then Watched(f, kind) end
end)

-- ---------------------------------------------------------------------------------------------
-- The dock
-- ---------------------------------------------------------------------------------------------

local D = ns.TrackerDock

local function Mode()
	if not On() then return "off" end
	local v = ns.Setting(PATH)
	if v == "under" or v == "replace" then return v end
	return "off"
end

local state = {
	docked = false,
	scale = nil,     -- the scale it's docked at
	across = nil,    -- the width it was fitted to
	home = nil,      -- OpenXP's saved spot (cardPos) as it was before, or false for none
	away = nil,      -- the tracker put away: { holder, items }
	pending = false,
}
local busy = false

local function Copy(t)
	if type(t) ~= "table" then return false end
	local c = {}
	for i, v in ipairs(t) do c[i] = v end
	return c
end

local function HomeScale()
	local s = DB()
	local v = s and s.cardScale
	return type(v) == "number" and v > 0 and v or 1
end

local function TrackerBack()
	local a = state.away
	if not a then return end
	if InCombatLockdown() then
		state.pending = true
		return
	end
	state.away = nil
	if a.own and not D.TrackerWanted() then return end
	if ns.Usable(a.holder) then a.holder:Show() end
	if ns.Usable(a.items) then a.items:Show() end
end

local function TrackerAway(t)
	if InCombatLockdown() then
		state.pending = true
		return
	end
	state.away = { holder = t.holder, items = t.items, own = t.own }
	if ns.SafeBool(t.holder:IsShown(), true) then t.holder:Hide() end
	if ns.Usable(t.items) and ns.SafeBool(t.items:IsShown(), true) then t.items:Hide() end
end

-- OpenXP's own spot for the card: the one it saved, else its default (UI/Card.lua).
local function PlaceHome(f)
	local s = DB()
	local pos = s and s.cardPos
	busy = true
	f:SetScale(HomeScale())
	f:ClearAllPoints()
	if type(pos) == "table" and pos[1] then
		pcall(f.SetPoint, f, pos[1], UIParent, pos[2], pos[3], pos[4])
	else
		f:SetPoint("RIGHT", UIParent, "RIGHT", -40, 120)
	end
	busy = false
end

local function Undock()
	if not state.docked then return end
	local f = Card()
	state.docked, state.scale, state.across, state.home = false, nil, nil, nil
	if f then PlaceHome(f) end
end

-- The item button and the targets box beside the card, as OpenXP sets them (ActionButtons.lua
-- Buttons.Place), unless the player moved them (their own saved spot). Out of combat: the item
-- button is a secure one.
local function Beside()
	local f = Card()
	local s = DB()
	if not (f and s) then return end
	ns.OutOfCombat(function()
		local card = Card()
		local N = ns.SafeNumber
		local l, t = card and N(card:GetLeft()), card and N(card:GetTop())
		local ce, ue = card and N(card:GetEffectiveScale()), N(UIParent:GetEffectiveScale())
		if not (l and t and ce and ue and ue > 0) then return end
		local k = ce / ue
		local item, box = _G.OpenXPItemButton, _G.OpenXPTargets
		if ns.Usable(item) and not s.itemButtonPos then
			local want = { { "TOPRIGHT", UIParent, "BOTTOMLEFT", l * k - 8, t * k } }
			if not D.Anchored(item, want) then
				item:ClearAllPoints()
				item:SetPoint(unpack(want[1]))
			end
		end
		if ns.Usable(box) and not s.targetsPos then
			local want = { { "TOPRIGHT", UIParent, "BOTTOMLEFT", l * k - 8, t * k - 52 } }
			if not D.Anchored(box, want) then
				box:ClearAllPoints()
				box:SetPoint(unpack(want[1]))
			end
		end
	end, "openxp:beside")
end

-- The card on the tracker. Returns false when it doesn't fit (worked out before anything moves).
local function Dock(f, t, mode)
	local N = ns.SafeNumber
	local anchor = mode == "replace" and t.top or t.list
	local left, right, top, bottom = N(anchor:GetLeft()), N(anchor:GetRight()), N(anchor:GetTop()), N(anchor:GetBottom())
	-- (Put away, the tracker's frames may not measure: a card docked on them stays.)
	if not (left and right and top and bottom and right > left) then return state.docked and state.away ~= nil end
	local fScale, fEffective, fWidth, fHeight = N(f:GetScale()), N(f:GetEffectiveScale()), N(f:GetWidth()), N(f:GetHeight())
	local aScale = N(anchor:GetEffectiveScale())
	if not (fScale and fEffective and fWidth and fHeight and aScale and fScale > 0 and fWidth > 0) then return state.docked end
	local across = (right - left) * aScale
	-- Edge to edge with the tracker, as the RestedXP dock does: Daylight UI's box keeps its own
	-- edges (taking the list's place, the card takes the box's); the bare list lined up inside the
	-- minimap's panel, or the game's tracker under it, take the panel's edges. Screen pixels.
	local padL, padT = 0, 0
	local box = t.box
	if box then
		local bp = mode == "replace" and ns.SafePoints(box)
		local bs = N(box:GetEffectiveScale())
		if bp and bs and bp[1] and bp[1][2] == anchor then
			local bl, bt = bp[1][4], bp[1][5]
			local br = bp[2] and bp[2][4]
			if type(bl) == "number" and type(br) == "number" then
				padL = bl * bs
				across = across - bl * bs + br * bs
			end
			if type(bt) == "number" and bt > 0 then padT = bt * bs end
		end
	else
		local spanL, spanR, inside = D.PanelSpan(anchor)
		if spanL and (inside or not t.own) then
			padL = spanL - left * aScale
			across = spanR - spanL
		end
	end
	-- The card keeps its own width (OpenXP puts it back): scaled so that width is the tracker's.
	local parent = fEffective / fScale
	local home = HomeScale()
	local scale
	if state.docked and state.across and math.abs(state.across - across) < 0.5 and state.width == fWidth then
		scale = state.scale
	else
		scale = across / (parent * fWidth)
	end
	if scale < home * MIN_SCALE or scale > home * MAX_SCALE then return false end
	local px = parent * scale
	local gap = D.SnapPx(px, GAP)
	local topAt = mode == "replace" and top * aScale + padT or bottom * aScale - gap * px
	local ground = N(UIParent:GetBottom(), 0) * N(UIParent:GetEffectiveScale(), 1)
	if topAt - fHeight * px < ground then return false end
	if not state.docked then
		local s = DB()
		state.home = s and Copy(s.cardPos) or false
		state.docked = true
	end
	state.across, state.scale, state.width = across, scale, fWidth
	busy = true
	if math.abs(fScale - scale) > 0.001 then f:SetScale(scale) end
	local want
	if mode == "replace" then
		want = { { "TOPLEFT", anchor, "TOPLEFT", padL / px, padT / px } }
	else
		want = { { "TOPLEFT", anchor, "BOTTOMLEFT", padL / px, -gap } }
	end
	if not D.Anchored(f, want) then
		f:ClearAllPoints()
		f:SetPoint(unpack(want[1]))
	end
	busy = false
	return true
end

-- The step list (made the first time it opens), for the fade.
local fadeList, fadeFrom = {}, nil
local function FollowFade()
	local want = {}
	if On() and ns.Setting(FADE_PATH) ~= false then
		for _, c in ipairs({ Card(), _G.OpenXPSteps }) do
			if ns.Usable(c) then want[#want + 1] = c end
		end
	end
	for _, g in ipairs(fadeList) do
		local kept = false
		for _, c in ipairs(want) do if c == g then kept = true end end
		if not kept and ns.Usable(g) then g:SetAlpha(1) end
	end
	wipe(fadeList)
	for i, c in ipairs(want) do fadeList[i] = c end
	local me = ns.me
	if not (me and type(me.RegisterFade) == "function") then return end
	local scope, path = D.FadeSource()
	local from = scope .. ">" .. path
	if from == fadeFrom then return end
	fadeFrom = from
	pcall(me.RegisterFade, { key = "openxpCard", frames = function() return fadeList end, scope = scope, path = path })
end

local OpenXPSoon   -- below
local function Apply()
	state.pending = false
	FollowFade()
	local f = Card()
	local mode = f and Mode() or "off"
	local t = mode ~= "off" and D.Tracker(state.away ~= nil)
	local was = state.docked
	if not (t and ns.SafeBool(f:IsShown())) or not D.Claim(KEY, OpenXPSoon) then
		Undock()
		TrackerBack()
		D.Release(KEY)
		if was then Beside() end
		return
	end
	if not Dock(f, t, mode) then
		Undock()
		TrackerBack()
		D.Release(KEY)
		if was then Beside() end
		return
	end
	if mode == "replace" then TrackerAway(t) else TrackerBack() end
	Beside()
end

local queued = false
local function Soon()
	if queued then return end
	queued = true
	C_Timer.After(0, function()
		queued = false
		ns.Guard(Apply)
	end)
end
OpenXPSoon = Soon

-- While docked, OpenXP's saved spot is put back to what it was right after OpenXP saves the docked
-- one (a drag of the card, or of its grip), and the card goes back on the tracker.
local function KeepHome()
	if not state.docked then return end
	local s = DB()
	if s then s.cardPos = state.home and Copy(state.home) or nil end
	Soon()
end

-- ---------------------------------------------------------------------------------------------
-- Hooks
-- ---------------------------------------------------------------------------------------------

-- (Out of a fight only, for a protected frame: Frame:HookScript is refused on one then, and Daylight
-- UI's quest item column, DaylightUIQuestItems, holds secure buttons. Asked again as the fight
-- ends, as Packs/BlizzardHandBack.lua does.)
local hookedFrames = setmetatable({}, { __mode = "k" })
local watchLater = false
local function Watch(f)
	if not ns.Usable(f) or hookedFrames[f] then return end
	if ns.Locked(f) then
		watchLater = true
		return
	end
	hookedFrames[f] = true
	f:HookScript("OnShow", Soon)
	f:HookScript("OnHide", Soon)
	f:HookScript("OnSizeChanged", Soon)
end

local function WatchTracker()
	local t = D.Tracker(true)
	if not t then return end
	for _, f in ipairs({ t.holder, t.list, t.items }) do
		if ns.Usable(f) and not hookedFrames[f] and ns.Locked(f) then
			watchLater = true
		elseif ns.Usable(f) and not hookedFrames[f] then
			hookedFrames[f] = true
			f:HookScript("OnSizeChanged", Soon)
			-- (Shown again by its own code while put away: it goes away again. Shown or hidden by
			-- Daylight UI itself, an instance or its tracker switch: docked again, or let go.)
			f:HookScript("OnShow", Soon)
			f:HookScript("OnHide", Soon)
		end
	end
	if t.own then
		for _, kid in ipairs({ t.holder:GetChildren() }) do Watch(kid) end
	end
	local okP, panel = pcall(ns.API.GetFrame, "infopanel")
	if okP then Watch(panel) end
	local okM, meter = pcall(ns.API.GetFrame, "meter")
	if okM then Watch(meter) end
end

local function HookCard(f)
	if hookedFrames[f] then return end
	hookedFrames[f] = true
	f:HookScript("OnShow", Soon)
	f:HookScript("OnHide", Soon)
	-- (Collapsed, expanded, its grip let go: room under the tracker looked at again.)
	f:HookScript("OnSizeChanged", Soon)
	-- Card.Refresh sets its scale back on every refresh: while docked, the docked one stays.
	hooksecurefunc(f, "SetScale", function(self, v)
		if busy or not state.docked or not state.scale then return end
		if type(v) == "number" and math.abs(v - state.scale) > 0.001 then
			busy = true
			self:SetScale(state.scale)
			busy = false
		end
	end)
	-- OpenXP placing the card itself (its saved spot at login, Reset): docked again.
	hooksecurefunc(f, "SetPoint", function()
		if busy or not state.docked then return end
		Soon()
	end)
	-- Every Card.Refresh sets its size (Card.lua): its lines, made as steps come, are dressed
	-- after it, once a frame at most.
	hooksecurefunc(f, "SetSize", function()
		if On() then ns.Queue("openxp:card", DressCard, KEY) end
	end)
	-- A drag of the docked card, or of its grip, saved the docked spot (Card.lua SavePosition).
	f:HookScript("OnDragStop", function() ns.Guard(KeepHome) end)
	for i = 1, select("#", f:GetChildren()) do
		local c = select(i, f:GetChildren())
		if ns.Usable(c) and c:GetObjectType() == "Button" and ns.IsGrip(c) then
			c:HookScript("OnMouseUp", function() ns.Guard(KeepHome) end)
		end
	end
end

ns.Pack(KEY, nil, function()
	local f = Card()
	if not f then return false end
	HookCard(f)
	DressCard()
	DressItem()
	DressFlightBar()
	for name, kind in pairs(WINDOWS) do
		local w = _G[name]
		if ns.Usable(w) then Watched(w, kind, true) end
	end
	-- (The step list is made the first time it opens: followed by the fade then.)
	ns.OnFrameMade(function(_, name)
		if name == "OpenXPSteps" then C_Timer.After(0, Soon) end
	end)

	local events = CreateFrame("Frame")
	events:RegisterEvent("PLAYER_ENTERING_WORLD")
	events:RegisterEvent("PLAYER_REGEN_ENABLED")
	events:RegisterEvent("UI_SCALE_CHANGED")
	events:RegisterEvent("DISPLAY_SIZE_CHANGED")
	events:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_REGEN_ENABLED" and not state.pending and not watchLater then return end
		watchLater = false
		WatchTracker()
		Soon()
	end)

	ns.me.On("SettingChanged", function(scope, path)
		if scope == "DaylightAddonSkins" and (path == PATH or path == FADE_PATH or path == KEY) then
			WatchTracker()
			Soon()
			if path == KEY then DressCard() end
		elseif scope == "DaylightAddonSkins" and type(path) == "string"
			and (path == "followDaylight" or string.sub(path, 1, #KEY + 6) == "look." .. KEY .. ".") then
			Refont()
		elseif scope == "Quests" then
			WatchTracker()
			Soon()
		end
	end)
	ns.me.On("StyleChanged", function() ns.Queue("openxp:refont", Refont, KEY) end)
	WatchTracker()
	Soon()
end)
