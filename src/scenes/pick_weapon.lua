-- Before a run: choose the starting weapon from the ones you've won. Locked weapons show as "?".
-- Opened from Start Run only when more than one weapon is unlocked (src/game/circles.lua: the way into a run).
local scene = require("src.core.scene")
local bus = require("src.audio.bus")
local weapons = require("data.weapons")
local sprites = require("src.gfx.sprites")
local button = require("src.ui.button")
local backdrop = require("src.ui.backdrop")
local colors = require("src.ui.colors")
local grace = require("src.ui.grace")

local pick = {}
local PW, PH, GAP, PY = 134, 176, 12, 66
local function panelX(i) return 320 - (4 * PW + 3 * GAP) / 2 + (i - 1) * (PW + GAP) end

-- Index in weapons.order of the next unlocked weapon from i in direction dir (wraps).
function pick.step(save, i, dir)
  local n = #weapons.order
  for k = 1, n do
    local j = (i - 1 + dir * k) % n + 1
    if save.unlocked[weapons.order[j]] then return j end
  end
  return i
end

function pick.unlockedCount(save)
  local c = 0
  for _, id in ipairs(weapons.order) do if save.unlocked[id] then c = c + 1 end end
  return c
end

function pick:enter()
  self.t = 0
  self.grace = grace.new(0.3)
  self.sel = 1
  for i, id in ipairs(weapons.order) do if id == Game.save.startWeapon and Game.save.unlocked[id] then self.sel = i end end
end

function pick:update(dt) self.t = self.t + dt; self.grace:update(dt) end

function pick:choose()
  Game.save.startWeapon = weapons.order[self.sel]
  Game.saveNow()
  bus.play("ui_press")
  scene.switch(require("src.game.circles").afterWeapon(Game.save))
end

function pick:action(a)
  if a == "back" then bus.play("ui_back"); scene.switch("menu") return end
  if not self.grace:ready() then return end
  if a == "left" or a == "up" then local j = pick.step(Game.save, self.sel, -1); if j ~= self.sel then self.sel = j; bus.play("ui_hover") end
  elseif a == "right" or a == "down" then local j = pick.step(Game.save, self.sel, 1); if j ~= self.sel then self.sel = j; bus.play("ui_hover") end
  elseif a == "confirm" then self:choose() end
end

local function at(x, y)
  for i = 1, #weapons.order do
    local px = panelX(i)
    if x >= px and x <= px + PW and y >= PY and y <= PY + PH then return i end
  end
end
function pick:mousemoved(x, y)
  local i = at(x, y)
  if i and i ~= self.sel and Game.save.unlocked[weapons.order[i]] then self.sel = i; bus.play("ui_hover") end
end
function pick:mousepressed(x, y, b)
  if b ~= 1 or not self.grace:ready() then return end
  local i = at(x, y)
  if i and Game.save.unlocked[weapons.order[i]] then self.sel = i; self:choose() end
end

function pick:draw()
  backdrop.draw(self.t)
  love.graphics.setFont(Game.fonts.big)
  colors.set("y"); love.graphics.printf("CHOOSE YOUR WEAPON", 0, 20, 640, "center")
  for i, id in ipairs(weapons.order) do
    local w, x = weapons[id], panelX(i)
    local open, sel = Game.save.unlocked[id], i == self.sel
    local lift = sel and -4 or 0
    if sel then -- a warm glow behind the chosen panel
      colors.set("o", 0.18 + 0.1 * math.sin(self.t * 6)); love.graphics.rectangle("fill", x - 3, PY + lift - 3, PW + 6, PH + 6, 6, 6)
    end
    local v = sel and 1 or (open and 0.7 or 0.45)
    love.graphics.setColor(v, v, v, 1)
    button.panel(x, PY + lift, PW, PH, 1, v)
    love.graphics.setColor(v, v, v, 1)
    sprites.draw("ui_ring", x + PW / 2, PY + 40 + lift)
    if open then
      love.graphics.setColor(1, 1, 1, 1)
      sprites.draw(w.icon, x + PW / 2, PY + 40 + lift, { sx = 2 })
      love.graphics.setFont(Game.fonts.normal)
      colors.set(sel and "y" or "w"); love.graphics.printf(w.name, x, PY + 78 + lift, PW, "center")
      love.graphics.setFont(Game.fonts.small)
      colors.set("G"); love.graphics.printf(w.desc, x + 14, PY + 100 + lift, PW - 28, "center")
      colors.set("o"); love.graphics.printf("Starts at Lv " .. (Game.save.startLevels[id] or 1), x, PY + PH - 26 + lift, PW, "center")
    else
      love.graphics.setFont(Game.fonts.big)
      colors.set("g"); love.graphics.printf("?", x, PY + 27, PW, "center")
      love.graphics.setFont(Game.fonts.small)
      colors.set("g"); love.graphics.printf("Win it at the slots", x, PY + PH - 26, PW, "center")
    end
  end
  love.graphics.setFont(Game.fonts.small)
  colors.set("G"); love.graphics.printf("LEFT / RIGHT TO CHOOSE    ENTER OR CLICK TO START    ESC TO GO BACK", 0, 318, 640, "center")
  love.graphics.setColor(1, 1, 1, 1)
end

return pick
