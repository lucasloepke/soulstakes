-- Lua table <-> string, for save files. decode runs in an empty environment. Pure.
local serialize = {}

local function enc(v, indent, out)
  local t = type(v)
  if t == "number" then out[#out + 1] = string.format("%.17g", v)
  elseif t == "boolean" then out[#out + 1] = tostring(v)
  elseif t == "string" then out[#out + 1] = string.format("%q", v)
  elseif t == "table" then
    local keys = {}
    for k in pairs(v) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    out[#out + 1] = "{\n"
    for _, k in ipairs(keys) do
      local kt = type(k)
      if (kt == "string" or kt == "number") and type(v[k]) ~= "function" then
        out[#out + 1] = indent .. "  "
        if kt == "string" and k:match("^[%a_][%w_]*$") then out[#out + 1] = k
        else out[#out + 1] = "["; enc(k, "", out); out[#out + 1] = "]" end
        out[#out + 1] = " = "
        enc(v[k], indent .. "  ", out)
        out[#out + 1] = ",\n"
      end
    end
    out[#out + 1] = indent .. "}"
  else out[#out + 1] = "nil" end
end

function serialize.encode(tbl)
  local out = { "return " }
  enc(tbl, "", out)
  return table.concat(out)
end

function serialize.decode(str)
  if type(str) ~= "string" then return nil, "not a string" end
  if str:byte(1) == 27 then return nil, "bytecode rejected" end
  local fn, err = loadstring(str, "save")
  if not fn then return nil, err end
  setfenv(fn, {})
  local ok, result = pcall(fn)
  if not ok then return nil, result end
  if type(result) ~= "table" then return nil, "not a table" end
  return result
end

return serialize
