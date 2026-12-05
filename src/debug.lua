-- Debug keys (always on in this milestone). See README for the list.
local scene = require("src.core.scene")
local save = require("src.save")
local colors = require("src.ui.colors")

local debug = { god = false, timeScale = 1, overlay = false }
local SCALES = { 1, 2, 4, 0.25 }
local scaleIdx, resetArmedUntil = 1, -1

function debug.keypressed(k)
  if k == "f1" then debug.god = not debug.god
  elseif k == "f2" then scaleIdx = scaleIdx % #SCALES + 1; debug.timeScale = SCALES[scaleIdx]
  elseif k == "f3" then Game.save.chips = Game.save.chips + 1000; Game.saveNow()
  elseif k == "f4" then
    local cur = scene.current()
    if scene.currentName() == "run" then
      if cur.boss and not cur.boss._dead then cur.boss.hp = 1 -- boss fight: one hit left
      elseif cur.t < cur.length - 10 then cur.t = cur.length - 10 end
    end
  elseif k == "f5" then debug.overlay = not debug.overlay
  elseif k == "f6" then
    local cur = scene.current()
    if scene.currentName() == "run" and cur.owed then cur.owed = cur.owed + 1 end -- force a level-up
  elseif k == "f7" then -- force the next roulette wedge (cycles through the wheel, then back to random)
    local wedges = require("data.roulette")
    local idx = 0
    for i, w in ipairs(wedges) do if w.id == debug.wedge then idx = i end end
    idx = (idx + 1) % (#wedges + 1)
    debug.wedge = idx > 0 and wedges[idx].id or nil
    debug.message, debug.messageUntil = "Roulette: " .. (debug.wedge and wedges[idx].name or "random"), love.timer.getTime() + 2
  elseif k == "f12" then
    local now = love.timer.getTime()
    if now <= resetArmedUntil then
      Game.save = save.defaults(); Game.saveNow(); resetArmedUntil = -1
      require("src.audio.audio").applySettings(Game.save.settings)
      debug.message, debug.messageUntil = "SAVE RESET", now + 2
      scene.switch("menu")
    else
      resetArmedUntil = now + 2
      debug.message, debug.messageUntil = "Press F12 again to reset save", now + 2
    end
  else return false end
  return true
end

function debug.draw()
  love.graphics.setFont(Game.fonts.small)
  local flags = {}
  if debug.god then flags[#flags + 1] = "GOD" end
  if debug.timeScale ~= 1 then flags[#flags + 1] = "x" .. debug.timeScale end
  if #flags > 0 then colors.set("o"); love.graphics.printf(table.concat(flags, " "), 0, 350, 636, "right") end
  if debug.message and love.timer.getTime() < debug.messageUntil then
    colors.set("y"); love.graphics.printf(debug.message, 0, 330, 640, "center")
  end
  if debug.overlay then
    local cur = scene.current()
    local lines = { "FPS " .. love.timer.getFPS() }
    if scene.currentName() == "run" and cur.enemies then
      lines[#lines + 1] = "enemies " .. #cur.enemies.pool.live
      for _, arm in ipairs(cur.arms or {}) do
        if arm.rt.pool then lines[#lines + 1] = arm.id .. " shots " .. #arm.rt.pool.live end
      end
      if cur.chips then lines[#lines + 1] = "chips " .. #cur.chips.pool.live end
      if cur.bullets then lines[#lines + 1] = "bullets " .. #cur.bullets.pool.live end
    end
    colors.set("k", 0.7); love.graphics.rectangle("fill", 4, 30, 90, #lines * 10 + 4)
    colors.set("o")
    for i, l in ipairs(lines) do love.graphics.print(l, 8, 22 + i * 10) end
  end
  love.graphics.setColor(1, 1, 1, 1)
end

return debug
