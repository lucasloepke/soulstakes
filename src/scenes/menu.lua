local scene = require("src.core.scene")
local bus = require("src.audio.bus")
local menu_list = require("src.ui.menu_list")
local chip_counter = require("src.ui.chip_counter")
local backdrop = require("src.ui.backdrop")
local grace = require("src.ui.grace")
local colors = require("src.ui.colors")
local sprites = require("src.gfx.sprites")

local menu = {}

function menu:enter()
  bus.music("menu")
  self.t = 0
  self.grace = grace.new(0.4) -- presses meant to skip the intro (or leave a screen) must not pick an item
  self.list = menu_list.new({
    { label = "Start Run", onConfirm = function() scene.switch("run") end },
    { label = "Casino", onConfirm = function() scene.switch("casino") end },
    { label = "Stats", onConfirm = function() scene.switch("stats") end },
    { label = "Options", onConfirm = function() scene.switch("options") end },
    { label = "Quit", onConfirm = function() love.event.quit() end },
  }, { x = 240, y = 190, width = 160, spacing = 20 })
end

function menu:update(dt) self.t = self.t + dt; self.grace:update(dt); self.list:update(dt) end
function menu:action(a) if self.grace:ready() then self.list:action(a) end end
function menu:mousemoved(x, y) self.list:hover(x, y) end
function menu:mousepressed(x, y, b) if b == 1 and self.grace:ready() then self.list:click(x, y) end end

function menu:draw()
  backdrop.draw(self.t)
  love.graphics.setFont(Game.fonts.big)
  colors.set("k"); love.graphics.printf("SOULSTAKES", 2, 72, 640, "center")
  colors.set("y"); love.graphics.printf("SOULSTAKES", 0, 70, 640, "center")
  love.graphics.setFont(Game.fonts.normal)
  colors.set("G"); love.graphics.printf("The house always wins. So cheat.", 0, 104, 640, "center")
  love.graphics.setColor(1, 1, 1, 1)
  sprites.draw("player", 320, 150 + math.floor(math.sin(self.t * 2) * 1.5 + 0.5))
  self.list:draw()
  chip_counter.draw(632, 8, Game.save.chips)
end

return menu
