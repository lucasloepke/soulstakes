-- Main menu: the title screen's hellfire keeps burning below, the devil watches faintly from the dark,
-- and the hero stands at the edge of the fire. The buttons are lit casino marquees (src/ui/menu_button.lua),
-- centred under the title; they fade and rise in, and never slide.
local scene = require("src.core.scene")
local bus = require("src.audio.bus")
local menu_list = require("src.ui.menu_list")
local chip_counter = require("src.ui.chip_counter")
local grace = require("src.ui.grace")
local colors = require("src.ui.colors")
local sprites = require("src.gfx.sprites")
local hellfire = require("src.fx.hellfire")

local menu = {}
local VERSION = "v0.4 prototype"
local menu_button = require("src.ui.menu_button")
local BW, BH = menu_button.W, menu_button.H
local BX, BY, SPACING = 320 - BW / 2, 118, BH + 9
local CASCADE, CASCADE_EACH = 0.3, 0.06

function menu:enter()
  bus.music("menu")
  hellfire.ensureLit()
  self.t = 0
  self.grace = grace.new(0.4) -- presses meant to skip the intro (or leave a screen) must not pick an item
  self.list = menu_list.new({
    { label = "Play", onConfirm = function()
      -- with more than one weapon won, pick which one to start with
      scene.switch(require("src.scenes.pick_weapon").unlockedCount(Game.save) > 1 and "pick_weapon" or "run")
    end },
    { label = "Casino", onConfirm = function() scene.switch("casino") end },
    { label = "Statistics", onConfirm = function() scene.switch("stats") end },
    { label = "Options", onConfirm = function() scene.switch("options") end },
    { label = "Quit", onConfirm = function() love.event.quit() end },
  }, { x = BX, y = BY, width = BW, height = BH, spacing = SPACING })
end

function menu:update(dt)
  self.t = self.t + dt
  self.grace:update(dt)
  self.list:update(dt)
  hellfire.update(dt)
end
function menu:action(a) if self.grace:ready() then self.list:action(a) end end
function menu:mousemoved(x, y) self.list:hover(x, y) end
function menu:mousepressed(x, y, b) if b == 1 and self.grace:ready() then self.list:click(x, y) end end


function menu:drawButtons()
  for i, it in ipairs(self.list.items) do
    local appear = math.max(0, math.min(1, (self.t - (i - 1) * CASCADE_EACH) / CASCADE))
    local e = 1 - (1 - appear) ^ 3
    local sel = i == self.list.selected
    menu_button.draw(BX, BY + (i - 1) * SPACING + (1 - e) * 8, it.label,
      { selected = sel, pressed = sel and self.list.pressT ~= nil, alpha = e, t = self.t })
  end
end

function menu:draw()
  colors.set("k"); love.graphics.rectangle("fill", 0, 0, 640, 360)
  hellfire.draw(70, 0.75)
  require("src.ui.title").draw(320, 54, self.t)
  -- the hero at the edge of the fire, lit from below
  local hx, hy = 150, 250 + math.floor(math.sin(self.t * 2) * 1.5 + 0.5)
  local hero = require("src.run.player")
  love.graphics.setColor(0.88, 0.48, 0.18, 0.18 + 0.05 * math.sin(self.t * 7))
  love.graphics.ellipse("fill", hx, hy + hero.feet(hero.SHOW_SCALE), 26, 6)
  love.graphics.setColor(1, 1, 1, 1)
  hero.drawSprite(sprites, hx, hy, 1, hero.SHOW_SCALE)
  self:drawButtons()
  -- footer
  love.graphics.setFont(Game.fonts.small)
  colors.set("G", 0.6); love.graphics.print(VERSION, 8, 348)
  love.graphics.setColor(1, 1, 1, 1)
  chip_counter.draw(632, 340, Game.save.chips)
end

return menu
