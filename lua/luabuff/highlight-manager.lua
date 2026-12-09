local M = {}

local cache = require("luabuff.cache")

-- Highlighted buffers storage
local highlighted_buffers = {}
local config = {}

function M.setup(opts)
	config = opts or {}
	config.highlighted_key = config.highlighted_key or "LuaBuffHighlightedBuffers"

	-- Initialize highlighted buffers from saved state
	if vim.tbl_isempty(highlighted_buffers) then
		local saved = vim.g[config.highlighted_key]
		if saved and saved ~= "" then
			local saved_list = vim.split(saved, ",")
			for _, buf in ipairs(saved_list) do
				local bufnr = tonumber(buf)
				if bufnr then
					table.insert(highlighted_buffers, bufnr)
				end
			end
		end
	end
end

-- Save highlighted buffers to vim.g
local function save_highlighted_buffers()
	if not config.highlighted_key then
		return
	end
	local buf_strings = {}
	for _, buf in ipairs(highlighted_buffers) do
		table.insert(buf_strings, tostring(buf))
	end
	vim.g[config.highlighted_key] = table.concat(buf_strings, ",")
end

-- Check if buffer is highlighted
function M.is_highlighted(bufnr)
	return vim.tbl_contains(highlighted_buffers, bufnr)
end

-- Toggle highlight status of buffer
function M.toggle_highlight(bufnr)
	if M.is_highlighted(bufnr) then
		highlighted_buffers = vim.tbl_filter(function(b)
			return b ~= bufnr
		end, highlighted_buffers)
	else
		table.insert(highlighted_buffers, bufnr)
	end
	save_highlighted_buffers()
	cache.invalidate()
end

-- Toggle highlight status of current buffer
function M.toggle_highlight_current()
	M.toggle_highlight(vim.api.nvim_get_current_buf())
	cache.refresh_lualine()
end

-- Reset highlighted buffers (useful for testing)
function M.reset()
	highlighted_buffers = {}
	save_highlighted_buffers()
	cache.invalidate()
end

return M
