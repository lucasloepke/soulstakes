-- The shared backdrops. draw(t): the menu screens' dark, with the hellfire burning low and dim beneath (the same fire
-- as the title and menu, so it carries between screens); it takes the screen's clock and advances the fire by its
-- change. casino(t): the casino tables' plush room, the casino floor's wallpaper, rail and carpet, dimmed.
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

local WALL = 150 -- where the wallpaper meets the carpet, as on the casino floor

-- The casino floor's own art, dimmed so the table on top reads, with the room's corners falling into shadow.
function backdrop.casino(t)
  local sprites = require("src.gfx.sprites")
  local function art(name, x, y) love.graphics.draw(sprites.get(name), x, y) end
  love.graphics.setColor(0.5, 0.46, 0.48, 1)
  for x = 0, 639, 32 do
    for y = WALL, 359, 32 do art("casino_carpet", x, y) end
    for y = 0, WALL - 24, 32 do art("casino_wallpaper", x, y) end
    art("casino_wainscot", x, WALL - 24)
  end
  -- a warm pool of light in the middle, dark at the edges
  for i = 1, 6 do
    love.graphics.setColor(0.05, 0.02, 0.03, 0.12)
    love.graphics.rectangle("fill", 0, 0, 640, 8 * i)
    love.graphics.rectangle("fill", 0, 360 - 8 * i, 640, 8 * i)
    love.graphics.rectangle("fill", 0, 0, 14 * i, 360)
    love.graphics.rectangle("fill", 640 - 14 * i, 0, 14 * i, 360)
  end
  love.graphics.setColor(1, 1, 1, 1)
end

return backdrop
