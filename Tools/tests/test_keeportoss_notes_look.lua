-- dui: Skins
-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Keep or Toss 2.11.0's Field Notes look (owner decision 2026-12-15: the Daylight UI look). Field
-- Notes darkens every color for paper and draws every control by hand (FieldNotes.lua Notes.Ink,
-- Notes.Button, Notes.Checkbox), so the pack hands the look over instead: while Keep or Toss is
-- dressed its look is the game's (KeepOrTossDB.look "blizzard", Native.lua:20 Native.LOOKS), which
-- KeepOrTossWindow.lua dresses; Field Notes comes back when the switch or the skin is turned off.
-- On Daylight UI's real Skins and Addon Skins' real Core handover:
-- 1. Field Notes picked: set to the game look, and given back when "Game Look for Field Notes" is off.
-- 2. A tester's trial look (KeepOrTossDB.trialLook, FieldNotes.lua's chooser) counts as picked:
--    taken over (the trial look cleared, so it can't win over the picked one) and given back as the look.
-- 3. The game look already: nothing written, nothing kept.
-- 4. Turning the whole Keep or Toss skin off gives Field Notes back too.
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
local function Installed(...)
	local names = {}
	for _, n in ipairs({ ... }) do names[n] = true end
	local exists, state = C_AddOns.DoesAddOnExist, C_AddOns.GetAddOnEnableState
	C_AddOns.DoesAddOnExist = function(n) return names[n] or exists(n) end
	C_AddOns.GetAddOnEnableState = function(n, ...) if names[n] then return 2 end return state(n, ...) end
	local loaded = C_AddOns.IsAddOnLoaded
	C_AddOns.IsAddOnLoaded = function(n) if names[n] then return true, true end return loaded(n) end
end
local function Settle()
	Advance(1)
	RunTimers(3)
end
local function Switch(name, on)
	DaylightUI:Set("DaylightAddonSkins", "look.KeepOrToss." .. name, on)
	Settle()
end

Installed("KeepOrToss")
-- 2.11's record of a player who picked Field Notes (2.10 retired the old looks: Core.lua:349-351).
KeepOrTossDB = { theme = "blizzard", looksRetired = true, look = "notes" }
KeepOrTossFrame = CreateFrame("Frame", "KeepOrTossFrame", UIParent)
KeepOrTossFrame:Hide()
Login()
RunTimers(5)
FireAddonLoaded("KeepOrToss")
Settle()
check("1. Field Notes picked: set to the game look", KeepOrTossDB.look == "blizzard", KeepOrTossDB.look)
check("1. ... the old looks' record left alone", KeepOrTossDB.theme == "blizzard", KeepOrTossDB.theme)
Switch("gameLook", false)
check("1. switch off: Field Notes given back", KeepOrTossDB.look == "notes", KeepOrTossDB.look)
Switch("gameLook", true)
check("1. switch on again: the game look", KeepOrTossDB.look == "blizzard", KeepOrTossDB.look)
Switch("gameLook", false)

-- 2. A tester's trial of it, never picked.
KeepOrTossDB.look, KeepOrTossDB.trialLook = nil, "notes"
Switch("gameLook", true)
check("2. trial Field Notes: set to the game look", KeepOrTossDB.look == "blizzard", KeepOrTossDB.look)
check("2. ... the trial cleared, so it can't win at the next load", KeepOrTossDB.trialLook == nil, KeepOrTossDB.trialLook)
Switch("gameLook", false)
check("2. switch off: Field Notes given back as the look", KeepOrTossDB.look == "notes", KeepOrTossDB.look)

-- 3. The game look already: nothing to do.
KeepOrTossDB.look = "blizzard"
Switch("gameLook", true)
Switch("gameLook", false)
check("3. game look kept, nothing given back over it", KeepOrTossDB.look == "blizzard", KeepOrTossDB.look)

-- 4. The whole skin off.
KeepOrTossDB.look = "notes"
Switch("gameLook", true)
check("4. Field Notes again: the game look", KeepOrTossDB.look == "blizzard", KeepOrTossDB.look)
DaylightUI:Set("DaylightAddonSkins", "KeepOrToss", false)
Settle()
check("4. Keep or Toss skin off: Field Notes given back", KeepOrTossDB.look == "notes", KeepOrTossDB.look)
return finish()
