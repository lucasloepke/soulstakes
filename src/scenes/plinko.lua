-- The plinko table: aim the dropper, pay per ball, every bucket pays a permanent stat.
local scene = require("src.core.scene")
local bus = require("src.audio.bus")
local transition = require("src.ui.transition")
local cfg = require("data.plinko")
local board = require("src.plinko.board")
local sprites = require("src.gfx.sprites")
local menu_list = require("src.ui.menu_list")
local chip_counter = require("src.ui.chip_counter")
local backdrop = require("src.ui.backdrop")
local colors = require("src.ui.colors")
local grace = require("src.ui.grace")
local juice = require("src.ui.juice")

local plinko = {}
local BX, BY = 96, 46          -- board origin on screen
local DROPPER_SPEED = 120

function plinko:enter()
  bus.music("casino")
  self.t = 0
  self.grace = grace.new(0.3) -- the click/press that opened the table must not buy a ball
  self.dragging = false
  self.board = board.new(cfg, BX, BY)
  self.minX, self.maxX = cfg.dropMin, cfg.dropMax
  self.dropX = self.board.width / 2
  self.popups, self.flash, self.priceShake = {}, {}, 0
  self.lastWin = nil
  self.list = menu_list.new({
    { label = "Drop Ball", onConfirm = function() self:drop() end,
      enabled = function() return Game.save.chips >= board.nextPrice(Game.save, cfg) end, hint = "Not enough chips" },
    { label = "Back", onConfirm = function() transition.go("casino", nil, { sfx = "door_out" }) end },
  }, { x = 420, y = 236, width = 150 })
  self.list.selected = 1 -- stay on Drop Ball even when broke; pressing it then shakes the price
end

function plinko:drop()
  self.dragging = false -- a keyboard drop ends any drag, so the release can't buy a second ball
  local ok = board.tryBuy(Game.save, cfg)
  if not ok then self.priceShake = 0.4; bus.play("ui_disabled") return end
  bus.play("chip_grey", { pitch = 0.8 })
  Game.saveNow()
  board.dropBall(self.board, self.dropX + (love.math.random() - 0.5) * 2 * cfg.dropJitter)
end

