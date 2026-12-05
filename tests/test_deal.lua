local deal = require("src.game.deal")
local FIVE = { "sleight_of_hand", "weighted_felt", "lucky_streak", "comp_drinks", "house_edge" }
local function fill(s, level) for _, id in ipairs(FIVE) do s.passives[id] = level end end
local function distinct(c) return c[1].id ~= c[2].id and c[2].id ~= c[3].id and c[1].id ~= c[3].id end
return {
  new_state_takes_start_level = function() T.eq(deal.newState(3).weaponLevel, 3); T.eq(deal.newState().weaponLevel, 1) end,
  needed_curve = function() T.eq(deal.needed(0), 20); T.eq(deal.needed(2), 34) end,
  add_chips_carries_overflow = function() local s = deal.newState(); T.eq(deal.addChips(s, 47), 2); T.eq(s.meter, 0) end,
  add_chips_partial = function() local s = deal.newState(); T.eq(deal.addChips(s, 12), 0); T.eq(s.meter, 12); T.eq(deal.addChips(s, 8), 1); T.eq(s.meter, 0) end,
  draw_three_distinct = function() local s = deal.newState(); for i = 1, 30 do local c = deal.draw(s, seededRng(i)); T.eq(#c, 3); T.ok(distinct(c)) end end,
  passive_slot_limit = function()
    local s = deal.newState(); fill(s, 1)
    for i = 1, 50 do for _, c in ipairs(deal.draw(s, seededRng(i))) do T.ok(c.kind ~= "passive" or s.passives[c.id], "a sixth passive: " .. c.id) end end
  end,
  test_deal_fallbacks_when_maxed = function()
    local s = deal.newState(); s.weaponLevel = 8; fill(s, 5)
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
  weapon_card_always_offered = function()
    for seed = 1, 200 do
      local st = deal.newState(3, "deck")
      local found = 0; for _, c in ipairs(deal.draw(st, seededRng(seed))) do if c.kind == "weapon" then found = found + 1 end end
      T.eq(found, 1)
    end
  end,
  five_passive_slots_then_only_upgrades = function() -- Review Focus 2
    local st = deal.newState(8, "deck"); fill(st, 1)
    for _, c in ipairs(deal.candidates(st)) do T.ok(st.passives[c.id], "offered a sixth passive: " .. c.id) end
  end,
  maxed_weapon_and_passives_fall_back = function()
    local st = deal.newState(8, "deck"); fill(st, 5)
    for _, c in ipairs(deal.draw(st, seededRng(1))) do T.eq(c.kind, "fallback") end
  end,
  partner_card_carries_the_weapon_icon = function()
    local st = deal.newState(1, "dice")
    for _, c in ipairs(deal.candidates(st)) do
      if c.id == "weighted_felt" then T.eq(c.partner, "icon_dice") elseif c.kind == "passive" then T.eq(c.partner, nil) end
    end
  end,
  can_evolve_needs_max_and_partner = function()
    local st = deal.newState(7, "deck"); st.passives.sleight_of_hand = 1
    T.eq(deal.canEvolve(st), false)
    st.weaponLevel = 8; T.eq(deal.canEvolve(st), true)
    st.passives.sleight_of_hand = nil; T.eq(deal.canEvolve(st), false)
    st.passives.sleight_of_hand = 2; st.evolved = true; T.eq(deal.canEvolve(st), false)
  end,
  passives_remember_the_order_taken = function()
    local st = deal.newState(1, "deck")
    deal.apply(st, { kind = "passive", id = "soft_shoes" }); deal.apply(st, { kind = "passive", id = "house_edge" })
    deal.apply(st, { kind = "passive", id = "soft_shoes" })
    T.eq(#st.passiveOrder, 2); T.eq(st.passiveOrder[1], "soft_shoes"); T.eq(st.passiveOrder[2], "house_edge")
  end,
}
