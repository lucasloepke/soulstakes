-- Spawn curve, per-minute tier mix, and placement, for one circle. Pure.
-- spawner.forCircle(def) builds a circle's spawner: only its swarm kinds, its mix (shifted later and extended
-- past minute 4), and its scale on the swarm and the lair guardians. The module-level functions are circle 1's.
local enemies = require("data.enemies")
local spawner = {}
local sp = enemies.spawn
local TIER_ORDER = { "grey", "green", "blue", "red" }
local SWARM = { grey = true, green = true, blue = true, red = true }

local baseMax = 0
for m in pairs(enemies.mix) do baseMax = math.max(baseMax, m) end

function spawner.forCircle(def)
  local S = {}
  local scale, shift, extra = def.scale, def.mixShift or 0, def.extraMix or {}

  -- kind ids per tier, sorted for determinism: only the kinds this circle spawns
  local kindsByTier = {}
  for _, id in ipairs(def.kinds) do
    local k = assert(enemies.kinds[id], "unknown enemy kind " .. tostring(id))
    kindsByTier[k.tier] = kindsByTier[k.tier] or {}
    table.insert(kindsByTier[k.tier], id)
  end
  for _, list in pairs(kindsByTier) do table.sort(list) end

  local maxRow = baseMax
  for m in pairs(extra) do maxRow = math.max(maxRow, m) end
  local function row(minute)
    local m = math.min(minute + shift, maxRow)
    return extra[m] or enemies.mix[math.min(m, baseMax)]
  end

  function S.rate(t) return sp.base + sp.perMinute * math.floor(t / 60) end
  function S.hpMult(t) return 1 + enemies.scaling.hpPerMinute * math.floor(t / 60) end

  function S.pickKind(t, rng)
    local r = row(math.floor(t / 60))
    local roll = rng() * 100
    local tier = "grey"
    for _, name in ipairs(TIER_ORDER) do
      local w = r[name] or 0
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

  -- A kind's stats: its tier's, then its own; the circle's scale on the swarm and the guardians (a boss carries
  -- its own numbers); a bulky kind (the glutton) scales again on top.
  local cache = {}
  function S.kindStats(kindId)
    if cache[kindId] then return cache[kindId] end
    local kind = assert(enemies.kinds[kindId], "unknown enemy kind " .. tostring(kindId))
    local s = {}
    for k, v in pairs(enemies.tiers[kind.tier]) do s[k] = v end
    for k, v in pairs(kind) do s[k] = v end
    s.id = kindId
    if not kind.boss and (SWARM[kind.tier] or kind.guardian) then
      local b = kind.bulk or {}
      local hp, speed, size = scale.hp * (b.hp or 1), scale.speed * (b.speed or 1), scale.size * (b.size or 1)
      if hp ~= 1 then s.hp = s.hp * hp end
      if speed ~= 1 then s.speed = s.speed * speed end
      if scale.damage ~= 1 then s.damage = s.damage * scale.damage end
      if size ~= 1 then s.radius = s.radius * size; s.scale = (s.scale or 1) * size end
    end
    cache[kindId] = s
    return s
  end

  function S.position(px, py, rng)
    local a = rng() * math.pi * 2
    local d = sp.ringMin + rng() * (sp.ringMax - sp.ringMin)
    return px + math.cos(a) * d, py + math.sin(a) * d
  end

  -- During the boss fight the swarm thins to a trickle of the circle's grey and green enemies.
  function S.trickleKind(rng) return S.pickKind(60 - shift * 60, rng) end

  return S
end

-- Circle 1's spawner, as the module's own functions (what everything used before the circles).
local one = spawner.forCircle(require("data.circles")[1])
for k, f in pairs(one) do spawner[k] = f end

return spawner
