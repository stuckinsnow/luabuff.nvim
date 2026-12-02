-- Tests for pin-manager

local h = dofile("tests/helpers.lua")
local pin_manager = require("luabuff.pin-manager")
local cache = require("luabuff.cache")

local test, finish = h.new_suite()

test("setup restores pinned buffers from vim.g", function()
	pin_manager.reset()
	vim.g.LuaBuffTestPinRestore = "10,20,invalid,30"
	pin_manager.setup({ pinned_key = "LuaBuffTestPinRestore" })

	h.assert_eq(pin_manager.is_pinned(10), true, "buf 10 restored")
	h.assert_eq(pin_manager.is_pinned(20), true, "buf 20 restored")
	h.assert_eq(pin_manager.is_pinned(30), true, "buf 30 restored")
	h.assert_eq(pin_manager.is_pinned(99), false, "buf 99 not pinned")

	pin_manager.reset()
	vim.g.LuaBuffTestPinRestore = nil
end)

test("toggle_pin toggles state, saves to vim.g, and invalidates cache", function()
	pin_manager.setup({ pinned_key = "LuaBuffTestPinToggle" })
	pin_manager.reset()

	local buf = h.reset_buffers()
	cache.set("cached_value")

	pin_manager.toggle_pin(buf)
	h.assert_eq(pin_manager.is_pinned(buf), true, "buffer should be pinned")
	h.assert_eq(vim.g.LuaBuffTestPinToggle, tostring(buf), "vim.g updated")
	h.assert_eq(cache.get(), nil, "cache invalidated on pin")

	cache.set("cached_value")
	pin_manager.toggle_pin(buf)
	h.assert_eq(pin_manager.is_pinned(buf), false, "buffer should be unpinned")
	h.assert_eq(vim.g.LuaBuffTestPinToggle, "", "vim.g cleared")
	h.assert_eq(cache.get(), nil, "cache invalidated on unpin")

	vim.g.LuaBuffTestPinToggle = nil
end)

test("toggle_pin_current works without lualine installed", function()
	pin_manager.setup({ pinned_key = "LuaBuffTestPinCurrent" })
	pin_manager.reset()

	local buf = h.reset_buffers()
	pin_manager.toggle_pin_current()
	h.assert_eq(pin_manager.is_pinned(buf), true, "current buffer pinned")

	pin_manager.toggle_pin_current()
	h.assert_eq(pin_manager.is_pinned(buf), false, "current buffer unpinned")

	vim.g.LuaBuffTestPinCurrent = nil
end)

return finish()
