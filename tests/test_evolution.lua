local ws = require("src.game.weapon_stats")
local stats = require("src.game.stats")
return {
  evolved_deck_throws_a_ring = function()
    local s = stats.compute({}, {})
    local w = ws.compute("deck", 8, s, true); T.eq(w.ring, 12); T.eq(w.pierce, 5); T.ok(w.evolved)
    T.eq(ws.compute("deck", 8, s, false).ring, nil)
  end,
  evolved_aura_adds_an_inner_ring = function()
    local s = stats.compute({}, {})
    local a, b = ws.compute("aura", 8, s, false), ws.compute("aura", 8, s, true)
    T.near(b.radius, a.radius, 1e-9); T.eq(b.inner, 0.5); T.near(b.spin, a.spin * 1.5, 1e-9); T.eq(b.healChance, 0.05)
  end,
  every_weapon_has_an_evolution = function()
    for _, id in ipairs(require("data.weapons").order) do
      local e = require("data.weapons")[id].evolution
      T.ok(e and e.name and e.icon and require("data.passives")[e.passive], id)
    end
  end,
  weapons_carry_the_crit_chance = function()
    T.eq(ws.compute("deck", 1, stats.compute({}, {})).crit, 0)
    T.near(ws.compute("coin", 1, stats.compute({}, { lucky_streak = 2 })).crit, 0.10, 1e-9)
  end,
}
