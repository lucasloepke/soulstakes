-- Level select, before a run once a second circle is open. One card per open circle: its number and name, the boss
-- relic you can win there (lit with a check once you hold it) and your wins beside a trophy. The boss stays a
-- surprise. Defaults to the last circle picked; remembered.
local scene = require("src.core.scene")
local bus = require("src.audio.bus")
local circles = require("src.game.circles")
local sprites = require("src.gfx.sprites")
local button = require("src.ui.button")
local backdrop = require("src.ui.backdrop")
local colors = require("src.ui.colors")
local grace = require("src.ui.grace")

local pick = {}
local PW, PH, GAP, PY = 168, 212, 14, 58
local function count() return circles.open(Game.save) end
local function cardX(i, n) return 320 - (n * PW + (n - 1) * GAP) / 2 + (i - 1) * (PW + GAP) end

-- What a card shows for circle i (pure).
function pick.card(save, i)
  local c = circles.get(i)
  return { label = "CIRCLE " .. i, name = c.name, relicIcon = c.relic.icon, relicName = c.relic.name,
    held = circles.has(save, c.relic.id), wins = save.circle.wins[i] or 0 }
end

function pick:enter()
  self.t = 0
  self.grace = grace.new(0.3)
  self.sel = circles.current(Game.save)
end

function pick:update(dt) self.t = self.t + dt; self.grace:update(dt) end

function pick:choose()
  circles.choose(Game.save, self.sel)
  Game.saveNow()
  bus.play("ui_press")
  scene.switch(circles.afterCircle(Game.save))
end

function pick:move(dir)
  local j = math.max(1, math.min(count(), self.sel + dir))
  if j ~= self.sel then self.sel = j; bus.play("ui_hover") end
end

function pick:action(a)
  if a == "back" then bus.play("ui_back"); scene.switch("menu") return end
  if not self.grace:ready() then return end
  if a == "left" or a == "up" then self:move(-1)
  elseif a == "right" or a == "down" then self:move(1)
  elseif a == "confirm" then self:choose() end
end

local function at(x, y)
  local n = count()
  for i = 1, n do
    local cx = cardX(i, n)
    if x >= cx and x <= cx + PW and y >= PY and y <= PY + PH then return i end
  end
end
function pick:mousemoved(x, y)
  local i = at(x, y)
  if i and i ~= self.sel then self.sel = i; bus.play("ui_hover") end
end
function pick:mousepressed(x, y, b)
  if b ~= 1 or not self.grace:ready() then return end
  local i = at(x, y)
  if i then self.sel = i; self:choose() end
end

function pick:draw()
  backdrop.draw(self.t)
  love.graphics.setFont(Game.fonts.big)
  colors.set("k"); love.graphics.printf("LEVEL SELECT", 1, 17, 640, "center")
  colors.set("y"); love.graphics.printf("LEVEL SELECT", 0, 16, 640, "center")
  local n, s = count(), Game.save
  for i = 1, n do
    local card, x = pick.card(s, i), cardX(i, n)
    local sel = i == self.sel
    local y = PY + (sel and -4 or 0)
    if sel then
      colors.set("o", 0.18 + 0.1 * math.sin(self.t * 6)); love.graphics.rectangle("fill", x - 3, y - 3, PW + 6, PH + 6, 6, 6)
    end
    local v = sel and 1 or 0.7
    button.panel(x, y, PW, PH, 1, v)
    love.graphics.setFont(Game.fonts.small)
    colors.set("G"); love.graphics.printf(card.label, x, y + 14, PW, "center")
    love.graphics.setFont(Game.fonts.normal)
    colors.set(sel and "y" or "w"); love.graphics.printf(card.name, x, y + 28, PW, "center")
    -- the relic: lit (and glowing when picked) once held, a shadow until then
    local rx, ry = x + PW / 2, y + 96
    if card.held then
      local glow = (sel and 0.05 or 0.025) * (1 + 0.3 * math.sin(self.t * 3))
      for r = 34, 10, -6 do colors.set("y", glow); love.graphics.circle("fill", rx, ry, r) end -- a soft glow
      love.graphics.setColor(v, v, v, 1)
    else
      love.graphics.setColor(0.16, 0.12, 0.14, 1)
    end
    sprites.draw(card.relicIcon, rx, ry, { sx = 3 })
    love.graphics.setFont(Game.fonts.small)
    colors.set(card.held and "w" or "g"); love.graphics.printf(card.relicName, x + 10, y + 132, PW - 20, "center")
    if card.held then colors.set("V"); love.graphics.printf("OBTAINED", x, y + 147, PW, "center")
    else colors.set("g", 0.8); love.graphics.printf("NOT YET", x, y + 147, PW, "center") end
    -- wins: a trophy and a count
    local won = card.wins > 0
    love.graphics.setColor(won and v or 0.35, won and v or 0.3, won and v or 0.3, 1)
    sprites.draw("trophy", x + PW / 2 - 14, y + PH - 34, { sx = 1.5 })
    love.graphics.setFont(Game.fonts.normal)
    colors.set(won and "y" or "g"); love.graphics.print("x " .. card.wins, x + PW / 2 + 2, y + PH - 42)
  end
  love.graphics.setFont(Game.fonts.small)
  colors.set("G"); love.graphics.printf("LEFT / RIGHT TO CHOOSE    ENTER OR CLICK TO DESCEND    ESC TO GO BACK", 0, 318, 640, "center")
  love.graphics.setColor(1, 1, 1, 1)
end

return pick
