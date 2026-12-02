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

-- Advances the patterns by dt. Returns "phase2" on the frame the boss drops below def.phase2 health.
function patterns.update(st, def, dt, bx, by, px, py, hpFrac, fire)
  local event
  if st.phase == 1 and hpFrac < def.phase2 then
    st.phase, st.spiralT, event = 2, def.spiral.every, "phase2"
  end
  st.ringT = (st.ringT or def.ring.every) - dt
  while st.ringT <= 0 do st.ringT = st.ringT + def.ring.every; ring(st, def.ring, bx, by, fire) end
  st.fanT = (st.fanT or def.fan.every) - dt
  while st.fanT <= 0 do st.fanT = st.fanT + def.fan.every; fan(def.fan, bx, by, px, py, fire) end
  if st.phase == 2 then
    st.spiralT = st.spiralT - dt
    while st.spiralT <= 0 do st.spiralT = st.spiralT + def.spiral.every; spiral(st, def.spiral, bx, by, fire) end
  end
  return event
end

return patterns
