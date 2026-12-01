-- Addon Skins: what other addons do that Daylight UI already does, and what of ours they must not
-- move, for GloweyLib's Clash.lua (the "Overlaps With Other Addons" window and its login note).
-- The rows are this plugin's own hand-overs (Core.lua): every conflict ns.Conflicts(true) lists
-- (live, or already given to Daylight UI), with the current pick as its status. "Use Ours" /
-- "Use Theirs" call ns.Choose, the same call the first-load Choices window (Choices.lua) and the
-- per-addon switches on Look and Feel make; nothing here changes them. Daylight UI's own login
-- clash box is never read or written.
-- Its commands (/skins in Status.lua, /skinsauto in Auto.lua) and its own windows (the Choices
-- window, built the first time it shows, and the Get Addon link box in Grid.lua) are declared too.
-- luacheck: read globals hooksecurefunc

local ADDON, ns = ...
if not ns.ok or type(ns.Clash) ~= "table" then return end

local L = ns.L
local Clash = ns.Clash

Clash.Provide(ADDON, function()
	local rows = {}
	for _, c in ipairs(ns.Conflicts(true)) do
		local addon, key = c.addon, c.item.key
		rows[#rows + 1] = {
			id = addon .. ":" .. key, addon = addon, name = ns.targets[addon],
			label = c.item.label or key, ours = "Daylight UI",
			status = c.daylight and "ours" or "theirs",
			use = function(side) ns.Choose(addon, key, side == "ours") end,
			-- Each addon's hand-over switches are on the Look and Feel page (Options.lua).
			page = "look",
		}
	end
	return rows
end)

Clash.Declare(ADDON, {
	id = "skins", label = L["Addon Skins"],
	slash = { "DAYLIGHTSKINS", "DAYLIGHTSKINSAUTO" },
	frames = { "DaylightAddonSkinsChoices", "DaylightAddonSkinsLink" },
})

-- The Choices window is made the first time it shows: looked for again then (a frame already
-- watched is skipped by Clash.lua).
if type(ns.ShowChoices) == "function" then
	hooksecurefunc(ns, "ShowChoices", function()
		if rawget(_G, "DaylightAddonSkinsChoices") then Clash.HookAll() end
	end)
end
