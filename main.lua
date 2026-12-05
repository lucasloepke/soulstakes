io.stdout:setvbuf("no")
local viewport = require("src.core.viewport")
local scene = require("src.core.scene")
local transition = require("src.ui.transition")
local input = require("src.core.input")
local route = require("src.core.route")
local devshot = require("src.devshot")
local sprites = require("src.gfx.sprites")
local save = require("src.save")
local debugTools = require("src.debug")
local audio = require("src.audio.audio")
local juice = require("src.ui.juice")
local chip_counter = require("src.ui.chip_counter")

Game = { fonts = {}, debug = debugTools }
function Game.saveNow() save.write(Game.fs, Game.save) end

local canvas, view

local function resize(w, h) view = viewport.compute(w, h) end

-- Scenes registered at load (src/scenes/<name>.lua).
local SCENES = { "gallery", "menu", "stats", "run", "run_end", "plinko", "blackjack", "casino", "options", "intro", "slots", "pick_weapon", "backroom",
  "pick_circle", "panels" }

function love.load(args)
  devshot.parse(args or {})
  devshot.install()
  love.graphics.setDefaultFilter("nearest", "nearest")
  love.graphics.setLineStyle("rough")
  canvas = love.graphics.newCanvas(viewport.W, viewport.H)
  Game.fonts.small = love.graphics.newFont(8, "mono")
  Game.fonts.normal = love.graphics.newFont(12, "mono")
  Game.fonts.big = love.graphics.newFont(24, "mono")
  Game.fonts.huge = love.graphics.newFont(40, "mono")
  for _, f in pairs(Game.fonts) do f:setFilter("nearest", "nearest") end
  love.graphics.setFont(Game.fonts.normal)
  sprites.load()
  resize(love.graphics.getDimensions())
  Game.fs = save.loveFs()
  Game.save = save.load(Game.fs)
  if Game.save.settings.fullscreen then love.window.setFullscreen(true); resize(love.graphics.getDimensions()) end
  if not devshot.mute then
    local t0 = love.timer.getTime()
    audio.load(Game.save.settings)
    if devshot.active then print(string.format("AUDIO LOAD %.2fs", love.timer.getTime() - t0)) end
  end
  for _, name in ipairs(SCENES) do scene.register(name, require("src.scenes." .. name)) end
  scene.switch(devshot.scene or "intro", devshot.won and
    { won = true, circle = devshot.won, haul = devshot.haul or 6000, gold = 1, kills = 900, time = 300 } or nil)
end

function love.resize(w, h) resize(w, h) end

function love.update(dt)
  dt = math.min(dt, 1 / 20)
  devshot.update(dt)
  audio.update(dt)
  transition.update(dt)
  local a = input.stickAction()
  if a and not transition.busy() then scene.dispatch("action", a) end
  chip_counter.update(dt)
  scene.dispatch("update", juice.update(dt)) -- 0 during a freeze-frame; input still works
end

function love.draw()
  resize(love.graphics.getDimensions()) -- cheap; keeps layout right even if a resize event is missed
  love.graphics.setCanvas(canvas)
  love.graphics.clear(0.055, 0.027, 0.035, 1)
  love.graphics.setColor(1, 1, 1, 1)
  scene.dispatch("draw")
  transition.draw(viewport.W, viewport.H)
  debugTools.draw()
  love.graphics.setCanvas()
  love.graphics.clear(0, 0, 0, 1)
  love.graphics.setColor(1, 1, 1, 1)
  local sx, sy = juice.offset(love.math.random)
  love.graphics.draw(canvas, view.ox + sx * view.scale, view.oy + sy * view.scale, 0, view.scale, view.scale)
end

function love.keypressed(key)
  if key == "f11" or (key == "return" and love.keyboard.isDown("lalt", "ralt")) then
    love.window.setFullscreen(not love.window.getFullscreen())
    Game.save.settings.fullscreen = love.window.getFullscreen(); Game.saveNow()
    resize(love.graphics.getDimensions())
    return
  end
  if key == "m" then
    local s = Game.save.settings
    s.muted = not s.muted; Game.saveNow(); audio.applySettings(s)
    debugTools.message, debugTools.messageUntil = s.muted and "MUTED" or "SOUND ON", love.timer.getTime() + 1.5
    return
  end
  if debugTools.keypressed(key) then return end
  if transition.busy() then return end -- going through a door
  route.key(key, input.menuAction("key", key))
end

function love.gamepadpressed(j, button)
  if transition.busy() then return end
  route.pad(j, button, input.menuAction("pad", button))
end

function love.mousemoved(x, y)
  local vx, vy = viewport.toVirtual(view, x, y)
  scene.dispatch("mousemoved", vx, vy)
end

function love.mousepressed(x, y, b)
  if transition.busy() then return end
  local vx, vy = viewport.toVirtual(view, x, y)
  scene.dispatch("mousepressed", vx, vy, b)
end

function love.mousereleased(x, y, b)
  local vx, vy = viewport.toVirtual(view, x, y)
  scene.dispatch("mousereleased", vx, vy, b)
end

function love.quit()
  scene.dispatch("quit")
  Game.saveNow()
end
