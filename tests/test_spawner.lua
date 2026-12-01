local spawner = require("src.game.spawner")
return {
  rate_minute0 = function() T.eq(spawner.rate(30), 1.0) end,
  rate_minute4 = function() T.near(spawner.rate(250), 4.2, 1e-9) end,
  hp_mult = function() T.near(spawner.hpMult(130), 1.3, 1e-9) end,
  position_on_ring = function()
    local r = seededRng(5)
    for i = 1, 20 do local x, y = spawner.position(100, 50, r); local d = math.sqrt((x - 100) ^ 2 + (y - 50) ^ 2); T.ok(d >= 340 - 1e-6 and d <= 380 + 1e-6) end
  end,
  pick_kind_valid = function() local r = seededRng(2); for i = 1, 20 do local k = spawner.pickKind(r); T.ok(k == "imp_walker" or k == "imp_swayer") end end,
}
