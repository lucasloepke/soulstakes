local hands = require("src.fx.devil_hands")
local devil = require("data.devil")
local FACE = { x = 320, y = 74, s = 2 }
return {
  start_where_they_are_drawn = function()
    local l = hands.place("left", 0, 0, FACE)
    T.near(l.x, 320 + devil.hands.left.dx * 2, 1e-6); T.near(l.y, 74 + devil.hands.left.dy * 2, 1e-6); T.near(l.s, 2, 1e-6)
  end,
  reach_out_down_and_bigger = function()
    for _, side in ipairs({ "left", "right" }) do
      local a, b = hands.place(side, 0, 0, FACE), hands.place(side, 0, 1, FACE)
      T.ok(math.abs(b.x - 320) > math.abs(a.x - 320) + 40, side .. " moves outward")
      T.ok(b.y > a.y, side .. " comes down toward you"); T.ok(b.s >= 3 and b.s > a.s, side .. " grows")
    end
  end,
  final_scale_is_whole = function() local b = hands.place("left", 0, 1, FACE); T.eq(b.s, math.floor(b.s)) end,
  reach_eases_out_and_holds = function() T.eq(hands.reach(0), 0); T.eq(hands.reach(5), 1); T.ok(hands.reach(0.5) > 0.5) end,
  clench_is_subtle = function()
    for i = 0, 300 do local sx, sy, r = hands.clench(i / 30, "left"); T.ok(sx > 0.9 and sx < 1.1 and sy > 0.85 and sy < 1.1 and math.abs(r) < 0.2) end
  end,
  -- Looking at him: his left-of-screen hand turns counterclockwise (r < 0 in love), the other clockwise.
  tilt_outward_as_they_reach = function()
    T.eq(hands.place("left", 0, 0, FACE).r, 0); T.eq(hands.place("right", 0, 0, FACE).r, 0)
    local l, r = hands.place("left", 0, 1, FACE), hands.place("right", 0, 1, FACE)
    T.ok(l.r < -0.1 and l.r > -0.35, "left tips counterclockwise, slightly: " .. l.r)
    T.ok(r.r > 0.1 and r.r < 0.35, "right tips clockwise, slightly: " .. r.r)
  end,
  stop_higher_than_before = function()
    local a, b = hands.place("left", 0, 0, FACE), hands.place("left", 0, 1, FACE)
    T.ok(b.y - a.y <= 40, "they come down only a little: " .. (b.y - a.y))
  end,
}
