local M = {}

M.defaults = {
  justfile_names = { "Justfile", "justfile", "JUSTFILE" },
  -- "terminal" | "float" | "vertical" | "quickfix"
  output = "terminal",
  terminal = {
    height = 15,
    autoclose = true,
    float = {
      relative = "editor",
      width = 0.8,
      height = 0.6,
      border = "rounded",
    },
  },
  use_telescope = true,
  keymaps = {
    select = "<leader>jj",
    run_last = "<leader>jr",
    reopen = "<leader>jo",
  },
}

M.options = {}

function M.setup(opts)
  M.options = vim.tbl_deep_extend("force", M.defaults, opts or {})
end

return M
