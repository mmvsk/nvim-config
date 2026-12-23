-- Git Plugins: gitsigns, diffview

return {
	-- Show git changes in gutter
	{
		"lewis6991/gitsigns.nvim",
		event = "VeryLazy", -- after first paint; attaches to the buffers already open
		config = function()
			require("gitsigns").setup {
				signs = {
					add          = { text = "│" },
					change       = { text = "│" },
					delete       = { text = "_" },
					topdelete    = { text = "‾" },
					changedelete = { text = "~" },
				},
				on_attach = function(bufnr)
					local map = function(mode, lhs, rhs, desc)
						vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, desc = desc, silent = true })
					end

					map("n", "]g", function() require("gitsigns").nav_hunk("next") end, "Next Git hunk")
					map("n", "[g", function() require("gitsigns").nav_hunk("prev") end, "Prev Git hunk")
					map("n", "<leader>Gb", require("gitsigns").blame_line, "Blame line")
					map("n", "<leader>Gs", require("gitsigns").stage_hunk, "Stage/unstage hunk (toggle)")
					map("n", "<leader>Gr", require("gitsigns").reset_hunk, "Reset hunk")
				end,
			}
		end,
	},

	-- View git diffs
	{
		"sindrets/diffview.nvim",
		cmd = { "DiffviewOpen", "DiffviewClose", "DiffviewFileHistory" },
		keys = {
			{ "<leader>Gd", "<cmd>DiffviewOpen<CR>",        desc = "Diff against HEAD" },
			{ "<leader>Gh", "<cmd>DiffviewFileHistory<CR>", desc = "File history (diffs)" },
		}
	},
}
