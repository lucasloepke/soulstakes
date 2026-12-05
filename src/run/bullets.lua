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

-- opts (boss bullets, step 8): size (a bigger hit and sprite), look (a sprite: "heart", "chip"), spin (curves by
-- that many rad/s), split = { after, n, speed, damage } (after `after` s it bursts into n in an even ring).
function B:fire(x, y, vx, vy, damage, opts)
  local b = self.pool:get()
  b.x, b.y, b.vx, b.vy, b.damage, b.life, b.age = x, y, vx, vy, damage, LIFETIME, 0
  b.size, b.look, b.spin, b.split = 1, nil, nil, nil -- pooled tables: forget a past bullet's options
  if opts then b.size, b.look, b.spin, b.split = opts.size or 1, opts.look, opts.spin, opts.split end
end

function B:update(dt, p, god)
  local splits
  self.pool:each(function(b)
    if b.spin then
      local c, s = math.cos(b.spin * dt), math.sin(b.spin * dt)
      b.vx, b.vy = b.vx * c - b.vy * s, b.vx * s + b.vy * c
    end
    b.x, b.y = b.x + b.vx * dt, b.y + b.vy * dt
    b.life, b.age = b.life - dt, b.age + dt
    if b.split and b.age >= b.split.after then
      splits = splits or {}
      splits[#splits + 1] = { b.x, b.y, b.split, math.atan2(b.vy, b.vx) }
      self.pool:release(b) return
    end
    if b.life <= 0 then self.pool:release(b) return end
    local dx, dy, r = b.x - p.x, b.y - p.y, p.radius + 3 * b.size
    if dx * dx + dy * dy <= r * r then
      player.hurt(p, b.damage, god)
      self.pool:release(b)
    end
  end)
  if splits then -- fired after the pass, so the pool isn't changed while it's walked
    for _, sp in ipairs(splits) do
      local x, y, sl, a0 = sp[1], sp[2], sp[3], sp[4]
      for i = 0, sl.n - 1 do
        local a = a0 + i * 2 * math.pi / sl.n
        self:fire(x, y, math.cos(a) * sl.speed, math.sin(a) * sl.speed, sl.damage)
      end
    end
  end
end

function B:clear() self.pool:each(function(b) self.pool:release(b) end) end

function B:draw(sprites)
  self.pool:each(function(b)
    if b.look then sprites.draw("bullet_" .. b.look, b.x, b.y, { sx = b.size, r = b.look == "chip" and b.age * 3 or 0 })
    else sprites.draw("bullet", b.x, b.y, { r = b.age * 8, sx = b.size }) end
  end)
end

return bullets
