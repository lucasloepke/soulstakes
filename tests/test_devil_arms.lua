local arms = require("src.fx.devil_arms")
return {
  arms_mirror = function()
    local l, r = arms.samples(-1, 0.3), arms.samples(1, 0.3)
    for i = 1, #l do T.near(l[i].x + r[i].x, 640, 1e-6); T.near(l[i].y, r[i].y, 1e-6) end
  end,
  arm_arches_above_its_ends = function()
    local s = arms.samples(-1, 0)
    local top = math.huge; for _, p in ipairs(s) do top = math.min(top, p.y) end
    T.ok(top < s[1].y - 40 and top < s[#s].y - 80, "the elbow arches up out of the dark")
  end,
  hand_ends_low_and_outside = function()
    local s = arms.samples(-1, 0); local w = s[#s]
    T.ok(w.x < 220 and w.y > 120, "left hand reaches down on the left side")
  end,
  reaching_pushes_the_hand_down = function()
    local a, b = arms.samples(-1, 0), arms.samples(-1, 1)
    T.ok(b[#b].y > a[#a].y)
  end,
  root_starts_near_the_head = function() local s = arms.samples(-1, 0); T.ok(math.abs(s[1].x - 320) < 110) end,
}
