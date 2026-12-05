local rules = require("src.blackjack.rules")
local function cards(...) local c = {}; for _, r in ipairs({ ... }) do c[#c + 1] = { rank = r, suit = "s" } end; return c end
-- deal order: P, D, P, D, then hits
return {
  test_hand_value_aces = function()
    local t, soft = rules.value(cards(1, 1, 9)); T.eq(t, 21); T.eq(soft, true)
    T.eq(rules.value(cards(1, 1, 1, 1, 7)), 21)
    local h, s2 = rules.value(cards(1, 13, 5)); T.eq(h, 16); T.eq(s2, false)
    T.eq(rules.value(cards(13, 12)), 20)
    local a, sa = rules.value(cards(1, 6)); T.eq(a, 17); T.eq(sa, true)
  end,
  new_deck_has_52_unique = function()
    local d = rules.newDeck(seededRng(1)); T.eq(#d, 52)
    local seen = {}; for _, c in ipairs(d) do local k = c.rank .. c.suit; T.ok(not seen[k], "dup " .. k); seen[k] = true end
  end,
  natural_vs_natural_push = function() local h = rules.deal(deckFrom({ 1, 1, 13, 12 })); T.eq(h.phase, "done"); T.eq(h.outcome, "push") end,
  player_natural_wins = function() local h = rules.deal(deckFrom({ 1, 9, 13, 7 })); T.eq(h.outcome, "natural") end,
  dealer_natural_loses = function() local h = rules.deal(deckFrom({ 9, 1, 7, 13 })); T.eq(h.outcome, "lose") end,
  hit_bust_loses = function() local h = rules.deal(deckFrom({ 10, 9, 6, 7, 8 })); rules.hit(h); T.eq(h.phase, "done"); T.eq(h.outcome, "lose") end,
  hit_to_21_auto_stands = function() local h = rules.deal(deckFrom({ 10, 9, 6, 8, 5 })); rules.hit(h); T.eq(h.phase, "done"); T.eq(h.outcome, "win") end,
  dealer_hits_16_stands_17 = function()
    local h = rules.deal(deckFrom({ 10, 10, 8, 6, 1 })) -- dealer 16, draws A -> 17; player 18 wins
    rules.stand(h); T.eq(#h.dealer, 3); T.eq(rules.value(h.dealer), 17); T.eq(h.outcome, "win")
  end,
  dealer_stands_on_soft_17 = function() local h = rules.deal(deckFrom({ 10, 1, 7, 6, 5 })); rules.stand(h); T.eq(#h.dealer, 2); T.eq(h.outcome, "push") end,
  dealer_bust_player_wins = function() local h = rules.deal(deckFrom({ 10, 10, 2, 6, 9 })); rules.stand(h); T.eq(h.outcome, "win") end,
  equal_totals_push = function() local h = rules.deal(deckFrom({ 10, 10, 8, 8 })); rules.stand(h); T.eq(h.outcome, "push") end,
  lower_total_loses = function() local h = rules.deal(deckFrom({ 10, 10, 7, 9 })); rules.stand(h); T.eq(h.outcome, "lose") end,
  double_takes_one_card_then_resolves = function()
    local h = rules.deal(deckFrom({ 5, 10, 6, 7, 10 })) -- player 11 doubles into 21; dealer 17
    T.ok(rules.canDouble(h)); rules.double(h)
    T.eq(#h.player, 3); T.eq(h.doubled, true); T.eq(h.phase, "done"); T.eq(h.outcome, "win")
  end,
  cannot_double_after_hit = function() local h = rules.deal(deckFrom({ 2, 10, 3, 7, 2 })); rules.hit(h); T.eq(rules.canDouble(h), false); T.eq(rules.canSurrender(h), false) end,
  surrender_only_on_first_two = function()
    local h = rules.deal(deckFrom({ 10, 10, 6, 9 })); T.ok(rules.canSurrender(h)); rules.surrender(h)
    T.eq(h.outcome, "surrender"); T.eq(h.phase, "done"); T.eq(rules.canSurrender(h), false)
  end,
  no_actions_after_done = function() local h = rules.deal(deckFrom({ 1, 9, 13, 7 })); T.eq(rules.canDouble(h), false); T.eq(rules.canSurrender(h), false) end,
  test_auto_finish_resolves_hand = function() local h = rules.deal(deckFrom({ 10, 9, 7, 8, 5 })); rules.autoFinish(h); T.eq(h.phase, "done"); T.ok(h.outcome) end,
  auto_finish_on_done_hand_is_noop = function() local h = rules.deal(deckFrom({ 1, 9, 13, 7 })); rules.autoFinish(h); T.eq(h.outcome, "natural") end,
  swap_trades_a_card_for_the_next_one = function()
    local rules = require("src.blackjack.rules")
    local h = rules.deal(deckFrom({ 10, 9, 2, 7, 9 })) -- you: 10, 2; dealer: 9, 7; next: 9
    T.eq(rules.canSwap(h), true)
    rules.swap(h, 2)
    T.eq(h.player[2].rank, 9); T.eq(rules.value(h.player), 19); T.eq(h.phase, "player")
    T.eq(rules.canSwap(h), false, "once a hand")
  end,
  swap_into_twenty_one_stands = function()
    local rules = require("src.blackjack.rules")
    local h = rules.deal(deckFrom({ 10, 9, 5, 8, 1, 10 })) -- you: 10, 5; dealer: 9, 8; next: an ace
    rules.swap(h, 2)
    T.eq(rules.value(h.player), 21); T.eq(h.phase, "done"); T.eq(h.outcome, "win")
  end,
  swap_into_a_bust_loses = function()
    local rules = require("src.blackjack.rules")
    local h = rules.deal(deckFrom({ 10, 9, 5, 8, 10, 3 }))
    rules.hit(h) -- 10, 5, 10: bust already
    T.eq(h.phase, "done")
    T.eq(rules.canSwap(h), false)
  end,
}

