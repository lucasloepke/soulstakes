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
  same_seed_same_run_in_another_process = function() -- no pairs() order may reach the rng; -joff as the report runs (JIT rounding varies per process)
    local cmd = [[luajit -joff -e 'package.path="./?.lua;./?/init.lua;"..package.path; local T = require("tools.balance.sim").run({ weapon = "deck", seed = 4, maxTime = 120 }); io.write(T.kills, " ", T.haul, " ", T.picks, " ", T.vaultsOpened or 0)' 2>&1]]
    local outs = {}
    for i = 1, 4 do local f = io.popen(cmd); outs[i] = f:read("*a"); f:close() end
    T.ok(outs[1]:match("^%d+ %d+ %d+ 1$"), "a vault opened by 2:00: " .. outs[1])
    for i = 2, 4 do T.eq(outs[i], outs[1]) end
  end,
}
