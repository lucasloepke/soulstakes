-- Main menu: the title screen's hellfire keeps burning below, the devil watches faintly from the dark,
-- and the hero stands at the edge of the fire. Buttons cascade in and slide when selected.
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
local BX, BY, BW, SPACING = 289, 142, 82, 28 -- the UI kit's labelled buttons are 82x24
local ART = { ["Start Run"] = "ui_btn_play", Casino = "ui_btn_casino", Stats = "ui_btn_stats", Options = "ui_btn_options", Quit = "ui_btn_quit" }
local CASCADE, CASCADE_EACH = 0.25, 0.06

function menu:enter()
  bus.music("menu")
  hellfire.ensureLit()
  self.t = 0
  self.grace = grace.new(0.4) -- presses meant to skip the intro (or leave a screen) must not pick an item
  self.list = menu_list.new({
    { label = "Start Run", onConfirm = function()
      -- with more than one weapon won, pick which one to start with
      scene.switch(require("src.scenes.pick_weapon").unlockedCount(Game.save) > 1 and "pick_weapon" or "run")
    end },
    { label = "Casino", onConfirm = function() scene.switch("casino") end },
    { label = "Stats", onConfirm = function() scene.switch("stats") end },
    { label = "Options", onConfirm = function() scene.switch("options") end },
    { label = "Quit", onConfirm = function() love.event.quit() end },
  }, { x = BX, y = BY, width = BW, spacing = SPACING })
  self.slide = {}
  for i = 1, #self.list.items do self.slide[i] = 0 end
end

function menu:update(dt)
  self.t = self.t + dt
  self.grace:update(dt)
  self.list:update(dt)
  hellfire.update(dt)
  for i = 1, #self.slide do -- the selected button eases 6 px to the right
    local target = (i == self.list.selected) and 6 or 0
    self.slide[i] = self.slide[i] + (target - self.slide[i]) * math.min(1, dt * 14)
  end
end
function menu:action(a) if self.grace:ready() then self.list:action(a) end end
function menu:mousemoved(x, y) self.list:hover(x, y) end
function menu:mousepressed(x, y, b) if b == 1 and self.grace:ready() then self.list:click(x, y) end end


function menu:drawButtons()
  local font = Game.fonts.normal
  love.graphics.setFont(font)
  for i, it in ipairs(self.list.items) do
    local appear = math.max(0, math.min(1, (self.t - (i - 1) * CASCADE_EACH) / CASCADE))
    local e = 1 - (1 - appear) ^ 3
    local sel = i == self.list.selected
    local pressed = sel and self.list.pressT
    local x = BX + (1 - e) * 40 + self.slide[i] + (pressed and 1 or 0)
    local y = BY + (i - 1) * SPACING + (pressed and 1 or 0)
    local a = e
    local v = sel and 1 or 0.6 -- the art is the lit button; unselected ones sit dimmed
    love.graphics.setColor(v, v, v, a)
    local img = sprites.get(ART[it.label] or "ui_button")
    love.graphics.draw(img, math.floor(x), math.floor(y))
    if sel then
      love.graphics.setColor(1, 1, 1, a)
      sprites.draw("chip_grey", x - 10, y + 12, { alpha = a })
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
end

function menu:draw()
  colors.set("k"); love.graphics.rectangle("fill", 0, 0, 640, 360)
  hellfire.draw(70, 0.75)
  -- title
  local font = Game.fonts.huge or Game.fonts.big
  love.graphics.setFont(font)
  colors.set("k"); love.graphics.printf("SOULSTAKES", 3, 87, 640, "center")
  colors.set("y"); love.graphics.printf("SOULSTAKES", 0, 84, 640, "center")
  -- the hero at the edge of the fire, lit from below
  local hx, hy = 150, 250 + math.floor(math.sin(self.t * 2) * 1.5 + 0.5)
  local hero = require("src.run.player")
  love.graphics.setColor(0.88, 0.48, 0.18, 0.18 + 0.05 * math.sin(self.t * 7))
  love.graphics.ellipse("fill", hx, hy + hero.FEET * hero.SHOW_SCALE, 26, 6)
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
