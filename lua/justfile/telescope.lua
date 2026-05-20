local M = {}

function M.pick(recipes, justfile_path)
  local pickers = require("telescope.pickers")
  local finders = require("telescope.finders")
  local conf = require("telescope.config").values
  local actions = require("telescope.actions")
  local action_state = require("telescope.actions.state")

  pickers
    .new({}, {
      prompt_title = "Just Recipes",
      finder = finders.new_table({
        results = recipes,
        entry_maker = function(recipe)
          return {
            value = recipe,
            display = recipe.display,
            ordinal = recipe.name .. " " .. (recipe.description or ""),
          }
        end,
      }),
      sorter = conf.generic_sorter({}),
      attach_mappings = function(prompt_bufnr)
        actions.select_default:replace(function()
          actions.close(prompt_bufnr)
          local sel = action_state.get_selected_entry()
          if sel then
            require("justfile").run_with_params(sel.value, justfile_path)
          end
        end)
        return true
      end,
    })
    :find()
end

return M
