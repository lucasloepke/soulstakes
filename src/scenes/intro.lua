-- Title screen: SOULSTAKES slams down letter by letter, hellfire rises, the devil's face looms out of the
-- dark and opens its eyes, then it waits for the player: "PRESS ANY BUTTON". It never advances on its own.
local scene = require("src.core.scene")
local bus = require("src.audio.bus")
local juice = require("src.ui.juice")
local colors = require("src.ui.colors")
local hellfire = require("src.fx.hellfire")

local intro = {}
local WORD = "SOULSTAKES"
local FALL = 0.22         -- seconds a letter takes to fall
local TITLE_Y = 150
local SKIP_AFTER = 0.2
local LEAVE_FADE = 0.35
local PROMPT_FADE = 1.5
intro.DEVIL_X, intro.DEVIL_Y, intro.DEVIL_SCALE = 320, 74, 2

intro.timeline = { { at = 0, sound = "intro_rumble" } }
for i = 1, #WORD do
  intro.timeline[#intro.timeline + 1] = { at = 0.4 + (i - 1) * 0.18, letter = WORD:sub(i, i), index = i }
end
for _, e in ipairs({
  { at = 2.45, fire = true, sound = "intro_roar" },
  { at = 2.55, sound = "intro_sting" },
  { at = 2.6, devil = true },
  { at = 3.6, eyes = true },
  { at = 7.0, prompt = true },
}) do intro.timeline[#intro.timeline + 1] = e end

function intro:enter()
  self.t, self.fired, self.left = 0, {}, false
  self.landed, self.dust = {}, {}
  self.devilAt, self.eyesAt, self.promptAt, self.leaveT = nil, nil, nil, nil
  hellfire.reset()
end

function intro:promptVisible() return self.promptAt ~= nil and self.leaveT == nil end

-- The player pressed something: fade to black, then the menu (where the fire keeps burning).
function intro:finish()
  if self.leaveT or self.left then return end
  self.leaveT = 0
  bus.play("ui_press")
  if not hellfire.lit() then hellfire.ignite(true) end
end

function intro:update(dt)
  if self.left then return end
  self.t = self.t + dt
  hellfire.update(dt)
  if self.leaveT then
    self.leaveT = self.leaveT + dt
    if self.leaveT >= LEAVE_FADE then self.left = true; scene.switch("menu") return end
  end
  for i, e in ipairs(intro.timeline) do
    if not self.fired[i] and self.t >= e.at then
      self.fired[i] = true
      if e.sound then bus.play(e.sound) end
      if e.fire then hellfire.ignite(false) end
      if e.devil then self.devilAt = e.at end
      if e.eyes then self.eyesAt = e.at; juice.shake(2, 0.2) end
      if e.prompt then self.promptAt = e.at end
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

-- The devil's face, lit from below by the fire; its eyes (a separate layer) snap open, flare, then smoulder.
function intro.drawDevil(fadeIn, eyesAge, t, x, y, s)
  local sprites = require("src.gfx.sprites")
  x, y, s = x or intro.DEVIL_X, y or intro.DEVIL_Y, s or intro.DEVIL_SCALE
  love.graphics.setColor(0.5, 0.32, 0.3) -- mostly in shadow: only the eyes really burn
  sprites.draw("devil_face", x, y, { sx = s, alpha = fadeIn })
  -- darkness pooling over his brow and horns
  for i = 0, 7 do
    love.graphics.setColor(0.055, 0.027, 0.035, 0.12 * fadeIn)
    love.graphics.rectangle("fill", x - 36 * s, y - 32 * s, 72 * s, (10 + i * 3) * s)
  end
  if eyesAge then
    local flare = math.max(0, 1 - eyesAge / 0.5)
    local glow = (0.6 + 0.4 * flare + 0.1 * math.sin(t * 3)) * fadeIn
    love.graphics.setColor(0.88, 0.48, 0.18) -- halo: the eye layer nudged one sprite-pixel each way
    for _, o in ipairs({ { s, 0 }, { -s, 0 }, { 0, s }, { 0, -s } }) do
      sprites.draw("devil_eyes", x + o[1], y + o[2], { sx = s, alpha = 0.35 * glow })
    end
    love.graphics.setColor(1, 1, 1)
    sprites.draw("devil_eyes", x, y, { sx = s, alpha = glow })
    if flare > 0 then sprites.draw("devil_eyes", x, y, { sx = s, alpha = flare * fadeIn, flash = true }) end
  end
  love.graphics.setColor(1, 1, 1, 1)
end

function intro:draw()
  colors.set("k"); love.graphics.rectangle("fill", 0, 0, 640, 360)
  if self.devilAt then
    intro.drawDevil(math.min(1, (self.t - self.devilAt) / 1.0), self.eyesAt and (self.t - self.eyesAt), self.t)
  end
  hellfire.draw(0, 1)
  if self.eyesAt then -- once his eyes open, his hands reach out of the dark toward you, in front of the fire
    require("src.fx.devil_hands").draw(self.t, self.t - self.eyesAt, 0.85)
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
      local w, h = font:getWidth(ch), font:getHeight()
      colors.set("k"); love.graphics.print(ch, x + w / 2 + 3, y + h + 3, 0, squash, 2 - squash, w / 2, h)
      colors.set(self.landed[i] and "y" or "w"); love.graphics.print(ch, x + w / 2, y + h, 0, squash, 2 - squash, w / 2, h)
    end
  end
  for _, d in ipairs(self.dust) do
    colors.set("G", d.life * 1.6)
    local x = letterX(font, d.index) + font:getWidth(WORD:sub(d.index, d.index)) / 2
    love.graphics.rectangle("fill", math.floor(x + d.x), math.floor(TITLE_Y + font:getHeight() + d.y), 2, 2)
  end
  if self:promptVisible() then
    local fadeIn = math.min(1, (self.t - self.promptAt) / PROMPT_FADE)
    local breathe = 0.75 + 0.25 * math.sin((self.t - self.promptAt) * 2.2)
    local pf = Game.fonts.normal
    love.graphics.setFont(pf)
    local text = "PRESS ANY BUTTON"
    local tw, th = pf:getWidth(text), pf:getHeight()
    local bw, bh = tw + 28, th + 10
    local bx, by = math.floor(320 - bw / 2), 300
    colors.set("k", 0.35 * fadeIn); love.graphics.rectangle("fill", bx, by, bw, bh, 4, 4)
    colors.set("w", 0.7 * fadeIn * breathe)
    love.graphics.print(text, math.floor(320 - tw / 2), math.floor(by + (bh - th) / 2))
  end
  if self.leaveT then colors.set("k", math.min(1, self.leaveT / LEAVE_FADE)); love.graphics.rectangle("fill", 0, 0, 640, 360) end
  love.graphics.setColor(1, 1, 1, 1)
end

return intro
