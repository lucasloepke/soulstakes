-- Uniform-grid broad phase. Objects need x, y, radius. Pure.
local SH = {}
SH.__index = SH

function SH.new(cellSize) return setmetatable({ size = cellSize, cells = {}, stamp = 0 }, SH) end

local function key(cx, cy) return cx * 100003 + cy end

function SH:clear() self.cells = {} end

function SH:insert(o)
  local s = self.size
  local r = o.radius or 0
  for cx = math.floor((o.x - r) / s), math.floor((o.x + r) / s) do
    for cy = math.floor((o.y - r) / s), math.floor((o.y + r) / s) do
      local k = key(cx, cy)
      local c = self.cells[k]
      if not c then c = {}; self.cells[k] = c end
      c[#c + 1] = o
    end
  end
end

-- Returns candidates whose cells overlap the query circle's box (may include false positives).
function SH:query(x, y, r, out)
  local s = self.size
  self.stamp = self.stamp + 1
  local stamp = self.stamp
  local n = #out
  for cx = math.floor((x - r) / s), math.floor((x + r) / s) do
    for cy = math.floor((y - r) / s), math.floor((y + r) / s) do
      local c = self.cells[key(cx, cy)]
      if c then
        for i = 1, #c do
          local o = c[i]
          if o._shStamp ~= stamp then o._shStamp = stamp; n = n + 1; out[n] = o end
        end
      end
    end
  end
  return out
end

return SH
