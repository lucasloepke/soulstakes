-- Campaigns: attempts on one save, banking each haul as the game does and spending it the way a typical
-- player would between attempts (blackjack on the weapon until capped, then plinko). See the balancing spec.
local balance = require("data.balance")
local economy = require("src.game.economy")
local bj = require("src.blackjack.table")
local rules = require("src.blackjack.rules")
local board = require("src.plinko.board")
local plinkoCfg = require("data.plinko")
local sim = require("tools.balance.sim")
local bots = require("tools.balance.bots")
local campaign = {}

function campaign.newSave() return require("src.save").defaults() end

-- A win keeps the haul, a death (or a timed-out boss) keeps deathKeep of it; never double or nothing.
function campaign.bank(save, T)
  save.chips = save.chips + economy.bank(T.haul, T.result == "won", balance.deathKeep, false)
end

-- Basic strategy: double on 10-11 when allowed and affordable, hit below 17, else stand.
local function playHand(save, weaponId, rng)
  local ok, paid = bj.begin(save, weaponId)
  if not ok then return false end
  local hand = rules.deal(rules.newDeck(rng))
  while hand.phase == "player" do
    local v = rules.value(hand.player)
    if (v == 10 or v == 11) and bj.canDouble(save, hand, paid) then
      paid = bj.doDouble(save, paid); rules.double(hand)
    elseif v < 17 then rules.hit(hand)
    else rules.stand(hand) end
  end
  bj.settle(save, weaponId, hand.outcome, paid)
  return true
end

function campaign.spend(save, weaponId, rng)
  while bj.canWager(save, weaponId) do playHand(save, weaponId, rng) end
  local b = board.new(plinkoCfg, 0, 0)
  while board.tryBuy(save, plinkoCfg) do
    board.dropBall(b, plinkoCfg.dropMin + rng() * (plinkoCfg.dropMax - plinkoCfg.dropMin))
    for _, l in ipairs(board.settle(b, rng)) do board.award(save, plinkoCfg.buckets[l.bucketIndex]) end
  end
end

-- opt: weapon, seed, bot ("typical"), attempts (3), maxTime (tests). Stops after the first win.
function campaign.run(opt)
  local wid, attempts = opt.weapon or "deck", opt.attempts or 3
  local save = campaign.newSave()
  local out = { runs = {} }
  for i = 1, attempts do
    local seed = (opt.seed or 1) * 1000 + i
    local rng = sim.rng(seed)
    local T = sim.run({ weapon = wid, seed = seed, save = save, maxTime = opt.maxTime,
      bot = bots.new(opt.bot or "typical", wid, rng) })
    out.runs[i] = T
    if T.result == "won" then out.wonBy = i break end
    campaign.bank(save, T)
    campaign.spend(save, wid, sim.rng(seed + 7))
  end
  out.save = save
  return out
end

return campaign
