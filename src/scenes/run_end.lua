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
local circles = require("src.game.circles")
local sprites = require("src.gfx.sprites")

local run_end = {}

function run_end:enter(p)
  self.t, self.p = 0, p
  self.grace = grace.new(0.5) -- keys held from the run (Esc, Enter) must not skip the summary
  local s = Game.save
  local haul = math.floor((p.haul or 0) * circles.haulMult(s) + 0.5) -- the Whale's Wallet, before it's banked
  self.haul = haul
  self.kept = economy.bank(haul, p.won, cheats.deathKeep(s), p.bet) -- Lined Pockets raise the share
  s.chips = s.chips + self.kept
  s.goldChips = s.goldChips + (p.gold or 0)
  if p.won then s.stats.bossKills = s.stats.bossKills + 1 end
  if p.bet then
    if p.won then s.stats.betsWon = s.stats.betsWon + 1 else s.stats.betsLost = s.stats.betsLost + 1 end
  end
  s.stats.runs = s.stats.runs + 1
  if p.won then s.stats.wins = s.stats.wins + 1 end
  s.stats.bestHaul = math.max(s.stats.bestHaul, haul)
  self.circle = circles.get(p.circle or 1)
  if p.won then -- the first win in a circle pays its boss relic and opens the way down
    local r = circles.recordWin(s, self.circle.n)
    self.relic, self.opened, self.sealed = r.relic, r.opened, r.sealed
    if self.relic then bus.play("plinko_jackpot"); bus.duck(1.2) end
  end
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
    { "Haul", tostring(self.haul) },
  }
  if p.modifier then table.insert(rows, 1, { "Roulette", p.modifier }) end
  if p.bet then rows[#rows + 1] = { "Bet", p.won and "Won  x2" or "Lost" } end
  local note = ""
  if not p.won and not p.bet then note = string.format("  (%d%% on death)", math.floor(cheats.deathKeep(Game.save) * 100 + 0.5)) end
  rows[#rows + 1] = { "Kept", self.kept .. note }
  if (p.gold or 0) > 0 then rows[#rows + 1] = { "Gold chips", "+" .. p.gold } end
  local rx = self.relic and 60 or 200 -- with a relic to show, the summary moves left to make room
  for i, r in ipairs(rows) do
    local y = 92 + i * 22
    colors.set("G"); love.graphics.print(r[1], rx, y)
    local hi = r[1] == "Kept" or r[1] == "Gold chips"
    colors.set(hi and "y" or "w"); love.graphics.printf(r[2], rx + 80, y, 160, "right")
  end
  if self.relic then self:drawRelic() end
  love.graphics.setColor(1, 1, 1, 1)
  self.list:draw()
  chip_counter.draw(632, 8, Game.save.chips)
end

-- The first win's beat: the boss relic, the devil's word on it, and the way down.
function run_end:drawRelic()
  local x, w, k = 330, 260, math.min(1, self.t / 0.4)
  colors.set("k", 0.6); love.graphics.rectangle("fill", x, 104, w, 168, 4, 4)
  colors.set("y", k); love.graphics.rectangle("line", x + 0.5, 104.5, w - 1, 167, 4, 4)
  love.graphics.setFont(Game.fonts.small)
  colors.set("G", k); love.graphics.printf("BOSS RELIC", x, 112, w, "center")
  love.graphics.setColor(1, 1, 1, k); sprites.draw(self.relic.icon, x + w / 2, 144, { sx = 2 + math.sin(self.t * 3) * 0.1 })
  love.graphics.setFont(Game.fonts.normal)
  colors.set("y", k); love.graphics.printf(self.relic.name, x, 166, w, "center")
  love.graphics.setFont(Game.fonts.small)
  colors.set("w", k); love.graphics.printf(self.relic.desc, x + 10, 186, w - 20, "center")
  colors.set("P", k); love.graphics.printf('"' .. self.circle.devilRelic .. '"', x + 10, 204, w - 20, "center")
  love.graphics.setFont(Game.fonts.normal)
  colors.set(self.sealed and "G" or "R", k)
  love.graphics.printf(self.sealed and "THE WAY BELOW IS SEALED" or "THE WAY DOWN IS OPEN", x, 234, w, "center")
  love.graphics.setFont(Game.fonts.small)
  colors.set("G", k); love.graphics.printf('"' .. self.circle.devilOpen .. '"', x + 10, 254, w - 20, "center")
end

return run_end
