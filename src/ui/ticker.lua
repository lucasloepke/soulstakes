-- An animated counter: shows a number rolling toward its target, with clink events. Pure.
local T = {}
T.__index = T
local REACH = 0.5      -- seconds to reach any target
local MIN_SPEED = 20   -- per second, so tiny changes still read as a tick
local CLINK_EVERY = 0.04

function T.new(value) return setmetatable({ value = value, target = value, shown = value, speed = 0, clinkT = 0 }, T) end

function T:set(target)
  if target == self.target then return end
  self.target = target
  self.speed = math.max(MIN_SPEED, math.abs(target - self.value) / REACH)
end

-- Returns how many clinks to play this frame (0 or 1).
function T:update(dt)
  self.clinkT = math.max(0, self.clinkT - dt)
  if self.value == self.target then return 0 end
  local step = self.speed * dt
  if math.abs(self.target - self.value) <= step then self.value = self.target
  else self.value = self.value + (self.target > self.value and step or -step) end
  self.shown = self.value == self.target and self.target or math.floor(self.value + 0.5)
  if self.clinkT <= 0 then self.clinkT = CLINK_EVERY return 1 end
  return 0
end

return T
