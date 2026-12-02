-- Vaults: 2-3 per run, the first around 1:00. Each appears a few hundred pixels away; time spent inside
-- its ring (not continuous) opens it. While one is up the swarm spawns faster; it fades after its life. Pure.
local cfg = require("data.arena")
local arena = require("src.game.arena")
local V = cfg.vaults
local vaults = {}

function vaults.new(rng)
  local n = rng() < 0.5 and 2 or 3
  local first = V.first + (rng() * 2 - 1) * V.jitter
  local schedule = {}
  for i = 1, n do schedule[i] = first + (V.lastBy - first) * (i - 1) / (n - 1) end
  return { schedule = schedule, nextIdx = 1, current = nil, events = {} }
end

local function clearOf(x, y, avoid)
  if not avoid then return true end
  for _, c in ipairs(avoid) do
    local r = c.r + V.radius + 20
    if (x - c.x) ^ 2 + (y - c.y) ^ 2 < r * r then return false end
  end
  return true
end

-- A spot distMin..distMax from (px, py), fully inside the arena and clear of the avoid circles ({x, y, r}).
function vaults.spot(px, py, rng, avoid)
  local margin = V.radius + V.wallGap
  for try = 1, 120 do
    local a = rng() * math.pi * 2
    local d = V.distMin + rng() * (V.distMax - V.distMin)
    local x, y = px + math.cos(a) * d, py + math.sin(a) * d
    if arena.inside(x, y, margin) and (try > 90 or clearOf(x, y, avoid)) then return x, y end
  end
  -- hemmed in by a corner: head for the middle of the arena
  local a = math.atan2(-py, -px)
  return arena.clamp(px + math.cos(a) * V.distMin, py + math.sin(a) * V.distMin, margin)
end

-- Advances the vaults; returns this tick's events as { kind = "spawned"|"opened"|"expired", vault = v }.
-- canSpawn = false (the boss fight) stops new vaults; one already up keeps going. avoid: circles a new vault
-- keeps clear of (the lairs). The table is reused.
function vaults.update(st, dt, t, px, py, rng, canSpawn, avoid)
  local ev = st.events
  for i = #ev, 1, -1 do ev[i] = nil end
  local v = st.current
  if not v and canSpawn ~= false and st.nextIdx <= #st.schedule and t >= st.schedule[st.nextIdx] then
    local x, y = vaults.spot(px, py, rng, avoid)
    v = { x = x, y = y, progress = 0, age = 0, state = "active", inside = false }
    st.current, st.nextIdx = v, st.nextIdx + 1
    ev[#ev + 1] = { kind = "spawned", vault = v }
    return ev
  end
  if v then
    v.age = v.age + dt
    local dx, dy = px - v.x, py - v.y
    v.inside = dx * dx + dy * dy <= V.radius * V.radius
    if v.inside then v.progress = v.progress + dt end
    if v.progress >= V.need - 1e-9 then
      v.state, st.current = "opened", nil
      ev[#ev + 1] = { kind = "opened", vault = v }
    elseif v.age >= V.life then
      v.state, st.current = "expired", nil
      ev[#ev + 1] = { kind = "expired", vault = v }
    end
  end
  return ev
end

function vaults.active(st) return st.current end
function vaults.surge(st) return st.current and V.surge or 1 end

return vaults
