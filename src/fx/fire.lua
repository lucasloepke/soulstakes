-- Pixel "Doom fire": heat rises row by row, losing a little and drifting sideways at random. Pure.
local fire = {}

local function lcg(seed)
  local s = seed % 2147483647
  if s <= 0 then s = s + 2147483646 end
  return function(n) s = (s * 16807) % 2147483647; return s % n end -- 0 .. n-1
end

function fire.new(cols, rows, maxHeat, seed)
  local f = { cols = cols, rows = rows, max = maxHeat, rand = lcg(seed or 1), heat = {} }
  for y = 1, rows do
    f.heat[y] = {}
    for x = 1, cols do f.heat[y][x] = (y == rows) and maxHeat or 0 end
  end
  return f
end

function fire.heat(f, x, y) return f.heat[y][x] end

-- One propagation step: every cell above the base takes the heat of the cell below it,
-- minus a random 0/1, shifted -1..+2 columns (a slight wind).
function fire.step(f)
  local rand = f.rand
  for y = 2, f.rows do
    local src, dstRow = f.heat[y], f.heat[y - 1]
    for x = 1, f.cols do
      local r = rand(4)
      local dx = x - r + 1
      if dx < 1 then dx = dx + f.cols elseif dx > f.cols then dx = dx - f.cols end
      local h = src[x] - (r % 2)
      dstRow[dx] = h > 0 and h or 0
    end
  end
end

return fire
