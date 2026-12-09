-- Tests for sorting, custom buffer order, and user commands

local h = dofile("tests/helpers.lua")
local luabuff = require("luabuff")
local pin_manager = require("luabuff.pin-manager")
local highlight_manager = require("luabuff.highlight-manager")

local test, finish = h.new_suite()

local function reset_all()
	vim.g.LuaBuffPositions = nil
	pin_manager.setup({ pinned_key = "LuaBuffTestSortPinned" })
	pin_manager.reset()
	highlight_manager.setup({ highlighted_key = "LuaBuffTestSortHighlighted" })
	highlight_manager.reset()
	luabuff.setup({
		pinned_key = "LuaBuffTestSortPinned",
		highlighted_key = "LuaBuffTestSortHighlighted",
		sort_by = "id",
		sort_direction = "asc",
	})
	vim.cmd("LuaBuffSortBy id asc")
	return h.reset_buffers()
end

test("get_sorted_buffers sorts by id asc and desc with pinned first", function()
	local buf1 = reset_all()
	local buf2 = h.create_buf()
	local buf3 = h.create_buf()

	-- Asc order
	local sorted = luabuff.get_sorted_buffers()
	h.assert_eq(sorted[1], buf1, "asc 1st")
	h.assert_eq(sorted[2], buf2, "asc 2nd")
	h.assert_eq(sorted[3], buf3, "asc 3rd")

	-- Pin buf3: should move to front
	pin_manager.toggle_pin(buf3)
	sorted = luabuff.get_sorted_buffers()
	h.assert_eq(sorted[1], buf3, "pinned buf3 first")
	h.assert_eq(sorted[2], buf1, "buf1 second")
	h.assert_eq(sorted[3], buf2, "buf2 third")

	-- Desc order: pinned still first, then buf2, buf1
	vim.cmd("LuaBuffSortBy id desc")
	sorted = luabuff.get_sorted_buffers()
	h.assert_eq(sorted[1], buf3, "pinned buf3 still first in desc")
	h.assert_eq(sorted[2], buf2, "desc 2nd")
	h.assert_eq(sorted[3], buf1, "desc 3rd")

	pin_manager.reset()
end)

test("move_buffer reorders buffers, respects boundaries, and persists order", function()
	local buf1 = reset_all()
	local buf2 = h.create_buf()
	local buf3 = h.create_buf()

	-- Move buf2 left -> { buf2, buf1, buf3 }
	vim.api.nvim_set_current_buf(buf2)
	luabuff.move_buffer(-1)
	local sorted = luabuff.get_sorted_buffers()
	h.assert_eq(sorted[1], buf2, "buf2 moved to 1st")
	h.assert_eq(sorted[2], buf1, "buf1 shifted to 2nd")
	h.assert_eq(sorted[3], buf3, "buf3 stays 3rd")

	-- Moving left at boundary is a no-op
	luabuff.move_buffer(-1)
	sorted = luabuff.get_sorted_buffers()
	h.assert_eq(sorted[1], buf2, "boundary move left is no-op")

	-- Move buf2 right twice -> { buf1, buf3, buf2 }
	luabuff.move_buffer(1)
	luabuff.move_buffer(1)
	sorted = luabuff.get_sorted_buffers()
	h.assert_eq(sorted[1], buf1, "buf1 1st")
	h.assert_eq(sorted[2], buf3, "buf3 2nd")
	h.assert_eq(sorted[3], buf2, "buf2 3rd")

	-- Opening a new buffer maintains strict weak ordering (no sort crash)
	local buf4 = h.create_buf()
	sorted = luabuff.get_sorted_buffers()
	h.assert_eq(#sorted, 4, "all 4 buffers sorted")
	h.assert_eq(sorted[4], buf4, "new unordered buffer placed after custom-ordered buffers")
end)

test("LuaBuffSortBy clears custom order and rejects invalid mode", function()
	local buf1 = reset_all()
	local buf2 = h.create_buf()

	vim.api.nvim_set_current_buf(buf2)
	luabuff.move_buffer(-1)
	h.assert_eq(luabuff.get_sorted_buffers()[1], buf2, "custom order active")

	-- Invalid mode should not crash or clear valid sorting
	vim.cmd("LuaBuffSortBy invalid_mode")
	h.assert_eq(luabuff.get_sorted_buffers()[1], buf2, "invalid sort mode ignored")

	-- Valid mode resets custom order
	vim.cmd("LuaBuffSortBy id asc")
	h.assert_eq(luabuff.get_sorted_buffers()[1], buf1, "custom order cleared by LuaBuffSortBy")
end)

test("highlighting a buffer does not change its position in sorted order", function()
	local buf1 = reset_all()
	local buf2 = h.create_buf()
	local buf3 = h.create_buf()

	vim.api.nvim_set_current_buf(buf3)
	vim.cmd("LuaBuffToggleHighlight")

	h.assert_eq(luabuff.is_highlighted(buf3), true, "buf3 highlighted via command")
	local sorted = luabuff.get_sorted_buffers()
	h.assert_eq(sorted[1], buf1, "buf1 remains 1st")
	h.assert_eq(sorted[2], buf2, "buf2 remains 2nd")
	h.assert_eq(sorted[3], buf3, "highlighted buf3 stays 3rd and does not move")

	vim.cmd("LuaBuffToggleHighlight")
	h.assert_eq(luabuff.is_highlighted(buf3), false, "buf3 unhighlighted via command")
end)

return finish()
