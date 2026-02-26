-- UI layer for nvim-tree-rg: prompt input, display results
-- Auto-detects Telescope > fzf-lua > quickfix
local M = {}

--- Prompt the user for a search pattern.
--- Uses vim.ui.input so dressing.nvim or similar overrides work.
--- @param dir string: directory being searched (shown in prompt)
--- @param callback fun(pattern: string|nil)
function M.prompt(dir, callback)
  -- trim path for display — show last 2 segments
  local display_dir = dir:match("([^/]+/[^/]+)$") or dir

  vim.ui.input({ prompt = "rg (" .. display_dir .. "): " }, function(input)
    if not input or input == "" then
      callback(nil)
      return
    end
    callback(input)
  end)
end

--- Detect which result backend is available.
--- @return "telescope"|"fzf_lua"|"quickfix"
function M.detect_backend()
  local ok_telescope, _ = pcall(require, "telescope.builtin")
  if ok_telescope then
    return "telescope"
  end

  local ok_fzf_lua, _ = pcall(require, "fzf-lua")
  if ok_fzf_lua then
    return "fzf_lua"
  end

  return "quickfix"
end

--- Display results via Telescope's grep picker.
--- @param results table[]: parsed rg results { filename, lnum, col, text }
--- @param pattern string: original search pattern (for title)
--- @param dir string: directory that was searched
local function show_telescope(results, pattern, dir)
  local pickers = require("telescope.pickers")
  local finders = require("telescope.finders")
  local conf = require("telescope.config").values
  local make_entry = require("telescope.make_entry")

  pickers
    .new({}, {
      prompt_title = "rg: " .. pattern .. " (" .. dir .. ")",
      finder = finders.new_table({
        results = results,
        entry_maker = function(entry)
          local display = string.format(
            "%s:%d:%d: %s",
            vim.fn.fnamemodify(entry.filename, ":."),
            entry.lnum,
            entry.col,
            entry.text
          )
          return {
            value = entry,
            display = display,
            ordinal = display,
            filename = entry.filename,
            lnum = entry.lnum,
            col = entry.col,
          }
        end,
      }),
      previewer = conf.grep_previewer({}),
      sorter = conf.generic_sorter({}),
    })
    :find()
end

--- Display results via fzf-lua.
--- @param results table[]: parsed rg results
--- @param pattern string: original search pattern
--- @param dir string: directory searched
local function show_fzf_lua(results, pattern, dir)
  local fzf_lua = require("fzf-lua")

  local entries = {}
  for _, r in ipairs(results) do
    -- fzf-lua grep format: file:line:col:text
    table.insert(entries, string.format(
      "%s:%d:%d: %s",
      r.filename,
      r.lnum,
      r.col,
      r.text
    ))
  end

  fzf_lua.fzf_exec(entries, {
    prompt = "rg> ",
    previewer = "builtin",
    actions = fzf_lua.defaults.actions.files,
    fzf_opts = {
      ["--header"] = string.format("rg '%s' in %s", pattern, dir),
    },
  })
end

--- Display results in the quickfix list.
--- @param results table[]: parsed rg results
--- @param pattern string: original search pattern
--- @param dir string: directory searched
local function show_quickfix(results, pattern, dir)
  local qf_entries = {}
  for _, r in ipairs(results) do
    table.insert(qf_entries, {
      filename = r.filename,
      lnum = r.lnum,
      col = r.col,
      text = r.text,
    })
  end

  vim.fn.setqflist({}, "r", {
    title = string.format("rg '%s' in %s", pattern, dir),
    items = qf_entries,
  })

  vim.cmd("copen")
end

--- Show search results using the best available backend.
--- @param results table[]: parsed rg results
--- @param pattern string: original search pattern
--- @param dir string: directory searched
--- @param force_backend string|nil: override auto-detection ("telescope", "fzf_lua", "quickfix")
function M.show_results(results, pattern, dir, force_backend)
  if #results == 0 then
    vim.notify("No results for: " .. pattern, vim.log.levels.INFO)
    return
  end

  local backend = force_backend or M.detect_backend()

  if backend == "telescope" then
    show_telescope(results, pattern, dir)
  elseif backend == "fzf_lua" then
    show_fzf_lua(results, pattern, dir)
  else
    show_quickfix(results, pattern, dir)
  end
end

return M
