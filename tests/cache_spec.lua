-- Tests for cache

local h = dofile("tests/helpers.lua")
local cache = require("luabuff.cache")

local test, finish = h.new_suite()

test("get, set, and invalidate lifecycle", function()
	cache.invalidate()
	h.assert_eq(cache.get(), nil, "invalidated cache returns nil")

	cache.set("rendered_buffers")
	h.assert_eq(cache.get(), "rendered_buffers", "valid cache returns value")

	cache.invalidate()
	h.assert_eq(cache.get(), nil, "re-invalidated cache returns nil")
end)

test("should_refresh detects invalid cache and buffer changes", function()
	local buf1 = h.reset_buffers()
	cache.invalidate()
	h.assert_eq(cache.should_refresh(), true, "invalid cache needs refresh")

	cache.set("value")
	-- First call initializes tracked state and returns true
	h.assert_eq(cache.should_refresh(), true, "initial state mismatch triggers refresh")
	-- Second call with same state returns false
	h.assert_eq(cache.should_refresh(), false, "unchanged state does not need refresh")

	-- Creating a new buffer changes current buf and count
	h.create_buf()
	h.assert_eq(cache.should_refresh(), true, "new buffer triggers refresh")
	h.assert_eq(cache.should_refresh(), false, "stable after refresh check")

	-- Switching back to buf1 triggers refresh
	vim.api.nvim_set_current_buf(buf1)
	h.assert_eq(cache.should_refresh(), true, "switching buffer triggers refresh")
end)

test("refresh_lualine does not error when lualine is absent", function()
	cache.refresh_lualine()
	assert(true, "refresh_lualine succeeded safely")
end)

return finish()
