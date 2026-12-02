-- The devil's arms reaching out of the dark: each emerges beside his head (its root dissolves into
-- black), arches up and out, then comes down with a clawed hand reaching toward the title.
-- No body is ever shown. Pure path math (tested) + love drawing.
local arms = {}

-- Cubic bezier point.
local function cubic(p0, p1, p2, p3, t)
  local a = 1 - t
  local x = a ^ 3 * p0[1] + 3 * a * a * t * p1[1] + 3 * a * t * t * p2[1] + t ^ 3 * p3[1]
  local y = a ^ 3 * p0[2] + 3 * a * a * t * p1[2] + 3 * a * t * t * p2[2] + t ^ 3 * p3[2]
  return x, y
end

-- side: -1 left, 1 right. reach: 0..1 (how far the hand has pushed down/forward).
-- Returns root, elbow controls, and hand position for the arm in 640x360 space.
function arms.path(side, reach, layout)
  local L = layout or {}
  local cx, rootY = L.cx or 320, L.rootY or 112
  local handX, handY = L.handX or 196, (L.handY or 138) + 10 * reach
  local function m(x) return cx + side * x end
  return { m(98), rootY }, { m(104), rootY - 95 }, { m(272), rootY - 105 }, { m(handX + 6 * reach), handY }
end

-- Arm thickness along its length: shoulder (lost in the dark), bicep bulge, elbow, forearm, narrow wrist.
function arms.radius(t)
  local prof = { { 0, 15 }, { 0.3, 22 }, { 0.5, 17 }, { 0.62, 19 }, { 0.85, 14 }, { 1, 9 } }
  for i = 1, #prof - 1 do
    local a, b = prof[i], prof[i + 1]
    if t <= b[1] then
      local k = (t - a[1]) / (b[1] - a[1])
      k = k * k * (3 - 2 * k) -- smooth
      return a[2] + (b[2] - a[2]) * k
    end
  end
  return prof[#prof][2]
end

-- Points along the arm, root (t=0) to wrist (t=1), with the radius at each point.
function arms.samples(side, reach, layout, n)
  n = n or 48
  local p0, p1, p2, p3 = arms.path(side, reach, layout)
  local out = {}
  for i = 0, n do
    local t = i / n
    local x, y = cubic(p0, p1, p2, p3, t)
    out[#out + 1] = { x = x, y = y, t = t, r = arms.radius(t) }
  end
  return out
end

local function drawHand(x, y, side, t, alpha, colors)
  local px, py = x, y + 8 -- the palm sits just past the wrist
  love.graphics.setLineStyle("rough")
  local fingers = {}
  for f = 1, 5 do -- four fingers splayed down toward the title plus a thumb; they curl slowly
    local thumb = f == 5
    local spread = thumb and -1.25 or (f - 2.5) * 0.38
    local curl = 0.16 * math.sin(t * 1.6 + f * 0.9)
    local a = math.pi / 2 + (spread + curl) * side
    local len = thumb and 18 or ((f == 2 or f == 3) and 34 or 28)
    local kx, ky = px + math.cos(a) * len * 0.5, py + math.sin(a) * len * 0.5         -- knuckle
    local b = a - (0.45 + curl) * side                                                -- last joint hooks in
    local tx, ty = kx + math.cos(b) * len * 0.5, ky + math.sin(b) * len * 0.5
    fingers[f] = { kx, ky, tx, ty, b, thumb and 4 or 5 }
  end
  for pass = 1, 2 do
    local col, dy = pass == 1 and "r" or "d", pass == 1 and 2 or 0
    colors.set(col, (pass == 1 and 0.8 or 1) * alpha)
    love.graphics.ellipse("fill", px, py + dy, 15, 13)
    for _, fg in ipairs(fingers) do
      love.graphics.setLineWidth(fg[6] + 1)
      love.graphics.line(px, py + dy, fg[1], fg[2] + dy, fg[3], fg[4] + dy)
      love.graphics.circle("fill", fg[1], fg[2] + dy, (fg[6] + 1) / 2 + 0.5) -- knuckle
    end
  end
  for _, fg in ipairs(fingers) do -- long bone claws
    local tx, ty, c = fg[3], fg[4], fg[5] - 0.6 * side
    colors.set("G", alpha)
    love.graphics.polygon("fill", tx - 2.5, ty - 1, tx + 2.5, ty - 1, tx + math.cos(c) * 12, ty + math.sin(c) * 12)
    colors.set("w", 0.7 * alpha); love.graphics.line(tx, ty, tx + math.cos(c) * 8, ty + math.sin(c) * 8)
  end
  love.graphics.setLineWidth(1)
end

-- alpha: overall visibility (they fade in out of the dark); t: time for the slow reach and finger curl.
function arms.draw(t, alpha, layout)
  local colors = require("src.ui.colors")
  local reach = 0.5 + 0.5 * math.sin(t * 0.6)
  for _, side in ipairs({ -1, 1 }) do
    local pts = arms.samples(side, reach, layout)
    for pass = 1, 2 do -- pass 1: red rim from the fire below; pass 2: the dark arm
      for _, p in ipairs(pts) do
        local fade = math.min(1, p.t / 0.3) -- the root dissolves into the dark
        if pass == 1 then -- the rim only shows once the arm is clear of the dark
          local rim = math.max(0, (p.t - 0.25) / 0.35); rim = math.min(1, rim)
          colors.set("r", 0.85 * alpha * rim * rim); love.graphics.circle("fill", p.x, p.y + 2, p.r)
        else colors.set("d", alpha * fade); love.graphics.circle("fill", p.x, p.y, p.r) end
      end
    end
    local w = pts[#pts]
    drawHand(w.x, w.y, side, t, alpha, colors)
  end
  love.graphics.setColor(1, 1, 1, 1)
end

return arms
