-- Native LSP setup (Neovim 0.12): diagnostics, keymaps and which servers run.
-- Server configs come from nvim-lspconfig; after/lsp/<name>.lua overrides them
-- (after/, since rtp order decides and plugins come after this config dir).
-- Loaded after lazy, so Mason's bin dir is on PATH and blink has set the
-- capabilities.

vim.diagnostic.config({
	severity_sort = true,
	underline = true,
	update_in_insert = false,
	virtual_text = false,
	virtual_lines = false, -- no auto popups; open manually with gl
	signs = true,
	float = { border = "rounded", source = true },
})

local function builtin_gf()
	if not pcall(vim.cmd.normal, { "gf", bang = true }) then
		vim.notify("No file found under cursor", vim.log.levels.WARN)
	end
end

-- gf jumps to the LSP definition (so import specifiers resolve the way the
-- server does), else falls back to builtin gf. Takes the first location any
-- server returns: a Location, Location[] or LocationLink[].
local function goto_file()
	local method = "textDocument/definition"
	if #vim.lsp.get_clients({ bufnr = 0, method = method }) == 0 then
		return builtin_gf()
	end

	vim.lsp.buf_request_all(0, method, function(client)
		return vim.lsp.util.make_position_params(0, client.offset_encoding)
	end, function(results)
		for client_id, response in pairs(results) do
			local location = response.result
			if vim.islist(location) then
				location = location[1]
			end

			if location then
				local client = assert(vim.lsp.get_client_by_id(client_id))
				vim.lsp.util.show_document(location, client.offset_encoding, { focus = true })
				return
			end
		end

		builtin_gf()
	end)
end

-- LSP keybindings (0.12 defaults already provide K, grr, gra, grn, gri, grt, grx)
vim.api.nvim_create_autocmd("LspAttach", {
	group = vim.api.nvim_create_augroup("UserLspConfig", { clear = true }),
	callback = function(ev)
		local opts = { buf = ev.buf, silent = true }

		vim.keymap.set("n", "gd", vim.lsp.buf.definition, vim.tbl_extend("force", opts, { desc = "Go to definition" }))
		vim.keymap.set("n", "gf", goto_file, vim.tbl_extend("force", opts, { desc = "Go to file (LSP-aware)" }))
		vim.keymap.set("n", "gD", vim.lsp.buf.declaration, vim.tbl_extend("force", opts, { desc = "Go to declaration" }))
		vim.keymap.set("n", "<leader>rn", vim.lsp.buf.rename, vim.tbl_extend("force", opts, { desc = "Rename symbol" }))
		vim.keymap.set("n", "<leader>ca", vim.lsp.buf.code_action, vim.tbl_extend("force", opts, { desc = "Code action" }))
	end,
})

local servers = {
	"html", "cssls", "tailwindcss", "lua_ls", "clangd", "rust_analyzer", "gopls",
	"bashls", "yamlls", "taplo", "zls", "prismals", "dockerls", "jsonls",
	"pyright", "expert",
	-- Self-gates via root_markers, so it's harmless in npm projects
	"denols",
	-- One native server (tsc 7+), always enabled: root_dir gates per project on
	-- a resolvable native tsc (local node_modules bin, else global on PATH) and
	-- declines cleanly -- warning once per root -- when none exists, so cmd
	-- never starts a broken `--lsp` against TS <= 6.
	"tsc",
}

-- A function cmd can't be inspected (these prefer a project-local install),
-- so those servers name the binary that gates them
local function_cmd_binaries = {
	html = "vscode-html-language-server",
	cssls = "vscode-css-language-server",
	jsonls = "vscode-json-language-server",
	tailwindcss = "tailwindcss-language-server",
	yamlls = "yaml-language-server",
}

-- Only enable servers whose binary is installed
vim.lsp.enable(vim.tbl_filter(function(name)
	local cmd = vim.lsp.config[name].cmd
	local binary = type(cmd) == "table" and cmd[1] or function_cmd_binaries[name]
	return not binary or vim.fn.executable(binary) == 1
end, servers))

vim.api.nvim_create_user_command("TsInfo", function()
	local global_tsc = require("lsp_tsc").resolve(nil) ~= nil
	vim.notify(
		"Global TypeScript (tsc >= 7): " .. (global_tsc and "yes" or "no")
			.. "\n(a local node_modules tsc is preferred per project, resolved on attach)"
			.. "\ndeno on PATH: " .. tostring(vim.fn.executable("deno") == 1),
		vim.log.levels.INFO
	)
end, { desc = "Show TypeScript server info" })
