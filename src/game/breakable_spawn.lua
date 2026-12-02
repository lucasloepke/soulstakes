-- Keeps a handful of breakables around the player. New ones only ever appear outside the view and
-- far ones are only removed outside it, so nothing pops in or out on screen. Pure.
local cfg = require("data.arena")
local arena = require("src.game.arena")
local B = cfg.breakables
local bspawn = {}

function bspawn.new() return { t = 0 } end

-- True when a breakable at (x, y) is fully outside the 640x360 view at (camX, camY).
function bspawn.offScreen(x, y, camX, camY)
  local p = B.pad
  return x < camX - p or x > camX + 640 + p or y < camY - p or y > camY + 360 + p
end

local function weighted(rng)
  local names, total = {}, 0
  for k, w in pairs(B.kinds) do names[#names + 1] = k; total = total + w end
  table.sort(names)
  local roll = rng() * total
  for _, k in ipairs(names) do roll = roll - B.kinds[k]; if roll < 0 then return k end end
  return names[#names]
end

local function clear(x, y, list, avoid)
  for _, lm in ipairs(cfg.landmarks) do
    local r = lm.r + B.landmarkGap
    if (x - lm.x) ^ 2 + (y - lm.y) ^ 2 < r * r then return false end
  end
  local g2 = B.gap * B.gap
  for _, o in ipairs(list) do if o.alive and (x - o.x) ^ 2 + (y - o.y) ^ 2 < g2 then return false end end
  for _, o in ipairs(avoid) do -- {x, y} keeps the usual gap; {x, y, r} (a lair) keeps its whole circle clear
    local r = o.r and math.max(B.gap, o.r + B.pad) or B.gap
    if (x - o.x) ^ 2 + (y - o.y) ^ 2 < r * r then return false end
  end
  return true
end

-- Tries to add one breakable on the ring around the player; true if it did.
function bspawn.spawnOne(list, px, py, camX, camY, rng, avoid)
  for _ = 1, 30 do
    local a = rng() * math.pi * 2
    local d = B.ringMin + rng() * (B.ringMax - B.ringMin)
    local x, y = px + math.cos(a) * d, py + math.sin(a) * d
    if arena.inside(x, y, B.wallMargin) and bspawn.offScreen(x, y, camX, camY) and clear(x, y, list, avoid) then
      local kind = weighted(rng)
      list[#list + 1] = { kind = kind, x = x, y = y, r = B.radius[kind], alive = true }
      return true
    end
  end
  return false
end

local function countNear(list, px, py)
  local n, r2 = 0, B.near * B.near
  for _, b in ipairs(list) do if b.alive and (b.x - px) ^ 2 + (b.y - py) ^ 2 <= r2 then n = n + 1 end end
  return n
end

-- Run start: fill up to the target at once (still off screen).
function bspawn.fill(list, px, py, camX, camY, rng, avoid)
  for _ = 1, B.target * 4 do
    if countNear(list, px, py) >= B.target then return end
    bspawn.spawnOne(list, px, py, camX, camY, rng, avoid)
  end
end

-- Drops smashed and far-off breakables, and adds one every `every` seconds while below the target.
-- avoid: other things to keep clear of ({ x, y } each: cursed slot machines, the vault).
function bspawn.update(st, list, dt, px, py, camX, camY, rng, avoid)
  local far2 = B.despawn * B.despawn
  for i = #list, 1, -1 do
    local b = list[i]
    if not b.alive or ((b.x - px) ^ 2 + (b.y - py) ^ 2 > far2 and bspawn.offScreen(b.x, b.y, camX, camY)) then
      table.remove(list, i)
    end
  end
  st.t = st.t - dt
  if st.t <= 0 then
    st.t = B.every
    if countNear(list, px, py) < B.target then bspawn.spawnOne(list, px, py, camX, camY, rng, avoid) end
  end
end

return bspawn
