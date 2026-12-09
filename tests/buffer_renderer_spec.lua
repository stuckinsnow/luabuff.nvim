-- Tests for buffer-renderer

local h = dofile("tests/helpers.lua")
local renderer = require("luabuff.buffer-renderer")
local buffer_state = require("luabuff.buffer-state")
local cache = require("luabuff.cache")
local highlights = require("luabuff.highlights")
local pin_manager = require("luabuff.pin-manager")
local highlight_manager = require("luabuff.highlight-manager")

local test, finish = h.new_suite()

local function setup_renderer(opts)
	pin_manager.setup({ pinned_key = "LuaBuffTestRenderPinned" })
	pin_manager.reset()
	highlight_manager.setup({ highlighted_key = "LuaBuffTestRenderHighlighted" })
	highlight_manager.reset()
	cache.invalidate()
	renderer.setup({
		config = vim.tbl_extend("force", {
			max_visible_buffers = 6,
			active_separators = ">",
			inactive_separators = "|",
			pin_icon = "P",
			modified_icon = "*",
			show_error_count = false,
			show_warn_count = false,
			error_icon = "E",
			warn_icon = "W",
		}, opts or {}),
		get_buffer_diagnostics = buffer_state.get_buffer_diagnostics,
		get_bg_color = highlights.get_bg_color,
		create_separator_highlight = highlights.create_separator_highlight,
		get_buffer_highlight = highlights.get_buffer_highlight,
		is_pinned = pin_manager.is_pinned,
	})
end

test("renders single unnamed active buffer without separators", function()
	setup_renderer()
	local buf = h.reset_buffers()

	local out = renderer.render_buffers({ buf }, { [1] = buf })
	h.assert_contains(out, "[No Name]", "unnamed buffer label")
	h.assert_contains(out, "%#lualine_buffer_normal#", "active highlight")
	h.assert_not_contains(out, "LualineDynamicSep_", "single active buffer has no dynamic separators")
	h.assert_not_contains(out, "LualineBufferSeparator", "single active buffer has no inactive separator")
end)

test("renders named buffers with icons and separators", function()
	setup_renderer()
	local buf1 = h.reset_buffers()
	vim.api.nvim_buf_set_name(buf1, "/tmp/luabuff_alpha.lua")

	local buf2 = h.create_buf("/tmp/luabuff_beta.lua")
	local buf3 = h.create_buf("/tmp/luabuff_gamma.lua")

	-- Mark buf2 active, buf1 pinned, buf3 modified
	vim.api.nvim_set_current_buf(buf2)
	pin_manager.toggle_pin(buf1)
	vim.bo[buf3].modified = true
	cache.invalidate()

	local out = renderer.render_buffers({ buf1, buf2, buf3 }, { [1] = buf1, [2] = buf2, [3] = buf3 })

	h.assert_contains(out, "P 1 - luabuff_alpha.lua", "pinned first buffer")
	h.assert_contains(out, "2 - luabuff_beta.lua", "active middle buffer")
	h.assert_contains(out, "3 - luabuff_gamma.lua *", "modified third buffer")
	h.assert_contains(out, "LualineDynamicSep_", "active middle buffer has dynamic separators")
	-- Buffer immediately after active (buf3) should not have inactive separator
	h.assert_not_contains(out, "LualineBufferSeparator", "no inactive separator on first or post-active buffer")

	vim.bo[buf3].modified = false
	pin_manager.reset()
end)

test("renders scroll indicators when buffers exceed max_visible_buffers", function()
	setup_renderer({ max_visible_buffers = 3 })
	local bufs = {}
	bufs[1] = h.reset_buffers()
	vim.api.nvim_buf_set_name(bufs[1], "/tmp/luabuff_s1.lua")
	for i = 2, 6 do
		bufs[i] = h.create_buf("/tmp/luabuff_s" .. i .. ".lua")
	end

	-- Focus middle buffer (index 4) so both before and after indicators appear
	vim.api.nvim_set_current_buf(bufs[4])
	cache.invalidate()

	local pos_map = {}
	for i, b in ipairs(bufs) do
		pos_map[i] = b
	end

	local out = renderer.render_buffers(bufs, pos_map)
	h.assert_contains(out, "LualineBufferScrollIndicator", "scroll indicator present")
	h.assert_contains(out, "‹‹ 2", "2 buffers hidden before")
	h.assert_contains(out, "1 ››", "1 buffer hidden after")
	h.assert_contains(out, "4 - luabuff_s4.lua", "active buffer visible")
end)

