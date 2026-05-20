if vim.g.loaded_justfile_nvim then return end
vim.g.loaded_justfile_nvim = true

local function complete_recipes(arg_lead)
  local finder = require("justfile.finder")
  local path = finder.find_justfile(finder.get_root())
    or finder.find_justfile(vim.fn.expand("%:p:h"))
  local names = require("justfile.recipes").get_names(path)
  if arg_lead == "" then return names end
  return vim.tbl_filter(function(n) return n:find(arg_lead, 1, true) == 1 end, names)
end

vim.api.nvim_create_user_command("Just", function(args)
  local justfile = require("justfile")
  if args.args ~= "" then
    justfile.run(args.args)
  else
    justfile.select_recipe()
  end
end, {
  nargs = "?",
  complete = complete_recipes,
  desc = "Run a just recipe (tab-completes recipe names)",
})

vim.api.nvim_create_user_command("JustLast", function()
  require("justfile").run_last()
end, { desc = "Re-run the last just recipe" })
