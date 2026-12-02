-- The devil's hands (assets/sprites/devil_hand_left.png / _right.png): they start exactly where the
-- art places them, below and beside his face, then reach out and down toward the player, growing as
-- they come, and hover there clenching. No arms, no body. Placement is pure (tested).
local devil = require("data.devil")
local hands = {}
local REACH_TIME = 2.0
local OUT, DOWN, END_SCALE = 130, 20, 3   -- how far the reach carries them (px) and their final scale
local TILT = 0.2                          -- radians each hand turns outward by the end of the reach

-- Reach progress for seconds since the reach began: fast start, slow finish, then holds at 1.
function hands.reach(age)
  local k = math.max(0, math.min(1, age / REACH_TIME))
  return 1 - (1 - k) ^ 3
end

-- side: "left" | "right"; face = { x, y, s } is where the face is drawn and at what scale.
function hands.place(side, t, reach, face)
  local h = devil.hands[side]
  local dir = side == "left" and -1 or 1
  local s = face.s + (END_SCALE - face.s) * reach
  local bob = math.sin(t * 1.1 + (dir > 0 and 1.7 or 0)) * 3 * reach
  return {
    x = face.x + h.dx * face.s + dir * OUT * reach,
    y = face.y + h.dy * face.s + DOWN * reach + bob,
    s = s,
    r = dir * TILT * reach, -- outward: the left one counterclockwise, the right one clockwise
  }
end

-- A slow snatching flex: squeeze the hand a little and tip it inward (no separate pose art needed).
function hands.clench(t, side)
  local k = math.max(0, math.sin(t * 1.3 + (side == "right" and 0.6 or 0)))
  local dir = side == "left" and 1 or -1
  return 1 + 0.05 * k, 1 - 0.1 * k, dir * 0.12 * k
end

-- age: seconds since the reach began; shade: darkness tint (1 = full colour).
function hands.draw(t, age, face, shade)
  local sprites = require("src.gfx.sprites")
  local reach = hands.reach(age)
  local alpha = math.min(1, age / 0.5)
  shade = (shade or 0.9) * (0.6 + 0.4 * reach) -- darker while still back in the shadows near him
  for _, side in ipairs({ "left", "right" }) do
    local p = hands.place(side, t, reach, face)
    local sx, sy, r = hands.clench(t, side)
    love.graphics.setColor(shade, shade * 0.9, shade * 0.9)
    sprites.draw(devil.hands[side].file, p.x, p.y, { sx = p.s * sx, sy = p.s * sy, r = p.r + r, alpha = alpha })
  end
  love.graphics.setColor(1, 1, 1, 1)
end

return hands
