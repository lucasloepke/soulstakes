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

-- Rejection-samples a spot inside `margin` that passes ok(x, y).
local function sample(rng, margin, ok)
  for _ = 1, 2000 do
    local x = -W + margin + rng() * (2 * W - 2 * margin)
    local y = -H + margin + rng() * (2 * H - 2 * margin)
    if ok(x, y) then return x, y end
  end
end

-- Where this run's cursed slot machines stand.
function arena.layout(rng)
  local s, gap = cfg.slots, cfg.breakables.landmarkGap
  local st = cfg.start
  local slots = {}
  for _ = 1, s.count do
    local x, y = sample(rng, s.wallMargin, function(x, y)
      return (x - st.x) ^ 2 + (y - st.y) ^ 2 >= s.startClear ^ 2 and far(x, y, slots, s.gap) and clearOfLandmarks(x, y, gap)
    end)
    if x then slots[#slots + 1] = { x = x, y = y } end
  end
  return { slots = slots, lairs = arena.lairSpots(rng, slots) }
end

-- Where the lairs sit: far from the start, the slot machines and each other. Retries the whole set if the
-- first lair leaves no room for the next.
function arena.lairSpots(rng, slots)
  local L, st = cfg.lairs, cfg.start
  for _ = 1, 50 do
    local lairs = {}
    for _ = 1, L.count do
      local x, y = sample(rng, L.wallMargin, function(x, y)
        return (x - st.x) ^ 2 + (y - st.y) ^ 2 >= L.startClear ^ 2 and far(x, y, slots, L.slotGap)
          and far(x, y, lairs, L.gap) and clearOfLandmarks(x, y, L.radius)
      end)
      if not x then break end
      lairs[#lairs + 1] = { x = x, y = y }
    end
    if #lairs == L.count then return lairs end
  end
  error("no room for the lairs")
end

return arena
