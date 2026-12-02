-- Enemy bullets (red elites). Pure except draw().
local pool = require("src.core.pool")
local player = require("src.run.player")
local bullets = {}
local LIFETIME = 4

function bullets.aim(ex, ey, px, py, speed)
  local dx, dy = px - ex, py - ey
  local d = math.sqrt(dx * dx + dy * dy)
  if d < 1e-6 then return 0, speed end
  return dx / d * speed, dy / d * speed
end

-- Counts the shooter's timer down; true (and resets) when it is time to fire.
function bullets.shooterReady(e, dt)
  e.shootT = e.shootT - dt
  if e.shootT <= 0 then e.shootT = e.stats.shoot.every return true end
  return false
end

local B = {}
B.__index = B

function bullets.new() return setmetatable({ pool = pool.new(function() return {} end) }, B) end

function B:fire(x, y, vx, vy, damage)
  local b = self.pool:get()
  b.x, b.y, b.vx, b.vy, b.damage, b.life, b.age = x, y, vx, vy, damage, LIFETIME, 0
end

function B:update(dt, p, god)
  local r = p.radius + 3
  self.pool:each(function(b)
    b.x, b.y = b.x + b.vx * dt, b.y + b.vy * dt
    b.life, b.age = b.life - dt, b.age + dt
    if b.life <= 0 then self.pool:release(b) return end
    local dx, dy = b.x - p.x, b.y - p.y
    if dx * dx + dy * dy <= r * r then
      player.hurt(p, b.damage, god)
      self.pool:release(b)
    end
  end)
end

function B:clear() self.pool:each(function(b) self.pool:release(b) end) end

function B:draw(sprites)
  self.pool:each(function(b) sprites.draw("bullet", b.x, b.y, { r = b.age * 8 }) end)
end

return bullets
