-- Deck-of-cards weapon: fires fans of cards; cards pierce and hit each enemy once.
local pool = require("src.core.pool")
local enemiesMod = require("src.run.enemies")
local aim = require("src.game.aim")
local crit = require("src.game.crit")

local projectiles = {}
local P = {}
P.__index = P

local RANGE = 260

function projectiles.new(rng)
  return setmetatable({ pool = pool.new(function() return { hit = {} } end), cooldown = 0.3, rng = rng or (love and love.math.random) or math.random }, P)
end

-- (aimX, aimY): fire that way, always; without it, at the nearest enemy in range (auto-aim), or not at all.
function P:fire(px, py, w, enemyList, aimX, aimY)
  local base
  if aimX then base = math.atan2(aimY, aimX)
  else
    local target = enemiesMod.nearest(enemyList, px, py, 1, RANGE)[1]
    if not target then return false end
    base = math.atan2(target.y - py, target.x - px)
  end
  local n = w.ring or w.count -- the Stacked Deck throws a full ring, turned with the aim
  for i = 1, n do
    local a = w.ring and aim.ring(base, i, n) or aim.spread(base, i, w.count, w.spread)
    local c = self.pool:get()
    c.x, c.y = px, py
    c.vx, c.vy = math.cos(a) * w.speed, math.sin(a) * w.speed
    c.life, c.damage, c.hitsLeft = w.lifetime, w.damage, w.pierce + 1
    c.radius, c.size, c.spin = 4 * w.size, w.size, a
    for k in pairs(c.hit) do c.hit[k] = nil end
  end
  return true
end

-- Advances weapon cooldown and cards. onKill(enemy) is called for each kill.
-- onKill(enemy) on each kill; onHit(enemy) on each non-lethal hit; onFire() once per volley.
function P:update(dt, player, w, mgr, onKill, onHit, onFire)
  self.cooldown = self.cooldown - dt
  if self.cooldown <= 0 then
    if self:fire(player.x, player.y, w, mgr.pool.live, aim.of(player)) then
      self.cooldown = w.cooldown
      if onFire then onFire() end
    else self.cooldown = 0 end
  end
  self.pool:each(function(c)
    c.x, c.y = c.x + c.vx * dt, c.y + c.vy * dt
    c.spin = c.spin + dt * 14
    c.life = c.life - dt
    if c.life <= 0 then self.pool:release(c) return end
    local cand = mgr:targets(c.x, c.y, c.radius + 8)
    for i = 1, #cand do
      local e = cand[i]
      if not e._dead and not c.hit[e] then
        local dx, dy = e.x - c.x, e.y - c.y
        local r = e.radius + c.radius
        if dx * dx + dy * dy <= r * r then
          c.hit[e] = true
          if mgr:hit(e, (crit.apply(c.damage, w.crit, self.rng)), c.x, c.y) then onKill(e) elseif onHit then onHit(e) end
          c.hitsLeft = c.hitsLeft - 1
          if c.hitsLeft <= 0 then self.pool:release(c) return end
        end
      end
    end
  end)
end

function P:draw(sprites)
  self.pool:each(function(c) sprites.draw("card", c.x, c.y, { r = c.spin, sx = c.size }) end)
end

return projectiles
