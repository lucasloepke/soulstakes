local weapon_stats = require("src.game.weapon_stats")
local stats = require("src.game.stats")
return {
  deck_level1 = function() local w = weapon_stats.deck(1, stats.compute({}, {})); T.eq(w.count, 3); T.eq(w.damage, 8); T.eq(w.pierce, 0); T.near(w.cooldown, 1.0) end,
  deck_level2_adds_card = function() T.eq(weapon_stats.deck(2, stats.compute({}, {})).count, 4) end,
  deck_level8 = function() local w = weapon_stats.deck(8, stats.compute({}, {})); T.eq(w.count, 6); T.near(w.damage, 12, 1e-9); T.eq(w.pierce, 2); T.near(w.cooldown, 0.85, 1e-9) end,
  deck_applies_global_damage = function() T.near(weapon_stats.deck(1, stats.compute({ damage = 0.5 }, {})).damage, 12, 1e-9) end,
}
