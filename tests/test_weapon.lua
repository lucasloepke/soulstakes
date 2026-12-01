local weapon_stats = require("src.game.weapon_stats")
local stats = require("src.game.stats")
local base = function() return stats.compute({}, {}) end
return {
  deck_level1_is_one_card = function() local w = weapon_stats.deck(1, base()); T.eq(w.count, 1); T.eq(w.damage, 10); T.eq(w.pierce, 0); T.near(w.cooldown, 0.8) end,
  deck_level2_adds_card = function() T.eq(weapon_stats.deck(2, base()).count, 2) end,
  deck_level4_three_cards = function() T.eq(weapon_stats.deck(4, base()).count, 3) end,
  deck_level8 = function() local w = weapon_stats.deck(8, base()); T.eq(w.count, 5); T.near(w.damage, 12.5, 1e-9); T.eq(w.pierce, 2); T.near(w.cooldown, 0.68, 1e-9) end,
  deck_applies_global_damage = function() T.near(weapon_stats.deck(1, stats.compute({ damage = 0.5 }, {})).damage, 15, 1e-9) end,
  every_level_has_text = function() local d = require("data.weapons").deck; for n = 2, d.maxLevel do T.ok(d.pathText[n], "level " .. n) end end,
}
