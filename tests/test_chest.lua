local chest = require("src.game.chest")
local deal = require("src.game.deal")
local weapons = require("data.weapons")
local FIVE = { "sleight_of_hand", "weighted_felt", "lucky_streak", "comp_drinks", "house_edge" }
local function fill(s, level) for _, id in ipairs(FIVE) do s.passives[id] = level end end

return {
  roll_odds = function()
    local rng, n = seededRng(31), { [1] = 0, [3] = 0, [5] = 0 }
    for _ = 1, 20000 do local c = chest.roll(rng); n[c] = n[c] + 1 end
    T.near(n[1] / 20000, 0.60, 0.02); T.near(n[3] / 20000, 0.30, 0.02); T.near(n[5] / 20000, 0.10, 0.02)
  end,
  chest_respects_max_levels = function()
    local s = deal.newState(weapons.deck.maxLevel - 1, "deck"); fill(s, 5)
    local r = chest.open(s, constRng(0.95))
    T.eq(r.count, 5); T.eq(#r.lines, 1); T.eq(r.fallback, 4)
    T.eq(s.weapons[1].level, weapons.deck.maxLevel); T.eq(s.passives.sleight_of_hand, 5); T.eq(s.passives.loaded_pockets, nil)
  end,
  chest_new_passive_only_with_free_slot = function()
    local rng = seededRng(5)
    for _ = 1, 200 do
      local s = deal.newState(1, "deck"); fill(s, 1)
      local r = chest.open(s, rng)
      for _, l in ipairs(r.lines) do T.ok(l.level ~= "NEW", "new passive with no free slot") end
      T.eq(s.passives.loaded_pockets, nil)
    end
  end,
  levels_rechecked_each_step = function()
    local s = deal.newState(weapons.deck.maxLevel - 2, "deck"); fill(s, 5)
    local r = chest.open(s, constRng(0.95))
    T.eq(#r.lines, 2); T.eq(r.fallback, 3); T.eq(s.weapons[1].level, weapons.deck.maxLevel)
  end,
  lines_carry_title_and_level = function()
    local s = deal.newState(1, "deck")
    local r = chest.open(s, constRng(0.1))
    T.eq(r.count, 1); T.eq(#r.lines, 1); T.ok(type(r.lines[1].title) == "string"); T.ok(type(r.lines[1].level) == "string")
  end,
  chest_evolves_when_it_can = function()
    local st = deal.newState(8, "deck"); st.passives.sleight_of_hand = 1
    local r = chest.open(st, seededRng(3))
    T.eq(r.evolution.to, "Stacked Deck"); T.eq(r.evolution.from, "Deck of Cards"); T.ok(st.weapons[1].evolved)
    T.eq(chest.open(st, seededRng(4)).evolution, nil) -- only once
  end,
  chest_without_partner_is_normal = function()
    local st = deal.newState(8, "deck")
    T.eq(chest.open(st, seededRng(3)).evolution, nil); T.eq(st.weapons[1].evolved, false)
  end,
  evolution_with_nothing_else_to_level = function() -- Review Focus 3
    local st = deal.newState(8, "deck"); fill(st, 5)
    local r = chest.open(st, seededRng(5))
    T.ok(r.evolution); T.eq(#r.lines, 0); T.eq(r.fallback, r.count - 1) -- the evolution took one slot
  end,
  start_at_max_level_evolves_on_first_chest = function() -- Review Focus 1
    local st = deal.newState(8, "coin"); st.passives.lucky_streak = 1
    for _, c in ipairs(deal.draw(st, seededRng(2))) do T.ok(c.kind ~= "weapon") end
    T.eq(chest.open(st, seededRng(2)).evolution.to, "Double Eagle")
  end,
  the_keyring_adds_a_level = function()
    local a, b = deal.newState(), deal.newState()
    local plain, keyed = chest.open(a, seededRng(12)), chest.open(b, seededRng(12), 1)
    T.eq(keyed.count, plain.count + 1)
    T.eq(keyed.roll, plain.roll); T.eq(keyed.bonus, 1); T.eq(plain.bonus, 0)
  end,
  -- 2026-12-06: "i roll 1, it says 2, and i get 3 ... ? the evolution should take one of the slots"
  evolution_takes_one_of_the_slots = function()
    local st = deal.newState(8, "deck"); st.passives.sleight_of_hand = 1
    local r = chest.open(st, constRng(0.1)) -- rolls a 1
    T.eq(r.roll, 1); T.eq(r.count, 1); T.ok(r.evolution); T.eq(#r.lines + r.fallback, 0)
    local st3 = deal.newState(8, "deck"); st3.passives.sleight_of_hand = 1
    local r3 = chest.open(st3, constRng(0.7), 1) -- rolls a 3, plus the Keyring
    T.eq(r3.count, 4); T.ok(r3.evolution); T.eq(#r3.lines + r3.fallback, 3)
  end,
}
