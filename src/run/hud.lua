local colors = require("src.ui.colors")
local chip_counter = require("src.ui.chip_counter")
local hud = {}

local function bar(x, y, w, h, frac, fill)
  colors.set("k"); love.graphics.rectangle("fill", x - 1, y - 1, w + 2, h + 2)
  colors.set("d"); love.graphics.rectangle("fill", x, y, w, h)
  colors.set(fill); love.graphics.rectangle("fill", x, y, math.floor(w * math.max(0, math.min(1, frac)) + 0.5), h)
end

function hud.draw(run)
  local p = run.player
  bar(8, 8, 100, 6, p.hp / p.maxHp, "R")
  love.graphics.setFont(Game.fonts.small)
  colors.set("w"); love.graphics.print(math.ceil(p.hp) .. "/" .. p.maxHp, 112, 6)
  if run.deal then
    local deal = require("src.game.deal")
    bar(8, 18, 100, 3, run.deal.meter / deal.needed(run.deal.picks), "y")
  end
  local t = math.min(run.t, run.length)
  love.graphics.setFont(Game.fonts.normal)
  colors.set("w")
  love.graphics.printf(string.format("%d:%02d", math.floor(t / 60), math.floor(t % 60)), 0, 6, 640, "center")
  love.graphics.setFont(Game.fonts.small)
  colors.set("G"); love.graphics.printf("KILLS " .. run.kills, 0, 22, 640, "center")
  love.graphics.setColor(1, 1, 1, 1)
  if run.haul then chip_counter.draw(632, 8, run.haul, nil, "haul") end
  -- loadout icons, bottom-left
  if run.deal then require("src.ui.loadout").draw(8, 360 - 8 - 22, run.deal) end
end

return hud
