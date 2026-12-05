local board = require("src.plinko.board")
local save = require("src.save")
local cfg = require("data.plinko")
return {
  test_plinko_try_buy_insufficient = function()
    local s = save.defaults(); s.chips = 19
    local ok, price = board.tryBuy(s, cfg)
    T.eq(ok, false); T.eq(price, 20); T.eq(s.chips, 19); T.eq(s.ballsBought, 0)
  end,
  try_buy_deducts_and_counts = function()
    local s = save.defaults(); s.chips = 60
    T.eq(select(2, board.tryBuy(s, cfg)), 20); T.eq(s.chips, 40); T.eq(s.ballsBought, 1)
    local ok, p = board.tryBuy(s, cfg); T.eq(ok, true); T.eq(p, 28); T.eq(s.chips, 12)
  end,
  next_price_matches_charge = function() local s = save.defaults(); s.chips = 100; s.ballsBought = 3; local shown = board.nextPrice(s, cfg); local _, charged = board.tryBuy(s, cfg); T.eq(shown, charged) end,
  award_adds_stat = function() local s = save.defaults(); board.award(s, cfg.buckets[5]); T.near(s.upgrades.damage, 0.06, 1e-9) end,
}
