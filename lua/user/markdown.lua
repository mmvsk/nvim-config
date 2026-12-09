-- Markdown code block indent: use tabs in fenced code blocks, spaces elsewhere
-- Controlled by vim.g.markdown_code_block_indent (set in init.lua)
-- vim.b.md_in_code_block caches which settings are applied, so they're only
-- rewritten when the cursor crosses a fence

local function in_code_block()
	local ok, parser = pcall(vim.treesitter.get_parser, 0)
	if not ok or not parser then return false end
	local ok2, node = pcall(vim.treesitter.get_node)
	if not ok2 or not node then return false end
	while node do
		local t = node:type()
		if t == "fenced_code_block" or t == "code_fence_content" then
			return true
		end
		node = node:parent()
	end
	return false
end

local function update_md_indent()
	if not vim.g.markdown_code_block_indent then return end

	local is_code = in_code_block()
	if is_code == vim.b.md_in_code_block then return end
	vim.b.md_in_code_block = is_code

	if is_code then
		vim.opt_local.expandtab = false
		vim.opt_local.tabstop = 2
		vim.opt_local.shiftwidth = 2
		vim.opt_local.softtabstop = 2
	else
		vim.opt_local.expandtab = true
		vim.opt_local.tabstop = 4
		vim.opt_local.shiftwidth = 4
		vim.opt_local.softtabstop = 4
	end
end

local group = vim.api.nvim_create_augroup("MarkdownIndent", { clear = true })

vim.api.nvim_create_autocmd("FileType", {
	group = group,
	pattern = "markdown",
	callback = function()
		vim.b.md_in_code_block = false
		vim.opt_local.tabstop = 4
		vim.opt_local.shiftwidth = 4
		vim.opt_local.softtabstop = 4
		vim.opt_local.expandtab = true
		vim.opt_local.autoindent = true
		vim.opt_local.smartindent = false
		vim.opt_local.indentexpr = ""
		vim.opt_local.copyindent = true
	end,
})

-- The settings matter when typing starts, so InsertEnter (not InsertLeave, which
-- only reflects where typing stopped); CursorHold keeps >> and << in step
vim.api.nvim_create_autocmd({ "CursorHold", "InsertEnter" }, {
	group = group,
	callback = function()
		if vim.bo.filetype ~= "markdown" then return end
		update_md_indent()
	end,
})