test("uses cached result until invalidated", function()
	setup_renderer()
	local buf = h.reset_buffers()

	local first = renderer.render_buffers({ buf }, { [1] = buf })
	cache.set("custom_cached_string")
	local second = renderer.render_buffers({ buf }, { [1] = buf })

	h.assert_eq(second, "custom_cached_string", "returns cached string when valid")
	assert(first ~= second, "cached string differs from initial render")
	cache.invalidate()
end)

test("show_error_count displays error count only when enabled and errors > 0", function()
	local ns = vim.api.nvim_create_namespace("luabuff_test_render_errors")

	-- Disabled by default
	setup_renderer({ show_error_count = false, error_icon = "E" })
	local buf = h.reset_buffers()
	vim.api.nvim_buf_set_name(buf, "/tmp/luabuff_err.lua")
	vim.diagnostic.set(ns, buf, {
		{ lnum = 0, col = 0, message = "e1", severity = vim.diagnostic.severity.ERROR },
		{ lnum = 0, col = 0, message = "e2", severity = vim.diagnostic.severity.ERROR },
	})
	local out_disabled = renderer.render_buffers({ buf }, { [1] = buf })
	h.assert_not_contains(out_disabled, "E 2", "error count hidden when show_error_count is false")

	-- Enabled with 2 errors
	setup_renderer({ show_error_count = true, error_icon = "E" })
	local out_enabled = renderer.render_buffers({ buf }, { [1] = buf })
	h.assert_contains(out_enabled, "1 - luabuff_err.lua E 2", "error count shown when show_error_count is true")

	-- Enabled with only warnings (0 errors)
	vim.diagnostic.set(ns, buf, {
		{ lnum = 0, col = 0, message = "w1", severity = vim.diagnostic.severity.WARN },
	})
	cache.invalidate()
	local out_warn_only = renderer.render_buffers({ buf }, { [1] = buf })
	h.assert_not_contains(out_warn_only, "E ", "no error count when only warnings exist")
	h.assert_not_contains(out_warn_only, "W ", "warn count hidden when show_warn_count is false")

	-- Enable both error and warn counts
	setup_renderer({ show_error_count = true, show_warn_count = true, error_icon = "E", warn_icon = "W" })
	vim.diagnostic.set(ns, buf, {
		{ lnum = 0, col = 0, message = "e1", severity = vim.diagnostic.severity.ERROR },
		{ lnum = 0, col = 0, message = "w1", severity = vim.diagnostic.severity.WARN },
		{ lnum = 0, col = 0, message = "w2", severity = vim.diagnostic.severity.WARN },
	})
	local out_both = renderer.render_buffers({ buf }, { [1] = buf })
	h.assert_contains(out_both, "1 - luabuff_err.lua E 1 W 2", "both error and warn counts shown")

	vim.diagnostic.reset(ns, buf)
end)

test("renders highlighted buffers with highlighted groups without moving them", function()
	setup_renderer()
	local buf1 = h.reset_buffers()
	vim.api.nvim_buf_set_name(buf1, "/tmp/luabuff_h1.lua")
	local buf2 = h.create_buf("/tmp/luabuff_h2.lua")

	vim.api.nvim_set_current_buf(buf1)
	highlight_manager.toggle_highlight(buf2)
	cache.invalidate()

	local out = renderer.render_buffers({ buf1, buf2 }, { [1] = buf1, [2] = buf2 })
	h.assert_contains(out, "%#LualineBufferHighlighted# 2 - luabuff_h2.lua ", "inactive highlighted buffer uses LualineBufferHighlighted")

	vim.api.nvim_set_current_buf(buf2)
	cache.invalidate()
	local out_active = renderer.render_buffers({ buf1, buf2 }, { [1] = buf1, [2] = buf2 })
	h.assert_contains(out_active, "%#LualineBufferActiveHighlighted# 2 - luabuff_h2.lua ", "active highlighted buffer uses LualineBufferActiveHighlighted")

	highlight_manager.reset()
end)

return finish()
