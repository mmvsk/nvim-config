-- Editor Plugins: autopairs, surround, alignment, marks, markdown checkboxes

return {
	-- Autopairs (auto-close brackets, quotes, etc.)
	{
		"windwp/nvim-autopairs",
		event = "InsertEnter",
		config = function()
			local npairs = require("nvim-autopairs")
			local Rule = require("nvim-autopairs.rule")

			npairs.setup {
				check_ts = false,
				enable_check_bracket_line = false, -- don't check brackets on current line
			}

			-- Add space between brackets for specific pairs
			npairs.add_rules({
				Rule(' ', ' ')
						:with_pair(function(opts)
							local pair = opts.line:sub(opts.col - 1, opts.col)
							return vim.tbl_contains({ '()', '[]', '{}' }, pair)
						end),
			})
		end,
	},

	-- Surround (yank, change, delete surrounding quotes/brackets)
	{
		"kylechui/nvim-surround",
		event = "VeryLazy",
		config = true,
	},

	-- :%S for smart case-preserving substitution
	{ "tpope/vim-abolish", cmd = { "S", "Subvert", "Abolish" } },

	-- Alignment (ga in visual mode)
	{
		"junegunn/vim-easy-align",
		keys = {
			{ "ga", "<Plug>(EasyAlign)", mode = { "n", "x" } },
		},
	},

	-- Show marks in gutter
	{
		"chentoast/marks.nvim",
		event = "VeryLazy",
		config = function()
			require("marks").setup {
				default_mappings = true, -- enable 'dm', 'm<space>', etc.
			}
		end,
	},

	-- Markdown checkboxes. Loaded eagerly: an ft trigger would make lazy re-fire
	-- FileType for the startup scratch buffer
	{
		"mmvsk/markdown-checkbox.nvim",
		lazy = false,
		config = function()
			require("markdown-checkbox").setup({
				keymap = "<Space>" -- default
			})
		end
	},
}
