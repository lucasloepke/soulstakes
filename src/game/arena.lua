-- Arena geometry: bounds, spawn placement, camera, and where breakables and slot machines go. Pure.
local cfg = require("data.arena")
local spawner = require("src.game.spawner")

local arena = {}
local W, H = cfg.halfW, cfg.halfH

local function clampN(v, lo, hi) if v < lo then return lo elseif v > hi then return hi end return v end

function arena.clamp(x, y, margin)
  margin = margin or 0
  return clampN(x, -W + margin, W - margin), clampN(y, -H + margin, H - margin)
end

-- Keeps the player's centre inside the floor by a per-side margin (the sprite is taller than wide).
function arena.clampPlayer(x, y)
  local m = cfg.playerMargin
  return clampN(x, -W + m.left, W - m.right), clampN(y, -H + m.top, H - m.bottom)
end

function arena.inside(x, y, margin)
  margin = margin or 0
  return x >= -W + margin and x <= W - margin and y >= -H + margin and y <= H - margin
end

-- A point on the usual off-screen ring around the player, re-rolled until it lands inside the floor.
-- Near a wall most of the ring is outside, so it tries a few times before falling back to a clamp.
function arena.spawnPoint(px, py, rng)
  local x, y
  for _ = 1, 24 do
    x, y = spawner.position(px, py, rng)
    if arena.inside(x, y, cfg.spawnMargin) then return x, y end
  end
  return arena.clamp(x, y, cfg.spawnMargin)
end

-- Top-left of the 640x360 view following the player, stopped at the outer rock and lava band.
function arena.camera(px, py)
  local cx = clampN(math.floor(px - 320 + 0.5), -W - cfg.edge, W + cfg.edge - 640)
  local cy = clampN(math.floor(py - 180 + 0.5), -H - cfg.edge, H + cfg.edge - 360)
  return cx, cy
end

local function far(x, y, list, gap)
  for _, o in ipairs(list) do
    local dx, dy = x - o.x, y - o.y
    if dx * dx + dy * dy < gap * gap then return false end
  end
  return true
end

local function clearOfLandmarks(x, y, extra)
  for _, lm in ipairs(cfg.landmarks) do
    local dx, dy, r = x - lm.x, y - lm.y, lm.r + extra
    if dx * dx + dy * dy < r * r then return false end
  end
  return true
end

local function weighted(kinds, rng)
  local names, total = {}, 0
  for k, w in pairs(kinds) do names[#names + 1] = k; total = total + w end
  table.sort(names)
  local roll = rng() * total
  for _, k in ipairs(names) do roll = roll - kinds[k]; if roll < 0 then return k end end
  return names[#names]
end

-- Rejection-samples a spot inside `margin` that passes ok(x, y).
local function sample(rng, margin, ok)
  for _ = 1, 2000 do
    local x = -W + margin + rng() * (2 * W - 2 * margin)
    local y = -H + margin + rng() * (2 * H - 2 * margin)
    if ok(x, y) then return x, y end
  end
end

-- Where this run's breakables and cursed slot machines stand.
function arena.layout(rng)
  local b, s = cfg.breakables, cfg.slots
  local st = cfg.start
  local slots, breakables = {}, {}
  local function awayFromStart(x, y, d) return (x - st.x) ^ 2 + (y - st.y) ^ 2 >= d * d end
  for _ = 1, s.count do
    local x, y = sample(rng, s.wallMargin, function(x, y)
      return awayFromStart(x, y, s.startClear) and far(x, y, slots, s.gap) and clearOfLandmarks(x, y, b.landmarkGap)
    end)
    if x then slots[#slots + 1] = { x = x, y = y } end
  end
  for _ = 1, b.count do
    local x, y = sample(rng, b.wallMargin, function(x, y)
      return awayFromStart(x, y, b.startClear) and far(x, y, breakables, b.gap) and far(x, y, slots, b.gap)
        and clearOfLandmarks(x, y, b.landmarkGap)
    end)
    if x then breakables[#breakables + 1] = { kind = weighted(b.kinds, rng), x = x, y = y } end
  end
  return { breakables = breakables, slots = slots }
end

return arena
