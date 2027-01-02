-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Shared by the tests on the installed Polestar's real files ("-- polestar: real", dui.py): its
-- guide window logged in, on a step of its own shape (names long enough to wrap), and what a test
-- reads off the window: every string shown, its size on the screen, whether it is cut and where it is.
local R = {}
local P = _G.Polestar
R.P = P

local MAP = 1429
local GUIDE = { id = "t:sample", title = "Elwynn Forest", category = "Leveling", minLevel = 1, maxLevel = 10, stepCount = 29, steps = {} }
local function goal(i, group, t, verb, subject, kind, status, extra)
	local g = { index = i, group = group, t = t, verb = verb, subject = subject, subjectKind = kind, status = status,
		text = verb and (verb .. " " .. subject) or subject, tickable = true, map = MAP }
	for k, v in pairs(extra or {}) do g[k] = v end
	return g
end
local work = {
	goal(1, 1, "kill", "Kill", "Kobold Vermin", "npc", "done", { progress = { cur = 10, max = 10 }, x = 41, y = 79 }),
	goal(2, 1, "kill", "Kill", "Kobold Worker", "npc", "active", { progress = { cur = 3, max = 8 }, x = 40, y = 80 }),
	goal(3, 1, "collect", "Collect", "Bundle of Charred Oak from the Burned Farm", "item", "active",
		{ progress = { cur = 0, max = 10 }, npcName = "Kobold Worker", lvl = { 6, 7 }, x = 40, y = 80 }),
	goal(4, 2, "turnin", nil, "Kobold Camp Cleanup", "quest", "pending", { text = "Turn in \"Kobold Camp Cleanup\"", x = 42, y = 66 }),
}
local STEPS = { [8] = { index = 8, title = "Goldshire", note = "Kobolds drop Gold Dust too: keep what you loot on the way.",
	status = "current", skipped = false, goals = work, focus = 1, current = 2,
	groups = {
		{ kind = "npc", name = "Marshal Dughan", goals = { 1, 2, 3 }, done = false, map = MAP, x = 40, y = 80 },
		{ kind = "npc", name = "Marshal McBride of Northshire", goals = { 4 }, done = false, map = MAP, x = 42, y = 66 },
	} } }
for i, title in ipairs({ "Fargodeep Mine", "Lion's Pride Inn", "Eastvale Logging Camp by the Lake", "Westfall" }) do
	STEPS[8 + i] = { index = 8 + i, title = title, status = "upcoming", skipped = false, focus = 1,
		goals = { goal(1, 1, "goto", nil, title, "place", "pending") }, groups = { { kind = "here", goals = { 1 }, done = false } } }
end
R.STEPS, R.GUIDE, R.work = STEPS, GUIDE, work

-- The Engine's answers for that step (UI/GuideFrame.lua reads them through ns.Engine on every draw).
function R.Sample()
	local E = P.Engine
	local TABS = { { guideId = GUIDE.id, title = GUIDE.title, category = "Leveling", minLevel = 1, maxLevel = 10, stepIndex = 8, stepCount = 29, done = 11, total = 29 } }
	for k, fn in pairs({
		GetGuide = function() return GUIDE end,
		GetTabs = function() return TABS, 1 end,
		GetStepIndex = function() return 8 end,
		GetLiveStep = function() return 8 end,
		GetStepCount = function() return 29 end,
		GetStepView = function(i) return STEPS[i] end,
		StepNumber = function(i) return i, false end,
		StepTotal = function() return 29 end,
		StepPasses = function() return false end,
		StepHidden = function() return false end,
		GetProgress = function() return 11, 29 end,
		GetAlong = function() return {} end,
		GetWhileHereList = function() return {} end,
		LeftOutHere = function() return {} end,
		SkippedSteps = function() return {} end,
		GetGuideState = function() return nil end,
		GetBehind = function() return nil end,
	}) do E[k] = fn end
	E.ProgressSoon = nil
	P.UI.GuideFrame.Render()
end

function R.Frame() return _G.PolestarGuideFrame end

-- Every string of the window a player sees: { fs, text, size (screen px), cut, l, b, r, t }. What a
-- clipping parent (a scroll area) hides whole is left out.
function R.Strings(root)
	local out = {}
	local function clip(f, c)
		if f.__kind == "ScrollFrame" or rawget(f, "__clips") then
			local l, b, r, t = ScreenRect(f)
			if l then
				if not c then return { l, b, r, t } end
				return { math.max(l, c[1]), math.max(b, c[2]), math.min(r, c[3]), math.min(t, c[4]) }
			end
		end
		return c
	end
	local function walk(f, c, a)
		if not f.__shown then return end
		a = a * (f.__alpha or 1)
		if a < 0.05 then return end
		c = clip(f, c)
		for _, r in ipairs(f.__regions) do
			if r.__kind == "FontString" and r.__shown and (r.__alpha or 1) > 0.05 and PLAIN(r.__text) ~= "" then
				local l, b, rr, t = ScreenRect(r)
				if l and (not c or (t > c[2] + 1 and b < c[4] - 1)) then
					local _, size = r:GetFont()
					-- (A line at a scroll area's edge: only what shows of it.)
					if c then b, t = math.max(b, c[2]), math.min(t, c[4]) end
					out[#out + 1] = { fs = r, text = PLAIN(r.__text), size = size * r:GetEffectiveScale(), cut = r:IsTruncated(), l = l, b = b, r = rr, t = t }
				end
			end
		end
		for _, k in ipairs(f.__kids) do walk(k, c, a) end
	end
	walk(root or R.Frame(), nil, 1)
	return out
end
return R
