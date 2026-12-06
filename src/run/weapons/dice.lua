-- Dice bombs: lobs dice at nearby enemies; each lands and explodes for 1 to 6 times its damage.
-- Pure helpers (roll, inBlast) are unit-tested; the rest drives the pool and draws.
local pool = require("src.core.pool")
local enemiesMod = require("src.run.enemies")
local bus = require("src.audio.bus")
local aim = require("src.game.aim")
local crit = require("src.game.crit")
local dice = {}
local D = {}
D.__index = D
local ARC, BLAST_TIME = 34, 0.35

-- A roll in [minRoll or 1, 6] (Snake Eyes rolls 4 to 6).
function dice.roll(rng, minRoll)
  local lo = minRoll or 1
  return math.min(6, lo + math.floor(rng() * (7 - lo)))
end

-- Live enemies whose centre is within r of (x, y).
function dice.inBlast(list, x, y, r)
  local out = {}
  for i = 1, #list do
    local o = list[i]
    if not o._dead then
      local dx, dy = o.x - x, o.y - y
      if dx * dx + dy * dy <= r * r then out[#out + 1] = o end
    end
  end
  return out
end

function dice.new(rng)
  return setmetatable({ pool = pool.new(function() return {} end), blasts = {}, splits = {}, cooldown = 0.5, rng = rng or love.math.random }, D)
end

local function newDie(self, px, py, tx, ty)
  local d = self.pool:get()
  d.sx, d.sy, d.tx, d.ty = px, py, tx, ty
  d.age, d.x, d.y, d.spin = 0, px, py, self.rng() * 6
end

-- (aimX, aimY): lob the dice that way, always; without it, at the nearest enemies in range, or not at all.
function D:fire(px, py, w, live, aimX, aimY)
  if aimX then
    local base, reach = math.atan2(aimY, aimX), w.range * aim.DICE_REACH
    for i = 1, w.count do
      local a = aim.spread(base, i, w.count, aim.DICE_SPREAD)
      newDie(self, px, py, px + math.cos(a) * reach, py + math.sin(a) * reach)
    end
    return true
  end
  local targets = enemiesMod.nearest(live, px, py, w.count, w.range)
  if #targets == 0 then return false end
  for i = 1, w.count do
    local t = targets[(i - 1) % #targets + 1]
    local jitter = i > #targets and 16 or 0 -- extra dice on the same enemy land around it
    newDie(self, px, py, t.x + (self.rng() - 0.5) * jitter * 2, t.y + (self.rng() - 0.5) * jitter * 2)
  end
  return true
end

-- A blast at (x, y): every live enemy within r takes dmg (each rolls its own crit).
function D:blast(x, y, r, dmg, roll, w, mgr, onKill, onHit)
  local hits = dice.inBlast(mgr:targets(x, y, r), x, y, r)
  for _, e in ipairs(hits) do
    if mgr:hit(e, (crit.apply(dmg, w.crit, self.rng)), x, y) then onKill(e) elseif onHit then onHit(e) end
  end
  self.blasts[#self.blasts + 1] = { x = x, y = y, r = r, t = 0, roll = roll }
end

function D:explode(d, w, mgr, onKill, onHit)
  local roll = dice.roll(self.rng, w.minRoll)
  local dmg = w.damage * roll
  self:blast(d.tx, d.ty, w.radius, dmg, roll, w, mgr, onKill, onHit)
  bus.play("dice_boom", { pitch = 1.25 - roll * 0.07 })
  for _ = 1, w.splits or 0 do -- Snake Eyes: smaller blasts follow nearby; they don't split again
    local a = self.rng() * math.pi * 2
    self.splits[#self.splits + 1] = { x = d.tx + math.cos(a) * w.splitDist, y = d.ty + math.sin(a) * w.splitDist,
      t = w.splitDelay, r = w.radius * w.splitScale, dmg = dmg * w.splitScale, roll = roll }
  end
end

function D:update(dt, player, w, mgr, onKill, onHit, onFire)
  self.cooldown = self.cooldown - dt
  if self.cooldown <= 0 then
    if self:fire(player.x, player.y, w, mgr.pool.live, aim.of(player)) then
      self.cooldown = w.cooldown
      if onFire then onFire() end
    else self.cooldown = 0 end
  end
  self.pool:each(function(d)
    d.age = d.age + dt
    local k = math.min(1, d.age / w.flight)
    d.x = d.sx + (d.tx - d.sx) * k
    d.y = d.sy + (d.ty - d.sy) * k - math.sin(math.pi * k) * ARC
    d.spin = d.spin + dt * 12
    if k >= 1 then self:explode(d, w, mgr, onKill, onHit); self.pool:release(d) end
  end)
  for i = #self.splits, 1, -1 do
    local sp = self.splits[i]; sp.t = sp.t - dt
    if sp.t <= 0 then
      table.remove(self.splits, i)
      self:blast(sp.x, sp.y, sp.r, sp.dmg, sp.roll, w, mgr, onKill, onHit)
      bus.play("dice_boom", { pitch = 1.4 })
    end
  end
  for i = #self.blasts, 1, -1 do
    local b = self.blasts[i]; b.t = b.t + dt
    if b.t > BLAST_TIME then table.remove(self.blasts, i) end
  end
end

function D:draw(sprites)
  local colors = require("src.ui.colors")
  for _, b in ipairs(self.blasts) do
    local k = b.t / BLAST_TIME
    colors.set("o", 0.45 * (1 - k)); love.graphics.circle("fill", b.x, b.y, b.r * (0.6 + 0.4 * k))
    colors.set("y", 1 - k); love.graphics.setLineWidth(2); love.graphics.circle("line", b.x, b.y, b.r * (0.6 + 0.4 * k))
    love.graphics.setLineWidth(1)
    love.graphics.setFont(Game.fonts.small)
    colors.set("w", 1 - k); love.graphics.printf(tostring(b.roll), b.x - 20, b.y - 14 - k * 8, 40, "center")
  end
  love.graphics.setColor(1, 1, 1, 1)
  self.pool:each(function(d)
    love.graphics.setColor(0, 0, 0, 0.35)
    local k = math.min(1, d.age / 0.45)
    love.graphics.ellipse("fill", d.sx + (d.tx - d.sx) * k, d.sy + (d.ty - d.sy) * k + 4, 4, 1.5)
    love.graphics.setColor(1, 1, 1, 1)
    sprites.draw("die", d.x, d.y, { r = d.spin })
  end)
end

return dice
