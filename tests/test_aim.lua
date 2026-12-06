local aim = require("src.game.aim")
local projectiles = require("src.run.projectiles")
local dice = require("src.run.weapons.dice")
local coin = require("src.run.weapons.coin")
local weapon_stats = require("src.game.weapon_stats")
local stats = require("src.game.stats")
local function w(id) return weapon_stats.compute(id, 1, stats.compute({}, {})) end
local function first(pool) local f; pool:each(function(o) f = f or o end); return f end
local function count(pool) local n = 0; pool:each(function() n = n + 1 end); return n end

-- A stand-in for the enemy manager: one list, every query returns it, hits never kill.
local function fakeMgr(list)
  local hits = {}
  return { pool = { live = list }, hits = hits,
    query = function() return list end,
    targets = function() return list end, -- weapons ask for targets (enemies plus crates)
    hit = function(_, e) hits[#hits + 1] = e; return false end }
end

return {
  follow_normalises_and_keeps_the_last = function()
    local x, y = aim.follow(1, 0, 1, 1)
    T.near(x, math.sqrt(0.5)); T.near(y, math.sqrt(0.5))
    x, y = aim.follow(x, y, 0, 0)
    T.near(x, math.sqrt(0.5)); T.near(y, math.sqrt(0.5))
    x, y = aim.follow(x, y, 0, -0.3)
    T.near(x, 0); T.near(y, -1)
  end,
  deck_fires_along_aim_without_targets = function()
    local p = projectiles.new()
    T.ok(p:fire(0, 0, w("deck"), {}, 0, -1))
    local c = first(p.pool)
    T.near(c.vx, 0, 1e-6); T.ok(c.vy < 0)
  end,
  deck_auto_aim_still_needs_a_target = function()
    T.ok(not projectiles.new():fire(0, 0, w("deck"), {}))
  end,
  dice_land_ahead_when_aiming = function()
    local d = dice.new(seededRng(1))
    local wd = w("dice")
    T.ok(d:fire(0, 0, wd, {}, -1, 0))
    local die = first(d.pool)
    T.near(die.tx, -wd.range * aim.DICE_REACH, 1e-6); T.near(die.ty, 0, 1e-6)
  end,
  coin_flies_straight_then_ricochets = function()
    local c = coin.new(seededRng(2))
    local wc = w("coin")
    local a, b = { x = 80, y = 0, radius = 6 }, { x = 80, y = 60, radius = 6 }
    local mgr = fakeMgr({ a, b })
    T.ok(c:fire(0, 0, wc, {}, 1, 0))
    T.eq(count(c.pool), 1); c.cooldown = 99
    for _ = 1, 60 do c:update(1 / 60, { x = 0, y = 0, aimStyle = "movement", aimX = 0, aimY = 1 }, wc, mgr, function() end) end
    T.eq(mgr.hits[1], a); T.eq(mgr.hits[2], b)
  end,
  coin_without_a_hit_runs_out = function()
    local c = coin.new(seededRng(3))
    local wc = w("coin")
    c:fire(0, 0, wc, {}, 1, 0)
    c.cooldown = 99
    for _ = 1, math.ceil(wc.lifetime * 60) + 2 do c:update(1 / 60, { x = 0, y = 0, aimX = 1, aimY = 0 }, wc, fakeMgr({}), function() end) end
    T.eq(count(c.pool), 0)
  end,
  toward_points_at_the_cursor = function()
    local x, y = aim.toward(1, 0, 10, 10, 10, 60)
    T.near(x, 0); T.near(y, 1)
    x, y = aim.toward(0, 1, 10, 10, 10, 10) -- cursor on the player: keep the aim
    T.near(x, 0); T.near(y, 1)
  end,
  aim_of_follows_the_style = function()
    T.eq(aim.of({ aimStyle = "auto", aimX = 1, aimY = 0 }), nil)
    local x, y = aim.of({ aimStyle = "mouse", aimX = 0, aimY = -1 }); T.eq(x, 0); T.eq(y, -1)
    x, y = aim.of({ aimStyle = "movement", aimX = 1, aimY = 0 }); T.eq(x, 1); T.eq(y, 0)
  end,
  styles_cycle_both_ways = function()
    T.eq(aim.cycle("auto", 1), "movement"); T.eq(aim.cycle("movement", 1), "mouse"); T.eq(aim.cycle("mouse", 1), "auto")
    T.eq(aim.cycle("auto", -1), "mouse"); T.eq(aim.cycle("bogus", 1), "movement")
  end,
}
