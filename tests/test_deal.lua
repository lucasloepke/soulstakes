local deal = require("src.game.deal")
local function distinct(c) return c[1].id ~= c[2].id and c[2].id ~= c[3].id and c[1].id ~= c[3].id end
return {
  new_state_takes_start_level = function() T.eq(deal.newState(3).weaponLevel, 3); T.eq(deal.newState().weaponLevel, 1) end,
  needed_curve = function() T.eq(deal.needed(0), 5); T.eq(deal.needed(2), 13) end,
  add_chips_carries_overflow = function() local s = deal.newState(); T.eq(deal.addChips(s, 14), 2); T.eq(s.meter, 0) end,
  add_chips_partial = function() local s = deal.newState(); T.eq(deal.addChips(s, 3), 0); T.eq(s.meter, 3); T.eq(deal.addChips(s, 2), 1); T.eq(s.meter, 0) end,
  draw_three_distinct = function() local s = deal.newState(); for i = 1, 30 do local c = deal.draw(s, seededRng(i)); T.eq(#c, 3); T.ok(distinct(c)) end end,
  passive_slot_limit = function()
    local s = deal.newState(); s.passives.sleight_of_hand = 1
    for i = 1, 50 do for _, c in ipairs(deal.draw(s, seededRng(i))) do T.ok(c.id ~= "loaded_pockets") end end
  end,
  test_deal_fallbacks_when_maxed = function()
    local s = deal.newState(); s.weaponLevel = 8; s.passives.sleight_of_hand = 5
    local c = deal.draw(s, seededRng(3)); T.eq(#c, 3)
    for _, x in ipairs(c) do T.ok(x ~= nil and x.kind == "fallback") end
    T.ok(distinct(c))
  end,
  apply_weapon_levels_up = function() local s = deal.newState(); deal.apply(s, { kind = "weapon", id = "deck" }, {}); T.eq(s.weaponLevel, 2) end,
  apply_passive_new_then_level = function()
    local s = deal.newState(); local card = { kind = "passive", id = "loaded_pockets" }
    deal.apply(s, card, {}); deal.apply(s, card, {}); T.eq(s.passives.loaded_pockets, 2)
  end,
  apply_fallback_calls_run = function()
    local s = deal.newState(); local got
    deal.apply(s, { kind = "fallback", id = "heal", hp = 30 }, { onFallback = function(self, c) got = c.id end })
    T.eq(got, "heal")
  end,
  draw_cards_have_titles = function() for _, c in ipairs(deal.draw(deal.newState(), seededRng(9))) do T.ok(type(c.title) == "string" and type(c.desc) == "string") end end,
}
