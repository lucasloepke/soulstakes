-- Lucky coin: flies at the nearest enemy and ricochets to the next; each hit may flip for double damage.
-- Pure helpers (nextTarget, flip) are unit-tested.
local pool = require("src.core.pool")
local bus = require("src.audio.bus")
local aim = require("src.game.aim")
local crit = require("src.game.crit")
local coin = {}
local C = {}
C.__index = C
local RANGE, SPARK_TIME = 260, 0.4
local PING_GAP = 0.18 -- ricochets are many; the ping isn't (2026-12-06: "the constantly pinging ... gets annoying")

-- Nearest live enemy within range of (x, y) that this coin hasn't hit yet.
function coin.nextTarget(list, x, y, hit, range)
  local best, bestD2 = nil, range * range
  for i = 1, #list do
    local o = list[i]
    if not o._dead and not hit[o] then
      local dx, dy = o.x - x, o.y - y
      local d2 = dx * dx + dy * dy
      if d2 <= bestD2 then best, bestD2 = o, d2 end
    end
  end
  return best
end

-- Damage after the flip: double with probability `chance`. Returns damage, flipped.
function coin.flip(damage, chance, rng)
  if rng() < chance then return damage * 2, true end
  return damage, false
end

-- True when a ricochet may ping now (and starts the wait); the flip's sound always plays.
function coin.pingReady(c)
  if (c.pingCool or 0) > 0 then return false end
  c.pingCool = PING_GAP
  return true
end
function coin.cool(c, dt) c.pingCool = math.max(0, (c.pingCool or 0) - dt) end

function coin.new(rng)
  return setmetatable({ pool = pool.new(function() return { hit = {} } end), sparks = {}, cooldown = 0.4, rng = rng or love.math.random }, C)
end

-- (aimX, aimY): throw the coins that way, always; they fly straight until they hit something, then ricochet.
-- Without it, each coin heads for the nearest enemy in range (auto-aim), or none is thrown.
function C:fire(px, py, w, live, aimX, aimY)
  if aimX then
    local base = math.atan2(aimY, aimX)
    for i = 1, w.count do
      local a = aim.spread(base, i, w.count, aim.COIN_SPREAD)
      local c = self.pool:get()
      for k in pairs(c.hit) do c.hit[k] = nil end
      c.x, c.y, c.target, c.bounces, c.life, c.age = px, py, nil, w.bounces, w.lifetime, 0
      c.dirX, c.dirY = math.cos(a), math.sin(a)
    end
    return true
  end
  local used = {}
  local fired = false
  for _ = 1, w.count do
    local t = coin.nextTarget(live, px, py, used, RANGE) or coin.nextTarget(live, px, py, {}, RANGE)
    if not t then break end
    used[t] = true
    local c = self.pool:get()
    for k in pairs(c.hit) do c.hit[k] = nil end
    c.x, c.y, c.target, c.bounces, c.life, c.age = px, py, t, w.bounces, w.lifetime, 0
    c.dirX, c.dirY = nil, nil
    fired = true
  end
  return fired
end

function C:update(dt, player, w, mgr, onKill, onHit, onFire)
  self.cooldown = self.cooldown - dt
  coin.cool(self, dt)
  if self.cooldown <= 0 then
    if self:fire(player.x, player.y, w, mgr.pool.live, aim.of(player)) then
      self.cooldown = w.cooldown
      if onFire then onFire() end
    else self.cooldown = 0 end
  end
  local live = mgr.pool.live
  self.pool:each(function(c)
    c.age, c.life = c.age + dt, c.life - dt
    if c.life <= 0 then self.pool:release(c) return end
    if c.dirX then -- thrown straight: fly until it touches an enemy, then ricochet from it
      local step = w.speed * dt
      c.x, c.y = c.x + c.dirX * step, c.y + c.dirY * step
      local cand = mgr:targets(c.x, c.y, 16)
      for i = 1, #cand do
        local e = cand[i]
        local r = e.radius + 4
        if not e._dead and (e.x - c.x) ^ 2 + (e.y - c.y) ^ 2 <= r * r then
          c.dirX, c.dirY, c.target = nil, nil, e
          break
        end
      end
      if c.dirX then return end
    end
    local t = c.target
    if not t or t._dead then
      t = coin.nextTarget(live, c.x, c.y, c.hit, w.bounceRange)
      c.target = t
      if not t then self.pool:release(c) return end
    end
    local dx, dy = t.x - c.x, t.y - c.y
    local d = math.sqrt(dx * dx + dy * dy)
    local step = w.speed * dt
    if d <= t.radius + 4 or d <= step then
      local dmg, flipped = coin.flip(w.damage, w.flip, self.rng)
      c.hit[t] = true
      if flipped then
        bus.play("coin_flip")
        self.sparks[#self.sparks + 1] = { x = t.x, y = t.y, t = 0 }
      elseif coin.pingReady(self) then bus.play("coin_ping", { pitch = 0.9 + self.rng() * 0.2 }) end
      if mgr:hit(t, (crit.apply(dmg, w.crit, self.rng, flipped)), c.x, c.y) then onKill(t) elseif onHit then onHit(t) end
      c.bounces = c.bounces - 1
      if c.bounces < 0 and not w.endless then self.pool:release(c) return end
      if w.endless then -- Double Eagle: bounce on to the nearest other enemy until the coin's life runs out
        for k in pairs(c.hit) do c.hit[k] = nil end
        c.hit[t] = true
      end
      c.target = coin.nextTarget(live, c.x, c.y, c.hit, w.bounceRange)
      if not c.target then self.pool:release(c) end
    else
      c.x, c.y = c.x + dx / d * step, c.y + dy / d * step
    end
  end)
  for i = #self.sparks, 1, -1 do
    local s = self.sparks[i]; s.t = s.t + dt
    if s.t > SPARK_TIME then table.remove(self.sparks, i) end
  end
end

function C:draw(sprites)
  local colors = require("src.ui.colors")
  self.pool:each(function(c)
    local flipX = math.cos(c.age * 22)
    sprites.draw("coin", c.x, c.y, { sx = math.abs(flipX) < 0.2 and 0.2 or math.abs(flipX), sy = 1 })
  end)
  love.graphics.setFont(Game.fonts.small)
  for _, s in ipairs(self.sparks) do
    local k = s.t / SPARK_TIME
    colors.set("k", 1 - k); love.graphics.printf("x2", s.x - 19, s.y - 15 - k * 10, 40, "center")
    colors.set("y", 1 - k); love.graphics.printf("x2", s.x - 20, s.y - 16 - k * 10, 40, "center")
  end
  love.graphics.setColor(1, 1, 1, 1)
end

return coin
