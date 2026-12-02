-- Simple capped particle system. Pure except draw().
local P = {}
P.__index = P
local particles = {}

function particles.new(max) return setmetatable({ max = max or 300, list = {}, next = 1 }, P) end

-- opts: speedMin, speedMax, angle (center, radians), spread (radians, default full circle), life,
-- colors (palette chars), gravity, drag, size
function P:burst(x, y, n, opts, rng)
  opts = opts or {}
  local smin, smax = opts.speedMin or 40, opts.speedMax or 160
  local spread = opts.spread or math.pi * 2
  local colors = opts.colors or { "y", "o", "w" }
  for i = 1, n do
    local a = (opts.angle or 0) + (rng() - 0.5) * spread
    local s = smin + rng() * (smax - smin)
    local life = (opts.life or 0.6) * (0.7 + rng() * 0.6)
    local q = { x = x, y = y, vx = math.cos(a) * s, vy = math.sin(a) * s, life = life, maxLife = life,
      color = colors[math.floor(rng() * #colors) + 1], gravity = opts.gravity or 0, drag = opts.drag or 0,
      size = opts.size or 2, trail = opts.trail }
    if #self.list < self.max then self.list[#self.list + 1] = q
    else self.list[self.next] = q; self.next = self.next % self.max + 1 end -- replace the oldest slot
  end
end

function P:update(dt)
  local list, j = self.list, 0
  for i = 1, #list do
    local q = list[i]
    q.life = q.life - dt
    if q.life > 0 then
      q.vy = q.vy + q.gravity * dt
      local k = math.max(0, 1 - q.drag * dt)
      q.vx, q.vy = q.vx * k, q.vy * k
      q.x, q.y = q.x + q.vx * dt, q.y + q.vy * dt
      j = j + 1; list[j] = q
    end
  end
  for i = #list, j + 1, -1 do list[i] = nil end
  if self.next > #list then self.next = 1 end
end

function P:count() return #self.list end
function P:each(fn) for _, q in ipairs(self.list) do fn(q) end end

function P:draw()
  local colors = require("src.ui.colors")
  for _, q in ipairs(self.list) do
    colors.set(q.color, math.min(1, q.life / q.maxLife * 1.5))
    local s = q.size
    love.graphics.rectangle("fill", math.floor(q.x - s / 2 + 0.5), math.floor(q.y - s / 2 + 0.5), s, s)
  end
  love.graphics.setColor(1, 1, 1, 1)
end

function P:clear() self.list, self.next = {}, 1 end

return particles
