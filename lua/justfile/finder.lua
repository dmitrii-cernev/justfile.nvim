local M = {}

function M.get_root()
  local bufnr = vim.api.nvim_get_current_buf()
  local get_clients = vim.lsp.get_clients or vim.lsp.get_active_clients
  for _, client in ipairs(get_clients({ bufnr = bufnr })) do
    if client.config.root_dir then
      return client.config.root_dir
    end
  end

  local git_root = vim.fn.systemlist(
    "git -C " .. vim.fn.shellescape(vim.fn.getcwd()) .. " rev-parse --show-toplevel"
  )[1]
  if vim.v.shell_error == 0 and git_root and git_root ~= "" then
    return git_root
  end

  return vim.fn.getcwd()
end

-- Returns (justfile_path, dir) or (nil, nil)
function M.find_justfile(start_dir)
  local names = require("justfile.config").options.justfile_names
  local dir = start_dir or vim.fn.getcwd()
  local prev = nil
  while dir ~= prev do
    for _, name in ipairs(names) do
      local path = dir .. "/" .. name
      if vim.fn.filereadable(path) == 1 then
        return path, dir
      end
    end
    prev = dir
    dir = vim.fn.fnamemodify(dir, ":h")
  end
  return nil, nil
end

return M
