-- dui: Skins
-- luacheck: ignore 111 112 113 (the game stand-in's globals, set and read here)
-- test_kerzo_real_dui.lua with Kerzo Quest Expansion alone: the library's settings it only builds
-- when the quest log isn't there.
KQE_ALONE = true
local fh = io.open(ADDON_ROOT .. "/Tools/tests/test_kerzo_real_dui.lua", "rb")
local src = fh:read("*a")
fh:close()
return assert(loadstring(src, "@test_kerzo_real_dui.lua"))()
