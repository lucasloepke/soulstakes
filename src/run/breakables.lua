-- Crates, urns and coffins: walk into one to smash it. rollDrop picks what it leaves.
local cfg = require("data.arena")
local sprites = require("src.gfx.sprites")
local breakables = {}

function breakables.rollDrop(rng)
  local names, total = {}, 0
  for k, w in pairs(cfg.drops.weights) do names[#names + 1] = k; total = total + w end
  table.sort(names)
  local roll = rng() * total
  for _, k in ipairs(names) do roll = roll - cfg.drops.weights[k]; if roll < 0 then return k end end
  return names[#names]
end

-- layoutList: { {kind, x, y}, ... } from arena.layout
function breakables.new(layoutList)
  local list = {}
  for i, b in ipairs(layoutList) do
    list[i] = { kind = b.kind, x = b.x, y = b.y, r = cfg.breakables.radius[b.kind], alive = true }
  end
  return list
end

-- Smashes every breakable the player (px, py, radius pr) touches, calling onSmash(b).
function breakables.update(list, px, py, pr, onSmash)
  for _, b in ipairs(list) do
    if b.alive then
      local dx, dy, r = b.x - px, b.y - py, b.r + pr
      if dx * dx + dy * dy <= r * r then b.alive = false; onSmash(b) end
    end
  end
end

function breakables.draw(list, camX, camY)
  for _, b in ipairs(list) do
    if b.alive and b.x > camX - 24 and b.x < camX + 664 and b.y > camY - 24 and b.y < camY + 384 then
      love.graphics.setColor(0, 0, 0, 0.4); love.graphics.ellipse("fill", b.x, b.y + b.r - 1, b.r + 1, 3)
      love.graphics.setColor(1, 1, 1, 1)
      sprites.draw("arena_" .. b.kind, b.x, b.y)
    end
  end
end

return breakables
