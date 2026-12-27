-- dui: Skins
-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Dungeon Journal's map overlay on the world map, with OpenMap loaded (rulings 4, 4a, 4b of
-- 2026-12-26), on Daylight UI's REAL core and Window Skins and this addon's real
-- Packs/DungeonJournal.lua:
-- 4.  The overlay is taken down only while OpenMap's own dungeon view (OpenMapDungeonView) is shown,
--     in a dungeon and outside one. With OpenMap merely loaded it stays: before, outside a dungeon it
--     was taken down every time, so a left click on the journal's entrance marker showed nothing.
-- 4a. OpenMap's view opening over an overlay already up puts it away at once, with its toggle, its
--     Minimize button and its wing buttons (before: only at the journal's next refresh). The view
--     closed in a dungeon with the map open: the journal puts its own back; outside one it stays away.
-- 4b. Not put back while the journal's own window is shown.
-- The journal is a stand-in with its exported RefreshWorldMapOverlay (map hidden: detach; else the
-- overlay and its toggle up) and DetachWorldMapOverlay; OpenMap's view is made the way OpenMap makes
-- it: CreateFrame with its name, its own OnHide set, hidden, then shown.
-- Must fail with the old form of Packs/DungeonJournal.lua PutAway (a loaded OpenMap asked for instead
-- of viewUp()): 4; without its Follow / Shown hooks (the view's OnShow): 4a; without BringBack's look
-- at ForeverDungeonJournalFrame: 4b.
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

Login()
Advance(3)

-- Where the player is.
local inside = nil
function IsInInstance() return inside ~= nil, inside or "none" end

-- The world map and the journal's pieces on it. (The map and the journal's window without a name of
-- their own: only the global is read here, and nothing else is to dress them.)
local map = CreateFrame("Frame", nil, UIParent)
map:Hide()
-- (No pins on it: the game's MapCanvasMixin:EnumeratePinsByTemplate then answers an iterator with
-- nothing in it, never nil. Daylight UI's MapPins.lua goes through it.)
function map.EnumeratePinsByTemplate() return function() end end
WorldMapFrame = map
local journal = CreateFrame("Frame", nil, UIParent)
journal:Hide()
ForeverDungeonJournalFrame = journal
local toggle = CreateFrame("Button", nil, map)
toggle:Hide()
ForeverDungeonJournalWorldMapToggle = toggle
local small = CreateFrame("Button", nil, map)
small:Hide()
ForeverDungeonJournalSmallMapButton = small
local wing = CreateFrame("Button", nil, map)
wing.fdjWing = true
wing:Hide()

local overlay, refreshes = false, 0
local FDJ = {}
ForeverDungeonJournal_NS = FDJ
function FDJ.DetachWorldMapOverlay() overlay = false end
function FDJ.RefreshWorldMapOverlay()
	refreshes = refreshes + 1
	if not map:IsShown() then return FDJ.DetachWorldMapOverlay() end
	overlay = true
	toggle:Show()
	small:Show()
	wing:Show()
end
FireAddonLoaded("ForeverDungeonJournal")
Advance(3)
local hooked = false
for _, h in ipairs(HOOKS) do
	if h[1] == FDJ and h[2] == "RefreshWorldMapOverlay" then hooked = true end
end
check("the journal's pack ran (it follows the journal's refresh)", hooked)
if not hooked then return finish() end

local function Up() return overlay and toggle:IsShown() and small:IsShown() and wing:IsShown() end
local function Away() return not overlay and not toggle:IsShown() and not small:IsShown() and not wing:IsShown() end
local function State()
	return string.format("overlay %s, toggle %s, minimize %s, wing %s", tostring(overlay), tostring(toggle:IsShown()),
		tostring(small:IsShown()), tostring(wing:IsShown()))
end
local function OpenMapOfJournal()
	map:Show()
	FDJ.RefreshWorldMapOverlay()
end

-- ---- 4: OpenMap loaded, its view not even made yet ----
LOADED.OpenMap = true
for _, where in ipairs({ "outside a dungeon", "in a dungeon", "in a raid" }) do
	inside = where == "in a dungeon" and "party" or where == "in a raid" and "raid" or nil
	OpenMapOfJournal()
	check("4. " .. where .. ", OpenMap loaded, its view not up: the journal's overlay stays", Up(), State())
end

-- ---- 4a: OpenMap's view made and shown over it ----
inside = nil
OpenMapOfJournal()
local ownHide = 0
local view = CreateFrame("Frame", "OpenMapDungeonView", map)
view:SetScript("OnHide", function() ownHide = ownHide + 1 end)
view:Hide()
check("4a. OpenMap's view only made, not shown: the overlay stays", Up(), State())
view:Show()
check("4a. outside: OpenMap's view opens over the overlay: put away at once, no refresh needed", Away(), State())
FDJ.RefreshWorldMapOverlay()
check("4. outside, OpenMap's view up: a journal refresh is taken down again", Away(), State())
local was = ownHide
view:Hide()
RunTimers(0)
check("OpenMap's own OnHide still runs", ownHide == was + 1, ownHide - was)
check("4a. outside: the view closed, the overlay stays away", Away(), State())
OpenMapOfJournal()
check("4. outside, the view closed again: the journal's next refresh shows its overlay", Up(), State())

-- In a dungeon: put away as the view opens (its second and later openings too), back as it closes.
inside = "party"
for n = 1, 2 do
	OpenMapOfJournal()
	check("4. in a dungeon, the view hidden: the overlay stays (" .. n .. ")", Up(), State())
	view:Show()
	check("4a. in a dungeon: the view opens: put away (" .. n .. ")", Away(), State())
	FDJ.RefreshWorldMapOverlay()
	check("4. in a dungeon, the view up: a refresh is taken down (" .. n .. ")", Away(), State())
	view:Hide()
	RunTimers(0)
	check("4a. in a dungeon: the view closed with the map open: the journal's own is back (" .. n .. ")", Up(), State())
end

-- Nothing of the journal's was up: nothing is brought.
FDJ.DetachWorldMapOverlay()
toggle:Hide()
small:Hide()
wing:Hide()
view:Show()
was = refreshes
view:Hide()
RunTimers(0)
check("4a. nothing of the journal's was up: nothing put back", refreshes == was and Away(), State())

-- The whole map closed with the view: the journal isn't asked.
OpenMapOfJournal()
view:Show()
map:Hide()
was = refreshes
view:Hide()
RunTimers(0)
check("4a. the map closed: nothing put back", refreshes == was and Away(), State())

-- ---- 4b: the journal's own window shown when the view closes ----
OpenMapOfJournal()
view:Show()
journal:Show()
was = refreshes
view:Hide()
RunTimers(0)
check("4b. the journal's window shown: nothing put back over it", refreshes == was and Away(), State())
journal:Hide()
OpenMapOfJournal()
check("4b. the journal's window closed: its own refresh shows its overlay", Up(), State())

return finish()
