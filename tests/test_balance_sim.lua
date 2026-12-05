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
  breakables_are_smashed_and_used = function()
    local r = sim.run({ weapon = "deck", seed = 2, maxTime = 120 })
    T.ok((r.smashed or 0) >= 5, "smashed " .. tostring(r.smashed))
    T.ok((r.pickups or 0) >= 1, "picked up " .. tostring(r.pickups))
  end,
  a_full_build_is_weapon_and_five_maxed_passives = function()
    local st = require("src.game.deal").newState(8, "deck")
    T.eq(sim.fullyBuilt(st), false)
    local defs, n = require("data.passives"), 0
    local ids = {}; for id in pairs(defs) do ids[#ids + 1] = id end; table.sort(ids)
    for _, id in ipairs(ids) do
      if n < 5 then st.passives[id] = defs[id].maxLevel; st.passiveOrder[#st.passiveOrder + 1] = id; n = n + 1 end
    end
    T.eq(sim.fullyBuilt(st), true)
    st.passives[ids[1]] = 1
    T.eq(sim.fullyBuilt(st), false)
  end,
  a_second_slot_takes_a_second_weapon = function()
    local r = sim.run({ weapon = "deck", seed = 3, maxTime = 150, slots = 2, pool = { { id = "dice", level = 1 } } })
    T.eq(r.weapons, 2)
  end,
  the_ace_saves_a_run_once = function()
    local bots = require("tools.balance.bots")
    local a = sim.run({ weapon = "deck", seed = 2, bot = bots.new("typical", "deck", sim.rng(2)) })
    local b = sim.run({ weapon = "deck", seed = 2, ace = true, bot = bots.new("typical", "deck", sim.rng(2)) })
    T.eq(a.result, "died"); T.eq(a.aceAt, nil)
    T.near(b.aceAt, a.t, 1e-6); T.ok(b.t > a.t + 5, "it buys time")
  end,
  circle_one_unchanged = function()
    local a, b = sim.run({ weapon = "deck", seed = 4, maxTime = 120 }), sim.run({ weapon = "deck", seed = 4, maxTime = 120, circle = 1 })
    T.eq(a.kills, b.kills); T.eq(a.haul, b.haul); T.eq(a.result, b.result)
  end,
  circle_two_is_harder = function()
    local one = sim.run({ weapon = "deck", seed = 6, maxTime = 150 })
    local two = sim.run({ weapon = "deck", seed = 6, maxTime = 150, circle = 2 })
    T.ok(two.kills < one.kills or two.t < one.t or two.result == "died", string.format("kills %d vs %d, t %.0f vs %.0f", two.kills, one.kills, two.t, one.t))
  end,
}
