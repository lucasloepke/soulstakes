local board = require("src.plinko.board")
local cfg = require("data.plinko")
local function dropUntilLanded(b, x, rng, maxSteps)
  board.dropBall(b, x)
  for i = 1, maxSteps or 2000 do
    local r = board.step(b, 1 / 60, rng)
    if #r > 0 then return r[1].bucketIndex, i end
  end
end
return {
  bucket_at_edges = function() local b = board.new(cfg, 0, 0); T.eq(board.bucketAt(b, -50), 1); T.eq(board.bucketAt(b, 1e6), #cfg.buckets) end,
  ball_lands_in_a_bucket = function()
    local b = board.new(cfg, 0, 0); local landed = dropUntilLanded(b, b.width / 2, seededRng(7))
    T.ok(landed and landed >= 1 and landed <= #cfg.buckets)
  end,
  deterministic_with_same_seed = function()
    local a = dropUntilLanded(board.new(cfg, 0, 0), 100, seededRng(11))
    local b = dropUntilLanded(board.new(cfg, 0, 0), 100, seededRng(11))
    T.eq(a, b)
  end,
  test_board_ball_never_stalls = function()
    local b = board.new(cfg, 0, 0)
    local landed, steps = dropUntilLanded(b, b.pegs[1].x, constRng(0.5), 600) -- 10 simulated seconds
    T.ok(landed, "ball dropped onto a peg top must land within 10 s")
  end,
  drops_spread_across_buckets = function()
    local rng = seededRng(42); local seen, n = {}, 0
    for i = 1, 300 do
      local b = board.new(cfg, 0, 0)
      local k = dropUntilLanded(b, rng() * b.width, rng)
      if k and not seen[k] then seen[k] = true; n = n + 1 end
    end
    T.ok(n >= 7, "only " .. n .. " distinct buckets hit")
  end,
  settle_lands_every_ball_in_flight = function()
    local b = board.new(cfg, 0, 0)
    for i = 1, 5 do board.dropBall(b, 80 + i * 10) end
    board.step(b, 0.2, seededRng(1))
    local landed = board.settle(b, seededRng(2))
    T.eq(#landed, 5); T.eq(#b.balls, 0)
    for _, l in ipairs(landed) do T.ok(l.bucketIndex >= 1 and l.bucketIndex <= #cfg.buckets) end
  end,
  ball_stays_inside_walls = function()
    local b = board.new(cfg, 0, 0); board.dropBall(b, 1)
    local rng = seededRng(3)
    for i = 1, 600 do
      for _, ball in ipairs(b.balls) do T.ok(ball.x >= -b.pad - 0.01 and ball.x <= b.width + b.pad + 0.01, "x=" .. ball.x) end
      if #board.step(b, 1 / 60, rng) > 0 then break end
    end
  end,
}
