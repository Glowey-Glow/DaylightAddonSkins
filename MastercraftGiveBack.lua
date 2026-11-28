-- MastercraftGiveBack.lua: TEMPORARY CLEANUP (1.20.3). Remove this file and its .toc line in a
-- later version.
-- Mastercraft is no longer supported (it was deemed predatory; its pack is gone). What the pack
-- took of Mastercraft's settings goes back once, exactly: the settings handed to Daylight UI
-- (DaylightAddonSkinsDB.handed.Mastercraft, nil = its default) and its Style, held on Classic
-- (mastercraftStyle; given back only while still on Classic, as the pack did). Done as Mastercraft
-- loads (before it reads its style), else at login; then the pack's records are deleted. Without
-- Mastercraft loaded, nothing to give back: they are just deleted. The notice itself is GloweyLib's
-- Notices.lua.
local KEY = "Mastercraft"

local function Loaded()
	local A = C_AddOns
	if type(A) ~= "table" or type(A.IsAddOnLoaded) ~= "function" then return false end
	local ok, on = pcall(A.IsAddOnLoaded, KEY)
	return ok and on and true or false
end

local done = false
local function GiveBack(loaded)
	if done then return end
	done = true
	local db = _G.DaylightAddonSkinsDB
	if type(db) ~= "table" then return end
	local mdb = loaded and _G.MastercraftDB
	local ms = type(mdb) == "table" and type(mdb.settings) == "table" and mdb.settings or nil
	local handed = type(db.handed) == "table" and db.handed[KEY]
	if ms then
		if type(handed) == "table" then
			for k, v in pairs(handed) do ms[k] = v end
		end
		if db.mastercraftStyle ~= nil and ms.theme == "classic" then ms.theme = db.mastercraftStyle end
	end
	for _, part in ipairs({ "handed", "asked", "repaired" }) do
		if type(db[part]) == "table" then db[part][KEY] = nil end
	end
	db.mastercraftStyle, db.mastercraftSkin = nil, nil
end

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function(self, event, name)
	if event == "ADDON_LOADED" and name ~= KEY then return end
	self:UnregisterAllEvents()
	pcall(GiveBack, event == "ADDON_LOADED" or Loaded())
end)
