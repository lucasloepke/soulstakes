-- This run's temporary changes on top of the computed stats: cursed slot buffs and curses (mods) and
-- the power-ups from breakables (powers: seconds left). Pure.
local stats = require("src.game.stats")
local drops = require("data.arena").drops
local run_mods = {}

-- mods: list of { stat = <stats key>, mul = n } or { stat = ..., add = n }; powers: { damage = s, speed = s }.
function run_mods.apply(s, mods, powers)
  for _, m in ipairs(mods or {}) do
    if m.mul then s[m.stat] = s[m.stat] * m.mul end
    if m.add then s[m.stat] = s[m.stat] + m.add end
  end
  if powers then
    if (powers.damage or 0) > 0 then s.damageMult = s.damageMult * drops.powerDamage end
    if (powers.speed or 0) > 0 then s.speed = s.speed * drops.powerSpeed end
  end
  s.maxHp = math.max(1, s.maxHp)
  return s
end

-- Full stat pipeline for a run: permanent and run stats, then this run's mods and powers.
function run_mods.stats(upgrades, passives, mod, relics, mods, powers)
  return run_mods.apply(stats.compute(upgrades, passives, mod, relics), mods, powers)
end

-- Which power a pickup kind starts, and for how long: power_damage -> "damage", power_speed (haste) -> "speed".
function run_mods.power(kind)
  if kind == "power_speed" then return "speed", drops.speedTime end
  return "damage", drops.powerTime
end

-- Counts powers down; true when one ran out this tick (stats need recomputing).
function run_mods.tick(powers, dt)
  local ended = false
  for k, v in pairs(powers) do
    if v > 0 then
      powers[k] = math.max(0, v - dt)
      if powers[k] == 0 then ended = true end
    end
  end
  return ended
end

return run_mods
