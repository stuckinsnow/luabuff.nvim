-- Tests for highlights

local h = dofile("tests/helpers.lua")
local highlights = require("luabuff.highlights")
local pin_manager = require("luabuff.pin-manager")
local highlight_manager = require("luabuff.highlight-manager")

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

test("get_buffer_highlight respects priority: highlighted > diagnostics > git > active/pinned > state", function()
	pin_manager.setup({ pinned_key = "LuaBuffTestPinned" })
	pin_manager.reset()
	highlight_manager.setup({ highlighted_key = "LuaBuffTestHighlighted" })
	highlight_manager.reset()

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

	-- Highlighted overrides diagnostics, git, and pinned
	highlight_manager.toggle_highlight(buf1)
	highlight_manager.toggle_highlight(buf2)
	h.assert_eq(highlights.get_buffer_highlight(buf2), "LualineBufferActiveHighlighted", "active highlighted beats diagnostics")
	h.assert_eq(highlights.get_buffer_highlight(buf1), "LualineBufferHighlighted", "inactive highlighted beats git")

	vim.diagnostic.reset(ns, buf2)
	vim.b[buf1].gitsigns_status_dict = nil
	vim.b[buf2].gitsigns_status_dict = nil
	pin_manager.reset()
	highlight_manager.reset()
end)

test("setup_default_highlights sets monomuted purple fallback without overriding custom groups", function()
	vim.api.nvim_set_hl(0, "LualineBufferHighlighted", {})
	vim.api.nvim_set_hl(0, "LualineBufferActiveHighlighted", {})
	vim.api.nvim_set_hl(0, "lualine_buffer_inactive", {})

	highlights.setup_default_highlights()

	local inactive_hl = vim.api.nvim_get_hl(0, { name = "LualineBufferHighlighted" })
	local active_hl = vim.api.nvim_get_hl(0, { name = "LualineBufferActiveHighlighted" })
	h.assert_eq(string.format("#%06x", inactive_hl.fg), "#a08dd9", "default inactive highlighted fg is monomuted purple")
	h.assert_eq(string.format("#%06x", inactive_hl.bg), "#1a1b26", "default inactive highlighted bg falls back to standard bg")
	h.assert_eq(inactive_hl.bold, true, "default inactive highlighted is bold")
	h.assert_eq(string.format("#%06x", active_hl.fg), "#16161e", "default active highlighted fg is dark contrast")
	h.assert_eq(string.format("#%06x", active_hl.bg), "#a08dd9", "default active highlighted bg is monomuted purple")

	-- Adapts inactive bg when theme sets lualine_buffer_inactive
	vim.api.nvim_set_hl(0, "lualine_buffer_inactive", { fg = "#555555", bg = "#222436" })
	highlights.setup_default_highlights()
	inactive_hl = vim.api.nvim_get_hl(0, { name = "LualineBufferHighlighted" })
	h.assert_eq(string.format("#%06x", inactive_hl.bg), "#222436", "inactive highlighted bg matches lualine_buffer_inactive")

	-- Does not override explicit user/theme highlight
	vim.api.nvim_set_hl(0, "LualineBufferHighlighted", { fg = "#ff00ff", bg = "#111111" })
	highlights.setup_default_highlights()
	inactive_hl = vim.api.nvim_get_hl(0, { name = "LualineBufferHighlighted" })
	h.assert_eq(string.format("#%06x", inactive_hl.fg), "#ff00ff", "custom highlight fg preserved")
	h.assert_eq(string.format("#%06x", inactive_hl.bg), "#111111", "custom highlight bg preserved")

	-- Cleanup
	vim.api.nvim_set_hl(0, "LualineBufferHighlighted", {})
	vim.api.nvim_set_hl(0, "LualineBufferActiveHighlighted", {})
	vim.api.nvim_set_hl(0, "lualine_buffer_inactive", {})
end)

return finish()
