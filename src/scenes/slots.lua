-- The slots table: spend a gold chip from the boss for a weapon, a relic, a roulette wedge or chips.
-- The result is decided the moment the lever is pulled; the reels then spin to show it. With the Nudge cheat a
-- result that isn't a weapon waits: take it, or nudge it into one reroll. Leaving takes it.
local scene = require("src.core.scene")
local bus = require("src.audio.bus")
local transition = require("src.ui.transition")
local slotsLogic = require("src.game.slots")
local sprites = require("src.gfx.sprites")
local menu_list = require("src.ui.menu_list")
local chip_counter = require("src.ui.chip_counter")
local backdrop = require("src.ui.backdrop")
local colors = require("src.ui.colors")
local grace = require("src.ui.grace")
local juice = require("src.ui.juice")
local cheats = require("src.game.cheats")

local slotsScene = {}
local REEL_W, REEL_H, REEL_Y = 60, 60, 104
local REEL_GAP = 6
local STOP_AT = { 1.0, 1.45, 1.9, 2.3 } -- seconds after the pull when each reel stops (the 4th: Extra Reel)
local SPEED = 14                       -- symbols per second while spinning
local STRIP = { "sym_skull", "icon_dice", "relic_clover", "sym_seven", "icon_coin", "sym_horseshoe", "relic_watch", "icon_aura",
  "sym_chip", "relic_flask", "icon_deck", "relic_rabbit", "relic_card" }

function slotsScene:enter()
  bus.music("casino")
  self.t, self.spin, self.result, self.pending = 0, nil, nil, nil
  self.rig = cheats.rig(Game.save, "slots")
  self.nReels = self.rig.extra and 4 or 3
  self.grace = grace.new(0.3)
  self.reels = { "sym_seven", "sym_seven", "sym_seven", "sym_chip" }
  self:buildMenu()
end

-- Reel i's left edge: the reels sit centred, 3 of them or 4 with the Extra Reel.
local function reelX(n, i) return 320 - (n * REEL_W + (n - 1) * REEL_GAP) / 2 + (i - 1) * (REEL_W + REEL_GAP) end

function slotsScene:buildMenu()
  if self.pending then -- Nudge: the result waits for you
    self.list = menu_list.new({
      { label = "Take it", onConfirm = function() self:take() end },
      { label = "Nudge", onConfirm = function() self:nudge() end },
    }, { x = 240, y = 294, width = 160 })
    return
  end
  self.list = menu_list.new({
    { label = "Spin", onConfirm = function() self:pull() end,
      enabled = function() return not self.spin and slotsLogic.canSpin(Game.save) end,
      hint = not slotsLogic.canSpin(Game.save) and "Need a gold chip" or nil },
    { label = "Back", onConfirm = function() transition.go("casino", nil, { sfx = "door_out" }) end },
  }, { x = 240, y = 294, width = 160 })
end

