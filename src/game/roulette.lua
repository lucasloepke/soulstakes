-- Run-start roulette: picking a wedge, the wheel's spin, and applying the run modifier. Pure.
local roulette = {}
local TAU = math.pi * 2
local perLevel = require("data.cheats").wheelWeightPerLevel

-- The wheel this run: every unlocked wedge, plus locked ones the slots have paid (`won[id]`). rig (the back
-- room's cheats, cheats.rig(save, "roulette")): noCurses leaves the curse wedges off.
function roulette.wheel(all, won, rig)
  local out = {}
  for _, w in ipairs(all) do
    if (not w.locked or (won and won[w.id])) and not (rig and rig.noCurses and w.kind == "curse") then out[#out + 1] = w end
  end
  return out
end

-- Each wedge's width (Weighted Wheel): blessings 1 + perLevel x level, the rest 1. Odds and drawing both use it.
function roulette.weights(wedges, level)
  local out = {}
  for i, w in ipairs(wedges) do out[i] = w.kind == "blessing" and 1 + perLevel * (level or 0) or 1 end
  return out
end

local function even(weights)
  if not weights then return true end
  for _, x in ipairs(weights) do if x ~= 1 then return false end end
  return true
end

-- A random wedge index, by width; `forced` (a wedge id) wins when it's on the wheel.
function roulette.pick(wedges, rng, forced, weights)
  if forced then for i, w in ipairs(wedges) do if w.id == forced then return i end end end
  if even(weights) then return math.min(#wedges, math.floor(rng() * #wedges) + 1) end
  local total = 0
  for _, x in ipairs(weights) do total = total + x end
  local r, acc = rng() * total, 0
  for i, x in ipairs(weights) do acc = acc + x; if r < acc then return i end end
  return #wedges
end

-- Wedge i's start and size, in radians clockwise from the top.
function roulette.span(i, n, weights)
  if even(weights) then return (i - 1) * TAU / n, TAU / n end
  local total, before = 0, 0
  for j, x in ipairs(weights) do total = total + x; if j < i then before = before + x end end
  return before / total * TAU, weights[i] / total * TAU
end

-- The wheel turns clockwise by `angle`; the pointer is at the top. Wedge i spans span(i) from the top.
function roulette.indexAt(angle, n, weights)
  local a = (-angle) % TAU
  if even(weights) then return math.floor(a / (TAU / n)) % n + 1 end
  for i = 1, n do
    local start, size = roulette.span(i, n, weights)
    if a < start + size then return i end
  end
  return n
end

-- Total rotation that lands wedge i's middle under the pointer after `turns` full turns.
function roulette.landingAngle(i, n, turns, weights)
  if even(weights) then return turns * TAU + (TAU - (i - 0.5) * TAU / n) end
  local start, size = roulette.span(i, n, weights)
  return turns * TAU + (TAU - (start + size / 2))
end

-- Ease-out (cubic) from 0 to `final` over `duration` seconds.
function roulette.spinAngle(t, duration, final)
  local k = math.max(0, math.min(1, t / duration))
  return final * (1 - (1 - k) ^ 3)
end

-- Applies a wedge's modifier to computed stats in place.
function roulette.apply(s, mod)
  if not mod then return s end
  for k, v in pairs(mod.mul or {}) do s[k] = (s[k] or 1) * v end
  for k, v in pairs(mod.add or {}) do s[k] = (s[k] or 0) + v end
  if s.maxHp then s.maxHp = math.max(1, s.maxHp) end
  return s
end

return roulette
