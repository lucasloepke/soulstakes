-- Enemy swarm: pure helpers (nearest, velocity) + a manager that uses a pool and spatial hash.
local pool = require("src.core.pool")
local spatial_hash = require("src.core.spatial_hash")
local defs = require("data.enemies")
local spawner = require("src.game.spawner")
local bullets = require("src.run.bullets")

local enemies = {}

-- Up to n live enemies closest to (x, y), nearest first, optionally within maxDist.
function enemies.nearest(list, x, y, n, maxDist)
  local best = {}
  local maxD2 = maxDist and maxDist * maxDist or math.huge
  for i = 1, #list do
    local o = list[i]
    if not o._dead then
      local dx, dy = o.x - x, o.y - y
      local d2 = dx * dx + dy * dy
      if d2 <= maxD2 then
        if #best < n then best[#best + 1] = { o, d2 }
        elseif d2 < best[#best][2] then best[#best] = { o, d2 } else goto continue end
        table.sort(best, function(a, b) return a[2] < b[2] end)
      end
    end
    ::continue::
  end
  local out = {}
  for i = 1, #best do out[i] = best[i][1] end
  return out
end

-- Velocity of an enemy of type def at (x, y) chasing (px, py), with sway as a side-to-side oscillation.
function enemies.velocity(def, x, y, px, py, age)
  local dx, dy = px - x, py - y
  local len = math.sqrt(dx * dx + dy * dy)
  if len < 1e-6 then return 0, 0 end
  dx, dy = dx / len, dy / len
  local vx, vy = dx * def.speed, dy * def.speed
  if def.sway then
    local w = 2 * math.pi * def.sway.freq
    local side = def.sway.amp * w * math.cos(w * age) -- derivative of amp*sin(w*age)
    vx, vy = vx - dy * side, vy + dx * side
  end
  return vx, vy
end

local Manager = {}
Manager.__index = Manager

-- sp: the circle's spawner (spawner.forCircle); circle 1's when omitted.
function enemies.newManager(rng, sp)
  return setmetatable({
    sp = sp or spawner,
    pool = pool.new(function() return {} end),
    hash = spatial_hash.new(32),
    rng = rng, spawnAcc = 0, scratch = {},
  }, Manager)
end

function Manager:spawn(kind, x, y, hpMult)
  local st = self.sp.kindStats(kind)
  local e = self.pool:get()
  e.kind, e.stats = kind, st
  e.x, e.y, e.radius = x, y, st.radius
  e.hp = st.hp * hpMult
  e.shootT = st.shoot and st.shoot.every * (0.5 + self.rng() * 0.5) or nil
  e.age = self.rng() * 10
  e.flash, e.kbx, e.kby, e.slowT = 0, 0, 0, 0
  e.lair, e.maxHp, e.pat = nil, nil, nil -- pooled tables: forget a guardian's past life
  return e
end

-- A boss calls up `n` of a kind in a ring `r` around (x, y), never past maxAlive. Returns how many came.
function Manager:summon(kind, n, x, y, r, hpMult)
  local made = 0
  for i = 1, n do
    if #self.pool.live >= defs.spawn.maxAlive then break end
    local a = (i - 1) * 2 * math.pi / n
    self:spawn(kind, x + math.cos(a) * r, y + math.sin(a) * r, hpMult)
    made = made + 1
  end
  return made
end

-- onShoot(e) is called when a shooter within range is ready to fire.
function Manager:update(dt, t, player, onShoot)
  -- spawning
  -- rate / pick may be overridden (the boss fight thins the swarm to a trickle); place keeps spawns in the arena
  self.spawnAcc = self.spawnAcc + (self.rate or self.sp.rate)(t) * dt
  while self.spawnAcc >= 1 do
    self.spawnAcc = self.spawnAcc - 1
    if #self.pool.live < defs.spawn.maxAlive then
      local x, y = (self.place or self.sp.position)(player.x, player.y, self.rng)
      self:spawn((self.pick or self.sp.pickKind)(t, self.rng), x, y, self.sp.hpMult(t))
    end
  end
  -- movement
  local px, py = player.x, player.y
  self.pool:each(function(e)
    e.age = e.age + dt
    e.flash = math.max(0, e.flash - dt)
    local vx, vy = enemies.velocity(e.stats, e.x, e.y, px, py, e.age)
    if e.slowT > 0 then e.slowT = e.slowT - dt; vx, vy = vx * 0.5, vy * 0.5 end -- roulette aura slow
    e.x = e.x + vx * dt + e.kbx
    e.y = e.y + vy * dt + e.kby
    e.kbx, e.kby = 0, 0
    e.facing = (px < e.x) and -1 or 1
    local dx, dy = e.x - px, e.y - py
    if e.shootT and bullets.shooterReady(e, dt) and onShoot and dx * dx + dy * dy <= 300 * 300 then onShoot(e) end
    if dx * dx + dy * dy > 500 * 500 then e.x, e.y = (self.place or self.sp.position)(px, py, self.rng) end
  end)
  -- rebuild hash, then light separation
  local hash = self.hash
  hash:clear()
  self.pool:each(function(e) hash:insert(e) end)
  local scratch = self.scratch
  self.pool:each(function(e)
    for i = #scratch, 1, -1 do scratch[i] = nil end
    hash:query(e.x, e.y, e.radius * 2, scratch)
    for i = 1, #scratch do
      local o = scratch[i]
      if o ~= e and not o._dead then
        local dx, dy = e.x - o.x, e.y - o.y
        local d2, min = dx * dx + dy * dy, e.radius + o.radius
        if d2 < min * min and d2 > 1e-6 then
          local d = math.sqrt(d2)
          local push = (min - d) * 0.25
          e.x, e.y = e.x + dx / d * push, e.y + dy / d * push
        end
      end
    end
  end)
end

-- Candidates near (x, y) within r (may include false positives).
function Manager:query(x, y, r)
  local scratch = self.scratch
  for i = #scratch, 1, -1 do scratch[i] = nil end
  return self.hash:query(x, y, r, scratch)
end

-- What a weapon can hit near (x, y): the enemies, plus any live crate, urn or coffin in reach (self.props, the
-- run's breakables). Contact damage and auto-aim use query and the pool, so they never see a crate.
local PROP_STATS = { prop = true, boss = true } -- boss: the aura's knockback leaves it be
function Manager:targets(x, y, r)
  local out = self:query(x, y, r)
  local props = self.props
  if props then
    for _, b in ipairs(props) do
      if b.alive then
        local dx, dy, rr = b.x - x, b.y - y, r + b.r
        if dx * dx + dy * dy <= rr * rr then
          b.radius, b._dead, b.prop, b.stats = b.r, false, true, PROP_STATS
          out[#out + 1] = b
        end
      end
    end
  end
  return out
end

function Manager:hit(e, damage, fromX, fromY)
  if e.prop then -- a weapon smashed a crate: no kill, no chips from the kill; the crate drops its own thing
    if e.alive then
      e.alive, e._dead = false, true
      if self.onProp then self.onProp(e) end
    end
    return false
  end
  e.hp = e.hp - damage
  e.flash = e.stats.boss and 0.04 or 0.08 -- a big boss blinking white on every card is too much
  local dx, dy = e.x - fromX, e.y - fromY
  local d = math.sqrt(dx * dx + dy * dy)
  if d > 1e-6 then e.kbx, e.kby = dx / d * 2, dy / d * 2 end
  if e.hp <= 0 then self.pool:release(e) return true end
  return false
end

-- Removes every live enemy except `keep` (an enemy, or a function keep(e) -> bool), calling onEach(e) first
-- (no kill credit, no chips).
function Manager:clear(keep, onEach)
  local spare = type(keep) == "function" and keep or function(e) return e == keep end
  self.pool:each(function(e)
    if not spare(e) then
      if onEach then onEach(e) end
      self.pool:release(e)
    end
  end)
end

function Manager:draw(sprites)
  self.pool:each(function(e)
    local bob = math.sin(e.age * 8) * 0.6
    sprites.draw(e.stats.sprite, e.x, e.y + bob, { sx = (e.facing or 1) * (e.stats.scale or 1), flash = e.flash > 0 })
  end)
end

return enemies
