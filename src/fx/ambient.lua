-- Drifting air per circle (step 9): rose petals in the Velvet Room, steam and flies at the Buffet. Screen space,
-- drawn above the darkness and under the HUD. Pure state with its own seeded rng, so shots and tests repeat.
-- ambient.new(kinds, seed): kinds is a look's art.ambient list ("petals", "steam", "flies"), or nil for none.
local ambient = {}

local W, H, M = 640, 360, 8 -- the screen, and how far past its edge a petal goes before it wraps
local PETALS, WISPS, SWARMS, PER_SWARM = 40, 10, 4, 6
local PARALLAX, MAX_SHIFT = 0.2, 8 -- of the camera's move, clamped a frame so a jump doesn't fling them

local function seeded(seed)
  local s = (seed or 1) % 2147483646 + 1
  return function() s = (s * 16807) % 2147483647; return (s - 1) / 2147483646 end
end

local function span(rng, a, b) return a + rng() * (b - a) end

local function wisp(a, p, fresh)
  local rng = a.rng
  p.x = span(rng, 0, W)
  p.y = fresh and span(rng, 0, H) or span(rng, H - 40, H + 20)
  p.vy = -span(rng, 10, 18)
  p.max = span(rng, 4, 7)
  p.life = fresh and span(rng, 0, p.max) or 0
  p.r = span(rng, 6, 10)
  p.phase = span(rng, 0, 6.28)
end

local MAKE = {
  petals = function(a)
    local rng = a.rng
    for _ = 1, PETALS do
      a.parts[#a.parts + 1] = { kind = "petal", x = span(rng, 0, W), y = span(rng, 0, H), vx = span(rng, 6, 18),
        vy = span(rng, 10, 22), phase = span(rng, 0, 6.28), sway = span(rng, 0.8, 1.6), spin = span(rng, -2, 2),
        rot = span(rng, 0, 6.28), col = rng() < 0.6 and "R" or "P" }
    end
  end,
  steam = function(a)
    for _ = 1, WISPS do
      local p = { kind = "steam" }
      wisp(a, p, true)
      a.parts[#a.parts + 1] = p
    end
  end,
  flies = function(a)
    local rng = a.rng
    for s = 1, SWARMS do
      local sw = { x = span(rng, 60, W - 60), y = span(rng, 40, H - 40), vx = span(rng, -12, 12), vy = span(rng, -8, 8) }
      a.swarms[s] = sw
      for _ = 1, PER_SWARM do
        a.parts[#a.parts + 1] = { kind = "fly", swarm = sw, x = sw.x, y = sw.y, phase = span(rng, 0, 6.28),
          speed = span(rng, 5, 9), r = span(rng, 4, 10) }
      end
    end
  end,
}

function ambient.new(kinds, seed)
  local a = { parts = {}, swarms = {}, rng = seeded(seed), t = 0 }
  for _, k in ipairs(kinds or {}) do if MAKE[k] then MAKE[k](a) end end
  return a
end

function ambient.count(a) return #a.parts end

local function wrap(v, lo, hi) local n = hi - lo; return (v - lo) % n + lo end

function ambient.update(a, dt, camDX, camDY)
  a.t = a.t + dt
  local sx = math.max(-MAX_SHIFT, math.min(MAX_SHIFT, (camDX or 0) * PARALLAX))
  local sy = math.max(-MAX_SHIFT, math.min(MAX_SHIFT, (camDY or 0) * PARALLAX))
  for _, sw in ipairs(a.swarms) do -- each swarm's center wanders, turning back off the screen's edges
    sw.vx = sw.vx + (a.rng() - 0.5) * 30 * dt
    sw.vy = sw.vy + (a.rng() - 0.5) * 30 * dt
    sw.vx, sw.vy = math.max(-14, math.min(14, sw.vx)), math.max(-10, math.min(10, sw.vy))
    sw.x, sw.y = sw.x + sw.vx * dt - sx, sw.y + sw.vy * dt - sy
    if sw.x < 40 then sw.vx = math.abs(sw.vx) elseif sw.x > W - 40 then sw.vx = -math.abs(sw.vx) end
    if sw.y < 30 then sw.vy = math.abs(sw.vy) elseif sw.y > H - 30 then sw.vy = -math.abs(sw.vy) end
    sw.x, sw.y = math.max(0, math.min(W, sw.x)), math.max(0, math.min(H, sw.y))
  end
  for _, p in ipairs(a.parts) do
    if p.kind == "petal" then
      p.x = wrap(p.x + (p.vx + math.sin(a.t * p.sway + p.phase) * 14) * dt - sx, -M, W + M)
      p.y = wrap(p.y + p.vy * dt - sy, -M, H + M)
      p.rot = p.rot + p.spin * dt
    elseif p.kind == "steam" then
      p.life = p.life + dt
      p.y = p.y + p.vy * dt - sy
      p.x = p.x + math.sin(a.t * 0.9 + p.phase) * 6 * dt - sx
      if p.life >= p.max then wisp(a, p, false) end
    else -- a fly: loops around its swarm's center, jittering
      local sw, k = p.swarm, a.t * p.speed + p.phase
      p.x = sw.x + math.cos(k) * p.r + math.sin(k * 2.3) * 3
      p.y = sw.y + math.sin(k * 1.3) * p.r * 0.6 + math.cos(k * 3.1) * 2
    end
  end
end

function ambient.draw(a)
  if #a.parts == 0 then return end
  local pal = require("data.palette")
  love.graphics.push("all")
  for _, p in ipairs(a.parts) do
    if p.kind == "petal" then
      local c = pal[p.col]
      love.graphics.setColor(c[1], c[2], c[3], 0.85)
      love.graphics.push()
      love.graphics.translate(math.floor(p.x), math.floor(p.y))
      love.graphics.rotate(p.rot)
      love.graphics.rectangle("fill", -1.5, -1, 3, 2)
      love.graphics.pop()
    elseif p.kind == "steam" then
      local f = p.life / p.max
      local alpha = math.sin(f * math.pi) * 0.09 -- fades in, then out
      local c = pal.w
      love.graphics.setColor(c[1], c[2], c[3], alpha)
      love.graphics.circle("fill", p.x, p.y, p.r * (0.7 + f * 0.9))
      love.graphics.setColor(c[1], c[2], c[3], alpha * 0.8)
      love.graphics.circle("fill", p.x + 4, p.y - 3, p.r * (0.5 + f * 0.7))
    else
      local c = pal.k
      love.graphics.setColor(c[1], c[2], c[3], 1)
      love.graphics.rectangle("fill", math.floor(p.x), math.floor(p.y), 1, 1)
      if math.floor(a.t * 20 + p.phase * 3) % 2 == 0 then -- a wing catching the light
        local g = pal.g
        love.graphics.setColor(g[1], g[2], g[3], 0.7)
        love.graphics.rectangle("fill", math.floor(p.x) + 1, math.floor(p.y) - 1, 1, 1)
      end
    end
  end
  love.graphics.pop()
end

return ambient
