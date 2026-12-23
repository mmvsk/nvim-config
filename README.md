# Neovim Configuration: `lite`

The server branch: for Neovim 0.10.4 (Debian 13), fast to start, and it always
starts, with or without plugins or network. Day-to-day editing stays close
to `main`, which targets Neovim 0.12 and software development.

**Left out on purpose:** LSP, Mason, autocompletion plugins, formatters,
nvim-treesitter (no compiler needed), the fuzzy finder, code outline and
language-specific plugins. `main` has those.

## Installation

Needs git, and network access for the plugins only.

```bash
git clone -b lite <repository> ~/.config/nvim
nvim
```

The first start installs the plugins in a split, at their commits in
`lazy-lock.json`; restart Neovim when it says so. To install without opening
Neovim, run `nvim -l ~/.config/nvim/install.lua`.

Only a start with nothing to edit does that. With a file, piped input or just some
plugins missing, Neovim says so and downloads nothing; run `:LiteInstall` when it
suits. Until then missing plugins are skipped: options and keymaps still work,
with the built-in statusline and messages.

### Switching from another branch, or updating

```bash
cd ~/.config/nvim
git fetch && git switch lite && git pull
nvim -l install.lua
```

This moves the plugins to their locked commits. `:Lazy clean` then removes the
ones no longer used.

### Updating plugins

Several plugins have dropped Neovim 0.10 on their main branch, so don't
`:Lazy update` blindly: test on 0.10, then commit `lazy-lock.json`. gitsigns.nvim
must stay at or before `3123632`.

### Root

```bash
sudo mkdir -p /root/.config
sudo ln -s /home/YOUR_USERNAME/.config/nvim /root/.config/nvim
```

Root gets its own copy of the plugins, on its first start. Root is detected, and gets no undo
history or shada.

## Structure

```
~/.config/nvim/
├── init.lua                    # Settings, keymaps, completion, plugin loading
├── install.lua                 # Plugin installer (first start, :LiteInstall)
├── lazy-lock.json              # Plugin versions, tested on 0.10.4
└── lua/
    ├── modes/
    │   ├── project.lua         # Project mode (init.lua + overrides)
    │   └── reader.lua          # Pager without a plugin manager (nvim -u)
    ├── plugins/
    │   ├── ui.lua              # Tree, statusline, theme, notifications
    │   ├── editor.lua          # Pairs, surround, alignment, marks, checkboxes
    │   └── git.lua             # gitsigns, diffview
    └── user/
        ├── clipboard.lua       # Clipboard provider (display, tmux, else OSC 52)
        ├── image.lua           # Image viewer (chafa)
        ├── markdown.lua        # Tabs in fenced code, spaces elsewhere
        ├── tabnames.lua        # Custom tab naming
        └── reader/             # Pager helpers for reader mode
```

## Key Bindings

Leader is `,`.

### Files, buffers, windows
- `<leader>w` / `<C-s>` - Save
- `<leader>q` / `<leader>Q` - Quit / quit all
- `<leader>y` - Yank entire buffer to clipboard
- `<M-j>` / `<M-k>` / `<F6>` - Next / previous / alternate buffer
- `<C-h/j/k/l>` - Move between splits
- `<leader>-` / `<leader>\` - Horizontal / vertical split
- `<leader>t` / `<leader>T` - New / close tab
- `:TabRename <name>` or `:TN <name>` - Rename current tab

### File tree
- `<F4>` - Toggle; `<CR>` or `o` opens, `C` / `u` change root, `a` / `r` / `d` create, rename, delete

### Editing
- `<Tab>` / `<S-Tab>` - Complete keywords and paths, next / previous match
- `<leader>c` - Comment line or selection (also `gcc`, `gc`)
- `ys`, `ds`, `cs` - Surround
- `ga` - Align
- `:S/old/new/g` - Case-preserving substitute
- `m{a-z}` / `dm{a-z}` - Set / delete mark
- `<` / `>` - Dedent / indent, keeping the selection
- `<F1>` - Wrap line at 80 chars
- `<F2>` - Toggle line wrap

### Markdown
- Unnamed buffers start as markdown, and get their real filetype on save
- `<Space>` - Cycle checkbox
- `<Tab>` / `<S-Tab>` - Indent / dedent list item

### Git
- `]g` / `[g` - Next / previous hunk
- `<leader>Gb` / `<leader>Gs` / `<leader>Gr` - Blame line, stage or unstage hunk, reset hunk
- `<leader>Gd` / `<leader>Gh` - Diff view, file history

## Clipboard

Yanks go to the system clipboard: through the display if one is reachable, else
through tmux or the terminal (OSC 52). In tmux after `sudo`, which hides tmux from
Neovim, OSC 52 only gets through with `set -s set-clipboard on`.
