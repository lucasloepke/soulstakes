-- Bots for the balance simulator. Fixed before tuning (see the spec): a bot change is a logged decision.
--   bot:steer(world, dt) -> dx, dy   (unnormalised; world = { p, enemies, bullets, chips, breakables, pickups, vault, vaultR, t, aura, ringR, boss })
--   bot:choose(cards, p) -> card
--   bot:wantsVault(bornAt) -> bool
local weapons = require("data.weapons")
local bots = {}

local ORDER = { "house_edge", "sleight_of_hand", "weighted_felt", "bouncers_vest", "lucky_streak", "comp_drinks",
  "soft_shoes", "loaded_pockets" }

local B = {}
B.__index = B

-- strong: sees the whole arena, re-plans every frame, dodges fully, opens every vault, picks the best card.
-- typical: sees a screen around it, re-plans every 0.1 s, dodges less, skips vaults that appear from 3:00 on,
-- and takes a random card 30% of the time.
local KINDS = {
  strong  = { dodge = 1,   viewW = math.huge, viewH = math.huge, replan = 0,   randomPick = 0,   vaultsBefore = math.huge },
  typical = { dodge = 0.4, viewW = 320,       viewH = 180,       replan = 0.1, randomPick = 0.3, vaultsBefore = 180 },
}

function bots.new(kind, weaponId, rng)
  local k = assert(KINDS[kind], "unknown bot " .. tostring(kind))
  local b = setmetatable({ kind = kind, weaponId = weaponId, rng = rng, partner = weapons[weaponId].evolution.passive,
    planT = 0, lastX = 0, lastY = 0, planned = false }, B)
  for key, v in pairs(k) do b[key] = v end
  return b
end

function B:sees(p, x, y) return math.abs(x - p.x) <= self.viewW and math.abs(y - p.y) <= self.viewH end

-- The strong pick: the weapon card, then the partner passive, then passives in ORDER, then a heal when hurt.
function B:choose(cards, p)
  if self.randomPick > 0 and self.rng() < self.randomPick then return cards[self.rng(#cards)] end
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

function B:wantsVault(bornAt) return bornAt < self.vaultsBefore end

-- Away from nearby enemies and incoming bullets, off the walls, drifting in a circle round the arena; into a
-- wanted vault's ring and kept there; toward chips when it's safe.
function B:steer(w, dt)
  if self.replan > 0 and self.planned then -- keep the last course until the next plan
    self.planT = self.planT - (dt or 0)
    if self.planT > 0 then return self.lastX, self.lastY end
  end
  self.planT, self.planned = self.replan, true
  self.lastX, self.lastY = self:plan(w)
  return self.lastX, self.lastY
end

function B:plan(w)
  local p = w.p
  local hold = w.aura and (w.ringR or 0) * 0.5 -- the aura wants them close: back off only inside half the ring
  local fx, fy, danger = 0, 0, 0
  for _, e in ipairs(w.enemies) do
    if not e._dead and self:sees(p, e.x, e.y) then
      local dx, dy = p.x - e.x, p.y - e.y
      local d2 = math.max(25, dx * dx + dy * dy)
      local reach = hold and (hold + e.radius) or 160
      if d2 < reach * reach then
        local d = math.sqrt(d2)
        local wgt = (e.radius + 10) ^ 2 / d2
        fx, fy, danger = fx + dx / d * wgt, fy + dy / d * wgt, danger + wgt
      end
    end
  end
  for _, b in ipairs(w.bullets) do
    local dx, dy = p.x - b.x, p.y - b.y
    local d2 = dx * dx + dy * dy
    if d2 < 90 * 90 and self:sees(p, b.x, b.y) then -- step sideways from a bullet heading this way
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
  if w.aura and w.boss and not w.boss._dead then -- the aura has to be on him: keep him inside the ring, still dodging
    local bx, by = w.boss.x - p.x, w.boss.y - p.y
    local d = math.sqrt(bx * bx + by * by) + 1e-6
    local want = (w.ringR or 0) * 0.7 + w.boss.radius * 0.5
    local fl = math.sqrt(fx * fx + fy * fy)
    local pull = (d - want) / math.max(1, want) * math.max(0.6, fl)
    return fx + bx / d * pull, fy + by / d * pull
  end
  if w.vault and p.hp >= p.maxHp * 0.4 then -- work the vault open: weave inside its ring, still dodging; give up when hurt
    local vx, vy = w.vault.x - p.x, w.vault.y - p.y
    local d = math.sqrt(vx * vx + vy * vy) + 1e-6
    local fl = math.sqrt(fx * fx + fy * fy)
    local pull = d > w.vaultR * 0.7 and math.max(0.8, fl * 1.2) or math.max(0.3, fl * 0.5) * (d / w.vaultR)
    return fx + vx / d * pull, fy + vy / d * pull
  end
  local r = math.sqrt(p.x * p.x + p.y * p.y) + 1e-6
  local radial = (450 - r) / 450
  fx, fy = fx + (-p.y / r + p.x / r * radial) * 0.35, fy + (p.x / r + p.y / r * radial) * 0.35
  if danger < 0.15 then -- safe: the nearest chip (200 px), or crate or pickup (320 px), whichever is closer
    local bx, by, bd = nil, nil, 200 * 200
    local function consider(x, y, reach)
      if not self:sees(p, x, y) then return end
      local d2 = (x - p.x) * (x - p.x) + (y - p.y) * (y - p.y)
      if d2 < reach * reach and (not bx or d2 < bd) then bx, by, bd = x, y, d2 end
    end
    for _, c in ipairs(w.chips) do consider(c.x, c.y, 200) end
    for _, b in ipairs(w.breakables or {}) do if b.alive then consider(b.x, b.y, 320) end end
    for _, k in ipairs(w.pickups or {}) do consider(k.x, k.y, 320) end
    if bx then local d = math.sqrt(bd) + 1e-6; fx, fy = fx + (bx - p.x) / d * 0.6, fy + (by - p.y) / d * 0.6 end
  end
  return fx, fy
end

return bots
