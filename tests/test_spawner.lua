local spawner = require("src.game.spawner")
return {
  rate_minute0 = function() T.eq(spawner.rate(30), 1.0) end,
  rate_minute4 = function() T.near(spawner.rate(250), 4.8, 1e-9) end,
  hp_mult = function() T.near(spawner.hpMult(130), 1.3, 1e-9) end,
  position_on_ring = function()
    local r = seededRng(5)
    for i = 1, 20 do local x, y = spawner.position(100, 50, r); local d = math.sqrt((x - 100) ^ 2 + (y - 50) ^ 2); T.ok(d >= 340 - 1e-6 and d <= 380 + 1e-6) end
  end,
  circle_one_is_todays_spawner = function()
    local sp = spawner.forCircle(require("src.game.circles").get(1))
    local a, b = seededRng(4), seededRng(4)
    for t = 0, 299, 7 do T.eq(sp.pickKind(t, a), spawner.pickKind(t, b), "t " .. t) end
    T.eq(sp.kindStats("imp").hp, spawner.kindStats("imp").hp)
  end,
  deeper_circles_scale_the_swarm = function()
    local def = require("src.game.circles").get(2)
    local c2, k = spawner.forCircle(def), def.scale
    local base = spawner.kindStats("skeleton")
    T.ok(k.hp > 1 and k.speed > 1 and k.size > 1 and k.damage > 1, "circle 2 raises every stat")
    T.near(c2.kindStats("skeleton").hp, base.hp * k.hp); T.near(c2.kindStats("skeleton").speed, base.speed * k.speed)
    T.near(c2.kindStats("skeleton").radius, base.radius * k.size); T.near(c2.kindStats("skeleton").damage, base.damage * k.damage)
    T.eq(c2.kindStats("lady_luck").hp, spawner.kindStats("lady_luck").hp) -- bosses carry their own numbers
  end,
  each_circle_spawns_only_its_kinds = function()
    for n = 1, 3 do
      local c = require("src.game.circles").get(n); local sp = spawner.forCircle(c); local rng = seededRng(n)
      local allowed = {}; for _, k in ipairs(c.kinds) do allowed[k] = true end
      for t = 0, 299, 3 do local k = sp.pickKind(t, rng); T.ok(allowed[k], c.id .. " spawned " .. k) end
    end
    local seen = {}; local sp3 = spawner.forCircle(require("src.game.circles").get(3)); local r = seededRng(9)
    for _ = 1, 400 do seen[sp3.pickKind(30, r)] = true end
    T.ok(seen.ghoul, "the buffet's grey tier is ghouls")
  end,
  deeper_mixes_bring_higher_tiers_sooner = function()
    local function redShare(n)
      local sp = spawner.forCircle(require("src.game.circles").get(n)); local r, red = seededRng(2), 0
      for _ = 1, 2000 do if sp.kindStats(sp.pickKind(150, r)).tier == "red" then red = red + 1 end end
      return red
    end
    T.ok(redShare(2) > redShare(1) and redShare(3) > redShare(2), "red share rises")
  end,
  the_manager_uses_its_circles_spawner = function()
    local mgr = require("src.run.enemies").newManager(seededRng(1), spawner.forCircle(require("src.game.circles").get(2)))
    local e = mgr:spawn("skeleton", 0, 0, 1)
    T.near(e.hp, spawner.kindStats("skeleton").hp * require("src.game.circles").get(2).scale.hp)
  end,
  a_summon_rings_the_boss_within_max_alive = function()
    local mgr = require("src.run.enemies").newManager(seededRng(1), spawner.forCircle(require("src.game.circles").get(3)))
    local n = mgr:summon("ghoul", 6, 100, 50, 40, 1)
    T.eq(n, 6); T.eq(#mgr.pool.live, 6)
    for _, e in ipairs(mgr.pool.live) do T.near(math.sqrt((e.x - 100) ^ 2 + (e.y - 50) ^ 2), 40, 1e-6) end
    local max = require("data.enemies").spawn.maxAlive
    for _ = 1, max - 8 do mgr:spawn("ghoul", 0, 0, 1) end
    T.eq(mgr:summon("ghoul", 6, 0, 0, 40, 1), 2); T.eq(#mgr.pool.live, max)
  end,
}
