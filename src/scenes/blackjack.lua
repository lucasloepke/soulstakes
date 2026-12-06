-- The blackjack table: bet chips to make a weapon start runs at a higher level.
local scene = require("src.core.scene")
local bus = require("src.audio.bus")
local transition = require("src.ui.transition")
local cfg = require("data.blackjack")
local rules = require("src.blackjack.rules")
local bj = require("src.blackjack.table")
local weapons = require("data.weapons")
local sprites = require("src.gfx.sprites")
local menu_list = require("src.ui.menu_list")
local chip_counter = require("src.ui.chip_counter")
local backdrop = require("src.ui.backdrop")
local colors = require("src.ui.colors")
local grace = require("src.ui.grace")
local juice = require("src.ui.juice")
local cheats = require("src.game.cheats")

local blackjack = {}
local EXIT = "casino"
local REVEAL_EVERY = 0.35
local CW, CH = 28, 40
local RANKS = { "A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K" }
local RESULTS = {
  win = { "WIN!", "y" }, natural = { "BLACKJACK!", "y" }, push = { "PUSH", "w" },
  lose = { "LOSE", "R" }, surrender = { "SURRENDERED", "G" },
}

function blackjack:enter()
  bus.music("casino")
  self.t, self.hand, self.paid, self.result = 0, nil, 0, nil
  self.grace = grace.new(0.3)
  self.pop = 0
  self:buildMenu()
end

