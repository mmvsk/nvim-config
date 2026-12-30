-- Ours, not vendored: upstream only documents this in its README.

---@type vim.lsp.Config
return {
	cmd = { "blood", "lsp" },
	filetypes = { "blood" },
	root_dir = function(bufnr, on_dir)
		-- workspace.blood first, so workspace members attach at the workspace root
		local root = vim.fs.root(bufnr, "workspace.blood")
			or vim.fs.root(bufnr, "package.blood")
			or vim.fs.root(bufnr, ".git")
		if root then
			on_dir(root)
		end
	end,
}
