-- Spawn curve and placement. Pure.
local enemies = require("data.enemies")
local spawner = {}
local sp = enemies.spawn

function spawner.rate(t) return sp.base + sp.perMinute * math.floor(t / 60) end
function spawner.hpMult(t) return 1 + enemies.scaling.hpPerMinute * math.floor(t / 60) end
function spawner.pickKind(rng) if rng() < sp.swayerShare then return "imp_swayer" end return "imp_walker" end

function spawner.position(px, py, rng)
  local a = rng() * math.pi * 2
  local d = sp.ringMin + rng() * (sp.ringMax - sp.ringMin)
  return px + math.cos(a) * d, py + math.sin(a) * d
end

return spawner
