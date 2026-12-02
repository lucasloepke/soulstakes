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
  local function g(k) return (u[k] or 0) + (relicBonus[k] or 0) end
  local bonus = { fireRate = 0, magnet = 0 }
  for id, level in pairs(passives or {}) do
    local def = passiveDefs[id]
    if def then bonus[def.stat] = (bonus[def.stat] or 0) + def.perLevel * level end
  end
  return roulette.apply({
    damageMult = 1 + g("damage"),
    cooldownMult = 1 / (1 + g("fireRate") + bonus.fireRate),
    areaMult = 1 + g("area"),
    maxHp = balance.player.hp + g("health"),
    speed = balance.player.speed * (1 + g("speed")),
    magnetRadius = balance.magnet.radius * (1 + g("magnet") + bonus.magnet),
    chipMult = 1 + g("chipDrops"),
  }, mod)
end

return stats
