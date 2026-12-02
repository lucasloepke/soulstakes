-- Things a smashed breakable leaves on the floor: a potion, a chip vacuum or a power-up.
local cfg = require("data.arena")
local sprites = require("src.gfx.sprites")
local pickups = {}

function pickups.add(list, kind, x, y) list[#list + 1] = { kind = kind, x = x, y = y, t = 0 } end

-- Calls onPick(kind) for each pickup the player touches.
function pickups.update(list, dt, px, py, pr, onPick)
  local r = cfg.drops.pickupRadius + pr
  for i = #list, 1, -1 do
    local p = list[i]
    p.t = p.t + dt
    local dx, dy = p.x - px, p.y - py
    if dx * dx + dy * dy <= r * r then table.remove(list, i); onPick(p.kind) end
  end
end

-- Pickups glow above the darkness.
function pickups.lights(list, out)
  for _, p in ipairs(list) do out[#out + 1] = { x = p.x, y = p.y, r = 34, glow = { 1, 0.85, 0.4, 0.1 } } end
end

function pickups.draw(list)
  for _, p in ipairs(list) do
    local pop = math.min(1, p.t / 0.2)
    local bob = math.sin(p.t * 4) * 1.5
    love.graphics.setColor(0, 0, 0, 0.35); love.graphics.ellipse("fill", p.x, p.y + 8, 5, 2)
    love.graphics.setColor(1, 1, 1, 1)
    sprites.draw("pickup_" .. p.kind, p.x, p.y + bob - (1 - pop) * 8, { sx = 0.6 + 0.4 * pop })
  end
end

return pickups
