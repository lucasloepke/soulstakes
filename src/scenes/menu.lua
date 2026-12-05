-- Main menu: the title screen's hellfire keeps burning below, the devil watches faintly from the dark,
-- and the hero stands at the edge of the fire. Play and Casino are the big buttons side by side under the
-- title, Statistics, Options and Quit a row of small ones beneath; the selected one is lit, the rest dim.
-- Arrows move round the layout (src/ui/menu_grid.lua); the buttons fade and rise in.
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
local menu_grid = require("src.ui.menu_grid")
local TITLE_Y = 64
local ART = { "ui_btn_play", "ui_btn_casino", "ui_btn_stats", "ui_btn_options", "ui_btn_quit" }
-- The UI kit's labelled buttons are 82x25: the main two drawn at 2x, the others at 1x.
local BIG, SMALL, GAP = 2, 1, 16
local RECTS = {
  { x = 320 - GAP / 2 - 82 * BIG, y = 130, w = 82 * BIG, h = 25 * BIG, s = BIG }, -- Play
  { x = 320 + GAP / 2, y = 130, w = 82 * BIG, h = 25 * BIG, s = BIG },             -- Casino
  { x = 320 - 41 - 10 - 82, y = 196, w = 82, h = 25, s = SMALL },                  -- Statistics
  { x = 320 - 41, y = 196, w = 82, h = 25, s = SMALL },                            -- Options
  { x = 320 + 41 + 10, y = 196, w = 82, h = 25, s = SMALL },                       -- Quit
}
menu.RECTS = RECTS
local CASCADE, CASCADE_EACH = 0.3, 0.06

function menu:enter()
  bus.music("menu")
  hellfire.ensureLit()
  self.t = 0
  self.grace = grace.new(0.4) -- presses meant to skip the intro (or leave a screen) must not pick an item
  self.list = menu_list.new({
    { label = "Play", onConfirm = function()
      -- a circle (once two are open), a weapon (once two are won), the circle's intro panel the first time, the run
      scene.switch(require("src.game.circles").startFlow(Game.save))
    end },
    { label = "Casino", onConfirm = function() scene.switch("casino") end },
    { label = "Statistics", onConfirm = function() scene.switch("stats") end },
    { label = "Options", onConfirm = function() scene.switch("options") end },
    { label = "Quit", onConfirm = function() love.event.quit() end },
  })
end

function menu:update(dt)
  self.t = self.t + dt
  self.grace:update(dt)
  self.list:update(dt)
  hellfire.update(dt)
end
local function select(self, i)
  if i and i ~= self.list.selected then self.list.selected = i; bus.play("ui_hover") end
end
function menu:action(a)
  if not self.grace:ready() or self.list.pressT then return end
  if a == "up" or a == "down" or a == "left" or a == "right" then
    select(self, menu_grid.move(RECTS, self.list.selected, a))
  else
    self.list:action(a)
  end
end
function menu:mousemoved(x, y) if not self.list.pressT then select(self, menu_grid.at(RECTS, x, y)) end end
function menu:mousepressed(x, y, b)
  if b ~= 1 or not self.grace:ready() or self.list.pressT then return end
  local i = menu_grid.at(RECTS, x, y)
  if i then select(self, i); self.list:action("confirm") end
end


function menu:drawButtons()
  for i, r in ipairs(RECTS) do
    local appear = math.max(0, math.min(1, (self.t - (i - 1) * CASCADE_EACH) / CASCADE))
    local e = 1 - (1 - appear) ^ 3
    local sel = i == self.list.selected
    local pressed = sel and self.list.pressT ~= nil
    local v = sel and 1 or 0.55 -- the art is the lit button; the others sit dimmed
    love.graphics.setColor(v, v, v, e)
    local y = r.y + math.floor((1 - e) * 8 + 0.5) + (pressed and r.s or 0)
    love.graphics.draw(sprites.get(ART[i]), r.x, y, 0, r.s, r.s)
  end
  love.graphics.setColor(1, 1, 1, 1)
end

function menu:draw()
  colors.set("k"); love.graphics.rectangle("fill", 0, 0, 640, 360)
  hellfire.draw(70, 0.75)
  require("src.ui.title").draw(320, TITLE_Y, self.t)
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
