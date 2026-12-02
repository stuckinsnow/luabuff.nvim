-- Tests for buffer-movement

local h = dofile("tests/helpers.lua")
local movement = require("luabuff.buffer-movement")

local test, finish = h.new_suite()

local function create_tmp_buf(content)
	local tmp = vim.fn.tempname()
	vim.fn.writefile({ content or "test" }, tmp)
	vim.cmd("edit " .. tmp)
	return vim.api.nvim_get_current_buf(), tmp
end

test("movement functions are callable before setup", function()
	h.reset_buffers()
	assert(type(movement.goto_next_buffer) == "function", "goto_next_buffer should be defined")
	assert(type(movement.goto_previous_buffer) == "function", "goto_previous_buffer should be defined")
	assert(type(movement.switch_to_buffer_by_position) == "function", "switch_to_buffer_by_position should be defined")
	assert(type(movement.get_buffer_by_position) == "function", "get_buffer_by_position should be defined")
	h.assert_eq(movement.get_buffer_by_position(1), nil, "position 1 before setup")
	h.assert_eq(movement.switch_to_buffer(nil), false, "switch_to_buffer(nil) should return false")
end)

test("safe_switch skips deleted file without error", function()
	local bufnr, tmp = create_tmp_buf()
	vim.cmd("enew")
	local safe_buf = vim.api.nvim_get_current_buf()
	os.remove(tmp)

	movement.setup({ [1] = safe_buf, [2] = bufnr })
	movement.switch_to_buffer(bufnr)

	assert(vim.api.nvim_buf_is_valid(vim.api.nvim_get_current_buf()), "current buf should be valid")
end)

test("goto_next skips stale buffer and lands on valid one", function()
	local buf1, tmp1 = create_tmp_buf("file1")
	local buf2, tmp2 = create_tmp_buf("file2")
	vim.cmd("enew")
	local buf3 = vim.api.nvim_get_current_buf()

	os.remove(tmp2)
	movement.setup({ [1] = buf1, [2] = buf2, [3] = buf3 })

	vim.api.nvim_set_current_buf(buf1)
	movement.goto_next_buffer()

	h.assert_eq(vim.api.nvim_get_current_buf(), buf3, "should skip stale buf2 and land on buf3")
	os.remove(tmp1)
end)

test("goto_previous skips stale buffer and lands on valid one", function()
	local buf1, tmp1 = create_tmp_buf("file1")
	local buf2, tmp2 = create_tmp_buf("file2")
	vim.cmd("enew")
	local buf3 = vim.api.nvim_get_current_buf()

	os.remove(tmp2)
	movement.setup({ [1] = buf1, [2] = buf2, [3] = buf3 })

	vim.api.nvim_set_current_buf(buf3)
	movement.goto_previous_buffer()

	h.assert_eq(vim.api.nvim_get_current_buf(), buf1, "should skip stale buf2 and land on buf1")
	os.remove(tmp1)
end)

test("goto_next and goto_previous wrap around endpoints", function()
	local buf1 = h.reset_buffers()
	local buf2 = h.create_buf()
	local buf3 = h.create_buf()

	movement.setup({ [1] = buf1, [2] = buf2, [3] = buf3 })

	vim.api.nvim_set_current_buf(buf3)
	movement.goto_next_buffer()
	h.assert_eq(vim.api.nvim_get_current_buf(), buf1, "goto_next from last wraps to first")

	movement.goto_previous_buffer()
	h.assert_eq(vim.api.nvim_get_current_buf(), buf3, "goto_previous from first wraps to last")
end)

test("switch_to_buffer_by_position and get_buffer_by_position", function()
	local buf1 = h.reset_buffers()
	local buf2 = h.create_buf()

	movement.setup({ [1] = buf1, [2] = buf2 })
	h.assert_eq(movement.get_buffer_by_position(1), buf1, "get position 1")
	h.assert_eq(movement.get_buffer_by_position(2), buf2, "get position 2")
	h.assert_eq(movement.get_buffer_by_position(99), nil, "get out-of-range position")

	movement.switch_to_buffer_by_position(1)
	h.assert_eq(vim.api.nvim_get_current_buf(), buf1, "switched to position 1")
end)

return finish()
