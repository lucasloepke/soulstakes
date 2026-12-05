local board = require("src.plinko.board")
local cfg = require("data.plinko")
local save = require("src.save")

local NONE = { magnet = false, bumpers = false, gold = false, second = false }
local function with(k) local r = {}; for key, v in pairs(NONE) do r[key] = v end; r[k] = true; return r end

-- Drops n balls one at a time at x (or spread across the dropper's range) and returns the bucket each lands in.
local function landings(rig, n, x, seed)
  local rng, out = seededRng(seed or 7), {}
  for i = 1, n do
    local b = board.new(cfg, 0, 0, rig)
    local at = x or (cfg.dropMin + (cfg.dropMax - cfg.dropMin) * (i - 0.5) / n)
    board.dropBall(b, at + (rng() - 0.5) * 2 * cfg.dropJitter)
    out[i] = board.settle(b, rng)[1].bucketIndex
  end
  return out
end

return {
  no_rig_is_todays_board = function()
    local a, b = landings(nil, 60, 100, 3), landings(NONE, 60, 100, 3)
    for i = 1, #a do T.eq(a[i], b[i], "drop " .. i) end
    T.eq(#board.new(cfg, 0, 0, NONE).pegs, #board.new(cfg, 0, 0).pegs)
  end,
  magnet_lands_nearer_the_aim = function()
    local aim = 3.5 * cfg.pegSpacing -- bucket 4's centre
    local function spread(rig) local s = 0; for _, i in ipairs(landings(rig, 400, aim)) do s = s + math.abs(i - 4) end; return s / 400 end
    local plain, pulled = spread(NONE), spread(with("magnet"))
    T.ok(pulled <= plain * 0.75, string.format("magnet spread %.2f vs %.2f", pulled, plain))
  end,
  bumpers_send_more_balls_to_the_edges = function()
    local function edges(rig) local n = 0; for _, i in ipairs(landings(rig, 600)) do if i == 1 or i == #cfg.buckets then n = n + 1 end end; return n end
    local plain, bumped = edges(NONE), edges(with("bumpers"))
    T.ok(bumped >= plain * 1.3 and bumped > plain + 5, "edge balls " .. bumped .. " vs " .. plain)
    local pegs = 0; for _, p in ipairs(board.new(cfg, 0, 0, with("bumpers")).pegs) do if p.bumper then pegs = pegs + 1 end end
    T.eq(pegs, 2)
  end,
  gold_buckets_pay_double = function()
    local plain, gold = board.new(cfg, 0, 0, NONE), board.new(cfg, 0, 0, with("gold"))
    T.eq(board.payout(plain, 2), cfg.buckets[2].amount); T.eq(board.payout(gold, 2), cfg.buckets[2].amount * 2)
    T.eq(board.payout(gold, 8), cfg.buckets[8].amount * 2); T.eq(board.payout(gold, 5), cfg.buckets[5].amount)
    T.eq(board.payout(gold, 1), cfg.buckets[1].amount) -- the edges were always the big ones
    T.eq(board.gold(plain, 1), true); T.eq(board.gold(plain, 2), false); T.eq(board.gold(gold, 2), true); T.eq(board.gold(gold, 5), false)
  end,
  award_pays_the_amount_given = function()
    local s = save.defaults(); board.award(s, cfg.buckets[2], 0.12); T.near(s.upgrades.area, 0.12)
    board.award(s, cfg.buckets[2]); T.near(s.upgrades.area, 0.12 + cfg.buckets[2].amount)
  end,
  second_ball_drops_two_for_one_price = function()
    local s = save.defaults(); s.chips = board.nextPrice(s, cfg)
    local ok, xs = board.buyDrop(s, cfg, with("second"), 100)
    T.eq(ok, true); T.eq(#xs, 2); T.eq(s.chips, 0); T.eq(s.ballsBought, 1); T.ok(xs[1] ~= xs[2])
    for _, x in ipairs(xs) do T.ok(x >= cfg.dropMin - cfg.pegSpacing and x <= cfg.dropMax + cfg.pegSpacing) end
    local s2 = save.defaults(); s2.chips = 1000
    local _, one = board.buyDrop(s2, cfg, NONE, 100); T.eq(#one, 1); T.eq(one[1], 100)
    local s3 = save.defaults(); s3.chips = 0; T.eq(board.buyDrop(s3, cfg, NONE, 100), false)
  end,
}
