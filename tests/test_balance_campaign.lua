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
  a_holstered_campaign_buys_the_holsters_first = function()
    local s = campaign.newSave(); s.chips = 3000
    campaign.spend(s, "deck", require("tools.balance.sim").rng(1), { holsters = true })
    T.eq(s.cheats.sleeve_holster, 1, "the sleeve first")
    T.ok(s.chips < 3000)
    s.chips = 14000; s.startLevels.deck = 3
    campaign.spend(s, "deck", require("tools.balance.sim").rng(2), { holsters = true })
    T.ok(s.chips < 14000, "no saving up: what the holster can't take goes to plinko")
    s.chips = 16000; s.cheats.hidden_holster = nil
    campaign.spend(s, "deck", require("tools.balance.sim").rng(3), { holsters = true })
    T.eq(s.cheats.hidden_holster, nil, "slot 3 waits for Lady Luck"); T.ok(s.chips < 16000, "spent on plinko instead")
  end,
  the_descent_buys_slot_three_after_lady_luck = function()
    local s = campaign.newSave(); s.cheats.sleeve_holster = 1; s.startLevels.deck = 3
    s.chips = 16000; s.circle.wins[2] = 1
    campaign.spend(s, "deck", require("tools.balance.sim").rng(3), { holsters = true })
    T.eq(s.cheats.hidden_holster, 1)
  end,
  a_campaign_without_slot_three_never_buys_it = function()
    local s = campaign.newSave(); s.chips = 30000; s.cheats.sleeve_holster = 1; s.startLevels.deck = 3
    campaign.spend(s, "deck", require("tools.balance.sim").rng(1), { holsters = true, maxSlots = 2 })
    T.eq(s.cheats.hidden_holster, nil); T.ok(s.chips < 30000, "spent on plinko instead")
  end,
  a_descent_carries_the_save_through_the_circles = function()
    local seen = {}
    local function play(o) -- wins on the second attempt in every circle
      seen[#seen + 1] = { circle = o.circle, slots = o.slots, pool = #o.pool, favor = o.save.bossRelics.favor }
      local n = 0; for _, x in ipairs(seen) do if x.circle == o.circle then n = n + 1 end end
      return { result = n == 2 and "won" or "died", haul = 20000 }
    end
    local d = campaign.descent({ seed = 1, play = play, holsters = true })
    T.eq(d.circles[1].wonBy, 2); T.eq(d.circles[2].wonBy, 2); T.eq(d.circles[3].wonBy, 2)
    T.eq(#seen, 6)
    T.eq(seen[1].slots, 1); T.ok(seen[#seen].slots == 3, "holsters bought on the way")
    T.ok(seen[#seen].pool >= 2, "the other weapons ride in the pool")
    T.eq(seen[5].favor, true, "Lady Luck's Favor held in circle 3")
    T.eq(d.save.circle.wins[3], 1)
    T.eq(d.save.chips > 0, true, "the Wallet's bigger hauls banked")
  end,
  a_descent_stops_at_a_circle_it_cannot_win = function()
    local d = campaign.descent({ seed = 1, attempts = 3, play = function(o)
      return { result = o.circle == 1 and "won" or "died", haul = 100 } end })
    T.eq(d.circles[1].wonBy, 1); T.eq(d.circles[2].wonBy, nil); T.eq(#d.circles[2].runs, 3); T.eq(d.circles[3], nil)
  end,
}
