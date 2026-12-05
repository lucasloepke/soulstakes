-- Blackjack rules: one player hand vs the dealer. Hit / Stand / Double / Surrender. Pure.
local cfg = require("data.blackjack")
local rules = {}
local SUITS = { "h", "d", "s", "c" }

function rules.newDeck(rng)
  local d = {}
  for _, s in ipairs(SUITS) do for r = 1, 13 do d[#d + 1] = { rank = r, suit = s } end end
  for i = #d, 2, -1 do local j = rng(i); d[i], d[j] = d[j], d[i] end
  return d
end

-- Best total <= 21 if possible; soft = an Ace is counted as 11.
function rules.value(cards)
  local total, aces = 0, 0
  for _, c in ipairs(cards) do
    if c.rank == 1 then aces = aces + 1; total = total + 1
    else total = total + math.min(c.rank, 10) end
  end
  if aces > 0 and total + 10 <= 21 then return total + 10, true end
  return total, false
end

function rules.isNatural(cards) return #cards == 2 and rules.value(cards) == 21 end

local function draw(hand, who) table.insert(hand[who], table.remove(hand.deck, 1)) end

local function finish(hand, outcome) hand.phase, hand.outcome = "done", outcome end

local function resolve(hand)
  local p = rules.value(hand.player)
  while rules.value(hand.dealer) < cfg.dealerStandsOn do draw(hand, "dealer") end
  local d = rules.value(hand.dealer)
  if d > 21 or p > d then finish(hand, "win")
  elseif p == d then finish(hand, "push")
  else finish(hand, "lose") end
end

function rules.deal(deck)
  local hand = { deck = deck, player = {}, dealer = {}, phase = "player", doubled = false }
  draw(hand, "player"); draw(hand, "dealer"); draw(hand, "player"); draw(hand, "dealer")
  local pn, dn = rules.isNatural(hand.player), rules.isNatural(hand.dealer)
  if pn and dn then finish(hand, "push")
  elseif pn then finish(hand, "natural")
  elseif dn then finish(hand, "lose") end
  return hand
end

local function firstTwo(hand) return hand.phase == "player" and #hand.player == 2 end
function rules.canDouble(hand) return firstTwo(hand) end
function rules.canSurrender(hand) return firstTwo(hand) end

function rules.hit(hand)
  if hand.phase ~= "player" then return end
  draw(hand, "player")
  local t = rules.value(hand.player)
  if t > 21 then finish(hand, "lose") elseif t == 21 then resolve(hand) end
end

function rules.stand(hand) if hand.phase == "player" then resolve(hand) end end

function rules.double(hand)
  if not rules.canDouble(hand) then return end
  hand.doubled = true
  draw(hand, "player")
  if rules.value(hand.player) > 21 then finish(hand, "lose") else resolve(hand) end
end

-- Card Swap (the back room): once a hand, trade card i of yours for the next card in the deck.
function rules.canSwap(hand) return hand.phase == "player" and not hand.swapped end

function rules.swap(hand, i)
  if not rules.canSwap(hand) or not hand.player[i] then return end
  hand.swapped = true
  hand.player[i] = table.remove(hand.deck, 1)
  local t = rules.value(hand.player)
  if t > 21 then finish(hand, "lose") elseif t == 21 then resolve(hand) end
end

function rules.surrender(hand) if rules.canSurrender(hand) then finish(hand, "surrender") end end

function rules.autoFinish(hand) rules.stand(hand) end

return rules