function slotsScene:roll(r)
  self.spin = { t = 0, result = r, stopped = 0, offset = love.math.random(1, #STRIP) }
  self.result = nil
end

function slotsScene:pull()
  local r = slotsLogic.spin(Game.save, love.math.random, self.rig)
  if not r then return end
  Game.saveNow()
  self:roll(r)
  bus.play("slot_pull")
end

function slotsScene:take()
  if not self.pending then return end
  slotsLogic.take(Game.save, self.pending)
  Game.saveNow()
  self.pending = nil
  bus.play("slot_win")
  self:buildMenu()
end

function slotsScene:nudge()
  local r2 = slotsLogic.nudge(Game.save, self.pending, love.math.random, self.rig)
  Game.saveNow()
  self.pending = nil
  self:roll(r2)
  self:buildMenu()
  bus.play("bj_swap"); bus.play("slot_pull", { volume = 0.6 })
end

-- Leaving (or quitting) pays a result that was waiting on a nudge, or still on the reels: the gold chip is
-- already spent. take() pays a result only once.
function slotsScene:leave()
  if self.spin then slotsLogic.take(Game.save, self.spin.result) end
  if self.pending then slotsLogic.take(Game.save, self.pending); self.pending = nil end
  Game.saveNow()
end
slotsScene.quit = slotsScene.leave

-- Symbol showing on reel i while it spins (and the one sliding in below it), with the slide fraction.
local function spinningSymbols(spin, i)
  local pos = spin.offset + spin.t * SPEED + i * 3
  local idx = math.floor(pos)
  return STRIP[idx % #STRIP + 1], STRIP[(idx + 1) % #STRIP + 1], pos - idx
end

function slotsScene:update(dt)
  self.t = self.t + dt
  self.grace:update(dt)
  self.list:update(dt)
  local sp = self.spin
  if not sp then if self.result then self.result.t = self.result.t + dt end return end
  sp.t = sp.t + dt
  for i = sp.stopped + 1, self.nReels do
    if sp.t >= STOP_AT[i] then
      sp.stopped = i
      self.reels[i] = sp.result.reels[i]
      bus.play("slot_stop", { pitch = 0.9 + i * 0.08 })
    end
  end
  if sp.stopped == self.nReels and sp.t >= STOP_AT[self.nReels] + 0.25 then
    local r = sp.result
    self.spin, self.result = nil, { r = r, t = 0 }
    if r.kind == "weapon" or r.kind == "jackpot" then
      bus.play("plinko_jackpot"); bus.duck(1.2); juice.freeze(0.08); juice.shake(4, 0.35)
    elseif slotsLogic.canNudge(r, self.rig) then self.pending = r; bus.play("slot_stop", { pitch = 0.7 })
    else bus.play("slot_win") end
    self:buildMenu()
  end
end

function slotsScene:action(a)
  if a == "back" and not self.spin then self:take(); transition.go("casino", nil, { sfx = "door_out" }) return end
  if self.grace:ready() then self.list:action(a) end
end
function slotsScene:mousemoved(x, y) self.list:hover(x, y) end
function slotsScene:mousepressed(x, y, b) if b == 1 and self.grace:ready() then self.list:click(x, y) end end

local function drawReel(self, i)
  local x, y = reelX(self.nReels, i), REEL_Y
  colors.set("w"); love.graphics.rectangle("fill", x, y, REEL_W, REEL_H)
  love.graphics.setScissor(x, y, REEL_W, REEL_H)
  love.graphics.setColor(1, 1, 1, 1)
  local sp = self.spin
  if sp and i > sp.stopped then
    local a, b, f = spinningSymbols(sp, i)
    sprites.draw(a, x + REEL_W / 2, y + REEL_H / 2 + f * REEL_H, { sx = 3 })
    sprites.draw(b, x + REEL_W / 2, y + REEL_H / 2 + (f - 1) * REEL_H, { sx = 3 })
  else
    local bounce = 0
    if sp and i == sp.stopped then bounce = math.max(0, 1 - (sp.t - STOP_AT[i]) / 0.15) * 6 end
    sprites.draw(self.reels[i], x + REEL_W / 2, y + REEL_H / 2 + bounce, { sx = 3 })
  end
  love.graphics.setScissor()
  if i == 1 and not sp and self.rig.pity < 3 and #slotsLogic.lockedWeapons(Game.save) > 0
    and slotsLogic.pityLeft(Game.save, self.rig) == 0 then -- Held Reel: this one's holding a weapon for you
    colors.set("y"); love.graphics.rectangle("fill", x + 14, y + 2, 32, 9)
    love.graphics.setFont(Game.fonts.small); colors.set("k"); love.graphics.printf("HELD", x, y + 1, REEL_W, "center")
  end
  -- glass shading at the top and bottom of the window
  colors.set("k", 0.25); love.graphics.rectangle("fill", x, y, REEL_W, 8); love.graphics.rectangle("fill", x, y + REEL_H - 8, REEL_W, 8)
  colors.set("k"); love.graphics.rectangle("line", x + 0.5, y + 0.5, REEL_W - 1, REEL_H - 1)
end

function slotsScene:draw()
  backdrop.casino(self.t)
  love.graphics.setFont(Game.fonts.big)
  colors.set("y"); love.graphics.printf("SLOTS", 0, 18, 640, "center")
  -- cabinet (wider with the Extra Reel)
  local left, right = reelX(self.nReels, 1) - 22, reelX(self.nReels, self.nReels) + REEL_W + 22
  colors.set("y"); love.graphics.rectangle("fill", left, 72, right - left, 128, 6, 6)
  colors.set("r"); love.graphics.rectangle("fill", left + 4, 76, right - left - 8, 120, 4, 4)
  local bulbs = math.floor((right - left - 36) / 20)
  for i = 0, bulbs do -- marquee bulbs
    local on = math.floor(self.t * 6 + i) % 2 == 0 or self.spin ~= nil
    colors.set(on and "y" or "o", on and 1 or 0.5)
    love.graphics.circle("fill", left + 18 + i * 20, 87, 2.5)
  end
  for i = 1, self.nReels do drawReel(self, i) end
  -- payline
  colors.set("R", 0.8); love.graphics.rectangle("fill", left + 12, REEL_Y + REEL_H / 2, right - left - 24, 1)
  -- result
  if self.result then
    local r, k = self.result.r, math.min(1, self.result.t / 0.2)
    local big = r.kind == "weapon" or r.kind == "jackpot"
    love.graphics.setFont(Game.fonts.normal)
    colors.set("k", 0.7); love.graphics.rectangle("fill", 120, 208, 400, 44)
    colors.set(big and "y" or "w", k); love.graphics.printf(r.title, 120, 214 - (1 - k) * 6, 400, "center")
    love.graphics.setFont(Game.fonts.small)
    local desc = r.desc
    if self.pending then desc = "Take it, or nudge it for one more try."
    elseif r.extra then desc = desc .. "  +" .. r.extra .. " chips from the extra reel." end
    colors.set(self.pending and "P" or "G", k); love.graphics.printf(desc, 120, 236, 400, "center")
  else
    love.graphics.setFont(Game.fonts.small)
    colors.set("G")
    love.graphics.printf("Three of a kind: a new weapon.  Two charms: that relic.  Two sevens: a roulette wedge.  Two chips: chips.", 120, 214, 400, "center")
  end
  -- gold chips and pity, centred under the machine
  love.graphics.setFont(Game.fonts.normal)
  local goldText = Game.save.goldChips .. " gold chip" .. (Game.save.goldChips == 1 and "" or "s")
  local gw = Game.fonts.normal:getWidth(goldText) + 16
  love.graphics.setColor(1, 1, 1, 1)
  sprites.draw("chip_gold", 320 - gw / 2 + 5, 266, { sx = 1.5 })
  colors.set("y"); love.graphics.print(goldText, 320 - gw / 2 + 16, 258)
  love.graphics.setFont(Game.fonts.small)
  if #slotsLogic.lockedWeapons(Game.save) > 0 then
    local left = slotsLogic.pityLeft(Game.save, self.rig)
    colors.set("G"); love.graphics.printf(left == 0 and "Next spin: weapon guaranteed" or ("Weapon guaranteed within " .. (left + 1) .. " spins"), 0, 276, 640, "center")
  end
  love.graphics.setColor(1, 1, 1, 1)
  self.list:draw()
  chip_counter.draw(632, 8, Game.save.chips)
end

return slotsScene
