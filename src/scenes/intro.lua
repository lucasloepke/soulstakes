-- Title screen: SOULSTAKES slams down letter by letter, hellfire rises, the devil looks up,
-- then it waits for the player: "PRESS ANY BUTTON". It never advances on its own.
local scene = require("src.core.scene")
local bus = require("src.audio.bus")
local juice = require("src.ui.juice")
local colors = require("src.ui.colors")
local fire = require("src.fx.fire")
local particles = require("src.fx.particles")

local intro = {}
local WORD = "SOULSTAKES"
local FALL = 0.22        -- seconds a letter takes to fall
local TITLE_Y = 130
local SKIP_AFTER = 0.2
local CELL, COLS, ROWS, HEAT = 4, 160, 46, 22 -- Doom fire grid over the bottom of the screen
local RAMP = { "d", "d", "r", "r", "R", "R", "R", "o", "o", "o", "y", "w" } -- heat mapped onto these (mostly reds)

intro.timeline = { { at = 0, sound = "intro_rumble" } }
for i = 1, #WORD do
  intro.timeline[#intro.timeline + 1] = { at = 0.4 + (i - 1) * 0.18, letter = WORD:sub(i, i), index = i }
end
for _, e in ipairs({
  { at = 2.45, fire = true, sound = "intro_roar" },
  { at = 2.55, sound = "intro_sting" },
  { at = 3.2, eyes = true },
  { at = 3.6, prompt = true },
}) do intro.timeline[#intro.timeline + 1] = e end

function intro:enter()
  self.t, self.fired, self.left = 0, {}, false
  self.landed, self.dust = {}, {}
  self.fireAt, self.eyesAt, self.promptAt, self.leaveT = nil, nil, nil, nil
  self.fire = fire.new(COLS, ROWS, HEAT, 1337)
  for x = 1, COLS do self.fire.heat[ROWS][x] = 0 end -- unlit until the roar
  self.fireStepT = 0
  self.embers = particles.new(120)
end

local LEAVE_FADE = 0.35

function intro:promptVisible() return self.promptAt ~= nil and self.leaveT == nil end

-- The player pressed something: fade to black, then the menu.
function intro:finish()
  if self.leaveT or self.left then return end
  self.leaveT = 0
  bus.play("ui_press")
end

function intro:update(dt)
  if self.left then return end
  self.t = self.t + dt
  if self.leaveT then
    self.leaveT = self.leaveT + dt
    if self.leaveT >= LEAVE_FADE then self.left = true; scene.switch("menu") return end
  end
  for i, e in ipairs(intro.timeline) do
    if not self.fired[i] and self.t >= e.at then
      self.fired[i] = true
      if e.sound then bus.play(e.sound) end
      if e.fire then
        self.fireAt = e.at
        for x = 1, COLS do self.fire.heat[ROWS][x] = HEAT end -- ignite the base row
      end
      if e.eyes then self.eyesAt = e.at end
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
  self.fireStepT = self.fireStepT + dt
  while self.fireStepT >= 1 / 30 do self.fireStepT = self.fireStepT - 1 / 30; fire.step(self.fire) end
  if self.fireAt and math.random() < 0.6 then
    self.embers:burst(math.random() * 640, 360 - 60 - math.random() * 60, 1,
      { angle = -math.pi / 2, spread = 0.8, speedMin = 20, speedMax = 70, life = 1.4, colors = { "o", "y", "R" }, size = 1 }, math.random)
  end
  self.embers:update(dt)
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
  local top = 360 - ROWS * CELL
  for y = 1, ROWS do
    local row = self.fire.heat[y]
    for x = 1, COLS do
      local h = row[x]
      if h > 0 then
        colors.set(RAMP[math.ceil(h * #RAMP / HEAT)])
        love.graphics.rectangle("fill", (x - 1) * CELL, top + (y - 1) * CELL, CELL, CELL)
      end
    end
  end
  self.embers:draw()
  local k = math.min(1, (self.t - self.fireAt) / 0.8)
  colors.set("o", 0.08 * k); love.graphics.rectangle("fill", 0, 0, 640, 360) -- warm glow over everything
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
  if self:promptVisible() then
    local blink = 0.5 + 0.5 * math.sin((self.t - self.promptAt) * 4)
    local fadeIn = math.min(1, (self.t - self.promptAt) * 2)
    love.graphics.setFont(Game.fonts.normal)
    colors.set("k", 0.6 * fadeIn); love.graphics.rectangle("fill", 230, TITLE_Y + 70, 180, 20, 4, 4) -- readable over the fire
    colors.set("k", fadeIn * (0.4 + 0.6 * blink)); love.graphics.printf("PRESS ANY BUTTON", 1, TITLE_Y + 76, 640, "center")
    colors.set("w", fadeIn * (0.4 + 0.6 * blink)); love.graphics.printf("PRESS ANY BUTTON", 0, TITLE_Y + 75, 640, "center")
  end
  if self.leaveT then colors.set("k", math.min(1, self.leaveT / LEAVE_FADE)); love.graphics.rectangle("fill", 0, 0, 640, 360) end
  love.graphics.setColor(1, 1, 1, 1)
end

return intro
