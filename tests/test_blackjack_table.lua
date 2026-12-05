local bj = require("src.blackjack.table")
local rules = require("src.blackjack.rules")
local save = require("src.save")
local function memFs(files) files = files or {}; return { read = function(p) return files[p] end, write = function(p, s) files[p] = s end } end
return {
  stake_grows = function() local s = save.defaults(); T.eq(bj.stake(s), 50); s.blackjack.hands = 2; T.eq(bj.stake(s), 72) end,
  begin_pays_stake = function() local s = save.defaults(); s.chips = 200; local ok, paid = bj.begin(s, "deck"); T.eq(ok, true); T.eq(paid, 50); T.eq(s.chips, 150); T.eq(s.blackjack.hands, 1) end,
  begin_refuses_when_broke = function() local s = save.defaults(); s.chips = 10; T.eq(bj.begin(s, "deck"), false); T.eq(s.chips, 10); T.eq(s.blackjack.hands, 0) end,
  can_wager_reports_chips = function() local s = save.defaults(); s.chips = 10; local ok, why = bj.canWager(s, "deck"); T.eq(ok, false); T.eq(why, "chips") end,
  test_cannot_wager_at_cap = function() local s = save.defaults(); s.chips = 999; s.startLevels.deck = 3; local ok, why = bj.canWager(s, "deck"); T.eq(ok, false); T.eq(why, "cap"); T.eq(bj.begin(s, "deck"), false); T.eq(s.chips, 999) end,
  test_double_needs_chips = function() local s = save.defaults(); s.chips = 60; local _, paid = bj.begin(s, "deck"); local h = rules.deal(deckFrom({ 5, 9, 6, 7, 10 })); T.eq(bj.canDouble(s, h, paid), false) end,
  double_deducts_again = function() local s = save.defaults(); s.chips = 200; local _, paid = bj.begin(s, "deck"); local h = rules.deal(deckFrom({ 5, 9, 6, 7, 10 })); T.ok(bj.canDouble(s, h, paid)); T.eq(bj.doDouble(s, paid), 100); T.eq(s.chips, 100) end,
  win_adds_level = function() local s = save.defaults(); T.eq(bj.settle(s, "deck", "win", 25), 1); T.eq(s.startLevels.deck, 2); T.eq(s.blackjack.wins, 1) end,
  natural_adds_two = function() local s = save.defaults(); T.eq(bj.settle(s, "deck", "natural", 25), 2); T.eq(s.startLevels.deck, 3) end,
  test_natural_clamps_to_cap = function() local s = save.defaults(); s.startLevels.deck = 2; T.eq(bj.settle(s, "deck", "natural", 25), 1); T.eq(s.startLevels.deck, 3) end,
  pity_after_three_losses = function() local s = save.defaults(); for i = 1, 3 do bj.settle(s, "deck", "lose", 25) end; T.eq(s.blackjack.lossStreak, 3); T.eq(bj.settle(s, "deck", "win", 25), 2); T.eq(s.blackjack.lossStreak, 0) end,
  push_refunds = function() local s = save.defaults(); local _, refund = bj.settle(s, "deck", "push", 50); T.eq(refund, 50); T.eq(s.chips, 50) end,
  push_keeps_streak = function() local s = save.defaults(); bj.settle(s, "deck", "lose", 25); bj.settle(s, "deck", "push", 25); T.eq(s.blackjack.lossStreak, 1) end,
  lose_takes_nothing_back = function() local s = save.defaults(); local g, r = bj.settle(s, "deck", "lose", 25); T.eq(g, 0); T.eq(r, 0); T.eq(s.chips, 0); T.eq(s.startLevels.deck, 1) end,
  surrender_refunds_half_and_counts_as_loss = function() local s = save.defaults(); local _, r = bj.settle(s, "deck", "surrender", 25); T.eq(r, 12); T.eq(s.chips, 12); T.eq(s.blackjack.lossStreak, 1) end,
  old_save_gets_blackjack_defaults = function() local fs = memFs({ ["save.lua"] = "return {chips = 5}" }); local d = save.load(fs); T.eq(d.startLevels.deck, 1); T.eq(d.blackjack.hands, 0) end,
}
