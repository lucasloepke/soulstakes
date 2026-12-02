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
local BX, BY, BW, SPACING = 250, 142, 160, 24
local CASCADE, CASCADE_EACH = 0.25, 0.06

function menu:enter()
  bus.music("menu")
  hellfire.ensureLit()
  self.t = 0
  self.grace = grace.new(0.4) -- presses meant to skip the intro (or leave a screen) must not pick an item
  self.list = menu_list.new({
    { label = "Start Run", onConfirm = function() scene.switch("run") end },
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

-- The devil rising behind the title: head, shoulders, and two huge arms reaching out toward you
-- (his left hand hovers over the hero). Dark silhouette with a red rim where the fire lights it.
local function bez(p0, p1, p2, t)
  local a = 1 - t
  return a * a * p0[1] + 2 * a * t * p1[1] + t * t * p2[1], a * a * p0[2] + 2 * a * t * p1[2] + t * t * p2[2]
end

local function limb(p0, p1, p2, r0, r1, fill, rim)
  for i = 0, 40 do -- rim pass first, nudged down: the fire lights the underside
    local t = i / 40
    local x, y = bez(p0, p1, p2, t)
    colors.set(rim); love.graphics.circle("fill", x, y + 2, r0 + (r1 - r0) * t)
  end
  for i = 0, 40 do
    local t = i / 40
    local x, y = bez(p0, p1, p2, t)
    colors.set(fill); love.graphics.circle("fill", x, y, r0 + (r1 - r0) * t)
  end
end

local function hand(x, y, side, scale, t)
  colors.set("r"); love.graphics.circle("fill", x, y + 2, 12 * scale)
  colors.set("d"); love.graphics.circle("fill", x, y, 12 * scale)
  for f = 1, 4 do -- fingers splay toward the viewer, flexing slowly; bone claws at the tips
    local a = math.rad(55 + (f - 1) * 22 + 6 * math.sin(t * 2.2 + f)) * side + (side < 0 and math.pi or 0)
    local len = (20 + ((f == 2 or f == 3) and 4 or 0)) * scale
    local mx, my = x + math.cos(a) * len * 0.55, y + math.sin(a) * len * 0.55 + 6 * scale
    local tx, ty = x + math.cos(a) * len, y + math.sin(a) * len + 10 * scale
    love.graphics.setLineWidth(6 * scale)
    colors.set("r"); love.graphics.line(x, y + 2, mx, my + 2, tx, ty + 2)
    colors.set("d"); love.graphics.line(x, y, mx, my, tx, ty)
    colors.set("G"); love.graphics.polygon("fill", tx - 2 * scale, ty, tx + 2 * scale, ty, tx + math.cos(a) * 6 * scale, ty + 7 * scale)
  end
  love.graphics.setLineWidth(1)
end

function menu:drawDevil()
  local t = self.t
  local reach = 0.5 + 0.5 * math.sin(t * 0.7) -- the arms slowly reach in and draw back
  -- torso and shoulders (mostly hidden behind the title and buttons)
  colors.set("d")
  love.graphics.polygon("fill", 290, 96, 350, 96, 372, 118, 268, 118)                -- neck
  love.graphics.polygon("fill", 250, 112, 390, 112, 430, 230, 210, 230)              -- chest
  for _, sx in ipairs({ 200, 440 }) do                                               -- shoulders
    colors.set("r", 0.6); love.graphics.circle("fill", sx, 134, 38)
    colors.set("d"); love.graphics.circle("fill", sx, 131, 38)
  end
  love.graphics.polygon("fill", 200, 100, 440, 100, 440, 170, 200, 170)
  -- arms: shoulder -> elbow -> hand, hands come closer (bigger, lower) as they reach
  local lx, ly = 160 + 16 * reach, 206 + 14 * reach
  local rx, ry = 480 - 16 * reach, 206 + 14 * reach
  limb({ 182, 138 }, { 88, 160 }, { lx, ly }, 20, 10, "d", "r")
  limb({ 458, 138 }, { 552, 160 }, { rx, ry }, 20, 10, "d", "r")
  hand(lx, ly, -1, 1 + 0.2 * reach, t)
  hand(rx, ry, 1, 1 + 0.2 * reach, t)
  -- the head on top, eyes smouldering
  require("src.scenes.intro").drawDevil(1, 10, t, 320, 38 + math.sin(t * 0.7) * 2, 2) -- looming: horns run off the top
  love.graphics.setColor(1, 1, 1, 1)
end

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
    colors.set("k", 0.75 * a); love.graphics.rectangle("fill", x, y, BW, 18, 3, 3)
    colors.set(sel and "y" or "d", a); love.graphics.rectangle("line", x + 0.5, y + 0.5, BW - 1, 17, 3, 3)
    if sel then
      colors.set("y", 0.15 * a); love.graphics.rectangle("fill", x + 1, y + 1, BW - 2, 16, 3, 3)
      love.graphics.setColor(1, 1, 1, a)
      sprites.draw("chip_grey", x - 10, y + 9, { alpha = a })
    end
    colors.set(sel and "y" or "G", a)
    love.graphics.printf(it.label, x, y + 2, BW, "center")
  end
  love.graphics.setColor(1, 1, 1, 1)
end

function menu:draw()
  colors.set("k"); love.graphics.rectangle("fill", 0, 0, 640, 360)
  self:drawDevil()
  hellfire.draw(70, 0.75)
  -- title
  local font = Game.fonts.huge or Game.fonts.big
  love.graphics.setFont(font)
  colors.set("k"); love.graphics.printf("SOULSTAKES", 3, 87, 640, "center")
  colors.set("y"); love.graphics.printf("SOULSTAKES", 0, 84, 640, "center")
  -- the hero at the edge of the fire, lit from below
  local hx, hy = 150, 250 + math.floor(math.sin(self.t * 2) * 1.5 + 0.5)
  love.graphics.setColor(0.88, 0.48, 0.18, 0.18 + 0.05 * math.sin(self.t * 7)); love.graphics.ellipse("fill", hx, hy + 22, 26, 6)
  love.graphics.setColor(1, 1, 1, 1)
  sprites.draw("player", hx, hy)
  self:drawButtons()
  -- footer
  love.graphics.setFont(Game.fonts.small)
  colors.set("G", 0.6); love.graphics.print(VERSION, 8, 348)
  love.graphics.setColor(1, 1, 1, 1)
  chip_counter.draw(632, 340, Game.save.chips)
end

return menu
