local M = {}

local MAX_ENTRIES = 15

local function data_path()
  local dir = vim.fn.stdpath("data") .. "/justfile_nvim"
  vim.fn.mkdir(dir, "p")
  return dir .. "/history.json"
end

local function load()
  local path = data_path()
  local f = io.open(path, "r")
  if not f then return {} end
  local content = f:read("*a")
  f:close()
  if not content or content == "" then return {} end
  local ok, data = pcall(vim.fn.json_decode, content)
  return (ok and type(data) == "table") and data or {}
end

local function save(data)
  local path = data_path()
  local f = io.open(path, "w")
  if not f then return end
  f:write(vim.fn.json_encode(data))
  f:close()
end

local function key(justfile_path, recipe_name, param_name)
  return justfile_path .. "|" .. recipe_name .. "|" .. param_name
end

function M.get(justfile_path, recipe_name, param_name)
  local data = load()
  return data[key(justfile_path, recipe_name, param_name)] or {}
end

function M.add(justfile_path, recipe_name, param_name, value)
  if not value or value == "" then return end
  local data = load()
  local k = key(justfile_path, recipe_name, param_name)
  local entries = data[k] or {}
  for i, v in ipairs(entries) do
    if v == value then table.remove(entries, i) break end
  end
  table.insert(entries, 1, value)
  if #entries > MAX_ENTRIES then
    entries = vim.list_slice(entries, 1, MAX_ENTRIES)
  end
  data[k] = entries
  save(data)
end

return M
