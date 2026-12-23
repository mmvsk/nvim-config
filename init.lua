-- ~/.config/nvim/init.lua
-- Entry point — sets leader, loads lazy.nvim, and config modules

vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

-- Leader keys
vim.g.mapleader = ","
vim.g.maplocalleader = "_"

-- Zen mode: enables dimmed inactive windows and cleaner UI
-- Set to true to enable, false to disable
vim.g.zen_mode = true

-- File tree window picker: enables A/B/C/... window selector when opening files
-- Set to true for keyboard-only workflow (shows A/B/C prompt)
-- Set to false for mouse workflow (opens in last active window)
vim.g.tree_window_picker = false

-- Environment detection
vim.g.is_root = vim.env.USER == "root" or vim.env.SUDO_USER ~= nil

-- File handling: persistent undo only, and nothing at all for root
vim.opt.swapfile = false
vim.opt.writebackup = false
vim.opt.undofile = not vim.g.is_root
vim.opt.undodir = vim.fn.stdpath("data") .. "/undo"
if vim.g.is_root then
	vim.opt.shadafile = "NONE" -- Don't save command history
end

-- Shell
vim.opt.shell = "/bin/bash"

-- Performance
vim.opt.ttimeoutlen = 0
vim.opt.timeoutlen = 500  -- Wait time for key sequence completion
vim.opt.synmaxcol = 300  -- Don't syntax highlight super long lines
vim.opt.redrawtime = 1500  -- Time in ms for redrawing the screen

-- UI
vim.opt.mouse = "a"
vim.opt.termguicolors = true -- not left to detection, which fails over some SSH/tmux hops
vim.opt.background = "dark" -- pinned: the default follows the terminal's colours
vim.opt.number = true
vim.opt.scrolloff = 4
vim.opt.sidescrolloff = 4
vim.opt.signcolumn = "yes"
vim.opt.list = true
vim.opt.listchars = {
	tab = "┊ ",
	trail = "⋅",
	extends = "▸",
	precedes = "◂",
}

-- Zen mode: hide window separators and tildes
if vim.g.zen_mode then
	vim.opt.fillchars = {
		vert = " ",
		vertleft = " ",
		vertright = " ",
		horiz = " ",
		horizup = " ",
		horizdown = " ",
		verthoriz = " ",
		eob = " ",
	}
end

vim.opt.splitbelow = true
vim.opt.splitright = true
vim.opt.shortmess:append("cI") -- I = suppress intro msg
vim.opt.wildignore = { "**/node_modules/**", "**/.git/**" }
vim.opt.laststatus = 3 -- one for all splits, as lualine sets it; the built-in line shows without lualine

-- Search
vim.opt.hlsearch = false
vim.opt.wrap = false
vim.opt.wrapscan = false

-- Indentation
vim.opt.tabstop = 2
vim.opt.shiftwidth = 0
vim.opt.copyindent = true
vim.opt.smartindent = true
vim.opt.preserveindent = true
vim.opt.shiftround = true

-- Markdown code block indent: use tabs in fenced code blocks, spaces elsewhere
vim.g.markdown_code_block_indent = true
require("user.markdown")

-- Completion
vim.opt.completeopt = { "menuone", "noselect", "noinsert" }

require("user.clipboard")

