-- Options (from the main menu): the shared options rows over the casino backdrop. Esc / Back returns to the menu.
local scene = require("src.core.scene")
local bus = require("src.audio.bus")
local colors = require("src.ui.colors")
local backdrop = require("src.ui.backdrop")
local panel = require("src.ui.options_panel")

local options = {}
options.stepVolume, options.clickStep, options.BAR_X = panel.stepVolume, panel.clickStep, panel.BAR_X

function options:enter()
  self.t = 0
  self.panel = panel.new({
    onBack = function() scene.switch("menu") end,
    rows = { "music", "sfx", "fullscreen", "aim", "story", "back" },
    actions = { story = function() scene.switch("panels", { list = require("data.story"), next = "options" }) end },
  })
  bus.music("menu")
end
function options:update(dt) self.t = self.t + dt; self.panel:update(dt) end
function options:action(a) self.panel:action(a) end
function options:mousemoved(x, y) self.panel:mousemoved(x, y) end
function options:mousepressed(x, y, b) self.panel:mousepressed(x, y, b) end

function options:draw()
  backdrop.draw(self.t)
  love.graphics.setFont(Game.fonts.big)
  colors.set("y"); love.graphics.printf("OPTIONS", 0, 50, 640, "center")
  self.panel:draw()
end

return options
