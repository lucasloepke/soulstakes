-- Level select, before a run once a second circle is open. One card per circle, built from data/circles.lua: an open
-- one shows its number and name, the boss relic you can win there (lit once you hold it) and your wins beside a
-- trophy; a locked one is all "???". The boss stays a surprise. Defaults to the last circle picked; remembered.
local scene = require("src.core.scene")
local bus = require("src.audio.bus")
local circles = require("src.game.circles")
local sprites = require("src.gfx.sprites")
local button = require("src.ui.button")
local backdrop = require("src.ui.backdrop")
local colors = require("src.ui.colors")
local grace = require("src.ui.grace")

local pick = {}
local PH, GAP, PY = 212, 14, 58
local function count() return circles.count() end     -- every circle gets a card
local function open() return circles.open(Game.save) end -- the ones you can pick
local function cardW(n) return math.min(168, math.floor((620 - (n - 1) * GAP) / n)) end -- more circles, narrower cards
local function cardX(i, n) local w = cardW(n); return 320 - (n * w + (n - 1) * GAP) / 2 + (i - 1) * (w + GAP) end

-- What a card shows for circle i (pure). A locked circle shows only its number.
function pick.card(save, i)
  if i > circles.open(save) then
    return { locked = true, label = "CIRCLE " .. i, name = "???", relicName = "???" }
  end
  local c = circles.get(i)
  return { locked = false, label = "CIRCLE " .. i, name = c.name, relicIcon = c.relic.icon, relicName = c.relic.name,
    held = circles.has(save, c.relic.id), wins = save.circle.wins[i] or 0 }
end

function pick.cards(save)
  local out = {}
  for i = 1, circles.count() do out[i] = pick.card(save, i) end
  return out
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
  local j = math.max(1, math.min(open(), self.sel + dir))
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
    if x >= cx and x <= cx + cardW(n) and y >= PY and y <= PY + PH then return i end
  end
end
function pick:mousemoved(x, y)
  local i = at(x, y)
  if i and i <= open() and i ~= self.sel then self.sel = i; bus.play("ui_hover") end
end
function pick:mousepressed(x, y, b)
  if b ~= 1 or not self.grace:ready() then return end
  local i = at(x, y)
  if i and i > open() then bus.play("ui_disabled")
  elseif i then self.sel = i; self:choose() end
end

function pick:draw()
  backdrop.draw(self.t)
  love.graphics.setFont(Game.fonts.big)
  colors.set("k"); love.graphics.printf("LEVEL SELECT", 1, 17, 640, "center")
  colors.set("y"); love.graphics.printf("LEVEL SELECT", 0, 16, 640, "center")
  local n, s = count(), Game.save
  local PW = cardW(n)
  for i, card in ipairs(pick.cards(s)) do
    local x = cardX(i, n)
    local sel = i == self.sel and not card.locked
    local y = PY + (sel and -4 or 0)
    if sel then
      colors.set("o", 0.18 + 0.1 * math.sin(self.t * 6)); love.graphics.rectangle("fill", x - 3, y - 3, PW + 6, PH + 6, 6, 6)
    end
    local v = card.locked and 0.45 or (sel and 1 or 0.7)
    button.panel(x, y, PW, PH, 1, v)
    love.graphics.setFont(Game.fonts.small)
    colors.set("G", card.locked and 0.6 or 1); love.graphics.printf(card.label, x, y + 14, PW, "center")
    love.graphics.setFont(Game.fonts.normal)
    colors.set(card.locked and "g" or (sel and "y" or "w")); love.graphics.printf(card.name, x, y + 28, PW, "center")
    local rx, ry = x + PW / 2, y + 96
    love.graphics.setFont(Game.fonts.small)
    if card.locked then -- nothing to see yet
      love.graphics.setFont(Game.fonts.big)
      colors.set("g", 0.5); love.graphics.printf("?", x, ry - 14, PW, "center")
      love.graphics.setFont(Game.fonts.small)
      colors.set("g", 0.6); love.graphics.printf(card.relicName, x + 10, y + 132, PW - 20, "center")
    else
      -- the relic: lit (and glowing when picked) once held, a shadow until then
      if card.held then
        local glow = (sel and 0.05 or 0.025) * (1 + 0.3 * math.sin(self.t * 3))
        for r = 34, 10, -6 do colors.set("y", glow); love.graphics.circle("fill", rx, ry, r) end -- a soft glow
        love.graphics.setColor(v, v, v, 1)
      else
        love.graphics.setColor(0.16, 0.12, 0.14, 1)
      end
      sprites.draw(card.relicIcon, rx, ry, { sx = 3 })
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
  end
  love.graphics.setFont(Game.fonts.small)
  colors.set("G"); love.graphics.printf("LEFT / RIGHT TO CHOOSE    ENTER OR CLICK TO DESCEND    ESC TO GO BACK", 0, 318, 640, "center")
  love.graphics.setColor(1, 1, 1, 1)
end

return pick
