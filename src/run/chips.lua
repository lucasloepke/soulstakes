-- Chips on the ground: pure helpers (dropCount, step) + a pooled manager.
local pool = require("src.core.pool")
local defs = require("data.enemies")
local chips = {}
local CHAIN_GAP = 0.4

-- Pickup pitch rises while chaining pickups, capped at 12 in a row.
function chips.chainPitch(n) return 1 + 0.06 * math.min(n, 12) end

-- floor(mult) chips, plus one more with probability equal to the fractional part.
function chips.dropCount(chipMult, rng)
  local whole = math.floor(chipMult)
  if rng() < chipMult - whole then return whole + 1 end
  return whole
end

-- Moves a chip toward the player once it has entered the magnet; true when collected.
function chips.step(c, px, py, magnetRadius, pullSpeed, pickupRadius, dt)
  local dx, dy = px - c.x, py - c.y
  local d = math.sqrt(dx * dx + dy * dy)
  if d <= pickupRadius then return true end
  if d <= magnetRadius then c.pulled = true end
  if c.pulled then
    local move = math.min(d, pullSpeed * dt)
    c.x, c.y = c.x + dx / d * move, c.y + dy / d * move
  end
  return false
end

local M = {}
M.__index = M

function chips.newManager(rng) return setmetatable({ pool = pool.new(function() return {} end), rng = rng, chain = 0, sinceLast = 99 }, M) end

function M:drop(x, y, color, count)
  for i = 1, count do
    local c = self.pool:get()
    c.x, c.y = x + (self.rng() - 0.5) * 12, y + (self.rng() - 0.5) * 12
    local d = defs.chips[color]
    c.value, c.xp, c.color, c.pulled, c.age = d.value, d.xp, color, false, 0
  end
end

-- Calls onCollect(value, xp, color, chainPitch) for each chip picked up.
function M:update(dt, player, magnetRadius, pullSpeed, onCollect)
  local pickup = player.radius + 4
  self.sinceLast = self.sinceLast + dt
  if self.sinceLast > CHAIN_GAP then self.chain = 0 end
  self.pool:each(function(c)
    c.age = c.age + dt
    if chips.step(c, player.x, player.y, magnetRadius, pullSpeed, pickup, dt) then
      self.pool:release(c)
      local pitch = chips.chainPitch(self.chain)
      self.chain, self.sinceLast = self.chain + 1, 0
      onCollect(c.value, c.xp, c.color, pitch)
    end
  end)
end

function M:draw(sprites)
  self.pool:each(function(c) sprites.draw("chip_" .. c.color, c.x, c.y + math.sin(c.age * 5) * 0.5) end)
end

return chips
