-- dui: Skins,Chat
-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Curator 1.16.0's new pieces on Daylight UI's real Window Skins and the real Packs/Curator*.lua: the Den of
-- the Rogue (UI/Den.lua: parchment ink kept, buttons dressed), the collections' tiles (UI/Collections.lua:
-- their card on a frame over the photo, no ground there), the corrected level's window (UI/LevelCut.lua)
-- and the lounge's chat tab (Channel.lua CH:Tab). Stand-ins with the addon's pieces, not its code.
local out, fails, checks = {}, {}, 0
local function check(tag, ok, detail)
	checks = checks + 1
	out[#out + 1] = (ok and "ok   " or "FAIL ") .. tag .. (detail ~= nil and ("  [" .. tostring(detail) .. "]") or "")
	if not ok then fails[#fails + 1] = tag end
end
do
	local exists, state = C_AddOns.DoesAddOnExist, C_AddOns.GetAddOnEnableState
	C_AddOns.DoesAddOnExist = function(n) if n == "Curator" then return true end return exists(n) end
	C_AddOns.GetAddOnEnableState = function(n, ...) if n == "Curator" then return 2 end return state(n, ...) end
end
Login()
RunTimers(5)
local ns = NSOF.DaylightAddonSkins
FireAddonLoaded("Curator")
Advance(1)
local Kit = ns.Kit
check("the pack ran with Daylight UI's Kit", type(Kit) == "table")

-- (What was given Daylight UI's button look: it keeps no shell of a button to ask for.)
local buttoned = {}
local realButton = Kit.Button
Kit.Button = function(b, ...) buttoned[b] = true return realButton(b, ...) end
local CARD = "Interface\\AddOns\\Curator\\Media\\QuestCard"

local function Portrait(name)
	local f = CreateFrame("Frame", name, UIParent, "PortraitFrameTemplate")
	f:SetSize(480, 260)
	return f
end
local function Button(parent)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetSize(100, 22)
	for _, k in ipairs({ "Left", "Middle", "Right" }) do b[k] = b:CreateTexture(nil, "BACKGROUND") end
	b:SetText("Claim")
	return b
end
local function Ground(f) -- its outline's own ground, shown
	local shell = Kit.ShellOf(f)
	return shell ~= nil and shell.bg ~= nil and shell.bg:IsShown() == true
end

-- ---- the album: the Den, then a collection's tile ----
local album = Portrait("CuratorAlbum")
album.body = CreateFrame("Frame", nil, album)
Advance(0.5)
local den = CreateFrame("Frame", nil, album.body)
album.den = den
den.rows, den.side = {}, CreateFrame("Frame", nil, den)
local INK = { 0.17, 0.085, 0.03 }
for i = 1, 6 do
	local r = CreateFrame("Frame", nil, den)
	r.text = r:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	r.text:SetTextColor(INK[1], INK[2], INK[3])
	r.claim = Button(r)
	den.rows[i] = r
end
den.gold = den:CreateFontString(nil, "OVERLAY", "GameFontNormal")
den.gold:SetTextColor(1, 0.82, 0)
den.side.open = Button(den.side)
den.side.tiles = { CreateFrame("Frame", nil, den.side) }
den.side.tiles[1].buy = Button(den.side.tiles[1])

local toc = CreateFrame("Frame", nil, album.body)
album.toc = toc
local tile = CreateFrame("Button", nil, toc)
tile:SetSize(240, 140)
tile.clip = CreateFrame("Frame", nil, tile)
tile.photo = tile.clip:CreateTexture(nil, "BACKGROUND")
tile.photo:SetTexture("Interface\\AddOns\\Curator\\Media\\Photo")
tile.top = CreateFrame("Frame", nil, tile)
local piece = tile.top:CreateTexture(nil, "BORDER")
piece:SetTexture(CARD)
-- (A page's own dark card: still a panel with a ground.)
local box = CreateFrame("Frame", nil, toc)
box:SetSize(200, 100)
local boxCard = box:CreateTexture(nil, "BACKGROUND")
boxCard:SetTexture(CARD)
album:Hide()
album:Show()
Advance(0.5)

local r, g = den.rows[1].text:GetTextColor()
check("the Den: its ink on the parchment kept", math.abs(r - INK[1]) < 0.01 and math.abs(g - INK[2]) < 0.01, r)
local b
r, g, b = den.gold:GetTextColor()
check("the Den: its gold words kept", r == 1 and math.abs(g - 0.82) < 0.01 and b == 0)
check("the Den: its Claim, Open and Buy buttons dressed", buttoned[den.rows[6].claim]
	and buttoned[den.side.open] and buttoned[den.side.tiles[1].buy])
check("a collection's tile: its gold card off, an outline on", piece:GetAlpha() == 0 and Kit.ShellOf(tile.top) ~= nil)
check("a collection's tile: nothing over its photo", not Ground(tile.top) and tile.photo:GetAlpha() == 1)
check("another dark card: still a panel with its ground", boxCard:GetAlpha() == 0 and Ground(box))

-- ---- the corrected level ----
local cut = Portrait("CuratorLevelCut")
cut.emblem = cut:CreateTexture(nil, "ARTWORK")
cut.emblem:SetTexture("Interface\\AddOns\\Curator\\Media\\Emblem")
cut.ok = Button(cut)
Advance(0.5)
check("the corrected level: Daylight UI's window", Kit.ShellOf(cut) ~= nil)
check("the corrected level: its button dressed, its emblem kept", buttoned[cut.ok] and cut.emblem:GetAlpha() == 1)

-- ---- the lounge's tab ----
local tab = CreateFrame("Button", "CuratorSalonTab", UIParent, "ChatTabArtTemplate")
tab.Left, tab.HighlightLeft = tab:CreateTexture(nil, "BACKGROUND"), tab:CreateTexture(nil, "HIGHLIGHT")
tab.logo = tab:CreateTexture(nil, "ARTWORK")
tab.label = tab:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
tab.label:SetTextColor(1, 0.82, 0)
Advance(0.5)
check("the lounge's tab: the game's tab art off", tab.Left:GetAlpha() == 0 and tab.HighlightLeft:GetAlpha() == 0)
local c = ns.Colors().LABEL
r, g, b = tab.label:GetTextColor()
check("the lounge's tab: its word in the label ink", math.abs(r - c[1]) + math.abs(g - c[2]) + math.abs(b - c[3]) < 0.02, r)
check("the lounge's tab: its emblem kept", tab.logo:GetAlpha() == 1)

local errs = {}
for _, e in ipairs(ERRORS or {}) do errs[#errs + 1] = tostring(e):sub(1, 300) end
check("no Lua errors", #errs == 0, errs[1])
return table.concat(out, "\n") .. string.format("\n%s: %d checks, %d failed%s",
	#fails == 0 and "PASS" or "FAIL", checks, #fails, #fails > 0 and (" (" .. table.concat(fails, "; ") .. ")") or "")
