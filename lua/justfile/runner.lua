local M = {}

M._last_buf = nil
M._last_recipe = nil

local function build_cmd(recipe, justfile_path, args, is_global)
  local base
  if is_global then
    base = string.format("just --global-justfile %s", vim.fn.shellescape(recipe))
  else
    local dir = vim.fn.fnamemodify(justfile_path, ":h")
    base = string.format(
      "just --justfile %s --working-directory %s %s",
      vim.fn.shellescape(justfile_path),
      vim.fn.shellescape(dir),
      vim.fn.shellescape(recipe)
    )
  end
  if args and args ~= "" then
    return base .. " " .. args
  end
  return base
end

local function on_exit_handler(recipe, buf)
  return function(_, code)
    local cfg = require("justfile.config").options
    if code == 0 then
      if cfg.terminal.autoclose and vim.api.nvim_buf_is_valid(buf) then
        vim.api.nvim_buf_delete(buf, { force = true })
      end
    else
      vim.notify(
        string.format("just %s failed (exit %d)", recipe, code),
        vim.log.levels.ERROR,
        { title = "justfile.nvim" }
      )
    end
  end
end

local function set_terminal_keymaps(buf)
  for _, key in ipairs({ "h", "j", "k", "l" }) do
    vim.keymap.set("t", "<C-" .. key .. ">", "<C-\\><C-n><C-w>" .. key, { buffer = buf, nowait = true })
  end
  -- Easy escape and close
  vim.keymap.set("t", "<Esc>", "<C-\\><C-n>", { buffer = buf, nowait = true })
  vim.keymap.set("n", "q", ":bd!<CR>", { buffer = buf, silent = true, nowait = true })
end

local function set_buf_name(buf, name)
  local existing = vim.fn.bufnr(name)
  if existing ~= -1 and existing ~= buf then
    vim.api.nvim_buf_delete(existing, { force = true })
  end
  vim.api.nvim_buf_set_name(buf, name)
end

local function open_terminal_split(cmd, recipe, height)
  vim.cmd(height .. "new")
  local buf = vim.api.nvim_get_current_buf()
  vim.fn.termopen(cmd, { on_exit = on_exit_handler(recipe, buf) })
  set_buf_name(buf, "just://" .. recipe)
  vim.bo[buf].bufhidden = "hide"
  M._last_buf = buf
  M._last_recipe = recipe
  set_terminal_keymaps(buf)
  vim.cmd("startinsert")
end

local function open_terminal_vertical(cmd, recipe)
  vim.cmd("vnew")
  local buf = vim.api.nvim_get_current_buf()
  vim.fn.termopen(cmd, { on_exit = on_exit_handler(recipe, buf) })
  set_buf_name(buf, "just://" .. recipe)
  vim.bo[buf].bufhidden = "hide"
  M._last_buf = buf
  M._last_recipe = recipe
  set_terminal_keymaps(buf)
  vim.cmd("startinsert")
end

local function open_terminal_float(cmd, recipe, fopts)
  local width = math.floor(vim.o.columns * fopts.width)
  local height = math.floor(vim.o.lines * fopts.height)
  local buf = vim.api.nvim_create_buf(false, false)
  vim.api.nvim_open_win(buf, true, {
    relative = fopts.relative,
    width = width,
    height = height,
    col = math.floor((vim.o.columns - width) / 2),
    row = math.floor((vim.o.lines - height) / 2),
    style = "minimal",
    border = fopts.border,
    title = " just: " .. recipe .. " ",
    title_pos = "center",
  })
  vim.fn.termopen(cmd, { on_exit = on_exit_handler(recipe, buf) })
  vim.bo[buf].bufhidden = "hide"
  set_buf_name(buf, "just://" .. recipe)
  M._last_buf = buf
  M._last_recipe = recipe
  set_terminal_keymaps(buf)
  vim.cmd("startinsert")
end

local function reopen_float(buf, fopts, recipe)
  local width = math.floor(vim.o.columns * fopts.width)
  local height = math.floor(vim.o.lines * fopts.height)
  vim.api.nvim_open_win(buf, true, {
    relative = fopts.relative,
    width = width,
    height = height,
    col = math.floor((vim.o.columns - width) / 2),
    row = math.floor((vim.o.lines - height) / 2),
    style = "minimal",
    border = fopts.border,
    title = " just: " .. recipe .. " ",
    title_pos = "center",
  })
end

function M.reopen()
  if not M._last_buf or not vim.api.nvim_buf_is_valid(M._last_buf) then
    vim.notify("No previous just output to reopen", vim.log.levels.WARN, { title = "justfile.nvim" })
    return
  end
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    if vim.api.nvim_win_get_buf(win) == M._last_buf then
      vim.api.nvim_set_current_win(win)
      return
    end
  end
  local cfg = require("justfile.config").options
  if cfg.output == "float" then
    reopen_float(M._last_buf, cfg.terminal.float, M._last_recipe)
  elseif cfg.output == "vertical" then
    vim.cmd("vsplit")
    vim.api.nvim_win_set_buf(0, M._last_buf)
  else
    vim.cmd(cfg.terminal.height .. "split")
    vim.api.nvim_win_set_buf(0, M._last_buf)
  end
end

local function run_quickfix(cmd, recipe)
  vim.notify("Running: just " .. recipe, vim.log.levels.INFO, { title = "justfile.nvim" })
  local lines = vim.fn.systemlist(cmd)
  local items = {}
  for i, line in ipairs(lines) do
    table.insert(items, { text = line, lnum = i })
  end
  vim.fn.setqflist({}, "r", { title = "just: " .. recipe, items = items })
  if vim.v.shell_error ~= 0 then
    vim.notify("just " .. recipe .. " failed", vim.log.levels.ERROR, { title = "justfile.nvim" })
  end
  vim.cmd("copen")
end

function M.run(recipe, justfile_path, args, is_global)
  local cfg = require("justfile.config").options
  local cmd = build_cmd(recipe, justfile_path, args, is_global)
  local output = cfg.output

  if output == "float" then
    open_terminal_float(cmd, recipe, cfg.terminal.float)
  elseif output == "vertical" then
    open_terminal_vertical(cmd, recipe)
  elseif output == "quickfix" then
    run_quickfix(cmd, recipe)
  else
    open_terminal_split(cmd, recipe, cfg.terminal.height)
  end
end

return M
