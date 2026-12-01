local menu_list = require("src.ui.menu_list")
local colors = require("src.ui.colors")
local pause = {}

function pause.new(run)
  return { list = menu_list.new({
    { label = "Resume", onConfirm = function() run.paused = false end },
    { label = "Abandon Run", onConfirm = function() run:finish("died") end },
    { label = "Quit to Menu", onConfirm = function() run.quitToMenu = true; run:finish("died") end },
  }, { x = 240, y = 160, width = 160 }) }
end

function pause.draw(pz)
  love.graphics.setColor(0, 0, 0, 0.6); love.graphics.rectangle("fill", 0, 0, 640, 360)
  love.graphics.setFont(Game.fonts.big)
  colors.set("y"); love.graphics.printf("PAUSED", 0, 110, 640, "center")
  love.graphics.setColor(1, 1, 1, 1)
  pz.list:draw()
end

return pause
