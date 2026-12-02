-- The devil's hands reaching out of the dark FROM him TOWARD the player: they start small and close
-- beside his jaw (far away), then lunge out and down toward the screen, growing as they come at you,
-- and hover there slowly clenching. No arms, no body. Placement and pose are pure (tested).
local hands = {}
local REACH_TIME = 2.0
local START = { dx = 52, y = 118, scale = 1 }    -- beside his jaw, far away
local FINISH = { dx = 205, y = 176, scale = 3 }   -- out at you, near the screen (whole-pixel scale at rest)

-- Reach progress for seconds since the reach began: fast start, slow finish, then holds at 1.
function hands.reach(age)
  local k = math.max(0, math.min(1, age / REACH_TIME))
  return 1 - (1 - k) ^ 3
end

-- side: -1 = viewer's left, 1 = right. The sprite is the viewer-left hand: its wrist points up and
-- in toward the devil and its fingers claw down and out at the viewer. The right one is its mirror.
function hands.place(side, t, reach)
  local dx = START.dx + (FINISH.dx - START.dx) * reach
  local y = START.y + (FINISH.y - START.y) * reach
  local s = START.scale + (FINISH.scale - START.scale) * reach
  local bob = math.sin(t * 1.1 + (side > 0 and 1.7 or 0)) * 3 * reach
  return { x = 320 + side * dx, y = y + bob, sx = -side * s, sy = s }
end

-- Slowly clench and open; the two hands are slightly out of step.
function hands.pose(t, side)
  local phase = math.sin(t * 1.3 + ((side or -1) > 0 and 0.6 or 0))
  return phase > 0.35 and "devil_hand_grip" or "devil_hand"
end

-- age: seconds since the reach began; shade: darkness tint (1 = full colour).
function hands.draw(t, age, shade)
  local sprites = require("src.gfx.sprites")
  local reach = hands.reach(age)
  local alpha = math.min(1, age / 0.6)
  shade = (shade or 0.6) * (0.55 + 0.45 * reach) -- darker while still far back in the shadows
  for _, side in ipairs({ -1, 1 }) do
    local p = hands.place(side, t, reach)
    love.graphics.setColor(shade, shade * 0.85, shade * 0.85)
    sprites.draw(hands.pose(t, side), p.x, p.y, { sx = p.sx, sy = p.sy, alpha = alpha })
  end
  love.graphics.setColor(1, 1, 1, 1)
end

return hands
