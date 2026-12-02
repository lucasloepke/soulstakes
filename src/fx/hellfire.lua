-- The hellfire that burns behind the title screen and keeps burning on the main menu.
-- One shared instance so the flames carry over between the two screens. Pure except draw().
local fire = require("src.fx.fire")
local particles = require("src.fx.particles")
local hellfire = {}

local CELL, COLS, ROWS, HEAT = 4, 160, 46, 22
local RAMP = { "d", "d", "r", "r", "R", "R", "R", "o", "o", "o", "y", "w" } -- heat mapped onto these (mostly reds)
local STEP, EMBERS_PER_SECOND = 1 / 30, 36

local f, embers, stepAcc, emberAcc, isLit, rng

local function seededRandom(seed)
  local s = seed
  return function() s = (s * 16807) % 2147483647; return (s - 1) / 2147483646 end
end

function hellfire.reset()
  f = fire.new(COLS, ROWS, HEAT, 1337)
  for x = 1, COLS do f.heat[ROWS][x] = 0 end
  embers, stepAcc, emberAcc, isLit = particles.new(160), 0, 0, false
  rng = seededRandom(4242)
end
hellfire.reset()

function hellfire.lit() return isLit end
function hellfire.grid() return f end

-- warm = true pre-burns it so it appears already roaring (entering the menu directly).
function hellfire.ignite(warm)
  isLit = true
  for x = 1, COLS do f.heat[ROWS][x] = HEAT end
  if warm then for i = 1, 60 do fire.step(f) end end
end

function hellfire.ensureLit() if not isLit then hellfire.ignite(true) end end

function hellfire.update(dt)
  stepAcc = stepAcc + dt
  while stepAcc >= STEP do stepAcc = stepAcc - STEP; fire.step(f) end
  if isLit then
    emberAcc = emberAcc + dt * EMBERS_PER_SECOND -- by time, not by frame
    while emberAcc >= 1 do
      emberAcc = emberAcc - 1
      embers:burst(rng() * 640, 360 - 60 - rng() * 60, 1,
        { angle = -math.pi / 2, spread = 0.8, speedMin = 20, speedMax = 70, life = 1.4, colors = { "o", "y", "R" }, size = 1 }, rng)
    end
  end
  embers:update(dt)
end

-- Test helper: run for `seconds` at a fixed frame time; returns the number of live embers.
function hellfire.emberCountAfter(seconds, dt)
  for i = 1, math.floor(seconds / dt + 0.5) do hellfire.update(dt) end
  return embers:count()
end

-- sink: push the flames down by this many pixels (the menu keeps them low); alpha: overall strength.
function hellfire.draw(sink, alpha)
  local colors = require("src.ui.colors")
  sink, alpha = sink or 0, alpha or 1
  local top = 360 - ROWS * CELL + sink
  for y = 1, ROWS do
    local row, py = f.heat[y], top + (y - 1) * CELL
    if py < 360 then
      for x = 1, COLS do
        local h = row[x]
        if h > 0 then
          colors.set(RAMP[math.ceil(h * #RAMP / HEAT)], alpha)
          love.graphics.rectangle("fill", (x - 1) * CELL, py, CELL, CELL)
        end
      end
    end
  end
  love.graphics.push(); love.graphics.translate(0, sink * 0.6)
  embers:draw()
  love.graphics.pop()
  love.graphics.setColor(1, 1, 1, 1)
end

return hellfire
