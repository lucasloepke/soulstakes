local balance = require("data.balance")
local input = require("src.core.input")
local player = {}

function player.new(stats)
  return { x = 0, y = 0, radius = balance.player.radius, hp = stats.maxHp, maxHp = stats.maxHp,
    speed = stats.speed, iframes = 0, facing = 1, walkT = 0 }
end

function player.update(p, dt)
  local dx, dy = input.moveVector()
  p.x, p.y = p.x + dx * p.speed * dt, p.y + dy * p.speed * dt
  if dx ~= 0 then p.facing = dx < 0 and -1 or 1 end
  p.moving = dx ~= 0 or dy ~= 0
  if p.moving then p.walkT = p.walkT + dt end
  p.iframes = math.max(0, p.iframes - dt)
end

-- Returns true if damage was taken.
function player.hurt(p, dmg, god)
  if p.iframes > 0 or god then return false end
  p.hp = math.max(0, p.hp - dmg)
  p.iframes = balance.player.iframes
  require("src.audio.bus").play("player_hurt")
  return true
end

function player.draw(p, sprites)
  if p.iframes > 0 and math.floor(p.iframes * 20) % 2 == 0 then return end
  local bob = p.moving and math.abs(math.sin(p.walkT * 12)) * -1.5 or 0
  -- shadow
  love.graphics.setColor(0, 0, 0, 0.4)
  love.graphics.ellipse("fill", math.floor(p.x), math.floor(p.y + 20), 10, 3)
  love.graphics.setColor(1, 1, 1, 1)
  sprites.draw("player", p.x, p.y + bob, { sx = p.facing })
end

return player
