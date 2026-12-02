local hands = require("src.fx.devil_hands")
return {
  hands_mirror = function()
    local l, r = hands.place(-1, 1.3), hands.place(1, 1.3)
    T.near(l.x + r.x, 640, 1e-6); T.ok(math.abs(l.y - r.y) <= 6, "bob slightly out of step"); T.eq(l.sx, -r.sx)
  end,
  hands_face_inward = function() T.ok(hands.place(-1, 0).sx > 0 and hands.place(1, 0).sx < 0) end,
  hands_beside_the_title = function() local l = hands.place(-1, 0); T.ok(l.x < 215 and l.y > 120 and l.y < 200) end,
  hands_grasp_and_release = function()
    local seen = {}
    for i = 0, 600 do seen[hands.pose(i / 60)] = true end
    T.ok(seen.devil_hand and seen.devil_hand_grip, "both poses over 10 s")
  end,
  hand_sprites_exist = function() local sp = require("data.sprites"); T.ok(sp.devil_hand and sp.devil_hand_grip) end,
}
