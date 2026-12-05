-- Story panels: a picture made of sprites, a title, and a line of text, one panel at a time. Used for the
-- opening (data/story.lua) and each circle's intro. Enter or click: the next panel; Esc: skip them all.
-- enter({ list = { { title?, text, art? } }, next = scene, nextParams?, onDone? }): onDone runs once, at the end.
local scene = require("src.core.scene")
local bus = require("src.audio.bus")
local colors = require("src.ui.colors")
local grace = require("src.ui.grace")

local panels = {}
local BOX = { x = 140, y = 40, w = 360, h = 170 } -- the picture

function panels:enter(p)
  self.list, self.next, self.nextParams, self.onDone = p.list or {}, p.next or "menu", p.nextParams, p.onDone
  self.i, self.t, self.done = 1, 0, false
  self.grace = grace.new(0.35)
  if #self.list == 0 then self:finish() end
end

function panels:update(dt) self.t = self.t + dt; self.grace:update(dt) end

function panels:finish()
  if self.done then return end
  self.done = true
  if self.onDone then self.onDone() end
  if Game and Game.saveNow then Game.saveNow() end
  scene.switch(self.next, self.nextParams)
end

function panels:advance()
  if self.done or not self.grace:ready() then return end
  if self.i >= #self.list then bus.play("ui_press"); self:finish() return end
  self.i, self.t = self.i + 1, 0
  self.grace = grace.new(0.2)
  bus.play("ui_hover")
end

function panels:action(a)
  if a == "back" then if not self.done then bus.play("ui_back"); self:finish() end
  elseif a == "confirm" then self:advance() end
end
function panels:mousepressed(_, _, b) if b == 1 then self:advance() end end

function panels:draw()
  local p = self.list[self.i]
  if not p then return end
  local fade = math.min(1, self.t / 0.4)
  love.graphics.clear(0.04, 0.02, 0.03)
  -- the picture: a dark frame lit from the middle, the sprites over it
  colors.set("k"); love.graphics.rectangle("fill", BOX.x, BOX.y, BOX.w, BOX.h)
  local sprites = require("src.gfx.sprites")
  love.graphics.setScissor(BOX.x, BOX.y, BOX.w, BOX.h)
  colors.set("o", 0.10 * fade); love.graphics.circle("fill", BOX.x + BOX.w / 2, BOX.y + BOX.h / 2, 96)
  local cx, cy = BOX.x + BOX.w / 2, BOX.y + BOX.h / 2
  for _, a in ipairs(p.art or {}) do
    love.graphics.setColor(1, 1, 1, 1)
    sprites.draw(a.id, cx + a.x, cy + a.y, { sx = a.s or 1, alpha = (a.alpha or 1) * fade })
  end
  love.graphics.setScissor()
  colors.set("o", 0.6); love.graphics.setLineWidth(2); love.graphics.rectangle("line", BOX.x, BOX.y, BOX.w, BOX.h)
  local y = BOX.y + BOX.h + 14
  if p.title then
    love.graphics.setFont(Game.fonts.big)
    colors.set("y", fade); love.graphics.printf(p.title, 0, y, 640, "center")
    y = y + 34
  end
  love.graphics.setFont(Game.fonts.normal)
  colors.set("w", fade); love.graphics.printf(p.text, 100, y, 440, "center")
  -- where you are, and how to go on
  if #self.list > 1 then
    for k = 1, #self.list do
      colors.set(k == self.i and "y" or "g")
      love.graphics.rectangle("fill", 320 - #self.list * 6 + (k - 1) * 12 + 2, 326, 8, 3)
    end
  end
  love.graphics.setFont(Game.fonts.small)
  colors.set("G"); love.graphics.printf("ENTER OR CLICK TO GO ON    ESC TO SKIP", 0, 338, 640, "center")
  love.graphics.setColor(1, 1, 1, 1)
end

return panels
