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
    T.eq(s.weaponLevel, weapons.deck.maxLevel); T.eq(s.passives.sleight_of_hand, 5); T.eq(s.passives.loaded_pockets, nil)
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
    T.eq(#r.lines, 2); T.eq(r.fallback, 3); T.eq(s.weaponLevel, weapons.deck.maxLevel)
  end,
  lines_carry_title_and_level = function()
    local s = deal.newState(1, "deck")
    local r = chest.open(s, constRng(0.1))
    T.eq(r.count, 1); T.eq(#r.lines, 1); T.ok(type(r.lines[1].title) == "string"); T.ok(type(r.lines[1].level) == "string")
  end,
}
