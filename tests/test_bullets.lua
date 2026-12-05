local bullets = require("src.run.bullets")
return {
  aim_points_at_player = function() local vx, vy = bullets.aim(0, 0, 0, 100, 120); T.near(vx, 0); T.near(vy, 120) end,
  aim_zero_length_safe = function() local vx, vy = bullets.aim(5, 5, 5, 5, 120); T.near(vx, 0); T.near(vy, 120) end,
  shooter_fires_on_schedule = function()
    local e = { shootT = 2.5, stats = { shoot = { every = 2.5 } } }
    T.eq(bullets.shooterReady(e, 1.0), false); T.eq(bullets.shooterReady(e, 1.0), false)
    T.eq(bullets.shooterReady(e, 0.6), true); T.near(e.shootT, 2.5)
  end,
  bullet_hurts_player_once_then_dies = function()
    local b = bullets.new()
    local p = { x = 0, y = 0, radius = 8, hp = 100, maxHp = 100, iframes = 0 }
    b:fire(0, -60, 0, 120, 15)
    for i = 1, 60 do b:update(1 / 60, p, false) end
    T.eq(p.hp, 85); T.eq(b.pool:count(), 0)
  end,
  bullet_expires = function()
    local b = bullets.new(); b:fire(0, 0, 100, 0, 15)
    for i = 1, 300 do b:update(1 / 60, { x = 9999, y = 9999, radius = 8, hp = 100, iframes = 0 }, false) end
    T.eq(b.pool:count(), 0)
  end,
  god_mode_still_consumes_bullet = function()
    local b = bullets.new(); local p = { x = 0, y = 0, radius = 8, hp = 100, maxHp = 100, iframes = 0 }
    b:fire(0, -20, 0, 120, 15); for i = 1, 30 do b:update(1 / 60, p, true) end
    T.eq(p.hp, 100); T.eq(b.pool:count(), 0)
  end,
  a_heavy_chip_splits = function()
    local b = bullets.new(); local p = { x = 1000, y = 1000, radius = 8, hp = 100, maxHp = 100, iframes = 0 }
    b:fire(0, 0, 10, 0, 20, { size = 2, split = { after = 0.9, n = 8, speed = 120, damage = 8 } })
    b:update(0.5, p, false); T.eq(#b.pool.live, 1)
    b:update(0.5, p, false); T.eq(#b.pool.live, 8)
    for _, x in ipairs(b.pool.live) do T.eq(x.damage, 8); T.near(math.sqrt(x.vx ^ 2 + x.vy ^ 2), 120, 1e-6) end
  end,
  a_spinning_bullet_curves = function()
    local b = bullets.new(); local p = { x = 1000, y = 1000, radius = 8, hp = 100, maxHp = 100, iframes = 0 }
    b:fire(0, 0, 100, 0, 5, { spin = 1 })
    b:update(0.5, p, false); local x = b.pool.live[1]
    T.near(math.atan2(x.vy, x.vx), 0.5, 1e-6); T.near(math.sqrt(x.vx ^ 2 + x.vy ^ 2), 100, 1e-6)
  end,
  clearing_drops_unsplit_chips_too = function()
    local b = bullets.new(); b:fire(0, 0, 10, 0, 20, { split = { after = 0.9, n = 8, speed = 120, damage = 8 } })
    b:clear(); T.eq(#b.pool.live, 0)
  end,
}
