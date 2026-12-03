-- Crits (Lucky Streak): a hit deals double damage on a roll. A hit already doubled (the Lucky Coin's flip)
-- doubles once, never twice. Pure.
local crit = {}

-- Returns damage, didCrit. Never calls rng when there is no chance.
function crit.apply(damage, chance, rng, already)
  if already or not chance or chance <= 0 then return damage, false end
  if rng() < chance then return damage * 2, true end
  return damage, false
end

return crit
