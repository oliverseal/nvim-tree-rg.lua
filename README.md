# nvim-tree-rg.lua

"Find in Folder" for [nvim-tree.lua](https://github.com/nvim-tree/nvim-tree.lua). Ripgrep a directory straight from the file tree.

nvim-tree doesn't have content search — it's a file explorer, not a file searcher. This plugin bridges that gap. Put your cursor on a directory, hit a key, type a pattern, get results.

## How it works

1. In nvim-tree, navigate to a directory (or any file inside one)
2. Trigger `grep_node()` via your keybinding of choice
3. Type your search pattern
4. Browse results and jump to file:line:col

If your cursor is on a file, the search runs against its parent directory.

Results display using the best tool you have installed: **Telescope** > **fzf-lua** > **quickfix list**. No extra dependencies needed — quickfix is built into Neovim.

## Requirements

- [nvim-tree.lua](https://github.com/nvim-tree/nvim-tree.lua)
- [ripgrep](https://github.com/BurntSushi/ripgrep) (`rg` on PATH)

### Optional (for better result browsing)

- [telescope.nvim](https://github.com/nvim-telescope/telescope.nvim)
- [fzf-lua](https://github.com/ibhagwan/fzf-lua)

## Installation

### [lazy.nvim](https://github.com/folke/lazy.nvim)

```lua
{
  "oliverseal/nvim-tree-rg.lua",
  dependencies = { "nvim-tree/nvim-tree.lua" },
  config = function()
    require("nvim-tree-rg").setup()
  end,
}
```

### [packer.nvim](https://github.com/wbthomason/packer.nvim)

```lua
use {
  "oliverseal/nvim-tree-rg.lua",
  requires = { "nvim-tree/nvim-tree.lua" },
  config = function()
    require("nvim-tree-rg").setup()
  end,
}
```

## Keybinding

This plugin doesn't set any keybindings by default — you wire it up in your nvim-tree `on_attach`. One function to bind: `require("nvim-tree-rg").grep_node`.

```lua
require("nvim-tree").setup({
  on_attach = function(bufnr)
    local api = require("nvim-tree.api")
    api.map.on_attach.default(bufnr)

    -- your other bindings...

    vim.keymap.set("n", "<your-key>", require("nvim-tree-rg").grep_node, {
      buffer = bufnr,
      noremap = true,
      silent = true,
      nowait = true,
      desc = "Search in directory (rg)",
    })
  end,
})
```

There's also a `:NvimTreeRg` command if you want to trigger it from outside nvim-tree.

## Configuration

All options are optional. Defaults shown:

```lua
require("nvim-tree-rg").setup({
  -- search hidden/dotfiles
  hidden = true,
  -- rg glob exclusions (each becomes a --glob flag)
  globs = { "!.git/*" },
  -- result backend: nil = auto-detect, or "telescope", "fzf_lua", "quickfix"
  backend = nil,
})
```

## License

MIT
