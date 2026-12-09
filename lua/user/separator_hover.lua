-- Zen mode separators: blank, but drawn while the mouse hovers one, so there's
-- still a cue for where to drag when resizing

local M = {}

-- Junctions too: a blank junction would leave gaps where lines meet
M.blank = {
	vert = " ",
	vertleft = " ",
	vertright = " ",
	horiz = " ",
	horizup = " ",
	horizdown = " ",
	verthoriz = " ",
	eob = " ",
}

M.lines = {
	vert = "│",
	vertleft = "┤",
	vertright = "├",
	horiz = "─",
	horizup = "┴",
	horizdown = "┬",
	verthoriz = "┼",
	eob = " ",
}

local mouse_move = vim.keycode("<MouseMove>")
local revealed = false

-- The column right of a window is its separator and the row below is its
-- status line or separator; getmousepos() reports those as width+1 / height+1
local function on_separator()
	local pos = vim.fn.getmousepos()
	local win = pos.winid
	if win == 0 then
		return false
	end

	local on_edge = pos.wincol == vim.api.nvim_win_get_width(win) + 1
		or pos.winrow == vim.api.nvim_win_get_height(win) + 1
	-- A float's border sits at the same offsets but can't be dragged
	return on_edge and vim.api.nvim_win_get_config(win).relative == ""
end

-- Only <MouseMove> decides: a drag arrives as <LeftDrag>, whose position lags
-- the moving separator, so reacting to it would hide the lines mid-drag
local function on_key(key)
	if key ~= mouse_move then
		return
	end

	local hovered = on_separator()
	if hovered == revealed then
		return
	end

	revealed = hovered
	-- Global value only, so window-local fillchars set by plugins are left alone.
	-- Changing it redraws every window, status lines included, so statusline()
	-- needs no redraw of its own
	vim.opt_global.fillchars = hovered and M.lines or M.blank
end

-- With laststatus=0, a window with another below it still gets a status line
-- where a separator would be. Draw it as one, filling the whole width so
-- Neovim never pads it with its own fill character
function M.statusline()
	local width = vim.api.nvim_win_get_width(vim.g.statusline_winid)
	return "%#WinSeparator#" .. string.rep(revealed and M.lines.horiz or " ", width)
end

function M.setup()
	vim.o.mousemoveevent = true
	vim.o.statusline = "%!v:lua.require'user.separator_hover'.statusline()"
	vim.on_key(on_key, vim.api.nvim_create_namespace("separator_hover"))
end

return M
