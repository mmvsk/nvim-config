-- Installs the plugins at the commits in lazy-lock.json, or moves them there.
-- Run by :LiteInstall and the first start, or from a shell: nvim -l ~/.config/nvim/install.lua

local config = vim.fn.stdpath("config")
local lockfile = config .. "/lazy-lock.json"
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"

local function git(...)
	local result = vim.system({ "git", ... }, { text = true }):wait()
	if result.code ~= 0 then
		io.stderr:write(result.stderr, "\nPlugins not installed. Run :LiteInstall to try again.\n")
		os.exit(1)
	end
end

if not vim.uv.fs_stat(lazypath .. "/lua/lazy/init.lua") then
	local lock = vim.json.decode(vim.fn.readblob(lockfile))
	print("Cloning lazy.nvim...")
	vim.fn.delete(lazypath, "rf") -- a clone that got killed; git refuses a non-empty directory
	git("clone", "--filter=blob:none", "--no-checkout", "https://github.com/folke/lazy.nvim.git", lazypath)
	git("-C", lazypath, "checkout", "--quiet", lock["lazy.nvim"].commit)
end

-- lazy rewrites its lockfile from what got installed, so a failed run would drop
-- entries: let it work on a copy
local lock_copy = vim.fn.tempname()
assert(vim.uv.fs_copyfile(lockfile, lock_copy))

vim.go.loadplugins = true -- off under -l, and lazy does nothing without it
vim.opt.rtp:prepend(config)
vim.opt.rtp:prepend(lazypath)
require("lazy").setup("plugins", { lockfile = lock_copy, rocks = { enabled = false } })
require("lazy").restore({ wait = true, show = false })

local missing = vim.tbl_filter(function(plugin)
	return not plugin._.installed
end, require("lazy").plugins())
print(#missing == 0 and "\nPlugins installed. Restart Neovim." or ("\n%d plugins failed to install. Run :LiteInstall to try again."):format(#missing))
vim.cmd((#missing == 0 and 0 or 1) .. "cquit")
