local deal = require("src.game.deal")
local FIVE = { "sleight_of_hand", "weighted_felt", "lucky_streak", "comp_drinks", "house_edge" }
local function fill(s, level) for _, id in ipairs(FIVE) do s.passives[id] = level end end
local function distinct(c) return c[1].id ~= c[2].id and c[2].id ~= c[3].id and c[1].id ~= c[3].id end
return {
  new_state_takes_start_level = function() T.eq(deal.newState(3).weapons[1].level, 3); T.eq(deal.newState().weapons[1].level, 1) end,
  needed_curve = function() T.eq(deal.needed(0), 20); T.eq(deal.needed(2), 34) end,
  add_chips_carries_overflow = function() local s = deal.newState(); T.eq(deal.addChips(s, 47), 2); T.eq(s.meter, 0) end,
  add_chips_partial = function() local s = deal.newState(); T.eq(deal.addChips(s, 12), 0); T.eq(s.meter, 12); T.eq(deal.addChips(s, 8), 1); T.eq(s.meter, 0) end,
  draw_three_distinct = function() local s = deal.newState(); for i = 1, 30 do local c = deal.draw(s, seededRng(i)); T.eq(#c, 3); T.ok(distinct(c)) end end,
  passive_slot_limit = function()
    local s = deal.newState(); fill(s, 1)
    for i = 1, 50 do for _, c in ipairs(deal.draw(s, seededRng(i))) do T.ok(c.kind ~= "passive" or s.passives[c.id], "a sixth passive: " .. c.id) end end
  end,
  test_deal_fallbacks_when_maxed = function()
    local s = deal.newState(); s.weapons[1].level = 8; fill(s, 5)
    local c = deal.draw(s, seededRng(3)); T.eq(#c, 3)
    for _, x in ipairs(c) do T.ok(x ~= nil and x.kind == "fallback") end
    T.ok(distinct(c))
  end,
  apply_weapon_levels_up = function() local s = deal.newState(); deal.apply(s, { kind = "weapon", id = "deck" }, {}); T.eq(s.weapons[1].level, 2) end,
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
    st.weapons[1].level = 8; T.eq(deal.canEvolve(st), true)
    st.passives.sleight_of_hand = nil; T.eq(deal.canEvolve(st), false)
    st.passives.sleight_of_hand = 2; st.weapons[1].evolved = true; T.eq(deal.canEvolve(st), false)
  end,
  passives_remember_the_order_taken = function()
    local st = deal.newState(1, "deck")
    deal.apply(st, { kind = "passive", id = "soft_shoes" }); deal.apply(st, { kind = "passive", id = "house_edge" })
    deal.apply(st, { kind = "passive", id = "soft_shoes" })
    T.eq(#st.passiveOrder, 2); T.eq(st.passiveOrder[1], "soft_shoes"); T.eq(st.passiveOrder[2], "house_edge")
  end,
  -- extra weapon slots (step 7a)
  one_slot_never_offers_another_weapon = function()
    local st = deal.newState(1, "deck", { slots = 1, pool = { { id = "dice", level = 1 } } })
    for _, c in ipairs(deal.candidates(st)) do T.ok(not c.new, "offered " .. c.id) end
  end,
  a_free_slot_offers_your_other_weapons_as_new = function()
    local st = deal.newState(1, "deck", { slots = 2, pool = { { id = "dice", level = 3 }, { id = "coin", level = 1 } } })
    local new = {}
    for _, c in ipairs(deal.candidates(st)) do if c.new then new[c.id] = c end end
    T.ok(new.dice and new.coin); T.eq(new.dice.level, "NEW"); T.eq(new.dice.kind, "weapon")
  end,
  taking_a_new_weapon_fills_the_slot_at_its_start_level = function()
    local st = deal.newState(1, "deck", { slots = 2, pool = { { id = "dice", level = 3 }, { id = "coin", level = 1 } } })
    local card; for _, c in ipairs(deal.candidates(st)) do if c.id == "dice" then card = c end end
    deal.apply(st, card, {})
    T.eq(#st.weapons, 2); T.eq(st.weapons[2].id, "dice"); T.eq(st.weapons[2].level, 3)
    for _, c in ipairs(deal.candidates(st)) do T.ok(not c.new, "slots full, yet offered " .. c.id) end
  end,
  weapons_level_together = function()
    local st = deal.newState(2, "deck", { slots = 2, pool = { { id = "dice", level = 1 } } })
    deal.apply(st, { kind = "weapon", id = "dice", new = true, startLevel = 1 }, {})
    local levels = {}; for _, c in ipairs(deal.candidates(st)) do if c.kind == "weapon" then levels[#levels + 1] = c end end
    T.eq(#levels, 1); T.eq(levels[1].title, "Every Weapon")
    deal.apply(st, levels[1], {})
    T.eq(st.weapons[1].level, 3); T.eq(st.weapons[2].level, 2)
  end,
  a_maxed_weapon_waits_while_the_others_level = function()
    local st = deal.newState(8, "deck", { slots = 2 })
    st.weapons[2] = { id = "dice", level = 3, evolved = false }
    local levels = {}; for _, c in ipairs(deal.candidates(st)) do if c.kind == "weapon" then levels[#levels + 1] = c end end
    T.eq(#levels, 1)
    deal.apply(st, levels[1], {})
    T.eq(st.weapons[1].level, 8); T.eq(st.weapons[2].level, 4)
    T.eq(deal.levelAll(st), st.weapons[2]); T.eq(st.weapons[2].level, 5)
  end,
  one_weapon_keeps_its_own_card = function()
    local st = deal.newState(3, "deck")
    local c = deal.candidates(st)[1]
    T.eq(c.title, "Deck of Cards"); T.eq(c.level, "Lv 3 > 4")
  end,
  a_draw_holds_one_weapon_card_at_least = function()
    for seed = 1, 100 do
      local st = deal.newState(1, "deck", { slots = 3, pool = { { id = "dice", level = 1 }, { id = "coin", level = 1 } } })
      local n = 0; for _, c in ipairs(deal.draw(st, seededRng(seed))) do if c.kind == "weapon" then n = n + 1 end end
      T.ok(n >= 1)
    end
  end,
  either_weapon_can_evolve = function()
    local st = deal.newState(8, "deck", { slots = 2 })
    st.weapons[2] = { id = "coin", level = 8, evolved = false }
    st.passives.lucky_streak = 1 -- the coin's partner
    T.eq(deal.canEvolve(st), true); T.eq(deal.evolvable(st).id, "coin")
  end,
  a_passive_shows_the_icon_of_the_weapon_it_evolves = function()
    local st = deal.newState(1, "deck", { slots = 2 })
    st.weapons[2] = { id = "dice", level = 1, evolved = false }
    for _, c in ipairs(deal.candidates(st)) do
      if c.id == "weighted_felt" then T.eq(c.partner, "icon_dice") end
      if c.id == "sleight_of_hand" then T.eq(c.partner, "icon_deck") end
    end
  end,
  four_cards_with_favor = function()
    local function ids(c) local seen = {}; for _, x in ipairs(c) do if seen[x.id] then return false end; seen[x.id] = true end; return true end
    for i = 1, 30 do
      local s = deal.newState(); local c = deal.draw(s, seededRng(i), 4)
      T.eq(#c, 4); T.ok(ids(c), "distinct")
      local w = 0; for _, x in ipairs(c) do if x.kind == "weapon" then w = w + 1 end end
      T.eq(w, 1, "the weapon card and three others")
    end
    T.eq(#deal.draw(deal.newState(), seededRng(1)), 3, "three without the relic")
  end,
  few_cards_left_still_fill_from_fallbacks_to_four = function()
    local s = deal.newState(); s.weapons[1].level = 8; fill(s, 5); s.passives.house_edge = 4
    local c = deal.draw(s, seededRng(2), 4)
    T.eq(#c, 4)
    local seen = {}; for _, x in ipairs(c) do T.ok(not seen[x.id], "no duplicate " .. x.id); seen[x.id] = true end
    local none = deal.newState(); none.weapons[1].level = 8; fill(none, 5)
    T.ok(#deal.draw(none, seededRng(2), 4) <= 4)
  end,
}
