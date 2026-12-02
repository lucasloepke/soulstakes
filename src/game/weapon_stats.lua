-- Weapon stats at a level, after global stat multipliers. Pure.
local weapons = require("data.weapons")
local weapon_stats = {}
local ADD = { count = true, pierce = true, bounces = true }

function weapon_stats.compute(id, level, s)
  local def = assert(weapons[id], "unknown weapon " .. tostring(id))
  local w = {}
  for k, v in pairs(def.base) do w[k] = v end
  local mult = { damageMult = 1, cooldownMult = 1, radiusMult = 1 }
  for n = 2, math.min(level, def.maxLevel) do
    for k, v in pairs(def.path[n]) do
      if ADD[k] then w[k] = (w[k] or 0) + v else mult[k] = mult[k] + v end
    end
  end
  w.damage = w.damage * mult.damageMult * s.damageMult
  if w.cooldown then w.cooldown = w.cooldown * mult.cooldownMult * s.cooldownMult end
  if w.hitEvery then w.hitEvery = w.hitEvery * mult.cooldownMult * s.cooldownMult end
  if w.radius then w.radius = w.radius * mult.radiusMult * s.areaMult end
  w.size = (w.size or 1) * s.areaMult
  return w
end

function weapon_stats.deck(level, s) return weapon_stats.compute("deck", level, s) end

return weapon_stats
