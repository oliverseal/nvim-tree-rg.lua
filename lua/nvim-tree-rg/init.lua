-- nvim-tree-rg: ripgrep search from nvim-tree directories
-- Find in Folder, but for nvim-tree.lua
local search = require("nvim-tree-rg.search")
local ui = require("nvim-tree-rg.ui")

local M = {}

--- Default configuration.
--- Merge with user overrides in setup().
local defaults = {
  -- include hidden files in search
  hidden = true,
  -- glob patterns passed to rg (each gets --glob flag)
  globs = { "!.git/*" },
  -- force a specific backend: "telescope", "fzf_lua", "quickfix", or nil for auto-detect
  backend = nil,
}

local config = vim.deepcopy(defaults)

--- Resolve the search directory from an nvim-tree node.
--- Directories use themselves, files use their parent.
--- @param node nvim_tree.api.Node
--- @return string: absolute path to the directory
local function resolve_dir(node)
  if node.type == "directory" then
    return node.absolute_path
  end
  -- file or link — go to parent dir
  if node.parent and node.parent.absolute_path then
    return node.parent.absolute_path
  end
  -- fallback: just dirname it
  return vim.fn.fnamemodify(node.absolute_path, ":h")
end

--- The main action: prompt for pattern, run rg, show results.
--- Called from the keybinding in nvim-tree.
function M.grep_node()
  local ok, api = pcall(require, "nvim-tree.api")
  if not ok then
    vim.notify("nvim-tree-rg: nvim-tree.api not available", vim.log.levels.ERROR)
    return
  end

  local node = api.tree.get_node_under_cursor()
  if not node then
    vim.notify("nvim-tree-rg: no node under cursor", vim.log.levels.WARN)
    return
  end

  local dir = resolve_dir(node)

  ui.prompt(dir, function(pattern)
    if not pattern then
      return
    end

    -- close nvim-tree so results can take the screen
    api.tree.close()

    search.run(pattern, dir, config, function(results, err)
      if err then
        vim.notify("nvim-tree-rg: " .. err, vim.log.levels.ERROR)
        return
      end

      ui.show_results(results, pattern, dir, config.backend)
    end)
  end)
end

--- Plugin setup. Call with your overrides.
--- @param opts table|nil: partial config overrides
function M.setup(opts)
  config = vim.tbl_deep_extend("force", vim.deepcopy(defaults), opts or {})
end

return M
