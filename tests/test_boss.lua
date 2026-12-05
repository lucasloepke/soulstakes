local patterns = require("src.game.boss_patterns")
local economy = require("src.game.economy")
local spawner = require("src.game.spawner")
local save = require("src.save")

local def = {
  ring = { every = 3, count = 8, speed = 100, damage = 15 },
  fan = { every = 2, count = 5, spread = 40, speed = 140, damage = 12 },
  spiral = { every = 0.1, arms = 2, turn = 2, speed = 110, damage = 10 },
  phase2 = 0.5,
}
local function collect()
  local shots = {}
  return shots, function(x, y, vx, vy, dmg, opts) shots[#shots + 1] = { x = x, y = y, vx = vx, vy = vy, dmg = dmg, opts = opts } end
end
local function angleOf(s) return math.atan2(s.vy, s.vx) end

return {
  ring_fires_evenly_spaced_bullets = function()
    local st = patterns.new(); local shots, fire = collect()
    st.fanT = 99 -- only the ring this time
    patterns.update(st, def, 3.01, 0, 0, 100, 0, 1, fire)
    T.eq(#shots, 8)
    for _, s in ipairs(shots) do T.near(math.sqrt(s.vx ^ 2 + s.vy ^ 2), 100, 1e-6); T.eq(s.dmg, 15) end
    local gap = (angleOf(shots[2]) - angleOf(shots[1])) % (2 * math.pi)
    T.near(gap, 2 * math.pi / 8, 1e-6)
  end,
  fan_centres_on_the_player = function()
    local st = patterns.new(); local shots, fire = collect()
    st.ringT = 99
    patterns.update(st, def, 2.01, 0, 0, 0, 100, 1, fire)
    T.eq(#shots, 5)
    T.near(angleOf(shots[3]), math.pi / 2, 1e-6) -- middle bullet straight at the player (below)
  end,
  spiral_only_below_half_health = function()
    local st = patterns.new(); local shots, fire = collect()
    st.ringT, st.fanT = 99, 99
    patterns.update(st, def, 0.5, 0, 0, 100, 0, 0.6, fire)
    T.eq(#shots, 0)
    local ev = patterns.update(st, def, 0.05, 0, 0, 100, 0, 0.4, fire)
    T.eq(ev, "phase2")
    patterns.update(st, def, 0.11, 0, 0, 100, 0, 0.4, fire)
    T.ok(#shots >= 2 and #shots % 2 == 0, "two arms per burst")
  end,
  phase2_fires_once = function()
    local st = patterns.new(); local _, fire = collect()
    T.eq(patterns.update(st, def, 0.01, 0, 0, 1, 0, 0.4, fire), "phase2")
    T.eq(patterns.update(st, def, 0.01, 0, 0, 1, 0, 0.3, fire), nil)
  end,
  bet_won_doubles = function() T.eq(economy.bank(137, true, 0.5, true), 274) end,
  bet_lost_keeps_nothing = function() T.eq(economy.bank(137, false, 0.5, true), 0) end,
  no_bet_unchanged = function() T.eq(economy.bank(137, false, 0.5, false), 68) end,
  boss_never_spawns_from_the_swarm = function()
    local rng = seededRng(7)
    for i = 1, 2000 do T.ok(spawner.kindStats(spawner.pickKind(299, rng)).tier ~= "boss") end
  end,
  trickle_is_grey_or_green = function()
    local rng = seededRng(3)
    for i = 1, 500 do
      local tier = spawner.kindStats(spawner.trickleKind(rng)).tier
      T.ok(tier == "grey" or tier == "green", tier)
    end
  end,
  save_has_gold_chips = function() T.eq(save.defaults().goldChips, 0) end,
  pit_boss_fires_as_before = function()
    local d = require("data.boss").pit_boss
    local st = patterns.new(); local n, sum = 0, 0
    for i = 1, 600 do
      patterns.update(st, d, 1 / 60, 0, 0, 120, 40, 1 - i / 600, function(x, y, vx, vy, dmg) n = n + 1; sum = sum + math.atan2(vy, vx) * 1000 + vx + dmg end)
    end
    T.eq(n, 225); T.near(sum, 23772.595, 0.01)
  end,
  the_wheel_leaves_its_gaps = function()
    local d = { gapRing = { every = 1, count = 24, gaps = 2, gapWidth = 3, spin = 0.5, speed = 100, damage = 9 }, phase2 = 0.5 }
    local st = patterns.new(); local shots, fire = collect()
    patterns.update(st, d, 1.01, 0, 0, 100, 0, 1, fire)
    T.eq(#shots, 18)
    local step, have = 2 * math.pi / 24, {}
    for _, s in ipairs(shots) do have[math.floor(((angleOf(s) - st.gapRot0) % (2 * math.pi)) / step + 0.5) % 24] = true end
    local runs, inRun = 0, false
    for i = 0, 23 do local gap = not have[i]; if gap and not inRun then runs = runs + 1 end; inRun = gap end
    if not have[0] and not have[23] then runs = runs - 1 end
    T.eq(runs, 2)
    T.eq(shots[1].opts.spin, 0.5)
  end,
  twin_spirals_turn_both_ways = function()
    local d = { spiral = { every = 0.1, arms = 2, turn = 2, speed = 110, damage = 10, twin = true }, phase2 = 0.9 }
    local st = patterns.new(); local shots, fire = collect()
    patterns.update(st, d, 0.01, 0, 0, 100, 0, 0.5, fire) -- into phase 2
    patterns.update(st, d, 0.35, 0, 0, 100, 0, 0.5, fire)
    T.ok(#shots >= 12, "both spirals fire: " .. #shots)
    T.ok(math.abs(st.spiralA + st.spiralB) < 1e-6, "they turn opposite ways")
  end,
  the_whale_summons_only_in_phase_two = function()
    local d = { summon = { every = 2, count = 6, kind = "ghoul", phase2only = true }, phase2 = 0.5 }
    local st = patterns.new(); local calls = {}
    local function summon(kind, n) calls[#calls + 1] = { kind, n } end
    patterns.update(st, d, 5, 0, 0, 0, 0, 0.8, function() end, summon)
    T.eq(#calls, 0)
    patterns.update(st, d, 2.01, 0, 0, 0, 0, 0.4, function() end, summon)
    T.ok(#calls >= 1); T.eq(calls[1][1], "ghoul"); T.eq(calls[1][2], 6)
  end,
  the_whales_chips_carry_their_split = function()
    local d = { burst = { every = 1, count = 3, spread = 40, speed = 80, damage = 20, size = 2, split = { after = 0.9, n = 8, speed = 120, damage = 8 } }, phase2 = 0.5 }
    local st = patterns.new(); local shots, fire = collect()
    patterns.update(st, d, 1.01, 0, 0, 100, 0, 1, fire)
    T.eq(#shots, 3); T.eq(shots[1].opts.split.n, 8); T.eq(shots[1].opts.size, 2)
  end,
  bosses_lacking_a_pattern_skip_it = function()
    local st = patterns.new(); local shots, fire = collect()
    for _ = 1, 600 do patterns.update(st, { fan = def.fan, phase2 = 0.5 }, 1 / 60, 0, 0, 100, 0, 0.3, fire) end
    T.ok(#shots > 0)
  end,
  every_circles_boss_has_a_def = function()
    for n = 1, 3 do local c = require("src.game.circles").get(n); local d = require("data.boss")[c.boss]
      T.ok(d and d.kind == c.boss and d.name and d.drop and d.trickle, c.boss) end
  end,
}
