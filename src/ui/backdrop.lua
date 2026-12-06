-- The shared backdrop for menu screens and the casino tables: the main menu's dark, with the hellfire burning low
-- and dim beneath (the same fire as the title and menu, so it carries between screens). draw(t) takes the screen's
-- clock and advances the fire by its change.
local hellfire = require("src.fx.hellfire")
local backdrop = {}
local SINK, ALPHA = 104, 0.55 -- lower and dimmer than the main menu's (70, 0.75): tables and cards sit on top
local MAX_DT = 0.1
local lastT

function backdrop.reset() lastT = nil end

-- How far to run the fire for clock t (pure): 0 on the first call or when the clock restarts, capped at MAX_DT.
function backdrop.step(t)
  local dt = lastT and math.max(0, math.min(MAX_DT, t - lastT)) or 0
  lastT = t
  return dt
end

function backdrop.draw(t)
  require("src.ui.colors").set("k"); love.graphics.rectangle("fill", 0, 0, 640, 360)
  hellfire.ensureLit()
  hellfire.update(backdrop.step(t or 0))
  hellfire.draw(SINK, ALPHA)
end

return backdrop
