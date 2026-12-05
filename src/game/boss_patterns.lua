-- The boss's bullet patterns: an even ring, a fan aimed at the player, and (below def.phase2 health)
-- a rotating spiral. Pure: fire(x, y, vx, vy, damage) spawns each bullet.
local patterns = {}
local TAU = math.pi * 2

function patterns.new() return { ringRot = 0, spiralA = 0, phase = 1 } end

local function ring(st, p, bx, by, fire)
  for i = 0, p.count - 1 do
    local a = st.ringRot + i * TAU / p.count
    fire(bx, by, math.cos(a) * p.speed, math.sin(a) * p.speed, p.damage)
  end
  st.ringRot = st.ringRot + TAU / p.count / 2 -- next ring fills the gaps of this one
end

local function fan(p, bx, by, px, py, fire)
  local base, spread = math.atan2(py - by, px - bx), math.rad(p.spread)
  for i = 1, p.count do
    local a = p.count > 1 and base + spread * ((i - 1) / (p.count - 1) - 0.5) or base
    fire(bx, by, math.cos(a) * p.speed, math.sin(a) * p.speed, p.damage)
  end
end

local function spiral(st, p, bx, by, fire)
  for i = 0, p.arms - 1 do
    local a = st.spiralA + i * TAU / p.arms
    fire(bx, by, math.cos(a) * p.speed, math.sin(a) * p.speed, p.damage)
  end
  st.spiralA = st.spiralA + p.turn * p.every
end

-- The wheel (Lady Luck): an even ring with `gaps` holes, each `gapWidth` bullets wide; the holes move round a
-- little every volley, and each bullet curves by `spin` rad/s, so the gap turns as the ring grows.
local function gapRing(st, p, bx, by, fire)
  local step = TAU / p.count
  st.gapOff = ((st.gapOff or 0) + 5) % p.count
  st.gapRot0 = (st.gapRot0 or 0) + step / 2
  local hole = {}
  for g = 0, p.gaps - 1 do
    local first = (st.gapOff + math.floor(g * p.count / p.gaps)) % p.count
    for w = 0, p.gapWidth - 1 do hole[(first + w) % p.count] = true end
  end
  local opts = { spin = p.spin, look = p.look }
  for i = 0, p.count - 1 do
    if not hole[i] then
      local a = st.gapRot0 + i * step
      fire(bx, by, math.cos(a) * p.speed, math.sin(a) * p.speed, p.damage, opts)
    end
  end
end

-- The feast (the Whale): a spread of heavy chips at the player that split into a ring after a moment.
local function burst(p, bx, by, px, py, fire)
  local base, spread = math.atan2(py - by, px - bx), math.rad(p.spread)
  local opts = { size = p.size, split = p.split, look = p.look or "chip" }
  for i = 1, p.count do
    local a = p.count > 1 and base + spread * ((i - 1) / (p.count - 1) - 0.5) or base
    fire(bx, by, math.cos(a) * p.speed, math.sin(a) * p.speed, p.damage, opts)
  end
end

-- Each pattern is optional; a def has any of ring, gapRing, fan, burst, spiral (phase 2), summon.
local function every(st, key, p, dt, shoot)
  if not p then return end
  st[key] = (st[key] or p.every) - dt
  while st[key] <= 0 do st[key] = st[key] + p.every; shoot() end
end

-- Advances the patterns by dt. Returns "phase2" on the frame the boss drops below def.phase2 health.
-- fire(x, y, vx, vy, damage, opts?) spawns a bullet; summon(kind, count, bx, by) calls up the swarm.
function patterns.update(st, def, dt, bx, by, px, py, hpFrac, fire, summon)
  local event
  if st.phase == 1 and hpFrac < def.phase2 then
    st.phase, event = 2, "phase2"
    if def.spiral then st.spiralT = def.spiral.every end
  end
  every(st, "ringT", def.ring, dt, function() ring(st, def.ring, bx, by, fire) end)
  every(st, "gapT", def.gapRing, dt, function() gapRing(st, def.gapRing, bx, by, fire) end)
  every(st, "fanT", def.fan, dt, function() fan(def.fan, bx, by, px, py, fire) end)
  every(st, "burstT", def.burst, dt, function() burst(def.burst, bx, by, px, py, fire) end)
  if st.phase == 2 and def.spiral then
    local p = def.spiral
    st.spiralT = st.spiralT - dt
    while st.spiralT <= 0 do
      st.spiralT = st.spiralT + p.every
      if p.twin then -- a second set of arms turning the other way, crossing the first
        st.spiralB = st.spiralB or 0
        for i = 0, p.arms - 1 do
          local a = st.spiralB + i * TAU / p.arms
          fire(bx, by, math.cos(a) * p.speed, math.sin(a) * p.speed, p.damage, p.look and { look = p.look } or nil)
        end
        st.spiralB = st.spiralB - p.turn * p.every
      end
      spiral(st, p, bx, by, fire)
    end
  end
  local sm = def.summon
  if sm and summon and (st.phase == 2 or not sm.phase2only) then
    every(st, "summonT", sm, dt, function() summon(sm.kind, sm.count, bx, by) end)
  end
  return event
end

return patterns
