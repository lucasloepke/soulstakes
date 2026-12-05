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
local circles = require("src.game.circles")
local cheats = require("src.game.cheats")
local weaponDefs = require("data.weapons")
local campaign = {}

function campaign.newSave() return require("src.save").defaults() end

-- A win keeps the haul, a death (or a timed-out boss) keeps deathKeep of it; never double or nothing.
-- The Whale's Wallet makes the haul bigger before it's banked, as the run's end does.
function campaign.bank(save, T)
  local haul = math.floor(T.haul * circles.haulMult(save) + 0.5)
  save.chips = save.chips + economy.bank(haul, T.result == "won", balance.deathKeep, false)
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

-- opt.holsters: buy the Sleeve Holster, then the Hidden Holster (unless opt.maxSlots is 2), the moment they're
-- affordable; no saving up (saving cost the plinko upgrades and won nothing back: see backlog/balancing.md).
function campaign.spend(save, weaponId, rng, opt)
  opt = opt or {}
  local function nextHolster()
    if not opt.holsters then return nil end
    if not cheats.has(save, "sleeve_holster") then return "sleeve_holster" end
    if (opt.maxSlots or 3) >= 3 and not cheats.has(save, "hidden_holster") then return "hidden_holster" end
  end
  local h = nextHolster()
  while h and cheats.buy(save, h) do h = nextHolster() end
  while bj.canWager(save, weaponId) do playHand(save, weaponId, rng) end
  local b = board.new(plinkoCfg, 0, 0)
  while board.tryBuy(save, plinkoCfg) do
    board.dropBall(b, plinkoCfg.dropMin + rng() * (plinkoCfg.dropMax - plinkoCfg.dropMin))
    for _, l in ipairs(board.settle(b, rng)) do board.award(save, plinkoCfg.buckets[l.bucketIndex]) end
  end
end

-- The weapons a free slot can take: every other weapon won (as the run builds it).
function campaign.pool(save, wid)
  local pool = {}
  for _, id in ipairs(weaponDefs.order) do
    if id ~= wid and save.unlocked[id] then pool[#pool + 1] = { id = id, level = save.startLevels[id] or 1 } end
  end
  return pool
end

-- A descent: one save carried through the circles, as a player would. Each circle is attempted until its boss falls
-- (at most opt.attempts, 10), banking and spending between attempts; a first win pays the boss relic and opens the
-- next circle. opt: seed, bot ("typical"), weapon ("deck"), holsters (buy them), maxSlots (2: never slot 3),
-- unlock (weapons won at the slots before the descent; default dice and coin), circles (3), play (tests: sim.run).
-- Returns { circles = { [n] = { runs, wonBy } }, save }.
function campaign.descent(opt)
  local wid, cap = opt.weapon or "deck", opt.attempts or 10
  local play = opt.play or sim.run
  local save = campaign.newSave()
  for _, id in ipairs(opt.unlock or { "dice", "coin" }) do save.unlocked[id] = true end
  local out = { circles = {}, save = save }
  local k = 0
  for n = 1, opt.circles or circles.count() do
    local c = { runs = {} }
    out.circles[n] = c
    for i = 1, cap do
      k = k + 1
      local seed = (opt.seed or 1) * 1000 + k
      local rng = sim.rng(seed)
      local slots = math.min(opt.maxSlots or 3, cheats.weaponSlots(save))
      local T = play({ weapon = wid, seed = seed, save = save, circle = n, maxTime = opt.maxTime,
        slots = slots, pool = campaign.pool(save, wid), bot = bots.new(opt.bot or "typical", wid, rng) })
      T.slots = slots
      c.runs[i] = T
      campaign.bank(save, T)
      if T.result == "won" then c.wonBy = i; circles.recordWin(save, n) end
      campaign.spend(save, wid, sim.rng(seed + 7), { holsters = opt.holsters, maxSlots = opt.maxSlots })
      if c.wonBy then break end
    end
    if not c.wonBy then break end
  end
  return out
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
