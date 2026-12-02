local scene = require("src.core.scene")
local bus = require("src.audio.bus")
local menu_list = require("src.ui.menu_list")
local chip_counter = require("src.ui.chip_counter")
local backdrop = require("src.ui.backdrop")
local colors = require("src.ui.colors")
local statsCalc = require("src.game.stats")

local stats = {}

local function pct(v) return string.format("+%d%%", math.floor(v * 100 + 0.5)) end

function stats:enter()
  bus.music("casino")
  self.t = 0
  self.list = menu_list.new({ { label = "Back", onConfirm = function() scene.switch("menu") end } },
    { x = 240, y = 316, width = 160 })
end

function stats:update(dt) self.t = self.t + dt; self.list:update(dt) end
function stats:action(a) if a == "back" then bus.play("ui_back"); scene.switch("menu") return end self.list:action(a) end
function stats:mousemoved(x, y) self.list:hover(x, y) end
function stats:mousepressed(x, y, b) if b == 1 then self.list:click(x, y) end end

function stats:draw()
  backdrop.draw(self.t)
  local s, u = Game.save, Game.save.upgrades
  local eff = statsCalc.compute(u, {})
  love.graphics.setFont(Game.fonts.big)
  colors.set("y"); love.graphics.printf("STATS", 0, 24, 640, "center")
  love.graphics.setFont(Game.fonts.normal)
  local left = {
    { "Runs", s.stats.runs }, { "Wins", s.stats.wins }, { "Best haul", s.stats.bestHaul }, { "Plinko balls", s.ballsBought }, { "Blackjack wins", s.blackjack.wins }, { "Deck starts at", "Lv " .. s.startLevels.deck },
  }
  local right = {
    { "Damage", pct(u.damage) }, { "Fire rate", pct(u.fireRate) }, { "Area", pct(u.area) },
    { "Max HP", tostring(eff.maxHp) }, { "Speed", pct(u.speed) }, { "Magnet", pct(u.magnet) }, { "Chip drops", pct(u.chipDrops) },
  }
  local function col(rows, x, title)
    colors.set("R"); love.graphics.print(title, x, 76)
    for i, r in ipairs(rows) do
      local y = 76 + i * 18
      colors.set("G"); love.graphics.print(r[1], x, y)
      colors.set("w"); love.graphics.printf(tostring(r[2]), x, y, 180, "right")
    end
  end
  col(left, 110, "RECORD")
  col(right, 350, "UPGRADES")
  love.graphics.setColor(1, 1, 1, 1)
  self.list:draw()
  chip_counter.draw(632, 8, Game.save.chips)
end

return stats
