-- Bots for the balance simulator. Fixed before tuning (see the spec): a bot change is a logged decision.
--   bot:steer(world, dt) -> dx, dy   (unnormalised; world = { p, enemies, bullets, chips, vault, vaultR, t, aura, ringR })
--   bot:choose(cards, p) -> card
--   bot:wantsVault(bornAt) -> bool
local weapons = require("data.weapons")
local bots = {}

local ORDER = { "house_edge", "sleight_of_hand", "weighted_felt", "bouncers_vest", "lucky_streak", "comp_drinks",
  "soft_shoes", "loaded_pockets" }

local B = {}
B.__index = B

function bots.new(kind, weaponId, rng)
  return setmetatable({ kind = kind, weaponId = weaponId, rng = rng, dodge = 1, partner = weapons[weaponId].evolution.passive }, B)
end

-- The strong pick: the weapon card, then the partner passive, then passives in ORDER, then a heal when hurt.
function B:choose(cards, p)
  local best, bestScore = cards[1], -1
  for _, c in ipairs(cards) do
    local score
    if c.kind == "weapon" then score = 100
    elseif c.kind == "passive" then
      score = c.id == self.partner and 90 or 50
      for i, id in ipairs(ORDER) do if id == c.id then score = score + (10 - i) end end
    elseif c.hp then score = (p.hp < p.maxHp * 0.6) and 95 or 2
    else score = c.id == "big_fortune" and 3 or 1 end
    if score > bestScore then best, bestScore = c, score end
  end
  return best
end

function B:wantsVault() return true end

-- Away from nearby enemies and incoming bullets, off the walls, drifting in a circle round the arena; into a
-- wanted vault's ring and kept there; toward chips when it's safe.
function B:steer(w)
  local p = w.p
  local fx, fy, danger = 0, 0, 0
  for _, e in ipairs(w.enemies) do
    if not e._dead then
      local dx, dy = p.x - e.x, p.y - e.y
      local d2 = math.max(25, dx * dx + dy * dy)
      if d2 < 160 * 160 then
        local d = math.sqrt(d2)
        local wgt = (e.radius + 10) ^ 2 / d2
        fx, fy, danger = fx + dx / d * wgt, fy + dy / d * wgt, danger + wgt
      end
    end
  end
  for _, b in ipairs(w.bullets) do
    local dx, dy = p.x - b.x, p.y - b.y
    local d2 = dx * dx + dy * dy
    if d2 < 90 * 90 and self.dodge > 0 then -- step sideways from a bullet heading this way
      local sp = math.sqrt(b.vx * b.vx + b.vy * b.vy)
      local ux, uy = b.vx / sp, b.vy / sp
      if dx * ux + dy * uy > 0 then
        local side = (dx * -uy + dy * ux) >= 0 and 1 or -1
        local wgt = self.dodge * 600 / math.max(100, d2)
        fx, fy, danger = fx - uy * side * wgt, fy + ux * side * wgt, danger + wgt
      end
    end
  end
  local W2, H2, wall = 1200, 800, 140
  if p.x > W2 - wall then fx = fx - (p.x - (W2 - wall)) / 20 end
  if p.x < -W2 + wall then fx = fx + ((-W2 + wall) - p.x) / 20 end
  if p.y > H2 - wall then fy = fy - (p.y - (H2 - wall)) / 20 end
  if p.y < -H2 + wall then fy = fy + ((-H2 + wall) - p.y) / 20 end
  if w.vault then -- go and stand in it: strongly toward its centre once near the edge
    local vx, vy = w.vault.x - p.x, w.vault.y - p.y
    local d = math.sqrt(vx * vx + vy * vy) + 1e-6
    local pull = d > w.vaultR * 0.6 and 3 or 0.2
    return fx + vx / d * pull * math.max(1, danger), fy + vy / d * pull * math.max(1, danger)
  end
  local r = math.sqrt(p.x * p.x + p.y * p.y) + 1e-6
  local radial = (450 - r) / 450
  fx, fy = fx + (-p.y / r + p.x / r * radial) * 0.35, fy + (p.x / r + p.y / r * radial) * 0.35
  if danger < 0.15 then
    local bx, by, bd = nil, nil, 200 * 200
    for _, c in ipairs(w.chips) do
      local d2 = (c.x - p.x) ^ 2 + (c.y - p.y) ^ 2
      if d2 < bd then bx, by, bd = c.x, c.y, d2 end
    end
    if bx then local d = math.sqrt(bd) + 1e-6; fx, fy = fx + (bx - p.x) / d * 0.6, fy + (by - p.y) / d * 0.6 end
  end
  return fx, fy
end

return bots
