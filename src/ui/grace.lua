-- Input grace period: ignores input for a moment after a screen opens, so a press meant for the
-- previous screen (double-click, double-tap) can't act on the new one. Pure.
local G = {}
G.__index = G
function G.new(seconds) return setmetatable({ left = seconds or 0.2 }, G) end
function G:update(dt) self.left = self.left - dt end
function G:ready() return self.left <= 0 end
return G
