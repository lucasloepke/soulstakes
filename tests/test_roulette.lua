local roulette = require("src.game.roulette")
local wedges = roulette.wheel(require("data.roulette"), {}) -- the starting wheel
local stats = require("src.game.stats")

return {
  wheel_has_twelve_wedges_mostly_blessings = function()
    T.eq(#wedges, 12)
    local kinds = {}
    for _, w in ipairs(wedges) do kinds[w.kind] = (kinds[w.kind] or 0) + 1 end
    T.ok(kinds.blessing > kinds.pair + kinds.curse, "mostly blessings")
    T.ok(kinds.curse >= 1)
  end,
  pick_returns_a_wedge_index = function()
    T.eq(roulette.pick(wedges, constRng(0)), 1)
    T.eq(roulette.pick(wedges, constRng(0.999)), 12)
  end,
  pick_honours_forced_id = function()
    local i = roulette.pick(wedges, constRng(0), "cold_deck")
    T.eq(wedges[i].id, "cold_deck")
  end,
  landing_angle_puts_wedge_under_pointer = function()
    for i = 1, 12 do T.eq(roulette.indexAt(roulette.landingAngle(i, 12, 4), 12), i, "wedge " .. i) end
  end,
  spin_eases_out_and_stops = function()
    T.eq(roulette.spinAngle(0, 3, 50), 0)
    T.eq(roulette.spinAngle(3, 3, 50), 50)
    T.eq(roulette.spinAngle(9, 3, 50), 50)
    local a1, a2 = roulette.spinAngle(1, 3, 50), roulette.spinAngle(2, 3, 50)
    T.ok(a1 > 25 and a2 > a1 and a2 < 50, "fast early, slow late")
  end,
  apply_multiplies_and_adds = function()
    local s = { damageMult = 1, maxHp = 100, chipMult = 1 }
    roulette.apply(s, { mul = { damageMult = 1.5 }, add = { maxHp = -40 } })
    T.near(s.damageMult, 1.5); T.eq(s.maxHp, 60)
  end,
  apply_keeps_at_least_one_hp = function()
    local s = { maxHp = 20 }
    roulette.apply(s, { add = { maxHp = -50 } })
    T.eq(s.maxHp, 1)
  end,
  stats_take_the_modifier = function()
    local w
    for _, x in ipairs(wedges) do if x.id == "double_chips" then w = x end end
    local s = stats.compute({}, {}, w)
    T.near(s.chipMult, 2)
    T.near(stats.compute({}, {}).chipMult, 1)
  end,
}
