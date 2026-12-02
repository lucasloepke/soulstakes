-- Roulette aura: chips orbit the player; each hit rolls an effect: double damage, knockback, or slow.
-- Pure helpers (positions, proc) are unit-tested.
local bus = require("src.audio.bus")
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

function aura.proc(rng)
  local r = rng()
  if r < 1 / 3 then return "double" elseif r < 2 / 3 then return "knock" end
  return "slow"
end

function aura.new(rng)
  return setmetatable({ angle = 0, t = 0, last = setmetatable({}, { __mode = "k" }), pos = {}, rng = rng or love.math.random }, A)
end

function A:update(dt, player, w, mgr, onKill, onHit)
  self.angle = (self.angle + w.spin * dt) % TAU
  self.t = self.t + dt
  self.pos = aura.positions(w.count, w.radius, self.angle, player.x, player.y)
  self.cx, self.cy, self.r = player.x, player.y, w.radius
  local reach = CHIP_R * w.size
  for _, p in ipairs(self.pos) do
    local cand = mgr:query(p.x, p.y, reach + 8)
    for i = 1, #cand do
      local e = cand[i]
      if not e._dead and (self.last[e] or -99) + w.hitEvery <= self.t then
        local dx, dy = e.x - p.x, e.y - p.y
        local r = e.radius + reach
        if dx * dx + dy * dy <= r * r then
          self.last[e] = self.t
          local effect = aura.proc(self.rng)
          local dmg = effect == "double" and w.damage * 2 or w.damage
          if mgr:hit(e, dmg, player.x, player.y) then onKill(e)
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
  if self.cx then -- a faint track for the chips
    colors.set("y", 0.12); love.graphics.circle("line", self.cx, self.cy, self.r)
  end
  for i, p in ipairs(self.pos) do
    sprites.draw(i % 3 == 0 and "chip_green" or (i % 2 == 1 and "chip_red" or "chip_black"), p.x, p.y, { r = self.angle * 2, sx = CHIP_SCALE })
  end
  love.graphics.setColor(1, 1, 1, 1)
end

return aura
