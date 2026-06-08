# justfile.nvim

Neovim integration for [Just](https://github.com/casey/just) — the command runner.

Automatically detects your `Justfile`, lists recipes (including global ones) with descriptions, and runs them in a terminal window. Works with [telescope.nvim](https://github.com/nvim-telescope/telescope.nvim), [noice.nvim](https://github.com/folke/noice.nvim), and [LazyVim](https://www.lazyvim.org/).

## Features

- **Local & Global Recipes**: Lists recipes from your project's `Justfile` and your global Justfile (`just -g`). Global recipes are marked with a 🌐 icon.
- **Smart Detection**: Finds the nearest `Justfile` by searching upwards from your project root.
- **Flexible Output**: Run recipes in a split, floating window, or quickfix list.
- **Automatic Cleanup**: Option to automatically close the output window if the recipe succeeds.

## Requirements

- Neovim 0.9+
- [`just`](https://github.com/casey/just) installed and on `$PATH`
- [telescope.nvim](https://github.com/nvim-telescope/telescope.nvim) (optional, for a fuzzy recipe picker)

## Installation

### lazy.nvim (LazyVim)

```lua
{
  "dmitrii-cernev/justfile.nvim",
  keys = {
    { "<leader>jj", desc = "Just: select recipe" },
    { "<leader>jo", desc = "Just: reopen output" },
    { "<leader>jr", desc = "Just: re-run last recipe" },
  },
  opts = {},
}
```

### lazy.nvim (manual setup)

```lua
{
  "dmitrii-cernev/justfile.nvim",
  config = function()
    require("justfile").setup({
      output = "float",
    })
  end,
}
```

## Usage

### Keymaps

| Key | Action |
|-----|--------|
| `<leader>jj` | Open recipe picker |
| `<leader>jo` | Reopen last output |
| `<leader>jr` | Re-run the last recipe |

### Commands

| Command | Description |
|---------|-------------|
| `:Just` | Open recipe picker |
| `:Just <recipe>` | Run a specific recipe (tab-completion supported) |
| `:JustLast` | Re-run the last recipe |

## Configuration

```lua
require("justfile").setup({
  -- Filenames to search for
  justfile_names = { "Justfile", "justfile", "JUSTFILE" },

  -- How to display recipe output:
  --   "terminal"  — horizontal split (default)
  --   "vertical"  — vertical split
  --   "float"     — floating window
  --   "quickfix"  — quickfix list
  output = "terminal",

  terminal = {
    height = 15,     -- height of the horizontal split
    autoclose = true, -- close the terminal window on success
    float = {
      relative = "editor",
      width = 0.8,   -- fraction of editor width
      height = 0.6,  -- fraction of editor height
      border = "rounded",
    },
  },

  -- Use telescope.nvim for the recipe picker when available
  use_telescope = true,

  -- Set to false to disable default keymaps
  keymaps = {
    select   = "<leader>jj",
    reopen   = "<leader>jo",
    run_last = "<leader>jr",
  },
})
```

## How it works

**Justfile detection** — searches upward from the LSP workspace root (falling back to the git root, then `cwd`) until a Justfile is found.

**Recipe picker** — runs `just --list` and parses recipe names and doc-comments. Uses telescope.nvim when available, otherwise falls back to `vim.ui.select`.

**noice.nvim** — all notifications go through `vim.notify` and the fallback picker uses `vim.ui.select`, both of which noice.nvim overrides automatically. No special configuration needed.

## Example Justfile

```just
# Build the project
build:
  cargo build --release

# Run the test suite
test: build
  cargo test

# Lint and format
lint:
  cargo clippy && cargo fmt --check
```

Running `:Just` or `<leader>jj` will show:

```
build  Build the project
test   Run the test suite
lint   Lint and format
```
