local sim = require("tools.balance.sim")
return {
  every_weapon_survives_thirty_seconds = function()
    for _, w in ipairs({ "deck", "dice", "coin", "aura" }) do
      local r = sim.run({ weapon = w, seed = 3, maxTime = 30 })
      T.eq(r.result, "cut", w)
    end
  end,
  same_seed_same_run = function()
    local a, b = sim.run({ weapon = "deck", seed = 5, maxTime = 90 }), sim.run({ weapon = "deck", seed = 5, maxTime = 90 })
    T.eq(a.kills, b.kills); T.eq(a.haul, b.haul); T.eq(a.picks, b.picks)
  end,
  the_boss_fight_times_out = function()
    local r = sim.run({ weapon = "deck", seed = 2, startAt = 300, bossHp = 1e9 })
    T.ok(r.result == "timeout" or r.result == "died", r.result)
    if r.result == "timeout" then T.near(r.t, 540, 1) end
    T.ok(r.reachedBoss)
  end,
}
