-- Effective player stats from permanent upgrades (save) and run passives. Pure.
local balance = require("data.balance")
local passiveDefs = require("data.passives")
local roulette = require("src.game.roulette")
local relicDefs = require("data.relics")
local stats = {}

-- mod: the run's roulette wedge (optional).
-- relics: relic id -> count held (optional); each adds its amount to an upgrade key.
function stats.compute(upgrades, passives, mod, relics)
  local u = upgrades or {}
  local relicBonus = {}
  for _, r in ipairs(relicDefs) do
    local n = relics and relics[r.id] or 0
    if n > 0 then relicBonus[r.stat] = (relicBonus[r.stat] or 0) + r.amount * n end
  end
  local bonus = {}
  for id, level in pairs(passives or {}) do
    local def = passiveDefs[id]
    if def then bonus[def.stat] = (bonus[def.stat] or 0) + def.perLevel * level end
  end
  -- plinko upgrades, relics and passives all add to the same sums
  local function g(k) return (u[k] or 0) + (relicBonus[k] or 0) + (bonus[k] or 0) end
  return roulette.apply({
    damageMult = 1 + g("damage"),
    cooldownMult = 1 / (1 + g("fireRate")),
    areaMult = 1 + g("area"),
    maxHp = balance.player.hp + g("health"),
    speed = balance.player.speed * (1 + g("speed")),
    magnetRadius = balance.magnet.radius * (1 + g("magnet")),
    chipMult = 1 + g("chipDrops"),
    critChance = bonus.crit or 0,   -- a hit deals double damage on this roll
    regen = bonus.regen or 0,       -- HP per second
    armor = bonus.armor or 0,       -- share taken off every hit (never below 1)
  }, mod)
end

return stats
