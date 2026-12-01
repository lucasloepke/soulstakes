-- Blackjack table economy: stakes, wagering, and settling a hand into the save. Pure.
local cfg = require("data.blackjack")
local economy = require("src.game.economy")
local rules = require("src.blackjack.rules")
local bj = {}

function bj.stake(save) return economy.price(cfg.baseStake, cfg.growth, save.blackjack.hands) end

function bj.canWager(save, weaponId)
  if (save.startLevels[weaponId] or 1) >= cfg.levelCap then return false, "cap" end
  if save.chips < bj.stake(save) then return false, "chips" end
  return true
end

-- Pays the stake for a new hand. Returns ok, paid.
function bj.begin(save, weaponId)
  if not bj.canWager(save, weaponId) then return false end
  local paid = bj.stake(save)
  save.chips = save.chips - paid
  save.blackjack.hands = save.blackjack.hands + 1
  return true, paid
end

function bj.canDouble(save, hand, paid) return rules.canDouble(hand) and save.chips >= paid end

function bj.doDouble(save, paid)
  save.chips = save.chips - paid
  return paid * 2
end

-- Applies a finished hand. Returns levelsGained (after the cap), refund.
function bj.settle(save, weaponId, outcome, paid)
  local b = save.blackjack
  local gained, refund = 0, 0
  if outcome == "win" or outcome == "natural" then
    local want = (outcome == "natural" or b.lossStreak >= cfg.pityAfter) and 2 or 1
    local level = save.startLevels[weaponId] or 1
    local new = math.min(cfg.levelCap, level + want)
    gained = new - level
    save.startLevels[weaponId] = new
    b.lossStreak, b.wins = 0, b.wins + 1
  elseif outcome == "push" then
    refund = paid
  elseif outcome == "surrender" then
    refund = math.floor(paid / 2)
    b.lossStreak = b.lossStreak + 1
  else -- lose
    b.lossStreak = b.lossStreak + 1
  end
  save.chips = save.chips + refund
  return gained, refund
end

return bj
