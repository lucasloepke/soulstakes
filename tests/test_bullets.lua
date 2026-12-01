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
}
