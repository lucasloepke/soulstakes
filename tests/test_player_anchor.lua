local player = require("src.run.player")
local arena = require("src.game.arena")

return {
  -- The shadow, health bar and aim chevron hang off the same pixel the camera centres on,
  -- so they never slip a pixel against the sprite while you move.
  anchor_matches_the_camera = function()
    for _, x in ipairs({ 100, 100.2, 100.5, 100.7, 101.49, -3.6 }) do
      local p = { x = x, y = x / 2 }
      local ax, ay = player.anchor(p)
      local cx, cy = arena.camera(p.x, p.y)
      T.eq(ax - cx, 320); T.eq(ay - cy, 180)
    end
  end,
}
