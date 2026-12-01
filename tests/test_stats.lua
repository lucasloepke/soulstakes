local stats = require("src.game.stats")
return {
  defaults = function() local s = stats.compute({}, {}); T.eq(s.maxHp, 100); T.near(s.cooldownMult, 1); T.eq(s.magnetRadius, 24); T.eq(s.speed, 110) end,
  passive_and_upgrade_stack = function() local s = stats.compute({ magnet = 0.10 }, { loaded_pockets = 2 }); T.near(s.magnetRadius, 24 * 1.6, 1e-9) end,
  fire_rate_lowers_cooldown = function() local s = stats.compute({ fireRate = 0.04 }, { sleight_of_hand = 1 }); T.near(s.cooldownMult, 1 / 1.12, 1e-9) end,
  health_adds_flat = function() T.eq(stats.compute({ health = 20 }, {}).maxHp, 120) end,
}
