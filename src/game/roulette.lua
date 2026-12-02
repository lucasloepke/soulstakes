-- Run-start roulette: picking a wedge, the wheel's spin, and applying the run modifier. Pure.
local roulette = {}
local TAU = math.pi * 2

-- The wheel this run: every unlocked wedge, plus locked ones the slots have paid (`won[id]`).
function roulette.wheel(all, won)
  local out = {}
  for _, w in ipairs(all) do if not w.locked or (won and won[w.id]) then out[#out + 1] = w end end
  return out
end

-- A uniformly random wedge index; `forced` (a wedge id) wins when it exists.
function roulette.pick(wedges, rng, forced)
  if forced then for i, w in ipairs(wedges) do if w.id == forced then return i end end end
  return math.min(#wedges, math.floor(rng() * #wedges) + 1)
end

-- The wheel turns clockwise by `angle`; the pointer is at the top. Wedge i spans [(i-1)w, iw) from the top.
function roulette.indexAt(angle, n)
  local w = TAU / n
  return math.floor(((-angle) % TAU) / w) % n + 1
end

-- Total rotation that lands wedge i's middle under the pointer after `turns` full turns.
function roulette.landingAngle(i, n, turns)
  return turns * TAU + (TAU - (i - 0.5) * TAU / n)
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
