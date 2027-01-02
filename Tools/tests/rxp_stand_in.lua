-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- What the installed RestedXP Guides' real files need of the client beyond wow.lua and stand_in.lua
-- ("-- rxp: real", dui.py; loaded just before them). STRINGS: the client's own global strings.
local mt = getmetatable(_G)
local index = mt.__index
mt.__index = function(t, k)
	local s = STRINGS[k]
	-- (The stand-in's own switches, which are words of the client too.)
	if s ~= nil and k ~= "FOCUS" and k ~= "COMBAT" and k ~= "MOUSE" then return s end
	return index(t, k)
end
local function color() return { r = 1, g = 1, b = 1, GetRGB = function() return 1, 1, 1 end, GetRGBA = function() return 1, 1, 1, 1 end } end
TOOLTIP_DEFAULT_COLOR = TOOLTIP_DEFAULT_COLOR or color()
TOOLTIP_DEFAULT_BACKGROUND_COLOR = TOOLTIP_DEFAULT_BACKGROUND_COLOR or color()
WOW_PROJECT_MAINLINE, WOW_PROJECT_CAMELOT = WOW_PROJECT_MAINLINE or 1, WOW_PROJECT_CAMELOT or 24
WOW_PROJECT_ID = WOW_PROJECT_CAMELOT
C_GameRules = C_GameRules or {}
C_GameRules.IsGameRuleActive = C_GameRules.IsGameRuleActive or function() return false end
function CreateVector2D(x, y) return { x = x, y = y, GetXY = function(s) return s.x, s.y end } end
for _, n in ipairs({ "GameFontHighlightSmallOutline", "GameFontNormalSmall", "GameFontNormal", "GameFontHighlight" }) do
	_G[n] = rawget(_G, n) or CreateFont(n)
end
if rawget(_G, "Enum") then
	Enum.GameRule = Enum.GameRule or { HardcoreRuleset = 1, RPRuleset = 2, PvPRuleset = 3 }
	Enum.BagIndex = { Backpack = 0, Bag_1 = 1, CharacterBankTab_1 = 6 }
end
NUM_BAG_SLOTS, NUM_BANKBAGSLOTS = 4, 7
function GetCurrentRegion() return 1 end
function GetCurrentRegionName() return "US" end
function GetMaxPlayerLevel() return 60 end
C_Map = C_Map or {}
C_Map.GetWorldPosFromMapPos = C_Map.GetWorldPosFromMapPos or function(_, v) return 0, v end
C_DateAndTime = C_DateAndTime or {}
C_DateAndTime.GetCurrentCalendarTime = C_DateAndTime.GetCurrentCalendarTime or function() return { year = 2026, month = 12, monthDay = 30, weekday = 4, hour = 12, minute = 0 } end
C_ActionBar = C_ActionBar or {}
-- (The game's scroll frame template brings its bar, with the bar's two arrows and their pictures.)
local create = CreateFrame
CreateFrame = function(kind, name, parent, template, ...)
	local f = create(kind, name, parent, template, ...)
	if type(template) == "string" and (template:find("UIPanelScrollFrameTemplate", 1, true) or template == "RXPV2ScrollBarTemplate") then
		local own = template == "RXPV2ScrollBarTemplate"
		local bar = own and f or create("Slider", nil, f)
		for _, k in ipairs({ "ScrollUpButton", "ScrollDownButton" }) do
			local b = create("Button", nil, bar)
			for _, t in ipairs({ "Normal", "Highlight", "Pushed", "Disabled" }) do b[t] = b:CreateTexture() end
			bar[k] = b
		end
		bar.ThumbTexture = bar:CreateTexture()
		bar.SetValue = function(s, v) s.__value = v end
		if not own then f.ScrollBar = bar end
	elseif type(template) == "string" and template:find("UIDropDownMenuTemplate", 1, true) and f:GetName() then
		local n = f:GetName()
		for _, t in ipairs({ "Left", "Middle", "Right" }) do _G[n .. t] = f:CreateTexture() end
		_G[n .. "Text"] = f:CreateFontString()
		_G[n .. "Button"] = create("Button", n .. "Button", f)
	elseif type(template) == "string" and template:find("CheckButtonTemplate", 1, true) and f:GetName() then
		_G[f:GetName() .. "Text"] = f:CreateFontString()
	end
	return f
end
C_Map.GetMapChildrenInfo = C_Map.GetMapChildrenInfo or function() return {} end
local uname = UnitName
function UnitName(u) if u == "player" then return "Test", "Player" end return uname(u) end
local function pool()
	local p = { list = {} }
	function p.Acquire(s)
		local f = s.creationFunc and s.creationFunc(s) or s.createFunc and s.createFunc(s) or create("Frame", nil, UIParent)
		s.list[f] = true
		return f, true
	end
	function p.Release(s, f) s.list[f] = nil if type(f) == "table" and f.Hide then f:Hide() end end
	function p.ReleaseAll(s) for f in pairs(s.list) do s:Release(f) end end
	function p.EnumerateActive(s) return pairs(s.list) end
	function p.GetNumActive(s) local n = 0 for _ in pairs(s.list) do n = n + 1 end return n end
	return p
end
CreateSecureFramePool, CreateFramePool, CreateUnsecuredTexturePool = pool, pool, pool
MapCanvasDataProviderMixin, MapCanvasPinMixin = rawget(_G, "MapCanvasDataProviderMixin") or {}, rawget(_G, "MapCanvasPinMixin") or {}
if not rawget(_G, "WorldMapFrame") then
	WorldMapFrame = create("Frame", "WorldMapFrame", UIParent)
	WorldMapFrame:Hide()
end
WorldMapFrame.pinPools = WorldMapFrame.pinPools or {}
for _, m in ipairs({ "OnMapChanged", "OnCanvasScaleChanged", "AddDataProvider" }) do
	if not rawget(WorldMapFrame, m) then WorldMapFrame[m] = function() end end
end
C_Spell = C_Spell or {}
C_Spell.RequestLoadSpellData = C_Spell.RequestLoadSpellData or function() end
function strlenutf8(s) return #s:gsub("[\128-\191]", "") end
function InterfaceOptions_AddCategory() end
function GetPlayerFacing() return 0 end
WorldMapFrame.EnumeratePinsByTemplate = function() return function() end end
WorldMapFrame.GetMapID = function() return 1429 end
MapCanvasDataProviderMixin.GetMap = function() return WorldMapFrame end
C_QuestLog.GetQuestsCompleted = C_QuestLog.GetQuestsCompleted or function() return {} end
C_QuestLog.GetAllCompletedQuestIDs = C_QuestLog.GetAllCompletedQuestIDs or function() return {} end
BACKPACK_CONTAINER = 0
NUM_BAG_FRAMES = 4
function GetQuestsCompleted() return {} end
C_QuestLog.IsOnQuest = C_QuestLog.IsOnQuest or function() return false end
function GetMacroInfo() end
function GetNumMacros() return 0, 0 end
function GetMacroIndexByName() return 0 end
function CreateMacro() return 1 end
function EditMacro() return 1 end
function UnitIsGhost() return false end
C_Spell.IsSpellDataCached = C_Spell.IsSpellDataCached or function() return true end
function RequestTimePlayed() end
function UnitInBattleground() end
C_Container = C_Container or {}
for name, value in pairs({ GetContainerNumSlots = 0, GetContainerNumFreeSlots = 0 }) do
	C_Container[name] = C_Container[name] or function() return value end
end
INVSLOT_LAST_EQUIPPED = 19
function getglobal(n) return _G[n] end
