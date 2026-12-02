local M = {}

function M.error_component()
	local error_buffers_cache = {}

	local function update_error_cache(bufnr)
		local bufname = vim.fn.bufname(bufnr):match("^.+/(.+)$") or vim.fn.bufname(bufnr)
		if bufname == "" or bufname:find("Scratch") then
			return
		end

		local diagnostics = vim.diagnostic.get(bufnr, { severity = vim.diagnostic.severity.ERROR })

		if #diagnostics > 0 then
			local error_lines = {}
			for _, diag in ipairs(diagnostics) do
				table.insert(error_lines, diag.lnum + 1)
			end
			error_buffers_cache[bufnr] = error_lines
		else
			error_buffers_cache[bufnr] = nil
		end
	end

	local augroup = vim.api.nvim_create_augroup("LualineErrorCheck", { clear = true })

	vim.api.nvim_create_autocmd("BufWritePost", {
		callback = function()
			for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
				if vim.api.nvim_buf_is_loaded(bufnr) then
					update_error_cache(bufnr)
				end
			end
		end,
		group = augroup,
	})

	vim.api.nvim_create_autocmd("BufEnter", {
		callback = function(args)
			if vim.api.nvim_buf_is_loaded(args.buf) then
				update_error_cache(args.buf)
			end
		end,
		group = augroup,
	})

	vim.api.nvim_create_autocmd("BufDelete", {
		callback = function(args)
			error_buffers_cache[args.buf] = nil
		end,
		group = augroup,
	})

	vim.api.nvim_create_autocmd("LspAttach", {
		callback = function(args)
			update_error_cache(args.buf)
		end,
		group = augroup,
	})

	return function()
		local error_list = {}
		for bufnr, lines in pairs(error_buffers_cache) do
			-- Only show errors for valid, loaded buffers
			if vim.api.nvim_buf_is_valid(bufnr) and vim.api.nvim_buf_is_loaded(bufnr) then
				local display_lines = #lines > 1 and lines[1] .. "+" or table.concat(lines, ",")
				local entry = "%#QuickFixLine#"
					.. bufnr
					.. "%*"
					.. "%#MiniFilesFile#"
					.. ":"
					.. "%*"
					.. "%#lualine_error#"
					.. display_lines
					.. "%*"
				table.insert(error_list, entry)
			else
				-- Clean up invalid buffers from cache
				error_buffers_cache[bufnr] = nil
			end
		end

		if #error_list > 0 then
			return table.concat(error_list, ", ")
		else
			return ""
		end
	end
end

return M
