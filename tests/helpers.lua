local M = {}

function M.new_suite()
	local passed, failed = 0, 0

	local function test(name, fn)
		local ok, err = pcall(fn)
		if ok then
			passed = passed + 1
			print("  ✓ " .. name)
		else
			failed = failed + 1
			print("  ✗ " .. name .. ": " .. tostring(err))
		end
	end

	local function finish()
		print(string.format("  %d passed, %d failed", passed, failed))
		return { passed = passed, failed = failed }
	end

	return test, finish
end

function M.assert_eq(actual, expected, msg)
	if actual ~= expected then
		error(
			string.format(
				"%s: expected %s, got %s",
				msg or "assertion failed",
				vim.inspect(expected),
				vim.inspect(actual)
			),
			2
		)
	end
end

function M.assert_contains(str, pattern, msg)
	if not string.find(str, pattern, 1, true) then
		error(
			string.format(
				"%s: expected %q to contain %q",
				msg or "assertion failed",
				tostring(str),
				tostring(pattern)
			),
			2
		)
	end
end

function M.assert_not_contains(str, pattern, msg)
	if string.find(str, pattern, 1, true) then
		error(
			string.format(
				"%s: expected %q NOT to contain %q",
				msg or "assertion failed",
				tostring(str),
				tostring(pattern)
			),
			2
		)
	end
end

function M.reset_buffers()
	-- Close extra windows first
	vim.cmd("silent! only!")
	-- Create a fresh listed buffer and wipe all others
	local keep = vim.api.nvim_create_buf(true, false)
	vim.api.nvim_set_current_buf(keep)
	for _, buf in ipairs(vim.api.nvim_list_bufs()) do
		if buf ~= keep and vim.api.nvim_buf_is_valid(buf) then
			pcall(vim.api.nvim_buf_delete, buf, { force = true })
		end
	end
	return keep
end

function M.create_buf(name, switch)
	local buf = vim.api.nvim_create_buf(true, false)
	if name then
		vim.api.nvim_buf_set_name(buf, name)
	end
	if switch ~= false then
		vim.api.nvim_set_current_buf(buf)
	end
	return buf
end

return M
