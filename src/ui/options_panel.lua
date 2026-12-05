-- The options rows (music, sound, fullscreen, aim style, back), shared by the Options scene and the pause menu.
-- Left/right changes a row; saved on every change. Pure except draw() and the fullscreen/audio side effects.
local bus = require("src.audio.bus")
local colors = require("src.ui.colors")
local aim = require("src.game.aim")

local panel = {}
panel.__index = panel

panel.ROWS = { "music", "sfx", "fullscreen", "aim", "back" }
local LABELS = { music = "Music", sfx = "Sound effects", fullscreen = "Fullscreen", aim = "Aim style (R)", story = "Replay the story",
  back = "Back" }
panel.LABELS = LABELS
local X, Y, W, H = 170, 110, 300, 30
panel.BAR_X = X + 150 -- volume bar: 10 cells of 10 px

function panel.stepVolume(v, dir) return math.max(0, math.min(1, math.floor((v + 0.1 * dir) * 10 + 0.5) / 10)) end

-- Mouse x on a volume row: left half of the bar steps down, right half up, elsewhere only selects.
function panel.clickStep(x)
  if x < panel.BAR_X or x > panel.BAR_X + 100 then return nil end
  return x < panel.BAR_X + 50 and -1 or 1
end

-- opts.onBack(): called on Esc or Back. opts.y: top of the first row (default 110).
-- opts.rows / opts.actions: a screen's own rows (e.g. the main Options' "story"), each confirmed by actions[key]().
function panel.new(opts)
  return setmetatable({ row = 1, t = 0, onBack = opts.onBack, y = opts.y or Y, rows = opts.rows or panel.ROWS,
    actions = opts.actions or {} }, panel)
end

local function applyAudio()
  Game.saveNow()
  require("src.audio.audio").applySettings(Game.save.settings)
end

function panel:update(dt) self.t = self.t + dt end

function panel:change(dir)
  local s, key = Game.save.settings, self.rows[self.row]
  if key == "music" or key == "sfx" then
    s[key] = panel.stepVolume(s[key], dir); applyAudio(); bus.play("ui_press")
  elseif key == "fullscreen" then
    love.window.setFullscreen(not love.window.getFullscreen())
    s.fullscreen = love.window.getFullscreen(); applyAudio(); bus.play("ui_press")
  elseif key == "aim" then
    s.aim = aim.cycle(s.aim, dir); Game.saveNow(); bus.play("ui_press")
  end
end

function panel:action(a)
  local n = #self.rows
  if a == "aim" then -- R cycles the aim style from any row
    local s = Game.save.settings
    s.aim = aim.cycle(s.aim, 1); Game.saveNow(); bus.play("ui_press")
  elseif a == "back" then bus.play("ui_back"); self.onBack()
  elseif a == "up" then self.row = (self.row - 2) % n + 1; bus.play("ui_hover")
  elseif a == "down" then self.row = self.row % n + 1; bus.play("ui_hover")
  elseif a == "left" then self:change(-1)
  elseif a == "right" then self:change(1)
  elseif a == "confirm" then
    local key = self.rows[self.row]
    if key == "back" then bus.play("ui_back"); self.onBack()
    elseif self.actions[key] then bus.play("ui_press"); self.actions[key]()
    elseif key == "fullscreen" or key == "aim" then self:change(1)
    else bus.play("ui_disabled") end -- volumes change with left / right
  end
end

function panel:rowAt(x, y)
  if x < X or x > X + W then return nil end
  local i = math.floor((y - self.y) / H) + 1
  if i >= 1 and i <= #self.rows then return i end
end

function panel:mousemoved(x, y) local i = self:rowAt(x, y); if i and i ~= self.row then self.row = i; bus.play("ui_hover") end end
function panel:mousepressed(x, y, b)
  if b ~= 1 then return end
  local i = self:rowAt(x, y); if not i then return end
  self.row = i
  local key = self.rows[i]
  if key == "back" or self.actions[key] then self:action("confirm")
  elseif key == "fullscreen" or key == "aim" then self:change(1)
  else
    local dir = panel.clickStep(x)
    if dir then self:change(dir) end
  end
end

function panel:draw()
  love.graphics.setFont(Game.fonts.normal)
  local s = Game.save.settings
  for i, key in ipairs(self.rows) do
    local y, sel = self.y + (i - 1) * H, i == self.row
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
    elseif key == "aim" then
      colors.set("w"); love.graphics.print(aim.LABELS[s.aim] or s.aim, X + 150, y + 5)
    end
  end
  love.graphics.setFont(Game.fonts.small)
  local foot = self.y + #self.rows * H + 12
  if self.rows[self.row] == "aim" then -- what the selected aim style does
    colors.set("w"); love.graphics.printf(aim.HINTS[s.aim] or "", 0, foot, 640, "center")
    foot = foot + 14
  end
  colors.set("G"); love.graphics.printf("LEFT / RIGHT to change   M to mute" .. (s.muted and "  (MUTED)" or ""), 0, foot, 640, "center")
  love.graphics.setColor(1, 1, 1, 1)
end

return panel
