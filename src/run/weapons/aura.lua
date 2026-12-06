-- Roulette aura: chips orbit the player; each hit rolls an effect: double damage, knockback, or slow.
-- Pure helpers (positions, proc) are unit-tested.
local bus = require("src.audio.bus")
local crit = require("src.game.crit")
local aura = {}
local A = {}
A.__index = A
local TAU = math.pi * 2
local CHIP_R, CHIP_SCALE = 7, 1.5

-- Where n chips sit on a ring of radius r around (px, py), turned by angle.
function aura.positions(n, r, angle, px, py)
  local out = {}
  for i = 1, n do
    local a = angle + (i - 1) * TAU / n
    out[i] = { x = px + math.cos(a) * r, y = py + math.sin(a) * r }
  end
  return out
end

-- The rings the chips ride: the outer one, and with the evolution (w.inner) a second ring inside it, at that
-- share of the radius, turning the other way.
function aura.orbits(w, angle)
  local out = { { r = w.radius, angle = angle } }
  if w.inner then out[2] = { r = w.radius * w.inner, angle = -angle } end
  return out
end

function aura.proc(rng)
  local r = rng()
  if r < 1 / 3 then return "double" elseif r < 2 / 3 then return "knock" end
  return "slow"
end

function aura.new(rng)
  local function weak() return setmetatable({}, { __mode = "k" }) end
  return setmetatable({ angle = 0, t = 0, last = { weak(), weak() }, rings = {}, rng = rng or love.math.random }, A)
end

function A:update(dt, player, w, mgr, onKill, onHit)
  self.angle = (self.angle + w.spin * dt) % TAU
  self.t = self.t + dt
  self.cx, self.cy = player.x, player.y
  self.rings = {}
  for ri, o in ipairs(aura.orbits(w, self.angle)) do
    local pos = aura.positions(w.count, o.r, o.angle, player.x, player.y)
    self.rings[ri] = { r = o.r, pos = pos, angle = o.angle }
    self:sweep(pos, self.last[ri], player, w, mgr, onKill, onHit) -- each ring keeps its own hit timers
  end
end

-- Chips at `pos` hit every enemy they touch, at most once per w.hitEvery per enemy (timers in `last`).
function A:sweep(pos, last, player, w, mgr, onKill, onHit)
  local reach = CHIP_R * w.size
  for _, p in ipairs(pos) do
    local cand = mgr:targets(p.x, p.y, reach + 8)
    for i = 1, #cand do
      local e = cand[i]
      if not e._dead and (last[e] or -99) + w.hitEvery <= self.t then
        local dx, dy = e.x - p.x, e.y - p.y
        local r = e.radius + reach
        if dx * dx + dy * dy <= r * r then
          last[e] = self.t
          local effect = aura.proc(self.rng)
          local dmg = effect == "double" and w.damage * 2 or w.damage
          if w.healChance and self.rng() < w.healChance then -- Wheel of Fortune: a hit may heal
            player.hp = math.min(player.maxHp, player.hp + w.heal)
          end
          -- a hit already doubled by the "double" proc doesn't crit on top (doubles once, like the coin's flip)
          if mgr:hit(e, (crit.apply(dmg, w.crit, self.rng, effect == "double")), player.x, player.y) then onKill(e)
          else
            if onHit then onHit(e) end
            local ox, oy = e.x - player.x, e.y - player.y
            local d = math.sqrt(ox * ox + oy * oy)
            if effect == "knock" and not e.stats.boss and d > 1e-6 then e.kbx, e.kby = ox / d * 14, oy / d * 14
            elseif effect == "slow" then e.slowT = 1.5 end
          end
          bus.play("aura_hit", { pitch = effect == "double" and 1.4 or 1 })
        end
      end
    end
  end
end

function A:draw(sprites)
  local colors = require("src.ui.colors")
  for _, ring in ipairs(self.rings) do
    colors.set("y", 0.12); love.graphics.circle("line", self.cx, self.cy, ring.r) -- a faint track for the chips
    love.graphics.setColor(1, 1, 1, 1)
    for i, p in ipairs(ring.pos) do
      sprites.draw(i % 3 == 0 and "chip_green" or (i % 2 == 1 and "chip_red" or "chip_black"), p.x, p.y, { r = ring.angle * 2, sx = CHIP_SCALE })
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
end

return aura
