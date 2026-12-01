local enemies = require("src.run.enemies")
local function e(x, y, dead) return { x = x, y = y, _dead = dead } end
return {
  nearest_returns_closest_n_sorted = function()
    local list = { e(50, 0), e(10, 0), e(30, 0), e(20, 0) }
    local r = enemies.nearest(list, 0, 0, 2)
    T.eq(#r, 2); T.eq(r[1].x, 10); T.eq(r[2].x, 20)
  end,
  nearest_ignores_dead = function() local r = enemies.nearest({ e(5, 0, true), e(9, 0) }, 0, 0, 1); T.eq(r[1].x, 9) end,
  nearest_empty_returns_empty = function() T.eq(#enemies.nearest({}, 0, 0, 3), 0) end,
  nearest_respects_max_dist = function() T.eq(#enemies.nearest({ e(300, 0) }, 0, 0, 1, 260), 0) end,
  sway_velocity_is_perpendicular_oscillation = function()
    -- at age 0 the side component is at its peak; a quarter period later it is ~0
    local vx0, vy0 = enemies.velocity({ speed = 40, sway = { amp = 20, freq = 2 } }, 0, 0, 100, 0, 0)
    local vx1, vy1 = enemies.velocity({ speed = 40, sway = { amp = 20, freq = 2 } }, 0, 0, 100, 0, 0.125)
    T.near(vx0, 40, 1e-9); T.ok(math.abs(vy0) > 200); T.near(vy1, 0, 1e-6)
  end,
  walker_velocity_points_at_player = function()
    local vx, vy = enemies.velocity({ speed = 40 }, 0, 0, 0, 100, 1)
    T.near(vx, 0, 1e-9); T.near(vy, 40, 1e-9)
  end,
}
