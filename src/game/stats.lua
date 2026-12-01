-- Effective player stats from permanent upgrades (save) and run passives. Pure.
local balance = require("data.balance")
local passiveDefs = require("data.passives")
local stats = {}

function stats.compute(upgrades, passives)
  local u = upgrades or {}
  local function g(k) return u[k] or 0 end
  local bonus = { fireRate = 0, magnet = 0 }
  for id, level in pairs(passives or {}) do
    local def = passiveDefs[id]
    if def then bonus[def.stat] = (bonus[def.stat] or 0) + def.perLevel * level end
  end
  return {
    damageMult = 1 + g("damage"),
    cooldownMult = 1 / (1 + g("fireRate") + bonus.fireRate),
    areaMult = 1 + g("area"),
    maxHp = balance.player.hp + g("health"),
    speed = balance.player.speed * (1 + g("speed")),
    magnetRadius = balance.magnet.radius * (1 + g("magnet") + bonus.magnet),
    chipMult = 1 + g("chipDrops"),
  }
end

return stats
