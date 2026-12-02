-- Tests for highlights

local h = dofile("tests/helpers.lua")
local highlights = require("luabuff.highlights")
local pin_manager = require("luabuff.pin-manager")

local test, finish = h.new_suite()

test("get_bg_color resolves direct, linked, and missing highlights", function()
	vim.api.nvim_set_hl(0, "LuaBuffTestBg", { bg = "#123456" })
	vim.api.nvim_set_hl(0, "LuaBuffTestLinkedBg", { link = "LuaBuffTestBg" })

	h.assert_eq(highlights.get_bg_color("LuaBuffTestBg"), "#123456", "direct bg color")
	h.assert_eq(highlights.get_bg_color("LuaBuffTestLinkedBg"), "#123456", "linked bg color")
	h.assert_eq(highlights.get_bg_color("LuaBuffTestNonExistentGroup"), "#1A1B26", "fallback bg color")
end)

test("create_separator_highlight creates highlight with expected fg and bg", function()
	local name = highlights.create_separator_highlight("#112233", "#445566", "left")
	h.assert_eq(name, "LualineDynamicSep_112233_445566_left", "separator highlight name")

	local hl = vim.api.nvim_get_hl(0, { name = name })
	h.assert_eq(string.format("#%06x", hl.fg), "#112233", "separator fg")
	h.assert_eq(string.format("#%06x", hl.bg), "#445566", "separator bg")
end)

test("get_buffer_highlight respects priority: diagnostics > git > active/pinned > state", function()
	pin_manager.setup({ pinned_key = "LuaBuffTestPinned" })
	pin_manager.reset()

	local buf1 = h.reset_buffers()
	local buf2 = h.create_buf()
	local ns = vim.api.nvim_create_namespace("luabuff_test_hl")

	-- Default active vs inactive
	h.assert_eq(highlights.get_buffer_highlight(buf2), "lualine_buffer_normal", "active default")
	h.assert_eq(highlights.get_buffer_highlight(buf1), "lualine_buffer_inactive", "inactive default")

	-- Pinned
	pin_manager.toggle_pin(buf1)
	pin_manager.toggle_pin(buf2)
	h.assert_eq(highlights.get_buffer_highlight(buf2), "LualineBufferActivePinned", "active pinned")
	h.assert_eq(highlights.get_buffer_highlight(buf1), "LualineBufferPinned", "inactive pinned")

	-- Git status overrides pinned
	vim.b[buf2].gitsigns_status_dict = { added = 1 }
	vim.b[buf1].gitsigns_status_dict = { changed = 1 }
	h.assert_eq(highlights.get_buffer_highlight(buf2), "LualineBufferActiveGitAdded", "active git added")
	h.assert_eq(highlights.get_buffer_highlight(buf1), "LualineBufferGitChanged", "inactive git changed")

	-- Diagnostics override git status
	vim.diagnostic.set(ns, buf2, {
		{ lnum = 0, col = 0, message = "err", severity = vim.diagnostic.severity.ERROR },
	})
	h.assert_eq(highlights.get_buffer_highlight(buf2), "LualineBufferActiveError", "active diagnostic overrides git")

	vim.diagnostic.reset(ns, buf2)
	vim.b[buf1].gitsigns_status_dict = nil
	vim.b[buf2].gitsigns_status_dict = nil
	pin_manager.reset()
end)

return finish()
