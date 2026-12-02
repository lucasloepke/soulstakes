-- Options: music and sound volume, fullscreen, auto-aim. Left/right changes a row; saved on every change.
local scene = require("src.core.scene")
local bus = require("src.audio.bus")
local colors = require("src.ui.colors")
local backdrop = require("src.ui.backdrop")

local options = {}

function options.stepVolume(v, dir) return math.max(0, math.min(1, math.floor((v + 0.1 * dir) * 10 + 0.5) / 10)) end

local ROWS = { "music", "sfx", "fullscreen", "autoAim", "back" }
local LABELS = { music = "Music", sfx = "Sound effects", fullscreen = "Fullscreen", autoAim = "Auto-aim", back = "Back" }
local X, Y, W, H = 170, 110, 300, 30
options.BAR_X = X + 150 -- volume bar: 10 cells of 10 px

-- Mouse x on a volume row: left half of the bar steps down, right half up, elsewhere only selects.
function options.clickStep(x)
  if x < options.BAR_X or x > options.BAR_X + 100 then return nil end
  return x < options.BAR_X + 50 and -1 or 1
end

local function apply()
  Game.saveNow()
  require("src.audio.audio").applySettings(Game.save.settings)
end

function options:enter() self.t, self.row = 0, 1; bus.music("menu") end
function options:update(dt) self.t = self.t + dt end

function options:change(dir)
  local s, key = Game.save.settings, ROWS[self.row]
  if key == "music" or key == "sfx" then
    s[key] = options.stepVolume(s[key], dir); apply(); bus.play("ui_press")
  elseif key == "fullscreen" then
    love.window.setFullscreen(not love.window.getFullscreen())
    s.fullscreen = love.window.getFullscreen(); apply(); bus.play("ui_press")
  elseif key == "autoAim" then
    s.autoAim = not s.autoAim; Game.saveNow(); bus.play("ui_press")
  end
end

function options:action(a)
  if a == "back" then bus.play("ui_back"); scene.switch("menu")
  elseif a == "up" then self.row = (self.row - 2) % #ROWS + 1; bus.play("ui_hover")
  elseif a == "down" then self.row = self.row % #ROWS + 1; bus.play("ui_hover")
  elseif a == "left" then self:change(-1)
  elseif a == "right" then self:change(1)
  elseif a == "confirm" then
    local key = ROWS[self.row]
    if key == "back" then bus.play("ui_back"); scene.switch("menu")
    elseif key == "fullscreen" or key == "autoAim" then self:change(1)
    else bus.play("ui_disabled") end -- volumes change with left / right
  end
end

local function rowAt(x, y)
  if x < X or x > X + W then return nil end
  local i = math.floor((y - Y) / H) + 1
  if i >= 1 and i <= #ROWS then return i end
end

function options:mousemoved(x, y) local i = rowAt(x, y); if i and i ~= self.row then self.row = i; bus.play("ui_hover") end end
function options:mousepressed(x, y, b)
  if b ~= 1 then return end
  local i = rowAt(x, y); if not i then return end
  self.row = i
  local key = ROWS[i]
  if key == "back" then self:action("confirm")
  elseif key == "fullscreen" or key == "autoAim" then self:change(1)
  else
    local dir = options.clickStep(x)
    if dir then self:change(dir) end
  end
end

function options:draw()
  backdrop.draw(self.t)
  love.graphics.setFont(Game.fonts.big)
  colors.set("y"); love.graphics.printf("OPTIONS", 0, 50, 640, "center")
  love.graphics.setFont(Game.fonts.normal)
  local s = Game.save.settings
  for i, key in ipairs(ROWS) do
    local y, sel = Y + (i - 1) * H, i == self.row
    require("src.ui.button").draw(X, y, W, sel and "hot" or "normal")
    love.graphics.setFont(Game.fonts.normal)
    colors.set(sel and "y" or "w"); love.graphics.print(LABELS[key], X + 12, y + 5)
    if key == "music" or key == "sfx" then
      for n = 1, 10 do
        colors.set(n <= math.floor(s[key] * 10 + 0.5) and (s.muted and "g" or "y") or "k")
        love.graphics.rectangle("fill", X + 150 + (n - 1) * 10, y + 7, 8, 10)
      end
      colors.set("w"); love.graphics.print(math.floor(s[key] * 100 + 0.5) .. "%", X + 254, y + 5)
    elseif key == "fullscreen" then
      colors.set("w"); love.graphics.print(s.fullscreen and "On" or "Off", X + 150, y + 5)
    elseif key == "autoAim" then
      colors.set("w"); love.graphics.print(s.autoAim and "On" or "Off", X + 150, y + 5)
      love.graphics.setFont(Game.fonts.small)
      colors.set("G"); love.graphics.print(s.autoAim and "nearest enemy" or "where you move", X + 190, y + 7)
    end
  end
  love.graphics.setFont(Game.fonts.small)
  colors.set("G"); love.graphics.printf("LEFT / RIGHT to change   M to mute" .. (s.muted and "  (MUTED)" or ""), 0, 272, 640, "center")
  love.graphics.setColor(1, 1, 1, 1)
end

return options
