local stats = require("src.game.stats")
return {
  defaults = function() local s = stats.compute({}, {}); T.eq(s.maxHp, 100); T.near(s.cooldownMult, 1); T.eq(s.magnetRadius, 24); T.eq(s.speed, 110) end,
  passive_and_upgrade_stack = function() local s = stats.compute({ magnet = 0.10 }, { loaded_pockets = 2 }); T.near(s.magnetRadius, 24 * 1.6, 1e-9) end,
  fire_rate_lowers_cooldown = function() local s = stats.compute({ fireRate = 0.04 }, { sleight_of_hand = 1 }); T.near(s.cooldownMult, 1 / 1.12, 1e-9) end,
  health_adds_flat = function() T.eq(stats.compute({ health = 20 }, {}).maxHp, 120) end,
  passives_feed_every_stat = function()
    local s0 = stats.compute({}, {})
    T.eq(s0.critChance, 0); T.eq(s0.regen, 0); T.eq(s0.armor, 0)
    local s = stats.compute({}, { weighted_felt = 2, lucky_streak = 3, comp_drinks = 5, house_edge = 1, bouncers_vest = 4, soft_shoes = 5 })
    T.near(s.areaMult, 1.2, 1e-9); T.near(s.critChance, 0.15, 1e-9); T.near(s.regen, 1.0, 1e-9)
    T.near(s.damageMult, 1.08, 1e-9); T.near(s.armor, 0.24, 1e-9); T.near(s.speed, s0.speed * 1.30, 1e-9)
  end,
  passives_add_to_plinko_sums = function()
    local s = stats.compute({ damage = 0.10, area = 0.05 }, { house_edge = 1, weighted_felt = 1 })
    T.near(s.damageMult, 1.18, 1e-9); T.near(s.areaMult, 1.15, 1e-9)
  end,
  eight_passives_five_slots = function()
    local n = 0; for _, d in pairs(require("data.passives")) do n = n + 1; T.eq(d.maxLevel, 5) end
    T.eq(n, 8); T.eq(require("data.balance").passiveSlots, 5); T.eq(require("data.balance").weaponSlots.max, 3)
  end,
}
