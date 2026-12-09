local M = {}

local buffer_state = require("luabuff.buffer-state")
local pin_manager = require("luabuff.pin-manager")
local highlight_manager = require("luabuff.highlight-manager")

-- Fallback colors matching the monomuted palette so highlights work without monomuted installed
local DEFAULT_HIGHLIGHT_PURPLE = "#a08dd9"
local DEFAULT_HIGHLIGHT_ACTIVE_FG = "#16161E"
local DEFAULT_BG = "#1A1B26"

local applied_defaults = {}

local function hex_to_int(hex)
	if type(hex) ~= "string" then
		return nil
	end
	return tonumber(hex:gsub("^#", ""), 16)
end

local function matches_applied_default(current_hl, prev_spec)
	if not prev_spec then
		return false
	end
	return current_hl.fg == hex_to_int(prev_spec.fg)
		and current_hl.bg == hex_to_int(prev_spec.bg)
		and (current_hl.bold == true) == (prev_spec.bold == true)
end

local function apply_default_hl(name, spec)
	local current_hl = vim.api.nvim_get_hl(0, { name = name })
	if next(current_hl) == nil or matches_applied_default(current_hl, applied_defaults[name]) then
		vim.api.nvim_set_hl(0, name, spec)
		applied_defaults[name] = spec
	end
end

-- Resolve purple accent, active contrast fg, and standard inactive buffer bg
local function resolve_highlight_colors()
	local purple = DEFAULT_HIGHLIGHT_PURPLE
	local dark_fg = DEFAULT_HIGHLIGHT_ACTIVE_FG

	if vim.g.colors_name == "monomuted" then
		local ok, monomuted = pcall(require, "monomuted")
		if ok and monomuted and monomuted.config then
			local palette_name = monomuted.config.palette or "monomuted"
			local pok, palette = pcall(require, "monomuted.palettes." .. palette_name)
			if pok and type(palette) == "table" then
				purple = palette.purple or purple
				dark_fg = palette.dark1 or dark_fg
			end
		end
	end

	local inactive_hl = vim.api.nvim_get_hl(0, { name = "lualine_buffer_inactive", link = false })
	local inactive_bg
	if next(inactive_hl) ~= nil then
		inactive_bg = inactive_hl.bg and string.format("#%06x", inactive_hl.bg) or nil
	else
		inactive_bg = DEFAULT_BG
	end

	return purple, dark_fg, inactive_bg
end

-- Define default highlight groups for highlighted buffers without overriding user/theme groups
function M.setup_default_highlights()
	local purple, dark_fg, inactive_bg = resolve_highlight_colors()

	apply_default_hl("LualineBufferHighlighted", {
		fg = purple,
		bg = inactive_bg,
		bold = true,
	})
	apply_default_hl("LualineBufferActiveHighlighted", {
		fg = dark_fg,
		bg = purple,
		bold = true,
	})
end

function M.setup()
	M.setup_default_highlights()

	local group = vim.api.nvim_create_augroup("LuaBuffHighlights", { clear = true })
	vim.api.nvim_create_autocmd("ColorScheme", {
		group = group,
		callback = function()
			M.setup_default_highlights()
		end,
	})
end

-- Get background color from highlight group
function M.get_bg_color(highlight_group)
	local hl = vim.api.nvim_get_hl(0, { name = highlight_group, link = false })
	if hl.bg then
		return string.format("#%06x", hl.bg)
	end

	-- Final fallback
	return DEFAULT_BG
end

-- Create dynamic separator highlight
function M.create_separator_highlight(from_bg, to_bg, separator_type)
	local hl_name =
		string.format("LualineDynamicSep_%s_%s_%s", from_bg:gsub("#", ""), to_bg:gsub("#", ""), separator_type)

	vim.api.nvim_set_hl(0, hl_name, { fg = from_bg, bg = to_bg })

	return hl_name
end

-- Get highlight group for buffer
function M.get_buffer_highlight(bufnr)
	local state = buffer_state.get_buffer_state(bufnr)
	local highlighted = highlight_manager.is_highlighted(bufnr)
	local pinned = pin_manager.is_pinned(bufnr)
	local _, max_severity = buffer_state.get_buffer_diagnostics(bufnr)
	local git_status = buffer_state.get_git_status(bufnr)

	-- Priority: highlighted > diagnostics > git > active/pinned > state
	if highlighted then
		if state == "active" then
			return "LualineBufferActiveHighlighted"
		end
		return "LualineBufferHighlighted"
	end

	if max_severity then
		if state == "active" then
			return "LualineBufferActive" .. max_severity:gsub("^%l", string.upper)
		else
			return "LualineBuffer" .. max_severity:gsub("^%l", string.upper)
		end
	end

	if git_status then
		if state == "active" then
			return "LualineBufferActiveGit" .. git_status:gsub("^%l", string.upper)
		else
			return "LualineBufferGit" .. git_status:gsub("^%l", string.upper)
		end
	end

	-- Active buffer always takes precedence for remaining cases
	if state == "active" then
		if pinned then
			return "LualineBufferActivePinned"
		end
		return "lualine_buffer_normal"
	end

	if pinned then
		return "LualineBufferPinned"
	end

	-- Default state-based highlight
	if state == "visible" then
		return "LualineBufferVisible"
	end
	return "lualine_buffer_inactive"
end

return M
