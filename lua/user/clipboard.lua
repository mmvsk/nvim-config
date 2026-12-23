-- System clipboard provider, chosen by what this process can actually reach.
-- Neovim only checks that $WAYLAND_DISPLAY / $DISPLAY are set, but after sudo/su
-- or in a shell outliving its session they point to a display that refuses us.
-- Without a reachable display, tmux or OSC 52 lets the terminal set the clipboard.

local function wayland_reachable()
	local display = vim.env.WAYLAND_DISPLAY or ""
	if display == "" then
		return false
	end

	local socket = display:sub(1, 1) == "/" and display
		or vim.fs.joinpath(vim.env.XDG_RUNTIME_DIR or "", display)
	return vim.uv.fs_access(socket, "W") == true
end

local function x11_reachable()
	local display = vim.env.DISPLAY or ""
	if display == "" then
		return false
	end

	-- Forwarded displays (ssh -X: "localhost:10.0") have no local socket
	local number = display:match("^:(%d+)")
	local cookie = vim.env.XAUTHORITY or vim.fn.expand("~/.Xauthority")
	return (not number or vim.uv.fs_access(("/tmp/.X11-unix/X%s"):format(number), "W") == true)
		and vim.fn.filereadable(cookie) == 1
end

-- Most terminals refuse or prompt on clipboard reads, so paste returns what was
-- last copied here. Text from other apps comes in through the terminal's paste.
local function osc52_register(name)
	local send = require("vim.ui.clipboard.osc52").copy(name)
	local copied

	local function copy(lines, regtype)
		copied = { lines, regtype }
		send(lines)
	end

	local function paste()
		return copied or { vim.fn.getreg("", 1, true), vim.fn.getregtype("") }
	end

	return copy, paste
end

local function osc52_provider()
	local copy_plus, paste_plus = osc52_register("+")
	local copy_star, paste_star = osc52_register("*")

	return {
		name = "OSC 52",
		copy = { ["+"] = copy_plus, ["*"] = copy_star },
		paste = { ["+"] = paste_plus, ["*"] = paste_star },
	}
end

local function tmux_provider()
	local copy = { "tmux", "load-buffer", "-w", "-" } -- -w passes it on to the terminal
	local paste = { "tmux", "save-buffer", "-" }

	return {
		name = "tmux",
		copy = { ["+"] = copy, ["*"] = copy },
		paste = { ["+"] = paste, ["*"] = paste },
	}
end

-- Neovim's own detection is right when the first display it looks at is
-- reachable. 0.10 can't be told a tool by name, so leave g:clipboard unset then.
local function detection_works()
	if (vim.env.WAYLAND_DISPLAY or "") ~= "" and vim.fn.executable("wl-copy") == 1 then
		return wayland_reachable()
	end
	return x11_reachable() and (vim.fn.executable("xsel") == 1 or vim.fn.executable("xclip") == 1)
end

if not detection_works() then
	-- tmux ignores OSC 52 from applications by default, so go through tmux itself
	vim.g.clipboard = (vim.env.TMUX or "") ~= "" and tmux_provider() or osc52_provider()
end
vim.opt.clipboard = "unnamedplus"
