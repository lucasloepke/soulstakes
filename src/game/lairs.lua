-- Lairs: a guardian asleep in a ring of candles. Sealed until its time, then open; walking into the ring
-- wakes it, and from then on it hunts you like the Pit Boss. Beating it leaves a chest. Pure.
local cfg = require("data.arena")
local L, C = cfg.lairs, cfg.chest
local lairs = {}

-- spots: { {x, y} } from arena.layout. Lair i opens at L.opens[i].
function lairs.new(spots)
  local list = {}
  for i, s in ipairs(spots) do list[i] = { i = i, x = s.x, y = s.y, state = "sealed", chest = nil, opensAt = L.opens[i] or math.huge } end
  return { list = list, events = {} }
end

local function inRing(l, px, py) local dx, dy = px - l.x, py - l.y; return dx * dx + dy * dy <= L.radius * L.radius end

-- Returns this tick's events as { kind = "opened"|"woke", lair = l }. The table is reused.
function lairs.update(st, dt, t, px, py)
  local ev = st.events
  for i = #ev, 1, -1 do ev[i] = nil end
  for _, l in ipairs(st.list) do
    if l.state == "sealed" and t >= l.opensAt then
      l.state = "open"; ev[#ev + 1] = { kind = "opened", lair = l }
    elseif l.state == "open" and inRing(l, px, py) then
      l.state = "awake"; ev[#ev + 1] = { kind = "woke", lair = l }
    end
  end
  return ev
end

-- The guardian died at (x, y): the lair is done and its chest waits there.
function lairs.beat(st, l, x, y)
  l.state, l.chest = "beaten", { x = x, y = y }
end

-- The chest the player is standing on, if any; it is taken (moved to l.chestTaken) and its lair returned.
function lairs.takeChest(st, px, py)
  local reach = C.radius + 8
  for _, l in ipairs(st.list) do
    local c = l.chest
    if c and (px - c.x) ^ 2 + (py - c.y) ^ 2 <= reach * reach then l.chest, l.chestTaken = nil, c; return l end
  end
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
