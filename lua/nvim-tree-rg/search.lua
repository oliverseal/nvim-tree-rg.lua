-- Ripgrep execution and result parsing for nvim-tree-rg
local M = {}

--- Build the rg command arguments for a given pattern and directory.
--- @param pattern string: the search pattern
--- @param dir string: the directory to search in
--- @param opts table: config options (globs, hidden, etc.)
--- @return string[]: the full command as a list of args
function M.build_cmd(pattern, dir, opts)
  local cmd = {
    "rg",
    "--column",
    "--line-number",
    "--no-heading",
    "--color=never",
    "--smart-case",
  }

  if opts.hidden then
    table.insert(cmd, "--hidden")
  end

  -- default exclusions
  local globs = opts.globs or { "!.git/*" }
  for _, glob in ipairs(globs) do
    table.insert(cmd, "--glob")
    table.insert(cmd, glob)
  end

  table.insert(cmd, "--")
  table.insert(cmd, pattern)
  table.insert(cmd, dir)

  return cmd
end

--- Parse a single rg output line into a quickfix-style entry.
--- Expected format: file:line:col:text
--- @param line string
--- @return table|nil: { filename, lnum, col, text } or nil if unparseable
function M.parse_line(line)
  if not line or line == "" then
    return nil
  end

  -- rg output: file:line:col:text
  -- file paths can contain colons on windows but we're on darwin, so this is fine
  local filename, lnum, col, text = line:match("^(.+):(%d+):(%d+):(.*)$")
  if not filename then
    return nil
  end

  return {
    filename = filename,
    lnum = tonumber(lnum),
    col = tonumber(col),
    text = text,
  }
end

--- Run ripgrep asynchronously and call back with parsed results.
--- @param pattern string: the search pattern
--- @param dir string: the directory to search in
--- @param opts table: config options
--- @param callback fun(results: table[], err: string|nil): called when done
function M.run(pattern, dir, opts, callback)
  local cmd = M.build_cmd(pattern, dir, opts)
  local stdout_chunks = {}
  local stderr_chunks = {}

  local job_id = vim.fn.jobstart(cmd, {
    stdout_buffered = true,
    stderr_buffered = true,

    on_stdout = function(_, data, _)
      if data then
        for _, line in ipairs(data) do
          if line ~= "" then
            table.insert(stdout_chunks, line)
          end
        end
      end
    end,

    on_stderr = function(_, data, _)
      if data then
        for _, line in ipairs(data) do
          if line ~= "" then
            table.insert(stderr_chunks, line)
          end
        end
      end
    end,

    on_exit = function(_, exit_code, _)
      -- rg exit codes: 0 = matches found, 1 = no matches, 2 = error
      if exit_code == 2 then
        local err_msg = table.concat(stderr_chunks, "\n")
        vim.schedule(function()
          callback({}, err_msg)
        end)
        return
      end

      local results = {}
      for _, line in ipairs(stdout_chunks) do
        local entry = M.parse_line(line)
        if entry then
          table.insert(results, entry)
        end
      end

      vim.schedule(function()
        callback(results, nil)
      end)
    end,
  })

  if job_id <= 0 then
    callback({}, "Failed to start ripgrep. Is 'rg' installed and on PATH?")
  end
end

return M