-- Restore last cursor position
vim.api.nvim_create_autocmd("BufReadPost", {
	group = vim.api.nvim_create_augroup("RestoreCursor", { clear = true }),
	callback = function()
		local pos = vim.fn.line([['"]])
		if pos > 1 and pos <= vim.fn.line("$") then
			vim.cmd("normal! g'\"")
		end
	end
})

-- Default empty buffers to markdown (for quick notes)
local scratch_markdown = vim.api.nvim_create_augroup("ScratchMarkdown", { clear = true })
vim.api.nvim_create_autocmd("BufEnter", {
	group = scratch_markdown,
	callback = function()
		if vim.fn.bufname() == "" and vim.bo.filetype == "" and vim.bo.buftype == "" then
			vim.b.auto_markdown = true
			vim.bo.filetype = "markdown"
		end
	end
})

-- Re-detect filetype when saving a previously unnamed markdown buffer
-- (e.g. empty scratch → save as .txt → should become text, not stay markdown)
vim.api.nvim_create_autocmd("BufWritePost", {
	group = scratch_markdown,
	callback = function()
		if vim.b.auto_markdown then
			vim.b.auto_markdown = nil
			local detected = vim.filetype.match({ buf = 0, filename = vim.api.nvim_buf_get_name(0) })
			if detected and detected ~= "" then
				vim.bo.filetype = detected
			end
		end
	end
})

-- Disable Insert key (use i/a/o and r/R instead)
vim.keymap.set({ 'n', 'i', 'v', 'c', 'o', 't' }, '<Insert>', '<Nop>')

-- Make j/k and arrows move by display lines (wrapped) unless a count is given
vim.keymap.set('n', 'j',  [[v:count == 0 ? 'gj' : 'j']], { expr = true, silent = true })
vim.keymap.set('n', 'k',  [[v:count == 0 ? 'gk' : 'k']], { expr = true, silent = true })
vim.keymap.set('n', '<Down>', [[v:count == 0 ? 'gj' : 'j']], { expr = true, silent = true })
vim.keymap.set('n', '<Up>',   [[v:count == 0 ? 'gk' : 'k']], { expr = true, silent = true })

-- Same in visual mode (x, not v: v would also hit Select mode, e.g. inside snippets)
vim.keymap.set('x', 'j',  [[v:count == 0 ? 'gj' : 'j']], { expr = true, silent = true })
vim.keymap.set('x', 'k',  [[v:count == 0 ? 'gk' : 'k']], { expr = true, silent = true })
vim.keymap.set('x', '<Down>', [[v:count == 0 ? 'gj' : 'j']], { expr = true, silent = true })
vim.keymap.set('x', '<Up>',   [[v:count == 0 ? 'gk' : 'k']], { expr = true, silent = true })

vim.o.updatetime = 300 -- CursorHold, for user.markdown

-- Bun shebang → typescript
vim.filetype.add({
	pattern = {
		[".*"] = {
			priority = -math.huge,
			function(_, bufnr)
				local line = vim.api.nvim_buf_get_lines(bufnr, 0, 1, false)[1] or ""
				if line:find("^#!/usr/bin/env bun") then
					return "typescript"
				end
			end,
		},
	},
})

-- rename tabs
vim.o.tabline = "%!v:lua.require'user.tabnames'.tabline()"
vim.api.nvim_create_user_command("TabRename", function(opts)
	require("user.tabnames").set(opts.args)
end, { nargs = 1 })
vim.api.nvim_create_user_command("TN", function(opts)
	require("user.tabnames").set(opts.args)
end, { nargs = 1 })

-- Keymaps
local map = vim.keymap.set
map("n", "<leader>w", ":w<CR>", { silent = true })
map("n", "<leader>q", ":q<CR>", { silent = true })
map("n", "<leader>Q", ":qa<CR>", { silent = true })
map("n", "<leader>-", "<C-w>s")
map("n", "<leader>\\", "<C-w>v")
map("n", "<C-s>", ":w<CR>", { silent = true })
map("i", "<C-s>", "<Cmd>w<CR>")
map("n", "<leader><space>", ":nohlsearch<CR>", { silent = true })

-- Navigation & splits
map("n", "<C-j>", "<C-W>j")
map("n", "<C-k>", "<C-W>k")
map("n", "<C-h>", "<C-W>h")
map("n", "<C-l>", "<C-W>l")

-- Tabs
map("n", "<leader>t", ":tabnew<CR>", { silent = true })
map("n", "<leader>T", ":tabclose<CR>", { silent = true })

-- Buffers
map("n", "<M-k>", ":bprevious<CR>", { silent = true })
map("n", "<M-j>", ":bnext<CR>", { silent = true })
map("n", "<F6>", ":b#<CR>", { silent = true })

-- Horizontal scrolling with Alt + MouseScroll
map("n", "<A-ScrollWheelUp>", "5zh", { silent = true })
map("n", "<A-ScrollWheelDown>", "5zl", { silent = true })
map("i", "<A-ScrollWheelUp>", "<C-o>5zh", { silent = true })
map("i", "<A-ScrollWheelDown>", "<C-o>5zl", { silent = true })

-- indent selected keep selected
map("x", "<", "<gv")
map("x", ">", ">gv")

-- Comment line/selection (uses native gc/gcc)
map("n", "<leader>c", "gcc", { remap = true, silent = true, desc = "Comment line" })
map("x", "<leader>c", "gc", { remap = true, silent = true, desc = "Comment selection" })

-- Wrap current line at 80 chars at the last space (useful for markdown paragraphs)
map("n", "<F1>", "081l?\\s\\+<CR>cw<CR><esc>", { silent = true })
map("n", "<F2>", ":set wrap!<CR>:set linebreak!<CR>", { silent = true })

-- yank full buf
map("n", "<leader>y", ":%y+<CR>", { silent = true, desc = "Yank entire buffer" })

vim.opt.isfname:remove("=") -- so paths complete in VAR=/path
-- Built-in completion: paths after a slash, keywords after a word character
map("i", "<Tab>", function()
	if vim.fn.pumvisible() == 1 then
		return "<C-n>"
	end

	local before = vim.api.nvim_get_current_line():sub(1, vim.api.nvim_win_get_cursor(0)[2])
	if before:match("[%w._~-]*/%S*$") then
		return "<C-x><C-f>"
	end
	return before:match("[%w_]$") and "<C-n>" or "<Tab>"
end, { expr = true, desc = "Complete or tab" })
map("i", "<S-Tab>", function()
	return vim.fn.pumvisible() == 1 and "<C-p>" or "<S-Tab>"
end, { expr = true, desc = "Previous completion" })

-- Highlight with the parsers Neovim bundles (lua, help and query start on their
-- own); anything else uses regex syntax. Registered before the syntax autocmds,
-- so these skip the legacy syntax files.
vim.api.nvim_create_autocmd("FileType", {
	group = vim.api.nvim_create_augroup("TreesitterStart", { clear = true }),
	pattern = { "markdown", "c", "vim" },
	callback = function(args)
		pcall(vim.treesitter.start, args.buf)
	end,
})

-- Filetypes that 0.10 ships without a commentstring, which gc needs
vim.api.nvim_create_autocmd("FileType", {
	group = vim.api.nvim_create_augroup("HashComments", { clear = true }),
	pattern = {
		"sshdconfig", "haproxy", "caddy", "logrotate", "resolv", "iptables", "samba",
		"exports", "pfmain", "dnsmasq", "inittab", "pamenv", "squid", "ldapconf", "privoxy",
	},
	callback = function()
		vim.bo.commentstring = "# %s"
	end,
})

require("user.image")

-- Plugins are only ever installed by :LiteInstall. A plain start skips whatever
-- is missing and leaves the lockfile alone.
vim.api.nvim_create_user_command("LiteInstall", function()
	local command = { vim.v.progpath, "-l", vim.fn.stdpath("config") .. "/install.lua" }
	vim.cmd("botright split | terminal " .. table.concat(vim.tbl_map(vim.fn.shellescape, command), " "))
	vim.cmd("normal! G") -- follow the output
	vim.cmd.wincmd("p")
end, { desc = "Install plugins at their locked versions" })

local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
local has_lazy = vim.uv.fs_stat(lazypath .. "/lua/lazy/init.lua") ~= nil
local missing = not has_lazy
if has_lazy then
	vim.opt.rtp:prepend(lazypath)
	require("lazy").setup("plugins", {
		defaults = {
			cond = function(plugin)
				local installed = vim.uv.fs_stat(plugin.dir) ~= nil and vim.uv.fs_stat(plugin.dir .. ".cloning") == nil
				missing = missing or not installed
				return installed
			end,
		},
		install = { missing = false },
		rocks = { enabled = false },
		performance = { rtp = { paths = { "/usr/lib/nvim" } } }, -- Debian's bundled parsers
	})
end

-- A first start with nothing to edit runs :LiteInstall; when there is something to
-- edit, only mention it. Hooked on UIEnter, which headless runs never reach.
if missing then
	local group = vim.api.nvim_create_augroup("MissingPlugins", { clear = true })
	local editing = vim.fn.argc() > 0
	vim.api.nvim_create_autocmd("StdinReadPre", {
		group = group,
		callback = function()
			editing = true
		end,
	})
	vim.api.nvim_create_autocmd("UIEnter", {
		group = group,
		once = true,
		callback = vim.schedule_wrap(function()
			if has_lazy or editing or vim.fn.bufname() ~= "" then
				vim.notify("Plugins not installed, run :LiteInstall")
			else
				vim.cmd.LiteInstall()
			end
		end),
	})
end
