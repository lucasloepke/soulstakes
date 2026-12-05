local campaign = require("tools.balance.campaign")
return {
  spending_nothing_with_no_chips = function()
    local s = campaign.newSave()
    campaign.spend(s, "deck", seededRng(1))
    T.eq(s.chips, 0); T.eq(s.ballsBought, 0); T.eq(s.blackjack.hands, 0)
  end,
  blackjack_stops_at_the_cap = function()
    local s = campaign.newSave(); s.chips = 10000; s.startLevels.deck = 3
    campaign.spend(s, "deck", seededRng(1))
    T.eq(s.blackjack.hands, 0); T.ok(s.ballsBought > 0)
  end,
  blackjack_never_passes_the_cap = function()
    local s = campaign.newSave(); s.chips = 100000
    campaign.spend(s, "deck", seededRng(4))
    T.ok(s.startLevels.deck <= 3, "Lv " .. s.startLevels.deck)
  end,
  plinko_spends_down_the_chips = function()
    local s = campaign.newSave(); s.startLevels.deck = 3; s.chips = 500
    campaign.spend(s, "deck", seededRng(2))
    T.ok(s.ballsBought > 0)
    T.ok(s.chips < require("src.plinko.board").nextPrice(s, require("data.plinko")))
    local any = 0; for _, v in pairs(s.upgrades) do any = any + v end
    T.ok(any > 0)
  end,
  a_death_banks_three_quarters = function()
    local s = campaign.newSave()
    campaign.bank(s, { haul = 1000, result = "died" }); T.eq(s.chips, 750)
    campaign.bank(s, { haul = 1000, result = "won" }); T.eq(s.chips, 1750)
  end,
  cap_is_three = function() T.eq(require("data.blackjack").levelCap, 3) end,
  a_campaign_stops_at_its_first_win = function()
    local c = campaign.run({ weapon = "deck", seed = 1, bot = "strong", attempts = 2, maxTime = 20 })
    T.eq(#c.runs, 2); T.eq(c.wonBy, nil)
  end,
}
