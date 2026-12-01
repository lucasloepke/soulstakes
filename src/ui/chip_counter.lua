-- Chip sprite + amount, right-aligned at (x, y).
local sprites = require("src.gfx.sprites")
local colors = require("src.ui.colors")
local chip_counter = {}

function chip_counter.draw(x, y, amount, label)
  local font = Game.fonts.normal
  love.graphics.setFont(font)
  local text = (label or "") .. tostring(amount)
  local w = font:getWidth(text)
  colors.set("y")
  love.graphics.print(text, x - w, y)
  love.graphics.setColor(1, 1, 1, 1)
  sprites.draw("chip_grey", x - w - 8, y + 7)
end

return chip_counter
