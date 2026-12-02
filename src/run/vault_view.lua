-- Draws the active vault: a rotating ring of gold on the floor, the progress arc, and the chest in the middle.
local cfg = require("data.arena")
local sprites = require("src.gfx.sprites")
local colors = require("src.ui.colors")
local V = cfg.vaults
local view = {}

function view.draw(v, t) -- the ring, above the darkness
  local left = V.life - v.age
  local fade = left < 10 and (0.55 + 0.45 * math.abs(math.sin(t * (left < 4 and 10 or 5)))) or 1
  local r = V.radius
  colors.set("y", 0.07 * fade); love.graphics.circle("fill", v.x, v.y, r)
  -- dashed rune ring, faster while you stand in it
  local spin = t * (v.inside and 1.6 or 0.4)
  love.graphics.setLineWidth(2)
  colors.set(v.inside and "y" or "o", 0.75 * fade)
  for i = 0, 23 do
    local a = spin + i / 24 * math.pi * 2
    love.graphics.arc("line", "open", v.x, v.y, r, a, a + math.pi * 2 / 24 * 0.55, 3)
  end
  -- progress
  if v.progress > 0 then
    colors.set("y", fade); love.graphics.setLineWidth(3)
    love.graphics.arc("line", "open", v.x, v.y, r - 5, -math.pi / 2, -math.pi / 2 + v.progress / V.need * math.pi * 2, 32)
  end
  love.graphics.setLineWidth(1)
  love.graphics.setColor(1, 1, 1, 1)
end

-- The chest sits in the world (under the darkness, lit by the vault's light) so the player can stand in front.
function view.drawChest(v, t)
  local left = V.life - v.age
  local fade = left < 10 and (0.55 + 0.45 * math.abs(math.sin(t * (left < 4 and 10 or 5)))) or 1
  -- the chest rattles harder as it nears opening
  local k = v.progress / V.need
  local shake = v.inside and math.sin(t * 50) * k * 1.5 or 0
  love.graphics.setColor(0, 0, 0, 0.4); love.graphics.ellipse("fill", v.x, v.y + 9, 11, 3)
  love.graphics.setColor(1, 1, 1, fade)
  sprites.draw("arena_vault", v.x + shake, v.y - 2 + math.sin(t * 2) * 1)
  love.graphics.setColor(1, 1, 1, 1)
end

function view.light(v, t, out)
  out[#out + 1] = { x = v.x, y = v.y, r = V.radius + 50 + math.sin(t * 3) * 4, glow = { 1, 0.8, 0.3, 0.14 } }
end

return view
