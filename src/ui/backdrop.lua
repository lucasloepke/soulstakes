-- Shared dim casino-floor backdrop for menu screens.
local sprites = require("src.gfx.sprites")
local backdrop = {}
function backdrop.draw(t)
  love.graphics.setColor(0.55, 0.55, 0.55, 1)
  for x = 0, 640, 16 do for y = 0, 360, 16 do sprites.draw("floor", x + 8, y + 8) end end
  -- drifting embers
  for i = 1, 24 do
    local px = (i * 97 + (t or 0) * (6 + i % 5)) % 660 - 10
    local py = 360 - ((i * 53 + (t or 0) * (10 + i % 7)) % 380)
    love.graphics.setColor(0.88, 0.48, 0.18, 0.35 + 0.3 * math.sin((t or 0) * 2 + i))
    love.graphics.rectangle("fill", math.floor(px), math.floor(py), 1, 1)
  end
  love.graphics.setColor(1, 1, 1, 1)
end
return backdrop
