-- nvim-tree-rg: load guard and user command registration
if vim.g.loaded_nvim_tree_rg then
  return
end
vim.g.loaded_nvim_tree_rg = true

-- Provide a user command so folks can trigger it outside of nvim-tree too
vim.api.nvim_create_user_command("NvimTreeRg", function()
  require("nvim-tree-rg").grep_node()
end, { desc = "Search in nvim-tree directory with ripgrep" })
