-- UI Plugins: file tree, statusline, themes, notifications
-- Skip on servers or when vim.g.minimal_mode is set

if vim.g.minimal_mode then
	return {}
end

return {
	-- File tree (NERDTree replacement)
	{
		"nvim-tree/nvim-tree.lua",
		cmd = { "NvimTreeToggle", "NvimTreeFocus", "NvimTreeOpen" },
		keys = { { "<F4>", "<cmd>NvimTreeToggle<CR>", desc = "Toggle file tree" } },
		dependencies = { "nvim-tree/nvim-web-devicons" },
		config = function()
			local use_window_picker = vim.g.tree_window_picker == true
			local last_active_window = {} -- per-tabpage: tabpage_id -> win_id

			-- Only track last active window if NOT using window picker
			if not use_window_picker then
				vim.api.nvim_create_autocmd("WinLeave", {
					group = vim.api.nvim_create_augroup("NvimTreeLastWindow", { clear = true }),
					callback = function()
						local ft = vim.bo.filetype
						if ft ~= "NvimTree" then
							local tab = vim.api.nvim_get_current_tabpage()
							last_active_window[tab] = vim.api.nvim_get_current_win()
						end
					end,
				})
			end

			require("nvim-tree").setup {
				disable_netrw = true,
				hijack_netrw = true,
				respect_buf_cwd = true,
				sync_root_with_cwd = true,
				view = {
					width = 30,
					side = "left",
					signcolumn = "yes",
					number = false,
					relativenumber = false,
				},
				actions = {
					open_file = {
						window_picker = {
							enable = use_window_picker, -- Configurable via vim.g.tree_window_picker
						},
					},
				},
				renderer = {
					group_empty = true,
					indent_markers = {
						enable = true,
					},
					icons = {
						show = {
							file = false,
							folder = false,
							folder_arrow = true,
							git = true,
						},
					},
				},
				filters = {
					dotfiles = false,
					custom = {
						"^.git$",   -- hide the `.git` directory
						"^node_modules$", -- hide `node_modules`
					},
				},
				sort = {
					sorter = "case_sensitive"
				},
				git = {
					enable = true,
					ignore = false,
				},
				on_attach = function(bufnr)
					local api = require("nvim-tree.api")
					local opts = { buf = bufnr, noremap = true, silent = true }

					-- Defaults first; the maps below override some of them
					api.map.on_attach.default(bufnr)

					-- The picker (A/B/C prompt) works with the default open maps; without it,
					-- open in the last active window instead
					if not use_window_picker then
						-- Custom function to open file in last active window
						local function open_in_last_active()
							local node = api.tree.get_node_under_cursor()
							if node and node.type == "file" then
								local tab = vim.api.nvim_get_current_tabpage()
								local last_win = last_active_window[tab]
								-- If we have a tracked last active window and it's valid
								if last_win and vim.api.nvim_win_is_valid(last_win) then
									vim.api.nvim_set_current_win(last_win)
									vim.cmd.edit(node.absolute_path)
								else
									-- Fallback: find first non-nvim-tree window in current tab
									for _, win in ipairs(vim.api.nvim_tabpage_list_wins(tab)) do
										local win_buf = vim.api.nvim_win_get_buf(win)
										local win_ft = vim.bo[win_buf].filetype
										if win_ft ~= "NvimTree" then
											vim.api.nvim_set_current_win(win)
											vim.cmd.edit(node.absolute_path)
											last_active_window[tab] = win
											return
										end
									end
									-- If no other window in this tab, just open normally
									api.node.open.edit()
								end
							elseif node and node.type == "directory" then
								-- For directories, just toggle them
								api.node.open.edit()
							end
						end

						-- Key mappings using custom open function
						vim.keymap.set("n", "o", open_in_last_active, opts)
						vim.keymap.set("n", "<2-LeftMouse>", open_in_last_active, opts)
					end

					-- Common mappings regardless of window picker setting
					vim.keymap.set("n", "C", api.tree.change_root_to_node, opts)
					vim.keymap.set("n", "u", api.tree.change_root_to_parent, opts)
					vim.keymap.set("n", "<2-RightMouse>", api.tree.change_root_to_node, opts)
				end,
			}
		end,
	},

	-- Statusline
	{
		"nvim-lualine/lualine.nvim",
		event = "BufReadPost",  -- Load after first buffer is read, not on VeryLazy
		dependencies = { "nvim-tree/nvim-web-devicons" },
		config = function()
			require("lualine").setup({
				options = {
					theme = "onedark",
					icons_enabled = true,
					globalstatus = true,
					disabled_filetypes = {
						statusline = {
							"NvimTree",
							"neo-tree",
						},
					},
				},
			})
		end
	},

	-- Theme
	{
		"navarasu/onedark.nvim",
		lazy = false,
		priority = 1000,
		config = function()
			require("onedark").setup {
				style = "dark",
				transparent = true,
				lualine = { transparent = true },
			}

			require("onedark").load()

			-- Zen mode: cleaner UI. Transparent mode already clears Normal, NvimTree and
			-- WinSeparator backgrounds; only override what it leaves opaque or loud.
			if vim.g.zen_mode then
				-- A background is the only way to draw colorcolumn; keep it fainter than CursorLine
				vim.api.nvim_set_hl(0, "ColorColumn", { bg = "#2c313a" })

				-- Tabline: no bar, tabs told apart by text alone
				vim.api.nvim_set_hl(0, "TabLineFill", {})
				vim.api.nvim_set_hl(0, "TabLine", { fg = "#5c6370" })
				vim.api.nvim_set_hl(0, "TabLineSel", { fg = "#abb2bf", bold = true })

				-- Status lines: no bar either, separator_hover draws them as separators. Only
				-- bg goes: if both groups matched, Neovim would fill the current one with "^"
				for _, group in ipairs({ "StatusLine", "StatusLineNC" }) do
					vim.api.nvim_set_hl(0, group, { fg = vim.api.nvim_get_hl(0, { name = group }).fg })
				end

				-- onedark hides the tree's separator; zen draws it like every other one
				vim.api.nvim_set_hl(0, "NvimTreeWinSeparator", { link = "WinSeparator" })
			end
		end,
	},

	-- Zen mode: dim inactive windows by fading their text (backgrounds stay transparent)
	{
		"TaDaa/vimade",
		cond = vim.g.zen_mode == true,
		event = "VeryLazy",
		opts = {
			ncmode = "windows",
			fadelevel = 0.7,
			basebg = "#282c34", -- onedark bg0: what fades blend towards when Normal has no bg
		},
	},

	-- QoL: notifier, picker, and on-demand utilities (snacks)
	{
		"folke/snacks.nvim",
		priority = 1000,
		lazy = false,
		opts = {
			notifier = { enabled = true },
			picker = { enabled = true },
			bigfile = { enabled = true },
			quickfile = { enabled = true },
			words = { enabled = true },
			input = { enabled = true },
		},
		keys = {
			{ "<leader>ff", function() Snacks.picker.files() end, desc = "Find files" },
			{ "<leader>fg", function() Snacks.picker.grep() end, desc = "Live grep" },
			{ "<leader>fb", function() Snacks.picker.buffers() end, desc = "Buffers" },
			{ "<leader>fr", function() Snacks.picker.recent() end, desc = "Recent files" },
			{ "<leader>fh", function() Snacks.picker.help() end, desc = "Help tags" },
			{ "<leader>rf", function() Snacks.rename.rename_file() end, desc = "Rename file (LSP-aware)" },
			{ "<leader>bd", function() Snacks.bufdelete() end, desc = "Delete buffer (keep layout)" },
		},
		config = function(_, opts)
			require("snacks").setup(opts)
			-- snacks now owns vim.notify; re-apply SIXEL filter (terminal lacks sixel over SSH)
			local snotify = vim.notify
			vim.notify = function(msg, level, o)
				if type(msg) == "string" and msg:match("SIXEL") then return end
				snotify(msg, level, o)
			end
		end,
	},

	-- Color highlighter (CSS/SCSS/SASS only)
	{
		"NvChad/nvim-colorizer.lua",
		ft = { "css", "scss", "sass" },
		config = function()
			require("colorizer").setup({
				filetypes = { "css", "scss", "sass" },
				options = {
					parsers = {
						css = true,
						tailwind = { enable = true },
					},
				},
			})
		end,
	},

}
