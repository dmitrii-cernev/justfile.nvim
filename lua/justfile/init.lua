local M = {}

M._last_recipe = nil
M._last_args = nil
M._last_is_global = nil

local function find_justfile()
  local finder = require("justfile.finder")
  for _, dir in ipairs({ vim.fn.expand("%:p:h"), finder.get_root() }) do
    local path = finder.find_justfile(dir)
    if path then return path end
  end
  return nil
end

local function pick_recipe(justfile_path, callback)
  local recipes_mod = require("justfile.recipes")
  local recipes, err = recipes_mod.get_recipes(justfile_path)
  if err then
    vim.notify(err, vim.log.levels.ERROR, { title = "justfile.nvim" })
    return
  end
  if not recipes or #recipes == 0 then
    vim.notify("No recipes found in Justfile", vim.log.levels.WARN, { title = "justfile.nvim" })
    return
  end

  local cfg = require("justfile.config").options
  if cfg.use_telescope and package.loaded["telescope"] then
    local ok, tel = pcall(require, "justfile.telescope")
    if ok then
      tel.pick(recipes, justfile_path)
      return
    end
  end

  vim.ui.select(
    recipes,
    {
      prompt = "just> ",
      format_item = function(r) return r.display end,
    },
    function(recipe)
      if recipe then callback(recipe) end
    end
  )
end

local NEW_VALUE = "[new value]"

-- Async: prompts for each param then calls callback(args_string)
local function prompt_params(recipe_name, params, justfile_path, callback)
  if #params == 0 then
    callback("")
    return
  end

  local function input_new(p, hint, on_value)
    vim.ui.input(
      { prompt = string.format("just %s (%s): ", recipe_name, hint) },
      function(value)
        if value == nil then return end
        if value == "" and p.required then
          vim.notify(
            string.format("'%s' is required", p.name),
            vim.log.levels.ERROR,
            { title = "justfile.nvim" }
          )
          input_new(p, hint, on_value)
          return
        end
        on_value(value)
      end
    )
  end

  local function ask(idx, collected)
    if idx > #params then
      local hist = require("justfile.history")
      local parts = {}
      for _, a in ipairs(collected) do
        if a.value ~= "" then
          hist.add(justfile_path, recipe_name, a.name, a.value)
          table.insert(parts, vim.fn.shellescape(a.value))
        end
      end
      callback(table.concat(parts, " "))
      return
    end

    local p = params[idx]
    local hint = p.required and p.name or (p.name .. "=" .. (p.default or ""))
    local prev = require("justfile.history").get(justfile_path, recipe_name, p.name)

    if #prev > 0 then
      local choices = { NEW_VALUE }
      vim.list_extend(choices, prev)
      vim.ui.select(choices, {
        prompt = string.format("just %s (%s): ", recipe_name, hint),
        format_item = function(v) return v end,
      }, function(choice)
        if choice == nil then return end
        if choice == NEW_VALUE then
          input_new(p, hint, function(value)
            table.insert(collected, { name = p.name, value = value })
            ask(idx + 1, collected)
          end)
        else
          table.insert(collected, { name = p.name, value = choice })
          ask(idx + 1, collected)
        end
      end)
    else
      input_new(p, hint, function(value)
        table.insert(collected, { name = p.name, value = value })
        ask(idx + 1, collected)
      end)
    end
  end

  ask(1, {})
end

-- Prompt for params if needed, then run. Used by both select and telescope flows.
function M.run_with_params(recipe, justfile_path)
  prompt_params(recipe.name, recipe.params or {}, justfile_path, function(args)
    M._last_recipe = recipe.name
    M._last_args = args
    M._last_is_global = recipe.is_global
    require("justfile.runner").run(recipe.name, justfile_path, args, recipe.is_global)
  end)
end

function M.select_recipe()
  local justfile_path = find_justfile()
  -- We allow pick_recipe even without local justfile, because global recipes might be available.
  pick_recipe(justfile_path, function(recipe)
    M.run_with_params(recipe, justfile_path)
  end)
end

function M.run_last()
  if not M._last_recipe then
    M.select_recipe()
    return
  end
  local justfile_path = find_justfile()
  if not justfile_path and not M._last_is_global then
    vim.notify("No Justfile found", vim.log.levels.WARN, { title = "justfile.nvim" })
    return
  end
  require("justfile.runner").run(M._last_recipe, justfile_path, M._last_args, M._last_is_global)
end

-- Programmatic entry point: runs recipe directly with optional pre-built args string.
function M.run(recipe_name, args, is_global)
  local justfile_path = find_justfile()

  if is_global == nil then
    -- Try to infer if it's local or global
    if justfile_path then
      local names = require("justfile.recipes").get_names(justfile_path, true)
      local is_local = false
      for _, n in ipairs(names) do
        if n == recipe_name then
          is_local = true
          break
        end
      end
      if is_local then
        is_global = false
      else
        is_global = true
      end
    else
      is_global = true
    end
  end

  if not justfile_path and not is_global then
    vim.notify("No Justfile found", vim.log.levels.WARN, { title = "justfile.nvim" })
    return
  end

  M._last_recipe = recipe_name
  M._last_args = args
  M._last_is_global = is_global
  require("justfile.runner").run(recipe_name, justfile_path, args, is_global)
end


function M.reopen()
  require("justfile.runner").reopen()
end

function M.setup(opts)
  require("justfile.config").setup(opts)
  local km = require("justfile.config").options.keymaps
  if not km then return end
  if km.select then
    vim.keymap.set("n", km.select, M.select_recipe, { desc = "Just: select recipe" })
  end
  if km.run_last then
    vim.keymap.set("n", km.run_last, M.run_last, { desc = "Just: re-run last recipe" })
  end
  if km.reopen then
    vim.keymap.set("n", km.reopen, M.reopen, { desc = "Just: reopen last output" })
  end
end

return M
