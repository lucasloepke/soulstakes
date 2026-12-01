-- Pause overlay: your current build on the left, Resume / Abandon Run on the right.
local menu_list = require("src.ui.menu_list")
local colors = require("src.ui.colors")
local loadout = require("src.ui.loadout")
local pause = {}

function pause.new(run)
  return { run = run, list = menu_list.new({
    { label = "Resume", onConfirm = function() run.paused = false end },
    { label = "Abandon Run", onConfirm = function() run:finish("died") end },
  }, { x = 420, y = 150, width = 160 }) }
end

local function pct(v) return string.format("%+d%%", math.floor(v * 100 + 0.5)) end

function pause.rows(run)
  local s, w, u = run.stats, run.weapon, Game.save.upgrades
  return {
    { "Damage per card", string.format("%.1f", w.damage) },
    { "Cards per throw", tostring(w.count) },
    { "Throw every", string.format("%.2fs", w.cooldown) },
    { "Pierce", tostring(w.pierce) },
    { "Area", pct(s.areaMult - 1) },
    { "Max HP", tostring(run.player.maxHp) },
    { "Speed", tostring(math.floor(s.speed + 0.5)) },
    { "Magnet", tostring(math.floor(s.magnetRadius + 0.5)) },
    { "Chip drops", pct(s.chipMult - 1) },
    { "Haul so far", tostring(run.haul) },
  }
end

function pause.draw(pz)
  local run = pz.run
  love.graphics.setColor(0, 0, 0, 0.7); love.graphics.rectangle("fill", 0, 0, 640, 360)
  love.graphics.setFont(Game.fonts.big)
  colors.set("y"); love.graphics.printf("PAUSED", 0, 40, 640, "center")
  -- build panel
  colors.set("k", 0.8); love.graphics.rectangle("fill", 60, 90, 300, 236)
  colors.set("d"); love.graphics.rectangle("line", 60.5, 90.5, 299, 235)
  love.graphics.setFont(Game.fonts.normal)
  colors.set("R"); love.graphics.print("YOUR BUILD", 74, 98)
  loadout.draw(240, 96, run.deal)
  for i, r in ipairs(pause.rows(run)) do
    local y = 106 + i * 20
    colors.set("G"); love.graphics.print(r[1], 74, y)
    colors.set("w"); love.graphics.printf(r[2], 74, y, 272, "right")
  end
  love.graphics.setColor(1, 1, 1, 1)
  pz.list:draw()
end

return pause
