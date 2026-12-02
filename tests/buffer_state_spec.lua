-- Tests for buffer-state

local h = dofile("tests/helpers.lua")
local buffer_state = require("luabuff.buffer-state")

local test, finish = h.new_suite()

test("get_buffer_state distinguishes active, visible, and inactive", function()
	local buf1 = h.reset_buffers()
	local buf2 = h.create_buf()
	vim.cmd("vsplit")
	local buf3 = h.create_buf()

	-- buf3 is active, buf2 is visible in the other split, buf1 is hidden/inactive
	h.assert_eq(buffer_state.get_buffer_state(buf3), "active", "current buf should be active")
	h.assert_eq(buffer_state.get_buffer_state(buf2), "visible", "split buf should be visible")
	h.assert_eq(buffer_state.get_buffer_state(buf1), "inactive", "hidden buf should be inactive")

	vim.cmd("silent! only!")
end)

test("get_buffer_diagnostics returns highest severity regardless of order", function()
	local buf = h.reset_buffers()
	local ns = vim.api.nvim_create_namespace("luabuff_test_diag")

	-- Empty diagnostics
	local counts, max_sev = buffer_state.get_buffer_diagnostics(buf)
	h.assert_eq(max_sev, nil, "no diagnostics -> nil severity")
	h.assert_eq(counts.error, 0, "error count 0")

	-- Hint followed by Error: max_severity MUST be "error"
	vim.diagnostic.set(ns, buf, {
		{ lnum = 0, col = 0, message = "a hint", severity = vim.diagnostic.severity.HINT },
		{ lnum = 0, col = 0, message = "a warn", severity = vim.diagnostic.severity.WARN },
		{ lnum = 0, col = 0, message = "an error", severity = vim.diagnostic.severity.ERROR },
	})
	counts, max_sev = buffer_state.get_buffer_diagnostics(buf)
	h.assert_eq(max_sev, "error", "error should take priority over hint/warn")
	h.assert_eq(counts.error, 1, "error count")
	h.assert_eq(counts.warn, 1, "warn count")
	h.assert_eq(counts.hint, 1, "hint count")

	-- Info followed by Warn: max_severity MUST be "warn"
	vim.diagnostic.set(ns, buf, {
		{ lnum = 0, col = 0, message = "info", severity = vim.diagnostic.severity.INFO },
		{ lnum = 0, col = 0, message = "warn", severity = vim.diagnostic.severity.WARN },
	})
	_, max_sev = buffer_state.get_buffer_diagnostics(buf)
	h.assert_eq(max_sev, "warn", "warn should take priority over info")

	vim.diagnostic.reset(ns, buf)
end)

test("get_git_status reports added, changed, deleted, and nil", function()
	local buf = h.reset_buffers()

	h.assert_eq(buffer_state.get_git_status(buf), nil, "no gitsigns dict -> nil")

	vim.b[buf].gitsigns_status_dict = { added = 0, changed = 0, removed = 0 }
	h.assert_eq(buffer_state.get_git_status(buf), nil, "zero counts -> nil")

	vim.b[buf].gitsigns_status_dict = { added = 0, changed = 0, removed = 2 }
	h.assert_eq(buffer_state.get_git_status(buf), "deleted", "removed > 0 -> deleted")

	vim.b[buf].gitsigns_status_dict = { added = 0, changed = 3, removed = 2 }
	h.assert_eq(buffer_state.get_git_status(buf), "changed", "changed takes priority over deleted")

	vim.b[buf].gitsigns_status_dict = { added = 1, changed = 3, removed = 2 }
	h.assert_eq(buffer_state.get_git_status(buf), "added", "added takes priority over changed/deleted")

	vim.b[buf].gitsigns_status_dict = nil
end)

return finish()
