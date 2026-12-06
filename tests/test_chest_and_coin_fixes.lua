-- 2026-12-06 play notes: a beaten guardian's chest vanished when its lair went off screen (it drops where the guardian
-- died, often far from the lair); the lucky coin pinged on every ricochet.
local lair_view = require("src.run.lair_view")
local coin = require("src.run.weapons.coin")

return {
  a_chest_far_from_its_lair_is_still_drawn = function()
    local st = { list = { { i = 1, x = 0, y = 0, state = "beaten", chest = { x = 1000, y = 0 } },
      { i = 2, x = 990, y = 10, state = "beaten", chest = { x = 5000, y = 0 } } } }
    local shown = lair_view.chestsOnScreen(st, 800, -180)
    T.eq(#shown, 1); T.eq(shown[1], st.list[1].chest)
  end,
  the_coin_pings_at_most_every_so_often = function()
    local c = coin.new(seededRng(1))
    T.eq(coin.pingReady(c), true); T.eq(coin.pingReady(c), false, "a second hit the same frame is quiet")
    coin.cool(c, 0.1); T.eq(coin.pingReady(c), false)
    coin.cool(c, 0.1); T.eq(coin.pingReady(c), true)
  end,
}
