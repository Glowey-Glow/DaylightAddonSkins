-- luacheck: ignore 111 112 113 (the stand-in's globals, set and read here)
-- The battleground ready popup's status box (Packs/Blizzard.lua, Entry "PVPReadyPopup"). On this
-- client it is the global ReadyStatus, a child of PVPReadyPopup with no parentKey
-- (Blizzard_LFGUtil Mainline\PVPPopup.xml: <Frame name="ReadyStatus">), so f.ReadyStatus is nil and
-- the box was never dressed. The pack's own Entry, run on stand-ins; and, when the client export is
-- on this machine, the client's XML read to confirm the box still has no parentKey.
local out, fails, checks = {}, {}, 0
local function check(tag, ok, detail)
	checks = checks + 1
	out[#out + 1] = (ok and "ok   " or "FAIL ") .. tag .. (detail and ("  [" .. tostring(detail) .. "]") or "")
	if not ok then fails[#fails + 1] = tag end
end

local f = assert(io.open((rawget(_G, "ADDON_ROOT") or ".") .. "/Packs/Blizzard.lua", "rb"))
local src = f:read("*a")
f:close()
local a = src:find('Entry("PVPReadyPopup"', 1, true)
local b = a and src:find("\nend)", a, true)
check("Blizzard.lua has the PVPReadyPopup entry", a and b)
local chunk = src:sub(a, b + 4)

local function Frame(parent)
	return { GetObjectType = function() return "Frame" end, GetParent = function() return parent end }
end

local function Run(popup, globalStatus)
	local entries, quieted = {}, {}
	local env = setmetatable({
		Entry = function(name, fn) entries[name] = fn end,
		Usable = function(x) return type(x) == "table" and type(x.GetObjectType) == "function" end,
		Quiet = function(_, box) quieted[#quieted + 1] = box end,
		ReadyStatus = globalStatus,
	}, { __index = _G })
	env._G = env
	local fn = assert(loadstring(chunk, "@Blizzard.lua(PVPReadyPopup)"))
	setfenv(fn, env)
	fn()
	entries.PVPReadyPopup(popup, {})
	return quieted
end

-- The client's shape: no key on the popup, the box a global parented to it.
local popup = Frame(nil)
local status = Frame(popup)
local q = Run(popup, status)
check("the global ReadyStatus under the popup is dressed", q[1] == status, #q)

-- A ReadyStatus of someone else's (another parent): left alone.
q = Run(Frame(nil), Frame(Frame(nil)))
check("a ReadyStatus that isn't the popup's child is left alone", #q == 0, #q)

-- A client that gives it a key: the key still wins.
popup = Frame(nil)
popup.ReadyStatus = Frame(popup)
q = Run(popup, nil)
check("a keyed status box is dressed", q[1] == popup.ReadyStatus, #q)

-- The client's own XML (the local export of this client's Interface, when present).
local xml = io.open("E:/daylight/gamedata/1.60.1.71309/interface/addons/blizzard_lfgutil/mainline/pvppopup.xml", "rb")
if xml then
	local x = xml:read("*a")
	xml:close()
	local tag = x:match('<Frame name="ReadyStatus"[^>]*>')
	check("client PVPPopup.xml: ReadyStatus is a named child", tag ~= nil)
	check("client PVPPopup.xml: ReadyStatus has no parentKey", tag ~= nil and not tag:find("parentKey", 1, true), tag)
else
	out[#out + 1] = "skip client XML check (no export on this machine)"
end

out[#out + 1] = (#fails == 0 and "PASS: " or "FAIL: ") .. checks .. " checks, " .. #fails .. " failed"
return table.concat(out, "\n")
