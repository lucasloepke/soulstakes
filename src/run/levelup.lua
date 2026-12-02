-- Level-up beat: a short slow-motion moment with a burst, then the deal opens. Pure.
-- update(realDt) returns (timeScale for the run, list of events fired this frame).
-- Events: "burst", "flash", "text" when it starts; "open_deal" when the slow-mo ends.
local L = {}
L.__index = L
local SLOWMO, SCALE = 0.3, 0.2
local levelup = {}

function levelup.new() return setmetatable({ active = false, t = 0, started = false }, L) end

function L:start()
  if self.active then return end
  self.active, self.t, self.started = true, 0, false
end

function L:update(dt)
  if not self.active then return 1, {} end
  local events = {}
  if not self.started then
    self.started = true
    events[#events + 1] = "burst"; events[#events + 1] = "flash"; events[#events + 1] = "text"
  end
  self.t = self.t + dt
  if self.t >= SLOWMO then
    self.active = false
    events[#events + 1] = "open_deal"
    return 1, events
  end
  return SCALE, events
end

return levelup
