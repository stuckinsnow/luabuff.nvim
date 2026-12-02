local M = {}

local position_map = {}

local function safe_switch(bufnr)
	if not bufnr or not vim.api.nvim_buf_is_valid(bufnr) then
		return false
	end
	local ok = pcall(vim.api.nvim_set_current_buf, bufnr)
	if not ok then
		pcall(vim.api.nvim_buf_delete, bufnr, { force = true })
		return false
	end
	return true
end

local function navigate_buffer(step, fallback_cmd)
	if vim.tbl_isempty(position_map) then
		vim.cmd(fallback_cmd)
		return
	end

	local current_buf = vim.api.nvim_get_current_buf()
	local current_position = nil

	for pos, bufnr in pairs(position_map) do
		if bufnr == current_buf then
			current_position = pos
			break
		end
	end

	if not current_position then
		vim.cmd(fallback_cmd)
		return
	end

	local total_buffers = #position_map
	if total_buffers == 0 then
		total_buffers = vim.tbl_count(position_map)
	end

	local target_position = ((current_position - 1 + step) % total_buffers) + 1

	for _ = 1, total_buffers do
		if safe_switch(position_map[target_position]) then
			return
		end
		target_position = ((target_position - 1 + step) % total_buffers) + 1
	end
end

function M.setup(new_position_map)
	position_map = new_position_map or {}
end

-- Navigate to previous buffer by position
function M.goto_previous_buffer()
	navigate_buffer(-1, "bprevious")
end

-- Navigate to next buffer by position
function M.goto_next_buffer()
	navigate_buffer(1, "bnext")
end

-- Function to switch to buffer by position (for click handling)
function M.switch_to_buffer_by_position(position)
	local bufnr = position_map[position]
	return safe_switch(bufnr)
end

-- Function to get buffer by position (for keymaps)
function M.get_buffer_by_position(position)
	return position_map[position]
end

-- Keep the original switch_to_buffer function for backward compatibility
function M.switch_to_buffer(bufnr)
	return safe_switch(bufnr)
end

return M
