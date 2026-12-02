-- Lairs: a guardian asleep in a ring of candles. Sealed until its time, then open; walking into the ring
-- wakes it; with the player outside for `sleepAfter` s straight it sleeps again. Beating it leaves a chest. Pure.
local cfg = require("data.arena")
local L, C = cfg.lairs, cfg.chest
local lairs = {}

-- spots: { {x, y} } from arena.layout. Lair i opens at L.opens[i].
function lairs.new(spots)
  local list = {}
  for i, s in ipairs(spots) do list[i] = { i = i, x = s.x, y = s.y, state = "sealed", outT = 0, chest = nil, opensAt = L.opens[i] or math.huge } end
  return { list = list, events = {} }
end

local function inRing(l, px, py) local dx, dy = px - l.x, py - l.y; return dx * dx + dy * dy <= L.radius * L.radius end

-- Returns this tick's events as { kind = "opened"|"woke"|"slept", lair = l }. The table is reused.
function lairs.update(st, dt, t, px, py)
  local ev = st.events
  for i = #ev, 1, -1 do ev[i] = nil end
  for _, l in ipairs(st.list) do
    if l.state == "sealed" and t >= l.opensAt then
      l.state = "open"; ev[#ev + 1] = { kind = "opened", lair = l }
    elseif l.state == "open" and inRing(l, px, py) then
      l.state, l.outT = "awake", 0; ev[#ev + 1] = { kind = "woke", lair = l }
    elseif l.state == "awake" then
      if inRing(l, px, py) then l.outT = 0 else l.outT = l.outT + dt end
      if l.outT >= L.sleepAfter - 1e-9 then
        l.state, l.outT = "open", 0; ev[#ev + 1] = { kind = "slept", lair = l }
      end
    end
  end
  return ev
end

-- The guardian died at (x, y): the lair is done and its chest waits there.
function lairs.beat(st, l, x, y)
  l.state, l.outT, l.chest = "beaten", 0, { x = x, y = y }
end

-- The chest the player is standing on, if any; it is taken (moved to l.chestTaken) and its lair returned.
function lairs.takeChest(st, px, py)
  local reach = C.radius + 8
  for _, l in ipairs(st.list) do
    local c = l.chest
    if c and (px - c.x) ^ 2 + (py - c.y) ^ 2 <= reach * reach then l.chest, l.chestTaken = nil, c; return l end
  end
end

-- Pulls (x, y) back within the leash of the lair's centre.
function lairs.leash(l, x, y)
  local dx, dy = x - l.x, y - l.y
  local d = math.sqrt(dx * dx + dy * dy)
  if d <= L.leash then return x, y end
  return l.x + dx / d * L.leash, l.y + dy / d * L.leash
end

-- Circles other things keep clear of: { {x, y, r} } per lair.
function lairs.avoid(st)
  local out = st.avoidList or {}
  for i, l in ipairs(st.list) do
    local a = out[i] or {}
    a.x, a.y, a.r = l.x, l.y, L.radius
    out[i] = a
  end
  st.avoidList = out
  return out
end

return lairs
