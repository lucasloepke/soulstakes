local hands = require("src.fx.devil_hands")
return {
  start_small_beside_the_devil = function()
    local l = hands.place(-1, 0, 0)
    T.ok(math.abs(l.x - 320) < 80, "starts near his face"); T.ok(math.abs(l.sx) < 1.6, "starts small (far away)")
  end,
  end_big_and_toward_the_player = function()
    local a, b = hands.place(-1, 0, 0), hands.place(-1, 0, 1)
    T.ok(math.abs(b.sx) > math.abs(a.sx) + 1, "grows as it comes at you")
    T.ok(b.y > a.y and b.x < a.x, "swings out and down toward the screen")
  end,
  hands_mirror = function()
    local l, r = hands.place(-1, 2, 0.7), hands.place(1, 2, 0.7)
    T.near(l.x + r.x, 640, 1e-6); T.ok(math.abs(l.y - r.y) <= 6); T.near(l.sx, -r.sx, 1e-9)
  end,
  thumbs_point_inward = function() T.ok(hands.place(-1, 0, 1).sx > 0 and hands.place(1, 0, 1).sx < 0) end,
  reach_eases_out_and_holds = function()
    T.eq(hands.reach(0), 0); T.eq(hands.reach(5), 1)
    T.ok(hands.reach(0.5) > 0.5, "fast start, slow finish")
  end,
  hands_grasp_and_release = function()
    local seen = {}
    for i = 0, 600 do seen[hands.pose(i / 60)] = true end
    T.ok(seen.devil_hand and seen.devil_hand_grip, "both poses over 10 s")
  end,
}
