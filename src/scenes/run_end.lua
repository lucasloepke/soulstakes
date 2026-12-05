-- Run summary: banks the haul exactly once on entry, then offers what to do next.
local scene = require("src.core.scene")
local bus = require("src.audio.bus")
local cheats = require("src.game.cheats")
local economy = require("src.game.economy")
local menu_list = require("src.ui.menu_list")
local chip_counter = require("src.ui.chip_counter")
local backdrop = require("src.ui.backdrop")
local colors = require("src.ui.colors")
local grace = require("src.ui.grace")

local run_end = {}

function run_end:enter(p)
  self.t, self.p = 0, p
  self.grace = grace.new(0.5) -- keys held from the run (Esc, Enter) must not skip the summary
  self.kept = economy.bank(p.haul or 0, p.won, cheats.deathKeep(Game.save), p.bet) -- Lined Pockets raise the share
  local s = Game.save
  s.chips = s.chips + self.kept
  s.goldChips = s.goldChips + (p.gold or 0)
  if p.won then s.stats.bossKills = s.stats.bossKills + 1 end
  if p.bet then
    if p.won then s.stats.betsWon = s.stats.betsWon + 1 else s.stats.betsLost = s.stats.betsLost + 1 end
  end
  s.stats.runs = s.stats.runs + 1
  if p.won then s.stats.wins = s.stats.wins + 1 end
  s.stats.bestHaul = math.max(s.stats.bestHaul, p.haul or 0)
  Game.saveNow()
  self.list = menu_list.new({
    { label = "Continue", onConfirm = function() scene.switch("menu") end },
  }, { x = 240, y = 290, width = 160 })
end

function run_end:update(dt) self.t = self.t + dt; self.grace:update(dt); self.list:update(dt) end
function run_end:action(a)
  if not self.grace:ready() then return end
  if a == "back" then bus.play("ui_back"); scene.switch("menu") return end
  self.list:action(a)
end
function run_end:mousemoved(x, y) self.list:hover(x, y) end
function run_end:mousepressed(x, y, b) if b == 1 and self.grace:ready() then self.list:click(x, y) end end

function run_end:draw()
  backdrop.draw(self.t)
  local p = self.p
  love.graphics.setFont(Game.fonts.big)
  colors.set(p.won and "y" or "R")
  love.graphics.printf(p.won and "BOSS BEATEN" or "YOU DIED", 0, 50, 640, "center")
  love.graphics.setFont(Game.fonts.normal)
  local rows = {
    { "Time", string.format("%d:%02d", math.floor(p.time / 60), math.floor(p.time % 60)) },
    { "Kills", tostring(p.kills) },
    { "Haul", tostring(p.haul) },
  }
  if p.modifier then table.insert(rows, 1, { "Roulette", p.modifier }) end
  if p.bet then rows[#rows + 1] = { "Bet", p.won and "Won  x2" or "Lost" } end
  local note = ""
  if not p.won and not p.bet then note = string.format("  (%d%% on death)", math.floor(cheats.deathKeep(Game.save) * 100 + 0.5)) end
  rows[#rows + 1] = { "Kept", self.kept .. note }
  if (p.gold or 0) > 0 then rows[#rows + 1] = { "Gold chips", "+" .. p.gold } end
  for i, r in ipairs(rows) do
    local y = 92 + i * 22
    colors.set("G"); love.graphics.print(r[1], 200, y)
    local hi = r[1] == "Kept" or r[1] == "Gold chips"
    colors.set(hi and "y" or "w"); love.graphics.printf(r[2], 280, y, 160, "right")
  end
  love.graphics.setColor(1, 1, 1, 1)
  self.list:draw()
  chip_counter.draw(632, 8, Game.save.chips)
end

return run_end
