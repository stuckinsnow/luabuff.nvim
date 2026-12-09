-- Tests for highlight-manager

local h = dofile("tests/helpers.lua")
local highlight_manager = require("luabuff.highlight-manager")
local cache = require("luabuff.cache")

local test, finish = h.new_suite()

test("setup restores highlighted buffers from vim.g", function()
	highlight_manager.reset()
	vim.g.LuaBuffTestHighlightRestore = "10,20,invalid,30"
	highlight_manager.setup({ highlighted_key = "LuaBuffTestHighlightRestore" })

	h.assert_eq(highlight_manager.is_highlighted(10), true, "buf 10 restored")
	h.assert_eq(highlight_manager.is_highlighted(20), true, "buf 20 restored")
	h.assert_eq(highlight_manager.is_highlighted(30), true, "buf 30 restored")
	h.assert_eq(highlight_manager.is_highlighted(99), false, "buf 99 not highlighted")

	highlight_manager.reset()
	vim.g.LuaBuffTestHighlightRestore = nil
end)

test("toggle_highlight toggles state, saves to vim.g, and invalidates cache", function()
	highlight_manager.setup({ highlighted_key = "LuaBuffTestHighlightToggle" })
	highlight_manager.reset()

	local buf = h.reset_buffers()
	cache.set("cached_value")

	highlight_manager.toggle_highlight(buf)
	h.assert_eq(highlight_manager.is_highlighted(buf), true, "buffer should be highlighted")
	h.assert_eq(vim.g.LuaBuffTestHighlightToggle, tostring(buf), "vim.g updated")
	h.assert_eq(cache.get(), nil, "cache invalidated on highlight")

	cache.set("cached_value")
	highlight_manager.toggle_highlight(buf)
	h.assert_eq(highlight_manager.is_highlighted(buf), false, "buffer should be unhighlighted")
	h.assert_eq(vim.g.LuaBuffTestHighlightToggle, "", "vim.g cleared")
	h.assert_eq(cache.get(), nil, "cache invalidated on unhighlight")

	vim.g.LuaBuffTestHighlightToggle = nil
end)

test("toggle_highlight_current works without lualine installed", function()
	highlight_manager.setup({ highlighted_key = "LuaBuffTestHighlightCurrent" })
	highlight_manager.reset()

	local buf = h.reset_buffers()
	highlight_manager.toggle_highlight_current()
	h.assert_eq(highlight_manager.is_highlighted(buf), true, "current buffer highlighted")

	highlight_manager.toggle_highlight_current()
	h.assert_eq(highlight_manager.is_highlighted(buf), false, "current buffer unhighlighted")

	vim.g.LuaBuffTestHighlightCurrent = nil
end)

return finish()
