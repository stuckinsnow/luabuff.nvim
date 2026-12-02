local M = {}

-- Get base buffer display name without icons
function M.get_display_name(bufnr, position)
	local name = vim.api.nvim_buf_get_name(bufnr)
	if name == "" then
		return "[No Name]"
	end

	name = vim.fn.fnamemodify(name, ":t")
	return string.format("%d - %s", position, name)
end

-- Build full buffer label with modified, diagnostic counts, and pin indicators
function M.format_label(bufnr, position, config, deps)
	local display_name = M.get_display_name(bufnr, position)
	local is_modified = vim.api.nvim_get_option_value("modified", { buf = bufnr })

	-- Modified indicator
	if is_modified and config and config.modified_icon then
		display_name = display_name .. " " .. config.modified_icon
	end

	-- Diagnostic count indicators (single read for both errors and warnings)
	local get_buffer_diagnostics = deps and deps.get_buffer_diagnostics
	if config and (config.show_error_count or config.show_warn_count) and get_buffer_diagnostics then
		local counts = get_buffer_diagnostics(bufnr)
		if counts then
			if config.show_error_count and counts.error and counts.error > 0 then
				local icon = (config.error_icon and config.error_icon ~= "") and (config.error_icon .. " ") or ""
				display_name = display_name .. " " .. icon .. counts.error
			end
			if config.show_warn_count and counts.warn and counts.warn > 0 then
				local icon = (config.warn_icon and config.warn_icon ~= "") and (config.warn_icon .. " ") or ""
				display_name = display_name .. " " .. icon .. counts.warn
			end
		end
	end

	-- Pin indicator
	local is_pinned = deps and deps.is_pinned
	if is_pinned and is_pinned(bufnr) and config and config.pin_icon then
		display_name = config.pin_icon .. " " .. display_name
	end

	return display_name
end

-- Calculate visible buffer range with smart scrolling
function M.calculate_visible_range(buffers, current_buf, max_visible)
	local total_buffers = #buffers

	if not max_visible or total_buffers <= max_visible then
		return 1, total_buffers, false, false
	end

	local active_index = nil
	for i, bufnr in ipairs(buffers) do
		if bufnr == current_buf then
			active_index = i
			break
		end
	end

	if not active_index then
		return 1, max_visible, false, total_buffers > max_visible
	end

	-- Try to center the active buffer
	local half_visible = math.floor(max_visible / 2)
	local start_pos = math.max(1, active_index - half_visible)
	local end_pos = math.min(total_buffers, start_pos + max_visible - 1)

	-- Adjust if near the end
	if end_pos - start_pos + 1 < max_visible then
		start_pos = math.max(1, end_pos - max_visible + 1)
	end

	return start_pos, end_pos, start_pos > 1, end_pos < total_buffers
end

return M
