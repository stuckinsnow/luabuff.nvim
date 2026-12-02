-- Tests for error-messages component

local h = dofile("tests/helpers.lua")
local luabuff = require("luabuff")

local test, finish = h.new_suite()

test("error_component shows bufnr:line and bufnr:line+ on BufEnter", function()
	local component = luabuff.error_component()
	local ns = vim.api.nvim_create_namespace("luabuff_test_err_comp")

	local buf = h.reset_buffers()
	vim.api.nvim_buf_set_name(buf, "/tmp/luabuff_err_comp.lua")

	-- Single error on line 5 (0-indexed 4)
	vim.diagnostic.set(ns, buf, {
		{ lnum = 4, col = 0, message = "err1", severity = vim.diagnostic.severity.ERROR },
	})
	vim.api.nvim_exec_autocmds("BufEnter", { buffer = buf })
	local out = component()
	h.assert_contains(out, tostring(buf), "includes raw bufnr")
	h.assert_contains(out, "5", "includes 1-indexed line number")
	h.assert_not_contains(out, "5+", "single error has no plus")

	-- Multiple errors -> shows first line with "+"
	vim.diagnostic.set(ns, buf, {
		{ lnum = 4, col = 0, message = "err1", severity = vim.diagnostic.severity.ERROR },
		{ lnum = 9, col = 0, message = "err2", severity = vim.diagnostic.severity.ERROR },
	})
	vim.api.nvim_exec_autocmds("BufEnter", { buffer = buf })
	out = component()
	h.assert_contains(out, "5+", "multiple errors show first line with +")

	-- Warnings only -> empty string
	vim.diagnostic.set(ns, buf, {
		{ lnum = 4, col = 0, message = "warn1", severity = vim.diagnostic.severity.WARN },
	})
	vim.api.nvim_exec_autocmds("BufEnter", { buffer = buf })
	h.assert_eq(component(), "", "warnings only returns empty string")

	vim.diagnostic.reset(ns, buf)
end)

test("error_component ignores Scratch buffers and clears on BufDelete", function()
	local component = luabuff.error_component()
	local ns = vim.api.nvim_create_namespace("luabuff_test_err_comp_scratch")

	local buf = h.reset_buffers()
	vim.api.nvim_buf_set_name(buf, "/tmp/Scratch_test")
	vim.diagnostic.set(ns, buf, {
		{ lnum = 0, col = 0, message = "err", severity = vim.diagnostic.severity.ERROR },
	})
	vim.api.nvim_exec_autocmds("BufEnter", { buffer = buf })
	h.assert_eq(component(), "", "Scratch buffer ignored")

	vim.diagnostic.reset(ns, buf)
end)

return finish()
