-- "LEVEL UP!" text: slams in oversized and settles with a bounce, at a fixed spot (it must not jump when
-- the deal opens underneath it). layout is pure; draw uses love.
local level_text = { DURATION = 1.0, Y = 44 }

-- age: seconds since it appeared. Returns y, scale. `picking` is accepted but deliberately ignored.
function level_text.layout(age, picking)
  local s
  if age < 0.12 then s = 3 - 2 * (age / 0.12) -- slam down from 3x
  else s = 1 + 0.12 * math.sin((age - 0.12) * 18) * math.exp(-(age - 0.12) * 6) end
  return level_text.Y, s
end

function level_text.draw(timeLeft)
  local colors = require("src.ui.colors")
  local y, s = level_text.layout(level_text.DURATION - timeLeft)
  local alpha = math.min(1, timeLeft / 0.25)
  local font = Game.fonts.huge or Game.fonts.big
  love.graphics.setFont(font)
  local text = "LEVEL UP!"
  local w, h = font:getWidth(text), font:getHeight()
  colors.set("k", alpha); love.graphics.print(text, 323, y + 3, 0, s, s, w / 2, h / 2)
  colors.set("y", alpha); love.graphics.print(text, 320, y, 0, s, s, w / 2, h / 2)
  love.graphics.setColor(1, 1, 1, 1)
end

return level_text
