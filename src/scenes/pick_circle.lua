-- Before a run, once a second circle is open: which circle to descend to tonight. One card per open circle with
-- its name, sin, boss, wins, and its boss relic (lit once won). Defaults to the last circle picked; remembered.
local scene = require("src.core.scene")
local bus = require("src.audio.bus")
local circles = require("src.game.circles")
local bosses = require("data.boss")
local enemies = require("data.enemies")
local sprites = require("src.gfx.sprites")
local button = require("src.ui.button")
local backdrop = require("src.ui.backdrop")
local colors = require("src.ui.colors")
local grace = require("src.ui.grace")

local pick = {}
local PW, PH, GAP, PY = 168, 212, 14, 58
local function count() return circles.open(Game.save) end
local function cardX(i, n) return 320 - (n * PW + (n - 1) * GAP) / 2 + (i - 1) * (PW + GAP) end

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
  colors.set("y"); love.graphics.printf("HOW DEEP TONIGHT?", 0, 16, 640, "center")
  local n, s = count(), Game.save
  for i = 1, n do
    local c, x = circles.get(i), cardX(i, n)
    local sel = i == self.sel
    local lift = sel and -4 or 0
    local y = PY + lift
    if sel then
      colors.set("o", 0.18 + 0.1 * math.sin(self.t * 6)); love.graphics.rectangle("fill", x - 3, y - 3, PW + 6, PH + 6, 6, 6)
    end
    local v = sel and 1 or 0.7
    love.graphics.setColor(v, v, v, 1)
    button.panel(x, y, PW, PH, 1, v)
    love.graphics.setFont(Game.fonts.small)
    colors.set("G"); love.graphics.printf("CIRCLE " .. i .. " - " .. c.sin, x, y + 10, PW, "center")
    love.graphics.setFont(Game.fonts.normal)
    colors.set(sel and "y" or "w"); love.graphics.printf(c.name, x, y + 24, PW, "center")
    love.graphics.setColor(v, v, v, 1)
    sprites.draw(enemies.kinds[c.boss].sprite, x + PW / 2, y + 86, { sx = 0.75 })
    love.graphics.setFont(Game.fonts.small)
    colors.set("R"); love.graphics.printf(bosses[c.boss].name, x, y + 124, PW, "center")
    local wins = s.circle.wins[i] or 0
    colors.set(wins > 0 and "y" or "g")
    love.graphics.printf(wins == 0 and "Not yet beaten" or ("Beaten " .. wins .. (wins == 1 and " time" or " times")), x, y + 140, PW, "center")
    -- the boss relic: lit once won, a shadow until then
    local held = circles.has(s, c.relic.id)
    love.graphics.setColor(held and 1 or 0.25, held and 1 or 0.2, held and 1 or 0.25, 1)
    sprites.draw(c.relic.icon, x + PW / 2, y + 168, { sx = 1 })
    colors.set(held and "w" or "g")
    love.graphics.printf(held and c.relic.name or "Relic: beat the boss", x + 6, y + 184, PW - 12, "center")
  end
  love.graphics.setFont(Game.fonts.small)
  colors.set("G"); love.graphics.printf("LEFT / RIGHT TO CHOOSE    ENTER OR CLICK TO DESCEND    ESC TO GO BACK", 0, 318, 640, "center")
  love.graphics.setColor(1, 1, 1, 1)
end

return pick
