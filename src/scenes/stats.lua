local scene = require("src.core.scene")
local sprites = require("src.gfx.sprites")
local relicDefs = require("data.relics")
local weaponDefs = require("data.weapons")
local function unlockedCount(s) local n = 0; for _, id in ipairs(weaponDefs.order) do if s.unlocked[id] then n = n + 1 end end; return n end
local bus = require("src.audio.bus")
local menu_list = require("src.ui.menu_list")
local chip_counter = require("src.ui.chip_counter")
local backdrop = require("src.ui.backdrop")
local colors = require("src.ui.colors")
local statsCalc = require("src.game.stats")

local circles = require("src.game.circles")

-- Wins per open circle, deepest last: "4 / 1" (a circle not yet open isn't listed).
local function circleWins(s)
  local out = {}
  for n = 1, circles.open(s) do out[#out + 1] = tostring(s.circle.wins[n] or 0) end
  return table.concat(out, " / ")
end

local stats = {}

local function pct(v) return string.format("+%d%%", math.floor(v * 100 + 0.5)) end

function stats:enter()
  bus.music("menu")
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
  local eff = statsCalc.compute(u, {}, nil, s.relics)
  local function total(k) -- plinko upgrade plus relics
    local v = u[k] or 0
    for _, r in ipairs(relicDefs) do if r.stat == k then v = v + r.amount * (s.relics[r.id] or 0) end end
    return v
  end
  love.graphics.setFont(Game.fonts.big)
  colors.set("y"); love.graphics.printf("STATS", 0, 24, 640, "center")
  love.graphics.setFont(Game.fonts.normal)
  local left = {
    { "Runs", s.stats.runs }, { "Wins", s.stats.wins }, { "Best haul", s.stats.bestHaul }, { "Plinko balls", s.ballsBought }, { "Blackjack wins", s.blackjack.wins },
    { "Circle wins", circleWins(s) }, { "Gold chips", s.goldChips }, { "Weapons won", unlockedCount(s) .. " / " .. #weaponDefs.order },
  }
  local held = {}
  for _, r in ipairs(relicDefs) do if (s.relics[r.id] or 0) > 0 then held[#held + 1] = r end end
  for n = 1, circles.count() do -- boss relics: one each, no count
    local r = circles.get(n).relic
    if circles.has(s, r.id) then held[#held + 1] = { icon = r.icon, boss = true } end
  end
  local right = {
    { "Damage", pct(total("damage")) }, { "Fire rate", pct(total("fireRate")) }, { "Area", pct(total("area")) },
    { "Max HP", tostring(eff.maxHp) }, { "Speed", pct(total("speed")) }, { "Magnet", pct(total("magnet")) }, { "Chip drops", pct(total("chipDrops")) },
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
  -- relics, as icons with their counts
  colors.set("R"); love.graphics.print("RELICS", 110, 262)
  if #held == 0 then colors.set("g"); love.graphics.print("None yet. Win them at the slots.", 170, 262) end
  for i, r in ipairs(held) do
    local x = 170 + (i - 1) * (#held > 7 and 50 or 62) -- 6 slot relics and 3 boss relics still fit
    love.graphics.setColor(1, 1, 1, 1); sprites.draw(r.icon, x + 8, 268)
    if not r.boss then colors.set("w"); love.graphics.print("x" .. s.relics[r.id], x + 20, 262) end
  end
  love.graphics.setColor(1, 1, 1, 1)
  self.list:draw()
  chip_counter.draw(632, 8, Game.save.chips)
end

return stats
