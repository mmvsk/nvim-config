-- LSP Configuration: native vim.lsp setup (Neovim 0.12) + Mason installer.
-- Per-server configs live in ~/.config/nvim/lsp/<name>.lua (auto-loaded from runtimepath).

local lsp_disabled = vim.env.NVIM_LSP_DISABLE == "1"

if lsp_disabled then
	return {}
end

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

return {
	-- LSP installer (install servers with :Mason)
	{
		"mason-org/mason.nvim",
		build = ":MasonUpdate",
		config = function()
			require("mason").setup()

			-- Capabilities (global, applied to every server via the "*" config).
			local caps = vim.lsp.protocol.make_client_capabilities()
			local ok, blink = pcall(require, "blink.cmp")
			if ok then
				caps = blink.get_lsp_capabilities(caps)
			end
			vim.lsp.config("*", { capabilities = caps })

			vim.diagnostic.config({
				severity_sort = true,
				underline = true,
				update_in_insert = false,
				virtual_text = false,
				virtual_lines = false, -- no auto popups; open manually with gl / <leader>d
				signs = true,
				float = { border = "rounded", source = true },
			})

			-- LSP keybindings (0.12 defaults already provide K, grr, gra, grn, gri, grt, grx)
			vim.api.nvim_create_autocmd("LspAttach", {
				group = vim.api.nvim_create_augroup("UserLspConfig", {}),
				callback = function(ev)
					local opts = { buf = ev.buf, silent = true }

					vim.keymap.set("n", "gd", vim.lsp.buf.definition, vim.tbl_extend("force", opts, { desc = "Go to definition" }))

					vim.keymap.set("n", "gf", goto_file, vim.tbl_extend("force", opts, { desc = "Go to file (LSP-aware)" }))

					vim.keymap.set("n", "gD", vim.lsp.buf.declaration, vim.tbl_extend("force", opts, { desc = "Go to declaration" }))
					vim.keymap.set("n", "<leader>rn", vim.lsp.buf.rename, vim.tbl_extend("force", opts, { desc = "Rename symbol" }))
					vim.keymap.set("n", "<leader>ca", vim.lsp.buf.code_action, vim.tbl_extend("force", opts, { desc = "Code action" }))
				end,
			})

			-- Static server list with executable gate. cmd == nil means "always enable".
			local servers = {
				{ name = "html", cmd = "vscode-html-language-server" },
				{ name = "cssls", cmd = "vscode-css-language-server" },
				{ name = "tailwindcss", cmd = "tailwindcss-language-server" },
				{ name = "lua_ls", cmd = "lua-language-server" },
				{ name = "clangd", cmd = "clangd" },
				{ name = "rust_analyzer", cmd = "rust-analyzer" },
				{ name = "gopls", cmd = "gopls" },
				{ name = "bashls", cmd = "bash-language-server" },
				{ name = "yamlls", cmd = "yaml-language-server" },
				{ name = "taplo", cmd = "taplo" },
				{ name = "zls", cmd = "zls" },
				{ name = "prismals", cmd = "prisma-language-server" },
				{ name = "dockerls", cmd = "docker-langserver" },
				{ name = "jsonls", cmd = "vscode-json-language-server" },
				{ name = "pyright", cmd = "pyright-langserver" },
				{ name = "expert", cmd = "expert" },
			}

			local enabled = {}
			for _, s in ipairs(servers) do
				if s.cmd == nil or vim.fn.executable(s.cmd) == 1 then
					table.insert(enabled, s.name)
				end
			end

			-- TypeScript: one native server (tsc 7+). Enabled unconditionally;
			-- lsp/tsc.lua's root_dir gates per project on a resolvable native
			-- tsc (local node_modules bin, else global on PATH) and declines
			-- cleanly -- warning once per root -- when none exists, so cmd never
			-- starts a broken `--lsp` against TS <= 6 or a missing tsc.
			table.insert(enabled, "tsc")

			-- denols self-gates via root_markers, so it's harmless in npm projects.
			if vim.fn.executable("deno") == 1 then
				table.insert(enabled, "denols")
			end

			vim.lsp.enable(enabled)

			vim.api.nvim_create_user_command("TsInfo", function()
				local global_tsc = require("lsp_tsc").resolve(nil) ~= nil
				vim.notify(
					"Global TypeScript (tsc >= 7): " .. (global_tsc and "yes" or "no")
						.. "\n(a local node_modules tsc is preferred per project, resolved on attach)"
						.. "\ndeno on PATH: " .. tostring(vim.fn.executable("deno") == 1),
					vim.log.levels.INFO
				)
			end, { desc = "Show TypeScript server info" })
		end,
	},
}
