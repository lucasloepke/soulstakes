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
  return shots, function(x, y, vx, vy, dmg) shots[#shots + 1] = { x = x, y = y, vx = vx, vy = vy, dmg = dmg } end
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
}
