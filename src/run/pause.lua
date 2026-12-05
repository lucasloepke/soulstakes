-- Pause overlay: your current build on the left, Resume / Abandon Run on the right.
local menu_list = require("src.ui.menu_list")
local colors = require("src.ui.colors")
local loadout = require("src.ui.loadout")
local pause = {}

function pause.new(run)
  local pz = { run = run }
  pz.list = menu_list.new({
    { label = "Resume", onConfirm = function() run.paused = false end },
    { label = "Options", onConfirm = function()
      pz.options = require("src.ui.options_panel").new({ onBack = function() pz.options = nil end })
    end },
    { label = "Abandon Run", onConfirm = function() run:finish("died") end },
  }, { x = 420, y = 150, width = 160 })
  return pz
end

local function pct(v) return string.format("%+d%%", math.floor(v * 100 + 0.5)) end

-- Rows for the weapon's own stats (weapons have different fields), then the player's.
function pause.rows(run)
  local s, w = run.stats, run.weapon
  local rows = { { "Damage per hit", string.format("%.1f", w.damage) } }
  local function add(label, value) rows[#rows + 1] = { label, value } end
  local wid = run.deal and run.deal.weapons[1].id or "deck"
  local unit = ({ deck = "Cards", dice = "Dice", coin = "Coins", aura = "Chips" })[wid] or "Shots"
  if w.count then add(unit .. (w.hitEvery and " orbiting" or " per throw"), tostring(w.count)) end
  if w.cooldown then add("Throw every", string.format("%.2fs", w.cooldown)) end
  if w.hitEvery then add("Hits every", string.format("%.2fs", w.hitEvery)) end
  if w.pierce then add("Pierce", tostring(w.pierce)) end
  if w.bounces then add("Bounces", tostring(w.bounces)) end
  if w.radius then add(w.hitEvery and "Ring size" or "Blast size", tostring(math.floor(w.radius + 0.5))) end
  for i = 2, run.deal and #run.deal.weapons or 0 do -- the weapons taken into the back room's extra slots
    local x = run.deal.weapons[i]
    add(require("data.weapons")[x.id].name, x.evolved and "EVO" or ("Lv " .. x.level))
  end
  add("Area", pct(s.areaMult - 1))
  add("Max HP", tostring(run.player.maxHp))
  add("Speed", tostring(math.floor(s.speed + 0.5)))
  add("Magnet", tostring(math.floor(s.magnetRadius + 0.5)))
  add("Chip drops", pct(s.chipMult - 1))
  add("Haul so far", tostring(run.haul))
  return rows
end

function pause.draw(pz)
  local run = pz.run
  love.graphics.setColor(0, 0, 0, 0.7); love.graphics.rectangle("fill", 0, 0, 640, 360)
  if pz.options then -- the options rows take the pause screen's place
    love.graphics.setFont(Game.fonts.big)
    colors.set("y"); love.graphics.printf("OPTIONS", 0, 50, 640, "center")
    pz.options:draw()
    return
  end
  love.graphics.setFont(Game.fonts.big)
  colors.set("y"); love.graphics.printf("PAUSED", 0, 40, 640, "center")
  -- build panel
  require("src.ui.button").panel(50, 82, 320, 258)
  love.graphics.setFont(Game.fonts.normal)
  colors.set("R"); love.graphics.print("YOUR BUILD", 78, 100)
  loadout.draw(222, 142, run.deal) -- weapons over passives, top-right of the panel
  for i, r in ipairs(pause.rows(run)) do
    local y = 136 + i * 16
    colors.set("G"); love.graphics.print(r[1], 78, y)
    colors.set("w"); love.graphics.printf(r[2], 78, y, 264, "right")
  end
  love.graphics.setColor(1, 1, 1, 1)
  pz.list:draw()
end

return pause