-- The weapon on the table: your selected starting weapon (the deck if it isn't unlocked).
local function weapon()
  local id = Game.save.startWeapon
  if weapons[id] and Game.save.unlocked[id] then return id end
  return "deck"
end
local function level() return Game.save.startLevels[weapon()] or 1 end

-- The next unlocked weapon after the current one, in display order; nil when only one is unlocked.
function blackjack.nextWeapon(save, current)
  local list = {}
  for _, id in ipairs(weapons.order) do if save.unlocked[id] then list[#list + 1] = id end end
  if #list < 2 then return nil end
  for i, id in ipairs(list) do if id == current then return list[i % #list + 1] end end
  return list[1]
end

function blackjack:buildMenu()
  local items
  if self.hand and self.hand.phase == "player" then
    items = {
      { label = "Hit", onConfirm = function() rules.hit(self.hand); bus.play("bj_card"); self:afterAction() end },
      { label = "Stand", onConfirm = function() rules.stand(self.hand); self:afterAction() end },
      { label = "Double", onConfirm = function() self.paid = bj.doDouble(Game.save, self.paid); bus.play("bj_bet"); rules.double(self.hand); bus.play("bj_card"); Game.saveNow(); self:afterAction() end,
        enabled = function() return bj.canDouble(Game.save, self.hand, self.paid) end,
        hint = rules.canDouble(self.hand) and ("Need " .. self.paid .. " chips") or nil },
      { label = "Surrender", onConfirm = function() rules.surrender(self.hand); self:afterAction() end,
        enabled = function() return rules.canSurrender(self.hand) end },
    }
    if cheats.has(Game.save, "card_swap") then -- the back room: once a hand, pick a card to trade
      items[#items + 1] = { label = "Swap", onConfirm = function() self.swapPick = #self.hand.player; bus.play("ui_press") end,
        enabled = function() return rules.canSwap(self.hand) end }
    end
  else
    local ok, why = bj.canWager(Game.save, weapon())
    items = {
      { label = "Deal", onConfirm = function() self:deal() end, enabled = function() return (bj.canWager(Game.save, weapon())) end,
        hint = why == "cap" and "Max level" or ("Need " .. bj.stake(Game.save) .. " chips") },
      { label = "Back", onConfirm = function() transition.go(EXIT, nil, { sfx = "door_out" }) end },
    }
    if blackjack.nextWeapon(Game.save, weapon()) then
      table.insert(items, 2, { label = "Switch weapon", onConfirm = function()
        Game.save.startWeapon = blackjack.nextWeapon(Game.save, weapon()); Game.saveNow()
        self.pop = 0.3; self:buildMenu(); self.list.selected = 2
      end })
    end
  end
  self.list = menu_list.new(items, { x = 452, y = #items >= 5 and 222 or 232, width = 150 }) -- room for Swap
end

-- Card Swap: trade your card i for the next one in the deck.
function blackjack:doSwap(i)
  self.swapPick = nil
  rules.swap(self.hand, i)
  bus.play("bj_swap"); bus.play("bj_card", { pitch = 1.1 })
  self.swapFlash = { i = i, t = 0.3 }
  self:afterAction()
end

function blackjack:deal()
  local ok, paid = bj.begin(Game.save, weapon())
  if not ok then return end
  Game.saveNow()
  self.paid, self.result, self.settled = paid, nil, false
  self.hand = rules.deal(rules.newDeck(love.math.random))
  bus.play("bj_bet"); bus.play("bj_card")
  self.shown = 1 -- dealer cards face up
  self.revealT = REVEAL_EVERY
  self.grace = grace.new(0.3)
  self:afterAction()
end

-- Called after every action; rebuilds the menu and, once the hand is over, starts the dealer reveal.
function blackjack:afterAction()
  if self.hand.phase == "done" and self.hand.outcome == "surrender" then self.shown = #self.hand.dealer end
  self:buildMenu()
  if self.hand.phase == "done" then self.list.items = {} end -- no buttons while the dealer reveals
end

function blackjack:settle()
  if self.settled then return end
  self.settled = true
  local h = self.hand
  local gained = bj.settle(Game.save, weapon(), h.outcome, self.paid)
  Game.saveNow()
  local r = RESULTS[h.outcome]
  local sub = ""
  if gained > 0 then sub = "+" .. gained .. (gained == 1 and " LEVEL" or " LEVELS"); self.pop = 0.6
  elseif h.outcome == "push" then sub = "Stake returned"
  elseif h.outcome == "surrender" then sub = "Half the stake back"
  elseif rules.value(h.player) > 21 then r = { "BUST", "R" } end
  self.result = { text = r[1], color = r[2], sub = sub, t = 0 }
  local sting = ({ win = "bj_win", natural = "bj_blackjack", push = "bj_push" })[h.outcome] or "bj_lose"
  bus.play(sting)
  if h.outcome == "natural" then juice.freeze(0.1); juice.shake(4, 0.25); bus.duck(1)
  elseif h.outcome == "win" then juice.shake(2, 0.15); bus.duck(1) end
  self.hand.phase = "settled"
  self:buildMenu()
  self.grace = grace.new(0.4) -- a confirm mashed through the reveal must not deal (and pay for) the next hand
end

function blackjack:update(dt)
  self.t = self.t + dt
  self.grace:update(dt)
  self.list:update(dt)
  self.pop = math.max(0, self.pop - dt)
  if self.swapFlash then self.swapFlash.t = self.swapFlash.t - dt; if self.swapFlash.t <= 0 then self.swapFlash = nil end end
  if self.result then self.result.t = self.result.t + dt end
  local h = self.hand
  if h and h.phase == "done" then
    self.revealT = self.revealT - dt
    if self.revealT <= 0 then
      if self.shown < #h.dealer then self.shown = self.shown + 1; self.revealT = REVEAL_EVERY; bus.play("bj_card", { pitch = 0.9 + self.shown * 0.05 })
      else self:settle() end
    end
  end
end

function blackjack:action(a)
  if a == "back" and self.swapPick then self.swapPick = nil; bus.play("ui_back") return end
  if a == "back" then
    if not self.hand or self.hand.phase == "settled" then transition.go(EXIT, nil, { sfx = "door_out" })
    else bus.play("ui_disabled") end -- can't leave mid-hand
    return
  end
  if self.hand and self.hand.phase == "done" then return end -- dealer is revealing; no buttons
  if self.swapPick then -- choosing the card to swap
    local n = #self.hand.player
    if a == "left" or a == "up" then self.swapPick = (self.swapPick - 2) % n + 1; bus.play("ui_hover")
    elseif a == "right" or a == "down" then self.swapPick = self.swapPick % n + 1; bus.play("ui_hover")
    elseif a == "confirm" and self.grace:ready() then self:doSwap(self.swapPick) end
    return
  end
  if a == "confirm" and not self.grace:ready() then return end
  self.list:action(a)
end

function blackjack:mousemoved(x, y) self.list:hover(x, y) end
function blackjack:mousepressed(x, y, b)
  if b ~= 1 or not self.grace:ready() then return end
  if self.swapPick then -- click the card to swap
    for i = 1, #self.hand.player do
      local cx = 48 + (i - 1) * 32
      if x >= cx and x <= cx + CW and y >= 220 and y <= 220 + CH then self:doSwap(i) return end
    end
    self.swapPick = nil
    return
  end
  self.list:click(x, y)
end

-- Leaving or quitting never loses a paid stake: finish the hand and settle it.
function blackjack:leave()
  local h = self.hand
  if h and h.phase ~= "settled" then rules.autoFinish(h); self:settle() end
end
blackjack.quit = blackjack.leave

-- peeked: a face-down card you can see through (Peek); drawn face up with a purple tint and an eye.
local function drawCard(c, x, y, hidden, peeked)
  colors.set("k"); love.graphics.rectangle("fill", x + 2, y + 2, CW, CH, 3, 3)
  if hidden and not peeked then
    colors.set("r"); love.graphics.rectangle("fill", x, y, CW, CH, 3, 3)
    colors.set("y")
    for i = 0, 3 do love.graphics.rectangle("line", x + 4.5 + i * 2, y + 4.5 + i * 3, CW - 9 - i * 4, CH - 9 - i * 6) end
  else
    colors.set("w"); love.graphics.rectangle("fill", x, y, CW, CH, 3, 3)
    local red = c.suit == "h" or c.suit == "d"
    colors.set(red and "R" or "k")
    love.graphics.setFont(Game.fonts.normal)
    love.graphics.print(RANKS[c.rank], x + 3, y + 1)
    love.graphics.setColor(1, 1, 1, 1)
    sprites.draw("suit_" .. c.suit, x + CW / 2, y + CH / 2 + 4, { sx = 2 })
  end
  if peeked then
    colors.set("P", 0.3); love.graphics.rectangle("fill", x, y, CW, CH, 3, 3)
    love.graphics.setColor(1, 1, 1, 1); sprites.draw("cheat_peek", x + CW - 7, y + 7, { sx = 0.6 })
  end
  colors.set(peeked and "P" or "k"); love.graphics.rectangle("line", x + 0.5, y + 0.5, CW - 1, CH - 1, 3, 3)
end

local function drawHand(cards, x, y, shownCount, peek)
  for i, c in ipairs(cards) do drawCard(c, x + (i - 1) * 32, y, i > shownCount, peek and i > shownCount) end
end

function blackjack:draw()
  backdrop.casino(self.t)
  -- felt table
  colors.set("n"); love.graphics.rectangle("fill", 14, 30, 410, 310, 20, 20)
  colors.set("r"); love.graphics.rectangle("fill", 22, 38, 394, 294, 16, 16)
  colors.set("y", 0.5); love.graphics.rectangle("line", 30.5, 46.5, 377, 277, 12, 12)
  love.graphics.setFont(Game.fonts.small)
  if not self.result then colors.set("y", 0.7); love.graphics.printf("DEALER STANDS ON 17  -  WINS PAY IN LEVELS", 22, 176, 394, "center") end
  local h = self.hand
  love.graphics.setFont(Game.fonts.normal)
  if h then
    local shown = h.phase == "player" and 1 or self.shown
    local save = Game.save
    drawHand(h.dealer, 48, 70, shown, h.phase == "player" and cheats.has(save, "peek"))
    drawHand(h.player, 48, 220, #h.player)
    if h.phase == "player" and cheats.has(save, "marked_deck") and h.deck[1] then -- Marked Deck: your next card
      local nx = 48 + #h.player * 32 + 14
      drawCard(h.deck[1], nx, 220, false)
      colors.set("P", 0.25); love.graphics.rectangle("fill", nx, 220, CW, CH, 3, 3)
      colors.set("P"); love.graphics.rectangle("line", nx + 0.5, 220.5, CW - 1, CH - 1, 3, 3)
      love.graphics.setFont(Game.fonts.small); love.graphics.printf("NEXT", nx - 6, 262, CW + 12, "center")
      love.graphics.setFont(Game.fonts.normal)
    end
    if self.swapPick then
      local sx = 48 + (self.swapPick - 1) * 32
      colors.set("y", 0.6 + 0.4 * math.sin(self.t * 8)); love.graphics.setLineWidth(2)
      love.graphics.rectangle("line", sx - 3, 217, CW + 6, CH + 6, 4, 4); love.graphics.setLineWidth(1)
      love.graphics.setFont(Game.fonts.small); colors.set("y")
      love.graphics.printf("PICK A CARD TO SWAP   [ENTER]   [ESC] CANCEL", 22, 300, 394, "center")
      love.graphics.setFont(Game.fonts.normal)
    end
    if self.swapFlash then
      local fx = 48 + (self.swapFlash.i - 1) * 32
      colors.set("w", self.swapFlash.t / 0.3); love.graphics.rectangle("fill", fx, 220, CW, CH, 3, 3)
    end
    local visible = {}
    for i = 1, math.min(shown, #h.dealer) do visible[i] = h.dealer[i] end
    local dv = rules.value(visible)
    local pv, soft = rules.value(h.player)
    colors.set("w")
    love.graphics.print("Dealer: " .. dv, 48, 52)
    if h.phase == "player" and cheats.has(save, "peek") then -- you know what he's really holding
      colors.set("P"); love.graphics.print("(really " .. rules.value(h.dealer) .. ")", 48 + Game.fonts.normal:getWidth("Dealer: " .. dv .. " "), 52)
      colors.set("w")
    end
    love.graphics.print("You: " .. pv .. (soft and pv < 21 and " (soft)" or "") .. (h.doubled and "  DOUBLED" or ""), 48, 202)
  else
    colors.set("G"); love.graphics.printf("Place your bet.", 22, 140, 394, "center")
  end
  if self.result then
    local r = self.result
    local s = 1 + math.max(0, 0.3 - r.t)
    love.graphics.setFont(Game.fonts.big)
    colors.set("k", 0.6); love.graphics.rectangle("fill", 22, 140, 394, 52)
    colors.set(r.color); love.graphics.printf(r.text, 22, 146, 394, "center")
    love.graphics.setFont(Game.fonts.normal)
    colors.set("w"); love.graphics.printf(r.sub, 22, 174, 394, "center")
  end
  -- right panel
  love.graphics.setFont(Game.fonts.big)
  colors.set("y"); love.graphics.printf("BLACKJACK", 430, 34, 200, "center")
  love.graphics.setColor(1, 1, 1, 1)
  sprites.draw(weapons[weapon()].icon, 470, 98, { sx = 2 + self.pop })
  love.graphics.setFont(Game.fonts.normal)
  colors.set("w"); love.graphics.print(weapons[weapon()].name, 494, 84)
  colors.set(self.pop > 0 and "y" or "G")
  love.graphics.print("Starts at Lv " .. level() .. "  (max " .. cfg.levelCap .. ")", 494, 100)
  colors.set("w")
  local stakeText = h and h.phase ~= "settled" and ("Bet: " .. self.paid .. " chips") or ("Stake: " .. bj.stake(Game.save) .. " chips")
  love.graphics.printf(stakeText, 430, 134, 200, "center")
  love.graphics.setFont(Game.fonts.small)
  colors.set("G")
  love.graphics.printf("Win: +1 start level\nBlackjack: +2   Push: stake back\nSurrender: half back", 430, 156, 200, "center")
  local tricks = {}
  for _, id in ipairs({ "peek", "marked_deck", "card_swap" }) do
    if cheats.has(Game.save, id) then tricks[#tricks + 1] = require("data.cheats").byId[id].name:upper() end
  end
  if #tricks > 0 then colors.set("P"); love.graphics.printf("CHEATS: " .. table.concat(tricks, ", "), 430, 210, 200, "center") end
  if Game.save.blackjack.lossStreak >= cfg.pityAfter then
    colors.set("y"); love.graphics.printf("Lucky streak: next win +2", 430, 197, 200, "center")
  end
  love.graphics.setColor(1, 1, 1, 1)
  self.list:draw()
  chip_counter.draw(632, 8, Game.save.chips)
end

return blackjack
