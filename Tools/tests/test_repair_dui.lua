-- dui: Skins,QoL,Bags
-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Daylight UI 3.5 moved Repair automatically from its Bags page to its NPC window page (DaylightUI
-- DB.lua MoveRepair). On Daylight UI's REAL files: another addon's repair is offered to Daylight UI
-- while its switch is on, not while it's off, and the hint names the page the switch is on.
local out, fails, checks = {}, {}, 0
local function check(tag, ok, detail)
	checks = checks + 1
	out[#out + 1] = (ok and "ok   " or "FAIL ") .. tag .. (detail ~= nil and ("  [" .. tostring(detail) .. "]") or "")
	if not ok then fails[#fails + 1] = tag end
end
local ns = NSOF.DaylightAddonSkins
Login()
Advance(1)
LeaPlusDB = { AutoRepairGear = "On", AutoSellJunk = "On" }
local function Seen()
	local seen = {}
	for _, c in ipairs(ns.Conflicts(true)) do if c.addon == "Leatrix_Plus" then seen[c.item.key] = c.item end end
	return seen
end
local moved = DaylightUI:Get("NPC", "autoRepair") ~= nil
local function Set(on) DaylightUI:Set(moved and "NPC" or "Bags", "autoRepair", on) end
Set(true)
local item = Seen().AutoRepairGear
check("repair on in Daylight UI: offered", item ~= nil, moved and "NPC" or "Bags")
-- The page that really holds the switch, found by its words in Daylight UI's own options.
local page
for _, id in ipairs({ "NPC.window", "Bags.bags" }) do
	local p = DaylightUI.Options.GetPage(id)
	for _, g in ipairs(p and p.groups or {}) do
		for _, it in ipairs(g.items or {}) do if it.label == "Repair automatically" then page = id end end
	end
end
check("Daylight UI has the switch on a page", page ~= nil)
check("the hint names that page", item ~= nil and page ~= nil
	and item.daylight == ns.In(ns.L["auto repair"], page), item and item.daylight)
Set(false)
check("repair off in Daylight UI: not offered", Seen().AutoRepairGear == nil)
check("sell junk is offered still", Seen().AutoSellJunk ~= nil)
Set(true)
if moved then
	DaylightUI.DB.Character().repairHere = false
	check("off for this character alone: not offered", Seen().AutoRepairGear == nil)
	DaylightUI.DB.Character().repairHere = true
	check("on again for this character: offered", Seen().AutoRepairGear ~= nil)
end
return table.concat(out, "\n") .. string.format("\n%s: %d checks, %d failed", #fails == 0 and "PASS" or "FAIL", checks, #fails)
