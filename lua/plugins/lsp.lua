-- LSP plugins: nvim-lspconfig supplies server configs (lsp/<name>.lua, data
-- only); the servers themselves come from the system. The native vim.lsp setup itself lives in
-- lua/user/lsp.lua, loaded from init.lua once plugins are in place.

return {
	{ "neovim/nvim-lspconfig" },

	-- lua_ls types for the Neovim API (vim.*) and Snacks when editing Lua
	{
		"folke/lazydev.nvim",
		ft = "lua",
		opts = {
			library = {
				{ path = "${3rd}/luv/library", words = { "vim%.uv" } },
				{ path = "snacks.nvim", words = { "Snacks" } },
			},
		},
	},
}
