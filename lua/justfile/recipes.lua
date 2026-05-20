local M = {}

local function parse_params(s)
  if not s or s:match("^%s*$") then return {} end
  local params = {}
  local pos = 1
  while pos <= #s do
    while pos <= #s and s:sub(pos, pos):match("%s") do pos = pos + 1 end
    if pos > #s then break end
    local start = pos
    local in_q = nil
    while pos <= #s do
      local c = s:sub(pos, pos)
      if in_q then
        if c == in_q then in_q = nil end
      elseif c == '"' or c == "'" then
        in_q = c
      elseif c:match("%s") then
        break
      end
      pos = pos + 1
    end
    local token = s:sub(start, pos - 1)
    if token ~= "" then
      local sigil = token:match("^[*+]") or ""
      local body = sigil ~= "" and token:sub(2) or token
      local eq = body:find("=", 1, true)
      local name, default
      if eq then
        name = body:sub(1, eq - 1)
        default = body:sub(eq + 1)
        default = default:match('^"(.*)"$') or default:match("^'(.*)'$") or (default ~= "" and default or nil)
      else
        name = body
        default = nil
      end
      if name and name:match("^[%w_%-]+$") then
        table.insert(params, {
          name = name,
          default = default,
          required = default == nil and sigil ~= "*",
        })
      end
    end
  end
  return params
end

-- Returns ({ name, description, display, params, is_global }[], err)
function M.get_recipes(justfile_path)
  local recipes = {}

  local function fetch(path, is_global)
    local cmd
    if is_global then
      cmd = "just --global-justfile --list --color never"
    else
      local dir = vim.fn.fnamemodify(path, ":h")
      cmd = string.format(
        "just --list --color never --justfile %s --working-directory %s",
        vim.fn.shellescape(path),
        vim.fn.shellescape(dir)
      )
    end

    local lines = vim.fn.systemlist(cmd)
    if vim.v.shell_error ~= 0 then
      return "just --list failed: " .. table.concat(lines, " ")
    end

    for _, line in ipairs(lines) do
      if not line:match("^Available recipes:") and not line:match("^%s*%[") and line ~= "" then
        local rest = line:match("^%s+(.+)$")
        if rest then
          local name = rest:match("^([%w_%-]+)")
          local desc = rest:match("#%s*(.+)$")
          if name then
            local after_name = rest:sub(#name + 1)
            local params_str = after_name:match("^%s*(.-)%s*#") or after_name:match("^%s*(.-)%s*$") or ""
            local params = parse_params(params_str)
            local display = rest
            if is_global then
              display = "🌐 " .. display
            end
            table.insert(recipes, {
              name = name,
              description = desc,
              params = params,
              display = display,
              is_global = is_global,
            })
          end
        end
      end
    end
    return nil
  end

  if justfile_path then
    local err = fetch(justfile_path, false)
    if err then
      -- If local fetch fails, we still might want to show global recipes if available
      -- But usually if a local justfile is specified and it fails, it's a real error.
      return nil, err
    end
  end

  fetch(nil, true) -- Ignore errors for global justfile (it might not exist)
  
  if #recipes == 0 then
    return nil, "No recipes found"
  end

  return recipes, nil
end

-- Returns a flat list of recipe name strings (for completion)
function M.get_names(justfile_path, local_only)
  local recipes, _ = M.get_recipes(justfile_path)
  if not recipes then return {} end
  if local_only then
    recipes = vim.tbl_filter(function(r) return not r.is_global end, recipes)
  end
  return vim.tbl_map(function(r) return r.name end, recipes)
end

return M
