-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Text with a size, for a test that measures a window ("-- polestar: real", dui.py): a string is as
-- wide as its letters at its font's size, wraps at the width it is given (its own, or between its
-- side anchors) and is as tall as its lines, as the client lays it out. MEASURE(path, size, text)
-- -> width may be set from outside (real letter widths); without it a letter is half its size wide.
local function plain(t)
	t = tostring(t or "")
	t = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[%w_]+:", ""):gsub("|r", ""):gsub("|T.-|t", "  "):gsub("|A.-|a", "  ")
	return (t:gsub("|H.-|h", ""):gsub("|h", ""))
end
PLAIN = plain
local function letters(t) return #t:gsub("[\128-\191]", "") end
local function font(s)
	local f = rawget(s, "__font")
	if f then return f[1], f[2] or 12 end
	return "", 12
end
local function width(s, t)
	local path, size = font(s)
	if MEASURE then return MEASURE(path or "", size, t) end
	return letters(t) * size * 0.5
end
local mt = getmetatable(UIParent)
local idx = mt.__index
local function box(s)   -- the width it must fit in, or nil
	if (rawget(s, "__setw") or 0) > 0 then return s.__setw end
	local l, r
	for _, p in ipairs(s.__points) do
		if p[1] == "ALL" then l, r = true, true break end
		if p[1]:find("LEFT") then l = true end
		if p[1]:find("RIGHT") then r = true end
	end
	if l and r then
		local a, _, b = ScreenRect(s)
		if a then return (b - a) / s:GetEffectiveScale() end
	end
end
-- The lines it draws: words over the width go down; a word alone too long is broken. -> lines, cut
local function lines(s)
	local text = plain(rawget(s, "__text"))
	if text == "" then return { "" }, false end
	local w = box(s)
	local out = {}
	for para in (text .. "\n"):gmatch("(.-)\n") do
		if not w or rawget(s, "__nowrap") then
			out[#out + 1] = para
		else
			local cur = ""
			for word in para:gmatch("%S+") do
				local try = cur == "" and word or cur .. " " .. word
				if width(s, try) <= w + 0.5 then
					cur = try
				else
					if cur ~= "" then out[#out + 1] = cur end
					cur = word
				end
			end
			out[#out + 1] = cur
		end
	end
	local cut = false
	local max = rawget(s, "__maxlines") or 0
	if max > 0 and #out > max then
		cut = true
		for i = #out, max + 1, -1 do out[i] = nil end
	end
	if w then for _, l in ipairs(out) do if width(s, l) > w + 1 then cut = true end end end
	return out, cut
end
STRING_LINES = lines
local M = {}
function M.GetUnboundedStringWidth(s) return width(s, plain(rawget(s, "__text"))) end
function M.GetStringWidth(s)
	local w = 0
	for _, l in ipairs((lines(s))) do w = math.max(w, width(s, l)) end
	local b = box(s)
	return b and math.min(b, w) or w
end
function M.GetLineHeight(s) local _, size = font(s) return size * 1.2 end
function M.GetNumLines(s) return #(lines(s)) end
function M.GetStringHeight(s)
	if plain(rawget(s, "__text")) == "" then return 0 end
	local _, size = font(s)
	return #(lines(s)) * size * 1.2 + (#(lines(s)) - 1) * (rawget(s, "__spacing") or 0)
end
function M.IsTruncated(s) local _, cut = lines(s) return cut end
function M.SetWordWrap(s, on) s.__nowrap = not on or nil end
function M.CanWordWrap(s) return not s.__nowrap end
function M.SetMaxLines(s, n) s.__maxlines = n end
function M.GetMaxLines(s) return rawget(s, "__maxlines") or 0 end
function M.SetSpacing(s, n) s.__spacing = n end
function M.SetJustifyH(s, j) s.__jh = j end
function M.GetJustifyH(s) return rawget(s, "__jh") or "CENTER" end
function M.SetWidth(s, w) s.__setw = w end
function M.SetHeight(s, h) s.__seth = h end
function M.SetSize(s, w, h) s.__setw, s.__seth = w, h end
local measuring = {}
mt.__index = function(self, key)
	if rawget(self, "__kind") == "FontString" then
		if key == "__w" then
			local w = rawget(self, "__setw") or 0
			return w > 0 and w or M.GetUnboundedStringWidth(self)
		elseif key == "__h" then
			local h = rawget(self, "__seth") or 0
			if h > 0 then return h end
			-- (Asked for its height while measuring its width between two anchors: it plays no part there.)
			if measuring[self] then return 0 end
			measuring[self] = true
			h = M.GetStringHeight(self)
			measuring[self] = nil
			return h
		end
		if M[key] then return M[key] end
	end
	return idx(self, key)
end
local cfs = idx(UIParent, "CreateFontString")
local function make(s, ...)
	local f = cfs(s, ...)
	rawset(f, "__w", nil)
	rawset(f, "__h", nil)
	return f
end
local dl = function(s, l, n) s.__layer, s.__sub = l, n end
local before = mt.__index
mt.__index = function(self, key)
	if key == "CreateFontString" then return make end
	if key == "SetDrawLayer" then return dl end
	return before(self, key)
end
