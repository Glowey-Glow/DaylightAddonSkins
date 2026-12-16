-- dui: Skins
-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- The 2026-12-15 additions on Daylight UI's REAL Skins engine and Addon Skins' real .toc, with
-- stand-ins named from each addon's own source (CurseForge files, read only):
-- 1. What's Training? 12.0.0, Simple Addon Manager v1.71 and BetterFriendlist 3.2.4 start switched
--    off (caps.startOff) though installed and on; an ordinary pack (UnrealWorld) still starts on.
-- 2. Switched off, What's Training's window (WhatsTrainingFloatingFrame) is left alone.
-- 3. Switched on, Simple Addon Manager's window (SimpleAddonManager, Core.lua:10) gets Daylight UI's
--    shell; after SAM:Update a list row's enable box (AddonItem.xml:30 EnabledButton) is grayed to
--    the text ink while its tick keeps the addon's green (Checkbox_SetAddonState).
-- 4. Switched on, BetterFriendlist's window (BetterFriendsFrame) is shelled while its theme is
--    "blizzard"; a row's blue hover (.highlight) turns into the hover wash after
--    FriendsList:UpdateFriendButton; with its Dark theme a window is left to BetterFriendlist.
-- 5. /skins audit (ns.Audit): on the dressed Simple Addon Manager window it lists a shown game atlas
--    (UI-Frame-InnerTopLeft) and a shown game file (UI-Panel-Button-Up) by name, and leaves out the
--    same art tinted, at alpha 0 or on a hidden child; What's Training (off) isn't looked at.
--    RunAudit opens the copy box with the list.
local out, fails, checks = {}, {}, 0
local function check(tag, ok, detail)
	checks = checks + 1
	out[#out + 1] = (ok and "ok   " or "FAIL ") .. tag .. (detail ~= nil and ("  [" .. tostring(detail) .. "]") or "")
	if not ok then fails[#fails + 1] = tag end
end
local function finish()
	local errs = {}
	for i = 1, #ERRORS do errs[#errs + 1] = ERRORS[i]:sub(1, 400) end
	check("no Lua errors", #errs == 0, #errs)
	return table.concat(out, "\n") .. string.format("\n%s: %d checks, %d failed%s\n%s",
		#fails == 0 and "PASS" or "FAIL", checks, #fails, #fails > 0 and (" (" .. table.concat(fails, "; ") .. ")") or "",
		table.concat(errs, "\n--\n"))
end

local ADDON = "DaylightAddonSkins"
local names = { WhatsTraining = true, SimpleAddonManager = true, BetterFriendlist = true, UnrealWorld = true }
do
	local exists, state = C_AddOns.DoesAddOnExist, C_AddOns.GetAddOnEnableState
	C_AddOns.DoesAddOnExist = function(n) return names[n] or exists(n) end
	C_AddOns.GetAddOnEnableState = function(n, ...) if names[n] then return 2 end return state(n, ...) end
end
local function Settle()
	Advance(1)
	RunTimers(3)
end

-- ---- the addons' windows, as their files make them at load ----
WhatsTrainingFloatingFrame = CreateFrame("Frame", "WhatsTrainingFloatingFrame", UIParent, "PortraitFrameTemplate")

local sam = CreateFrame("Frame", "SimpleAddonManager", UIParent, "ButtonFrameTemplate")
SimpleAddonManager = sam
sam.AddonListFrame = CreateFrame("Frame", nil, sam)
local sf = CreateFrame("ScrollFrame", nil, sam.AddonListFrame, "HybridScrollFrameTemplate")
sam.AddonListFrame.ScrollFrame = sf
sf.scrollChild = CreateFrame("Frame", nil, sf)
local row = CreateFrame("Button", nil, sf.scrollChild, "SimpleAddonManagerAddonItem")
row.EnabledButton = CreateFrame("CheckButton", nil, row)
local box = row.EnabledButton
box:GetCheckedTexture():SetVertexColor(0.4, 1, 0.4) -- (Checkbox_SetAddonState: on for some characters)
sf.buttons = { row }
local updates = 0
function sam.Update() updates = updates + 1 end -- (SAM:Update, Core.lua:251)
sam:Hide()

local theme = "blizzard"
local rowsHooked = {}
local friendsList = { UpdateFriendButton = function(_, button) rowsHooked[#rowsHooked + 1] = button end }
BFL = {
	GetEffectiveTheme = function() return theme end, -- (ThemeManager.lua:198)
	GetModule = function(_, n) if n == "FriendsList" then return friendsList end end, -- (Core.lua:2099)
}
local bff = CreateFrame("Frame", "BetterFriendsFrame", UIParent, "ButtonFrameTemplate")
bff.RaidFrame = CreateFrame("Frame", nil, bff)
bff.RaidFrame.GroupsInset = CreateFrame("Frame", nil, bff.RaidFrame, "InsetFrameTemplate")
local friend = CreateFrame("Button", nil, bff, "BetterFriendsListButtonTemplate")
friend.highlight = friend:CreateTexture(nil, "HIGHLIGHT")
friend.highlight:SetTexture("Interface\\QuestFrame\\UI-QuestLogTitleHighlight")
friend.highlight:SetBlendMode("ADD")

Login()
RunTimers(3)
local ns = NSOF[ADDON]
check("Addon Skins loaded", type(ns) == "table" and type(ns.Watch) == "function" and ns.Kit ~= nil)
if not (type(ns) == "table" and ns.Kit) then return finish() end
local Kit = ns.Kit

-- ---- 1. default off ----
for _, key in ipairs({ "WhatsTraining", "SimpleAddonManager", "BetterFriendlist" }) do
	check("1. " .. key .. ": a pack of its own", ns.targets[key] ~= nil)
	check("1. " .. key .. ": switch starts off though installed", ns.Setting(key) == false and ns.Enabled(key) == false,
		tostring(ns.Setting(key)))
	check("1. " .. key .. ": its CurseForge link for the Addons grid", type(ns.LINKS) == "table"
		and type(ns.LINKS[key]) == "string" and ns.LINKS[key]:find("curseforge.com", 1, true) ~= nil)
end
check("1. an ordinary pack (UnrealWorld) still starts on", ns.Enabled("UnrealWorld") == true)

-- ---- 2. What's Training, left off ----
FireAddonLoaded("WhatsTraining")
Settle()
WhatsTrainingFloatingFrame:Show()
Settle()
check("2. What's Training off: its window gets no shell", not Kit.ShellOf(WhatsTrainingFloatingFrame))

-- ---- 3. Simple Addon Manager, switched on ----
DaylightUI:Set(ADDON, "SimpleAddonManager", true)
DaylightUI:Set(ADDON, "BetterFriendlist", true)
Settle()
check("3. switched on in the Addons grid's setting", ns.Enabled("SimpleAddonManager") == true)
FireAddonLoaded("SimpleAddonManager")
Settle()
sam:Show()
Settle()
check("3. its window in Daylight UI's shell", Kit.ShellOf(sam) ~= nil)
sam:Update()
Settle()
local c = ns.Colors().TEXT or Kit.TEXT
local nr, ng, nb = box:GetNormalTexture():GetVertexColor()
check("3. the enable box behind the tick in the text ink", c and math.abs(nr - c[1]) < 0.01 and math.abs(ng - c[2]) < 0.01
	and math.abs(nb - c[3]) < 0.01, string.format("%.2f %.2f %.2f", nr, ng, nb))
local cr, cg, cb = box:GetCheckedTexture():GetVertexColor()
check("3. ... its tick keeps the addon's green", cr == 0.4 and cg == 1 and cb == 0.4, string.format("%.2f %.2f %.2f", cr, cg, cb))

-- ---- 4. BetterFriendlist, switched on ----
FireAddonLoaded("BetterFriendlist")
Settle()
bff:Show()
Settle()
check("4. game theme: its window in Daylight UI's shell", Kit.ShellOf(bff) ~= nil)
friendsList:UpdateFriendButton(friend)
check("4. its own row update still runs", rowsHooked[1] == friend)
local hr, hg, hb, ha = friend.highlight:GetVertexColor()
check("4. a row's blue hover turned into the hover wash", friend.highlight:GetTexture() == "Interface\\Buttons\\WHITE8X8"
	and hr == 1 and hg == 1 and hb == 1 and math.abs((ha or 0) - 0.08) < 0.001, tostring(friend.highlight:GetTexture()))
theme = "dark"
local dark = CreateFrame("Frame", "BFLDarkStandIn", UIParent, "ButtonFrameTemplate")
local parts = ns.BetterFriendlistParts
check("4. its Dark theme read as a look of its own", parts and parts.OwnLook() == true)
if parts then parts.Main(dark, Kit) end
check("4. ... and a window then left to BetterFriendlist", not Kit.ShellOf(dark))
theme = "blizzard"

-- ---- 5. /skins audit ----
local function Tex(parent, name)
	local t = parent:CreateTexture(name, "ARTWORK")
	return t
end
local atlas = Tex(sam, "SamLeftAtlas")
atlas:SetAtlas("UI-Frame-InnerTopLeft")
local file = Tex(sam, "SamLeftFile")
file:SetTexture("Interface\\Buttons\\UI-Panel-Button-Up")
file.GetTextureFilePath = function() return "Interface\\Buttons\\UI-Panel-Button-Up" end -- (SimpleTextureBaseAPI)
local tinted = Tex(sam, "SamTinted")
tinted:SetAtlas("UI-Frame-InnerTopLeft")
tinted:SetVertexColor(0.2, 0.2, 0.2)
local faded = Tex(sam, "SamFaded")
faded:SetAtlas("UI-Frame-InnerTopLeft")
faded:SetAlpha(0)
local hiddenKid = CreateFrame("Frame", "SamHiddenKid", sam)
local underHidden = Tex(hiddenKid, "SamUnderHidden")
underHidden:SetAtlas("UI-Frame-InnerTopLeft")
hiddenKid:Hide()
local wtArt = Tex(WhatsTrainingFloatingFrame, "WtArt")
wtArt:SetAtlas("UI-Frame-InnerTopLeft")

check("5. the audit is there", type(ns.Audit) == "function" and type(ns.RunAudit) == "function")
local res = ns.Audit and ns.Audit()
local found, windows = {}, {}
for _, r in ipairs(res and res.rows or {}) do
	windows[r.name] = r.label
	for _, f in ipairs(r.found) do found[f.name] = f.kind end
end
check("5. Simple Addon Manager's window listed under its addon", windows.SimpleAddonManager == "Simple Addon Manager",
	tostring(windows.SimpleAddonManager))
check("5. a shown game atlas found, as window art", found.SamLeftAtlas == "window", tostring(found.SamLeftAtlas))
check("5. a shown game file found, as button art", found.SamLeftFile == "button", tostring(found.SamLeftFile))
check("5. tinted art left out", found.SamTinted == nil)
check("5. art at alpha 0 left out", found.SamFaded == nil)
check("5. art on a hidden child left out", found.SamUnderHidden == nil)
check("5. What's Training (switched off) not looked at", found.WtArt == nil and windows.WhatsTrainingFloatingFrame == nil)
local copied
local show = ns.ShowCopy
ns.ShowCopy = function(_, _, text) copied = text end
ns.RunAudit()
ns.ShowCopy = show
check("5. /skins audit opens the copy box with the frame's name", type(copied) == "string"
	and copied:find("SamLeftAtlas", 1, true) ~= nil and copied:find("SimpleAddonManager", 1, true) ~= nil)
return finish()
