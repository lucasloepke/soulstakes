-- Launch intro: SOULSTAKES slams down letter by letter, hellfire rises, the devil looks up. Any key skips.
local scene = require("src.core.scene")
local bus = require("src.audio.bus")
local juice = require("src.ui.juice")
local colors = require("src.ui.colors")

local intro = {}
local WORD = "SOULSTAKES"
local FALL = 0.22        -- seconds a letter takes to fall
local TITLE_Y = 130
local SKIP_AFTER = 0.2

intro.timeline = { { at = 0, sound = "intro_rumble" } }
for i = 1, #WORD do
  intro.timeline[#intro.timeline + 1] = { at = 0.4 + (i - 1) * 0.18, letter = WORD:sub(i, i), index = i }
end
for _, e in ipairs({
  { at = 2.45, fire = true, sound = "intro_roar" },
  { at = 2.55, sound = "intro_sting" },
  { at = 3.2, eyes = true },
  { at = 3.9, fade = true },
  { at = 4.4, done = true },
}) do intro.timeline[#intro.timeline + 1] = e end

function intro:enter()
  self.t, self.fired, self.left = 0, {}, false
  self.landed, self.dust = {}, {}
  self.fireAt, self.eyesAt, self.fadeAt = nil, nil, nil
end

function intro:finish()
  if self.left then return end
  self.left = true
  scene.switch("menu")
end

function intro:update(dt)
  if self.left then return end
  self.t = self.t + dt
  for i, e in ipairs(intro.timeline) do
    if not self.fired[i] and self.t >= e.at then
      self.fired[i] = true
      if e.sound then bus.play(e.sound) end
      if e.fire then self.fireAt = e.at end
      if e.eyes then self.eyesAt = e.at end
      if e.fade then self.fadeAt = e.at end
      if e.done then self:finish() return end
    end
    if e.letter and not self.landed[e.index] and self.t >= e.at + FALL then
      self.landed[e.index] = self.t
      bus.play("intro_crunch", { pitch = 0.85 + math.random() * 0.3 })
      juice.shake(2, 0.12)
      for k = 1, 8 do
        self.dust[#self.dust + 1] = { index = e.index, x = (math.random() - 0.5) * 20, y = 0,
          vx = (math.random() - 0.5) * 80, vy = -math.random() * 50, life = 0.5 }
      end
    end
  end
  for i = #self.dust, 1, -1 do
    local d = self.dust[i]
    d.x, d.y, d.vy, d.life = d.x + d.vx * dt, d.y + d.vy * dt, d.vy + 160 * dt, d.life - dt
    if d.life <= 0 then table.remove(self.dust, i) end
  end
end

local function skip(self) if self.t >= SKIP_AFTER then self:finish() end end
function intro:keypressed() skip(self) end
function intro:gamepadpressed() skip(self) end
function intro:mousepressed() skip(self) end

local function letterX(font, i)
  local total = font:getWidth(WORD) + (#WORD - 1) * 4
  return 320 - total / 2 + font:getWidth(WORD:sub(1, i - 1)) + (i - 1) * 4
end

local function drawFire(self)
  local k = math.min(1, (self.t - self.fireAt) / 0.6)
  local t = self.t
  local shades = { "r", "R", "o", "y" }
  for layer = 1, 4 do
    for x = 0, 640, 4 do
      local h = (70 + 40 * math.sin(x * 0.05 + t * 3 + layer) + 25 * math.sin(x * 0.13 - t * 5.3 + layer * 2)) * k
      h = h * (1.15 - layer * 0.22)
      if h > 0 then
        colors.set(shades[layer], 0.9)
        love.graphics.rectangle("fill", x, 360 - h, 4, h)
      end
    end
  end
  colors.set("o", 0.12 * k); love.graphics.rectangle("fill", 0, 0, 640, 360) -- glow
end

function intro:draw()
  colors.set("k"); love.graphics.rectangle("fill", 0, 0, 640, 360)
  if self.fireAt then drawFire(self) end
  if self.eyesAt then
    local a = math.max(0, 1 - (self.t - self.eyesAt) / 0.7)
    a = math.max(a, 0.25)
    colors.set("R", 0.25 * a); love.graphics.circle("fill", 320, 62, 30)
    colors.set("y", a)
    love.graphics.rectangle("fill", 306, 58, 8, 3); love.graphics.rectangle("fill", 326, 58, 8, 3)
  end
  local font = Game.fonts.huge or Game.fonts.big
  love.graphics.setFont(font)
  for i = 1, #WORD do
    local e = intro.timeline[i + 1]
    local fallT = self.t - e.at
    if fallT >= 0 then
      local p = math.min(1, fallT / FALL)
      local y = -60 + (TITLE_Y + 60) * p * p -- ease in: accelerate into the ground
      local squash = 1
      if self.landed[i] then squash = 1 + 0.25 * math.max(0, 1 - (self.t - self.landed[i]) / 0.12) end
      local x = letterX(font, i)
      local ch = WORD:sub(i, i)
      local w = font:getWidth(ch)
      colors.set("k"); love.graphics.print(ch, x + 3, y + 3, 0, squash, 2 - squash, 0, 0)
      colors.set(self.landed[i] and "y" or "w"); love.graphics.print(ch, x + w / 2, y + font:getHeight(), 0, squash, 2 - squash, w / 2, font:getHeight())
    end
  end
  for _, d in ipairs(self.dust) do
    colors.set("G", d.life * 1.6)
    local x = letterX(font, d.index) + font:getWidth(WORD:sub(d.index, d.index)) / 2
    love.graphics.rectangle("fill", math.floor(x + d.x), math.floor(TITLE_Y + font:getHeight() + d.y), 2, 2)
  end
  if self.t > 2.6 then
    love.graphics.setFont(Game.fonts.normal)
    colors.set("G", math.min(1, (self.t - 2.6) * 2)); love.graphics.printf("The house always wins. So cheat.", 0, TITLE_Y + 70, 640, "center")
  end
  if self.fadeAt then colors.set("k", math.min(1, (self.t - self.fadeAt) / 0.5)); love.graphics.rectangle("fill", 0, 0, 640, 360) end
  love.graphics.setColor(1, 1, 1, 1)
end

return intro
