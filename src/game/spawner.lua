-- Spawn curve, per-minute tier mix, and placement. Pure.
local enemies = require("data.enemies")
local spawner = {}
local sp = enemies.spawn
local TIER_ORDER = { "grey", "green", "blue", "red" }

-- kind ids per tier, sorted for determinism
local kindsByTier = {}
for id, k in pairs(enemies.kinds) do
  kindsByTier[k.tier] = kindsByTier[k.tier] or {}
  table.insert(kindsByTier[k.tier], id)
end
for _, list in pairs(kindsByTier) do table.sort(list) end

local maxMinute = 0
for m in pairs(enemies.mix) do maxMinute = math.max(maxMinute, m) end

function spawner.rate(t) return sp.base + sp.perMinute * math.floor(t / 60) end
function spawner.hpMult(t) return 1 + enemies.scaling.hpPerMinute * math.floor(t / 60) end

function spawner.pickKind(t, rng)
  local row = enemies.mix[math.min(math.floor(t / 60), maxMinute)]
  local roll = rng() * 100
  local tier = "grey"
  for _, name in ipairs(TIER_ORDER) do
    local w = row[name] or 0
    if roll < w then tier = name break end
    roll = roll - w
  end
  local list, total = kindsByTier[tier], 0
  for _, id in ipairs(list) do total = total + (enemies.kinds[id].weight or 1) end
  local pick = rng() * total
  for _, id in ipairs(list) do
    pick = pick - (enemies.kinds[id].weight or 1)
    if pick < 0 then return id end
  end
  return list[#list]
end

local cache = {}
function spawner.kindStats(kindId)
  if cache[kindId] then return cache[kindId] end
  local kind = assert(enemies.kinds[kindId], "unknown enemy kind " .. tostring(kindId))
  local s = {}
  for k, v in pairs(enemies.tiers[kind.tier]) do s[k] = v end
  for k, v in pairs(kind) do s[k] = v end
  s.id = kindId
  cache[kindId] = s
  return s
end

function spawner.position(px, py, rng)
  local a = rng() * math.pi * 2
  local d = sp.ringMin + rng() * (sp.ringMax - sp.ringMin)
  return px + math.cos(a) * d, py + math.sin(a) * d
end

-- During the boss fight the swarm thins to a trickle of grey and green enemies.
function spawner.trickleKind(rng) return spawner.pickKind(60, rng) end

return spawner
