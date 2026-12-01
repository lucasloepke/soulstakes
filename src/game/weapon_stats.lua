-- Weapon stats at a level, after global stat multipliers. Pure.
local weapons = require("data.weapons")
local weapon_stats = {}

function weapon_stats.deck(level, s)
  local def = weapons.deck
  local w = {}
  for k, v in pairs(def.base) do w[k] = v end
  local dmg, cd = 1, 1
  for n = 2, math.min(level, def.maxLevel) do
    local step = def.path[n]
    w.count = w.count + (step.count or 0)
    w.pierce = w.pierce + (step.pierce or 0)
    dmg = dmg + (step.damageMult or 0)
    cd = cd + (step.cooldownMult or 0)
  end
  w.damage = w.damage * dmg * s.damageMult
  w.cooldown = w.cooldown * cd * s.cooldownMult
  w.size = w.size * s.areaMult
  return w
end

return weapon_stats
