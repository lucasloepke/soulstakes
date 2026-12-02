-- The devil's hands floating out of the dark on either side of the title, clawed fingers hooked
-- toward it, slowly grasping and releasing. No arms, no body. Placement and pose are pure (tested).
local hands = {}
local SCALE = 2

-- side: -1 left, 1 right. Sprites are drawn as a left hand, so the right one is mirrored.
function hands.place(side, t)
  local bob = math.sin(t * 1.1 + (side > 0 and 1.7 or 0)) * 3
  return { x = 320 + side * 214, y = 150 + bob, sx = -side * SCALE }
end

-- Slowly clench and open; the two hands are slightly out of step.
function hands.pose(t, side)
  local phase = math.sin(t * 1.3 + ((side or -1) > 0 and 0.6 or 0))
  return phase > 0.35 and "devil_hand_grip" or "devil_hand"
end

-- alpha: overall visibility; shade: 0..1 darkness tint (1 = full colour).
function hands.draw(t, alpha, shade)
  local sprites = require("src.gfx.sprites")
  shade = shade or 0.7
  for _, side in ipairs({ -1, 1 }) do
    local p = hands.place(side, t)
    love.graphics.setColor(shade, shade * 0.85, shade * 0.85)
    sprites.draw(hands.pose(t, side), p.x, p.y, { sx = p.sx, sy = SCALE, alpha = alpha })
  end
  love.graphics.setColor(1, 1, 1, 1)
end

return hands
