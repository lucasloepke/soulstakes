local arrows = require("src.run.arrows")
local M = arrows.MARGIN

return {
  on_screen_gives_nil = function()
    T.eq(arrows.place(0, 0, 100, 100), nil)
    T.eq(arrows.place(-500, 200, -300, 300), nil)
  end,
  off_screen_sits_inside_the_margin_and_aims_at_the_target = function()
    local rng = seededRng(12)
    local n = 0
    for _ = 1, 2000 do
      local camX, camY = (rng() - 0.5) * 2000, (rng() - 0.5) * 2000
      local tx, ty = camX + (rng() - 0.5) * 3000, camY + (rng() - 0.5) * 3000
      local x, y, a = arrows.place(camX, camY, tx, ty)
      local sx, sy = tx - camX, ty - camY
      local onScreen = sx >= 0 and sx <= 640 and sy >= 0 and sy <= 360
      T.eq(x == nil, onScreen)
      if x then
        n = n + 1
        T.ok(x >= M - 1e-6 and x <= 640 - M + 1e-6 and y >= arrows.TOP - 1e-6 and y <= 360 - M + 1e-6, ("%.1f,%.1f"):format(x, y))
        local dx, dy = sx - x, sy - y
        local d = math.sqrt(dx * dx + dy * dy)
        T.ok((math.cos(a) * dx + math.sin(a) * dy) / d > 0.999)
      end
    end
    T.ok(n > 1000)
  end,
  straight_right = function()
    local cy = (arrows.TOP + 360 - M) / 2
    local x, y, a = arrows.place(0, 0, 2000, cy)
    T.near(x, 640 - M); T.near(y, cy); T.near(a, 0)
  end,
}