function plinko:update(dt)
  self.t = self.t + dt
  self.grace:update(dt)
  self.list:update(dt)
  local dx = 0
  if love.keyboard.isDown("left", "a") then dx = dx - 1 end
  if love.keyboard.isDown("right", "d") then dx = dx + 1 end
  for _, j in ipairs(love.joystick.getJoysticks()) do
    if j:isGamepad() then
      local ax = j:getGamepadAxis("leftx")
      if math.abs(ax) > 0.2 then dx = dx + ax end
      if j:isGamepadDown("dpleft") then dx = dx - 1 end
      if j:isGamepadDown("dpright") then dx = dx + 1 end
    end
  end
  self.dropX = math.max(self.minX, math.min(self.maxX, self.dropX + dx * DROPPER_SPEED * dt))
  for _, hit in ipairs(board.step(self.board, dt * cfg.simSpeed, love.math.random, function(ball)
    if (ball.tickT or 0) <= self.t then
      ball.tickT = self.t + 0.03
      bus.play("plinko_peg", { pitch = 0.9 + love.math.random() * 0.3 })
    end
  end)) do
    local bucket = cfg.buckets[hit.bucketIndex]
    board.award(Game.save, bucket)
    Game.saveNow()
    local cx = (hit.bucketIndex - 0.5) * cfg.pegSpacing
    self.popups[#self.popups + 1] = { x = cx, y = self.board.bottom, t = 0, text = bucket.label, big = hit.bucketIndex == 1 or hit.bucketIndex == #cfg.buckets }
    self.flash[hit.bucketIndex] = 0.4
    self.lastWin = bucket.label
    if self.popups[#self.popups].big then juice.freeze(0.08); juice.shake(3, 0.2); bus.play("plinko_jackpot"); bus.duck(1)
    else bus.play("plinko_bucket", { pitch = 0.95 + love.math.random() * 0.1 }) end
  end
  for i = #self.popups, 1, -1 do
    local p = self.popups[i]
    p.t = p.t + dt
    if p.t > 1 then table.remove(self.popups, i) end
  end
  for k, v in pairs(self.flash) do self.flash[k] = v > dt and v - dt or nil end
  self.priceShake = math.max(0, self.priceShake - dt)
end

-- Leaving the table (or quitting the game) still pays out every ball in flight.
function plinko:leave()
  for _, hit in ipairs(board.settle(self.board, love.math.random)) do board.award(Game.save, cfg.buckets[hit.bucketIndex]) end
  Game.saveNow()
end
plinko.quit = plinko.leave

function plinko:action(a)
  if a == "back" then transition.go("casino", nil, { sfx = "door_out" }) return end
  if a == "left" or a == "right" then return end -- dropper is moved in update()
  if a == "confirm" and not self.grace:ready() then return end
  if a == "confirm" and self.list.selected == 1 and Game.save.chips < board.nextPrice(Game.save, cfg) then
    self.priceShake = 0.4; bus.play("ui_disabled") return
  end
  self.list:action(a)
end

local function inBoard(self, x, y)
  return x >= BX - 8 and x <= BX + self.board.width + 8 and y >= BY - 20 and y <= BY + self.board.bottom
end

local function aimAt(self, x) self.dropX = math.max(self.minX, math.min(self.maxX, x - BX)) end

-- Mouse: press on the board and drag to aim; release over the board to drop. Hovering never moves the dropper.
function plinko:mousemoved(x, y)
  self.list:hover(x, y)
  if self.dragging then aimAt(self, x) end
end

function plinko:mousepressed(x, y, b)
  if b ~= 1 or not self.grace:ready() then return end
  if inBoard(self, x, y) then self.dragging = true; aimAt(self, x); bus.play("ui_hover") return end
  self.list:click(x, y)
end

function plinko:mousereleased(x, y, b)
  if b ~= 1 or not self.dragging then return end
  self.dragging = false
  if inBoard(self, x, y) then self:drop() end
end

function plinko:draw()
  backdrop.draw(self.t)
  local b = self.board
  local sx, sy = 0, 0
  love.graphics.push()
  love.graphics.translate(BX + sx, BY + sy)
  -- cabinet
  colors.set("k", 0.85); love.graphics.rectangle("fill", -b.pad - 8, -24, b.width + 2 * b.pad + 16, b.bottom + 64)
  colors.set("y"); love.graphics.rectangle("line", -b.pad - 7.5, -23.5, b.width + 2 * b.pad + 15, b.bottom + 63)
  -- drop zone + dropper
  colors.set("d"); love.graphics.rectangle("fill", self.minX - 6, -14, self.maxX - self.minX + 12, 4)
  love.graphics.setColor(1, 1, 1, 1)
  sprites.draw("ball", self.dropX, -12 + math.sin(self.t * 4))
  colors.set("o", 0.5); love.graphics.line(self.dropX + 0.5, -4, self.dropX + 0.5, 20)
  love.graphics.setColor(1, 1, 1, 1)
  for _, p in ipairs(b.pegs) do sprites.draw("peg", p.x, p.y) end
  -- buckets
  local s = cfg.pegSpacing
  love.graphics.setFont(Game.fonts.small)
  for i, bucket in ipairs(cfg.buckets) do
    local x = (i - 1) * s
    local edge = i == 1 or i == #cfg.buckets
    colors.set(self.flash[i] and "w" or (edge and "y" or "r"), self.flash[i] and 0.9 or 0.8)
    love.graphics.rectangle("fill", x + 1, b.bottom, s - 2, 30)
    colors.set("k")
    love.graphics.printf(bucket.short, x, b.bottom + 6, s, "center")
    local amt = bucket.amount < 1 and (math.floor(bucket.amount * 100 + 0.5) .. "%") or ("+" .. bucket.amount)
    love.graphics.printf(amt, x, b.bottom + 17, s, "center")
  end
  love.graphics.setColor(1, 1, 1, 1)
  for _, ball in ipairs(b.balls) do sprites.draw("ball", ball.x, ball.y) end
  for _, p in ipairs(self.popups) do
    colors.set(p.big and "y" or "w", 1 - p.t)
    love.graphics.setFont(p.big and Game.fonts.normal or Game.fonts.small)
    love.graphics.printf(p.text, p.x - 60, p.y - 12 - p.t * 40, 120, "center")
  end
  love.graphics.pop()
  -- right panel
  love.graphics.setFont(Game.fonts.big)
  colors.set("y"); love.graphics.printf("PLINKO", 400, 40, 190, "center")
  love.graphics.setFont(Game.fonts.normal)
  local price = board.nextPrice(Game.save, cfg)
  local px = self.priceShake > 0 and math.floor(math.sin(self.priceShake * 60) * 3) or 0
  colors.set(self.priceShake > 0 and "R" or "w")
  love.graphics.printf("Next ball: " .. price .. " chips", 400 + px, 90, 190, "center")
  love.graphics.setFont(Game.fonts.small)
  colors.set("G")
  love.graphics.printf("Every bucket pays a permanent upgrade.\nGold edge buckets pay double.\n\nLEFT/RIGHT or drag on the board to aim\nENTER or release to drop", 400, 116, 190, "center")
  if self.lastWin then colors.set("y"); love.graphics.printf("Last win: " .. self.lastWin, 400, 200, 190, "center") end
  love.graphics.setColor(1, 1, 1, 1)
  self.list:draw()
  chip_counter.draw(632, 8, Game.save.chips)
end

return plinko
