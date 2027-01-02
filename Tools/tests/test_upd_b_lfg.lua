-- dui: Skins
-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- LFG Forever 4.8.0's new pieces on Daylight UI's real Window Skins and the real Packs/LFGForever.lua:
-- 1. Its invite details box (core/invitepopup.lua Build :349-409 and Draw :585-630: no name, its
--    border the first frame made on it, its look picked and its scale set before it's laid out):
--    beside a dressed invite the window shell in place of its flat ground; as the Edit Mode sample the
--    shell in place of the game's border; beside the game's own invite the game's border kept.
-- 2. Its settings dropdown rows (core/settings.lua :351-510): box, chevrons, off state.
-- The stand-ins below are built by these tests, piece for piece as the addon makes them.
local out, fails, checks = {}, {}, 0
local function check(tag, ok, detail)
	checks = checks + 1
	out[#out + 1] = (ok and "ok   " or "FAIL ") .. tag .. (detail ~= nil and ("  [" .. tostring(detail) .. "]") or "")
	if not ok then fails[#fails + 1] = tag end
end

do
	local exists, state = C_AddOns.DoesAddOnExist, C_AddOns.GetAddOnEnableState
	C_AddOns.DoesAddOnExist = function(n) if n == "LFGForever" then return true end return exists(n) end
	C_AddOns.GetAddOnEnableState = function(n, ...) if n == "LFGForever" then return 2 end return state(n, ...) end
end
Login()
RunTimers(5)
local ns = NSOF.DaylightAddonSkins

-- The settings row's mixin, as the addon's file leaves it: there before its pack runs.
local function Art(button)
	button.Background = button:CreateTexture(nil, "BACKGROUND")
	button:CreateTexture(nil, "HIGHLIGHT")
	return CreateFrame("Frame", nil, button)
end
LFGForeverSettingsDropdownRowMixin = {}
function LFGForeverSettingsDropdownRowMixin:Init(first)
	if not rawget(self, "Dropdown") then
		local dd = CreateFrame("DropdownButton", nil, self)
		dd:SetSize(220, 25)
		dd:SetScript("OnEnter", function() end)
		dd:SetScript("OnLeave", function() end)
		dd.Label = Art(dd):CreateFontString(nil, "OVERLAY", "GameFontNormal")
		self.Dropdown = dd
		for _, key in ipairs({ "Previous", "Next" }) do
			local arrow = CreateFrame("Button", nil, self)
			arrow:SetSize(26, 25)
			arrow.Icon = Art(arrow):CreateTexture(nil, "ARTWORK")
			arrow:SetScript("OnClick", function() end)
			self[key] = arrow
		end
	end
	self.Dropdown.Label:SetText("Choice")
	self.Previous:SetEnabled(not first)
	self.Next:SetEnabled(true)
end

FireAddonLoaded("LFGForever")
Advance(1)
check("the pack ran with Daylight UI's Kit", type(ns.Kit) == "table")
local Kit = ns.Kit

-- ---- 1. the invite details box ----
local DRAWN = {}   -- what the box looked like at each Show
local box
local function Build()
	box = CreateFrame("Frame", nil, UIParent)
	box:Hide()
	box.Border = CreateFrame("Frame", nil, box, "DialogBorderDarkTemplate")
	box.Flat = CreateFrame("Frame", nil, box)
	box.Flat.art = {}
	for i = 1, 5 do
		box.Flat.art[i] = box.Flat:CreateTexture(nil, i == 1 and "BACKGROUND" or "BORDER")
		box.Flat.art[i]:SetColorTexture(0.1, 0.1, 0.1, 1)
	end
	box.Content = CreateFrame("Frame", nil, box)
	box.Title = box.Content:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	box.Title:SetTextColor(1, 0.82, 0)
	box.HideButton = CreateFrame("Button", nil, box.Content)
	box.HideButton.Icon = box.HideButton:CreateTexture(nil, "ARTWORK")
	box.TopRule = box.Content:CreateTexture(nil, "ARTWORK")
	box.Lines = {}
	for _, name in ipairs({ "Player", "Location", "Rule", "Saved" }) do
		local line = CreateFrame("Frame", nil, box.Content)
		box.Lines[name] = line
		if name ~= "Rule" and name ~= "Saved" then
			line.Label = line:CreateFontString(nil, "ARTWORK", "GameFontNormal")
			line.Label:SetTextColor(1, 0.82, 0)
		end
	end
	box.Lines.Saved.Text = box.Lines.Saved:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	box.Lines.Saved.Text:SetTextColor(1, 0.1, 0.1)
	box.Lines.Location.Link = CreateFrame("Button", nil, box.Lines.Location)
	box.Lines.Rule.Texture = box.Lines.Rule:CreateTexture(nil, "ARTWORK")
	box.Sample = CreateFrame("Frame", nil, box)
	box.Sample:Hide()
end
local function OurShell(flat)
	-- A shown frame on the box (or the flat ground) that Daylight UI gave a shell.
	local function has(f) return f:IsShown() and Kit.ShellOf(f) ~= nil end
	if flat then return has(box.Flat) end
	for _, c in ipairs({ box:GetChildren() }) do
		if c ~= box.Flat and has(c) then return true end
	end
	return false
end
local function Draw(sample, flat)
	box.Sample:SetShown(sample)
	box.Border:SetShown(not flat)
	box.Flat:SetShown(flat)
	box:SetScale(1)
	box:Show()
	DRAWN = { flatShell = OurShell(true), ownShell = OurShell(false),
		border = box.Border:IsShown() and box.Border:GetAlpha() > 0 }
end
local function Near(fs, ink)
	local r, g, b = fs:GetTextColor()
	local c = ns.Colors()[ink]
	return math.abs(r - c[1]) < 0.01 and math.abs(g - c[2]) < 0.01 and math.abs(b - c[3]) < 0.01
end

-- (Another box of the game's dialog border first: not taken for it.)
local other = CreateFrame("Frame", nil, UIParent)
other.Border = CreateFrame("Frame", nil, other, "DialogBorderDarkTemplate")
other:SetScale(1)
Build()
Draw(false, true)
check("beside a dressed invite: the window shell, by the time it shows", DRAWN.flatShell, DRAWN.flatShell)
local off = true
for _, t in ipairs(box.Flat.art) do if t:GetAlpha() ~= 0 then off = false end end
check("its own flat ground and lines out of sight", off)
check("no second shell there", not DRAWN.ownShell)
check("its title in the value ink", Near(box.Title, "VALUE"))
check("its labels in the label ink", Near(box.Lines.Player.Label, "LABEL") and Near(box.Lines.Location.Label, "LABEL"))
local wr, wg = box.Lines.Saved.Text:GetTextColor()
check("a red warning stays red", wr > 0.9 and wg < 0.2, wr .. " " .. wg)
check("its gold rules out of sight", box.TopRule:GetAlpha() == 0 and box.Lines.Rule.Texture:GetAlpha() == 0)
check("its eye button left alone", box.HideButton.Icon:GetAlpha() > 0)
Draw(true, false)
check("the Edit Mode sample: the shell", DRAWN.ownShell)
check("the sample: the game's border out of sight", not DRAWN.border)
Draw(false, false)
check("beside the game's own invite: the game's border", DRAWN.border and not DRAWN.ownShell)
Draw(false, true)
check("a dressed invite again: one shell, the flat one", DRAWN.flatShell and not DRAWN.ownShell)
check("another dialog isn't dressed", Kit.ShellOf(other) == nil and other.Border:GetAlpha() == 1)

-- ---- 2. a settings row ----
local row = CreateFrame("Frame", nil, UIParent)
for k, v in pairs(LFGForeverSettingsDropdownRowMixin) do row[k] = v end
row:Init(true)
Advance(0.1)
local dd = row.Dropdown
check("row: the dropdown has Daylight UI's box", Kit.ShellOf(dd) ~= nil)
check("row: its own art out of sight", dd.Background:GetAlpha() == 0)
check("row: its choice in the value ink", Near(dd.Label, "VALUE"))
check("row: the arrows' art out of sight", row.Previous.Icon:GetAlpha() == 0 and row.Next.Background:GetAlpha() == 0)
local function Chevron(b)
	for _, r in ipairs({ b:GetRegions() }) do
		local t = r:GetObjectType() == "Texture" and r:GetTexture()
		if type(t) == "string" and t:find("chevron", 1, true) and r:GetAlpha() > 0 then return r end
	end
end
local a, b = Chevron(row.Previous), Chevron(row.Next)
check("row: a chevron on each arrow", a ~= nil and b ~= nil)
if a and b then
	check("row: the unusable one is dimmed", select(4, a:GetVertexColor()) == 0.5 and select(4, b:GetVertexColor()) == 1)
	row:Init(false)
	Advance(0.1)
	check("row: usable again, lit again", select(4, a:GetVertexColor()) == 1)
end

local errs = {}
for _, e in ipairs(ERRORS or {}) do errs[#errs + 1] = tostring(e):sub(1, 300) end
check("no Lua errors", #errs == 0, errs[1])
return table.concat(out, "\n") .. string.format("\n%s: %d checks, %d failed%s",
	#fails == 0 and "PASS" or "FAIL", checks, #fails, #fails > 0 and (" (" .. table.concat(fails, "; ") .. ")") or "")
