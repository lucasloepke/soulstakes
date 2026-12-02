-- Run summary: banks the haul exactly once on entry, then offers what to do next.
local scene = require("src.core.scene")
local bus = require("src.audio.bus")
local balance = require("data.balance")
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
  self.kept = economy.bank(p.haul or 0, p.won, balance.deathKeep)
  local s = Game.save
  s.chips = s.chips + self.kept
  s.stats.runs = s.stats.runs + 1
  if p.won then s.stats.wins = s.stats.wins + 1 end
  s.stats.bestHaul = math.max(s.stats.bestHaul, p.haul or 0)
  Game.saveNow()
  self.list = menu_list.new({
    { label = "Continue", onConfirm = function() scene.switch("menu") end },
  }, { x = 240, y = 260, width = 160 })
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
  love.graphics.printf(p.won and "SURVIVED" or "YOU DIED", 0, 50, 640, "center")
  love.graphics.setFont(Game.fonts.normal)
  local rows = {
    { "Time", string.format("%d:%02d", math.floor(p.time / 60), math.floor(p.time % 60)) },
    { "Kills", tostring(p.kills) },
    { "Haul", tostring(p.haul) },
    { "Kept", self.kept .. (p.won and "" or string.format("  (%d%% on death)", math.floor(balance.deathKeep * 100 + 0.5))) },
  }
  for i, r in ipairs(rows) do
    local y = 110 + i * 22
    colors.set("G"); love.graphics.print(r[1], 220, y)
    colors.set(i == 4 and "y" or "w"); love.graphics.printf(r[2], 300, y, 140, "right")
  end
  love.graphics.setColor(1, 1, 1, 1)
  self.list:draw()
  chip_counter.draw(632, 8, Game.save.chips)
end

return run_end
