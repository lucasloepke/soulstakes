-- Plinko board physics + buying/awarding. Pure (no love.*).
local economy = require("src.game.economy")
local board = {}

local SUB = 1 / 120
local ROW_GAP = 20
local FIRST_ROW = 30
local MAX_SPEED = 320

function board.new(cfg, x, y)
  local s = cfg.pegSpacing
  local b = { cfg = cfg, x = x, y = y, pegs = {}, balls = {}, acc = 0 }
  b.nb = #cfg.buckets
  b.width = b.nb * s
  for r = 0, cfg.rows - 1 do
    local py = FIRST_ROW + r * ROW_GAP
    if r % 2 == 0 then
      for i = 0, b.nb - 1 do b.pegs[#b.pegs + 1] = { x = s / 2 + i * s, y = py, row = r } end
    else
      for i = 1, b.nb - 1 do b.pegs[#b.pegs + 1] = { x = i * s, y = py, row = r } end
    end
  end
  -- walls sit just far enough out that a ball always fits between a wall and the edge pegs
  b.pad = math.max(0, 2 * cfg.ballRadius + 2 - (s / 2 - cfg.pegRadius))
  b.top = 0
  b.bottom = FIRST_ROW + (cfg.rows - 1) * ROW_GAP + 16
  return b
end

function board.bucketAt(b, x)
  local i = math.floor(x / b.cfg.pegSpacing) + 1
  return math.max(1, math.min(b.nb, i))
end

function board.dropBall(b, x)
  local r = b.cfg.ballRadius
  local ball = { x = math.max(r, math.min(b.width - r, x)), y = b.top, vx = 0, vy = 0, slowT = 0, flip = 1 }
  b.balls[#b.balls + 1] = ball
  return ball
end

local function substep(b, ball, rng, onPeg)
  local cfg = b.cfg
  local br, pr = cfg.ballRadius, cfg.pegRadius
  ball.vy = ball.vy + cfg.gravity * SUB
  ball.vx = ball.vx * (1 - (cfg.drag or 0) * SUB)
  ball.x, ball.y = ball.x + ball.vx * SUB, ball.y + ball.vy * SUB
  for i = 1, #b.pegs do
    local p = b.pegs[i]
    local dx, dy = ball.x - p.x, ball.y - p.y
    local d2, min = dx * dx + dy * dy, br + pr
    if d2 < min * min then
      local d = math.sqrt(d2)
      local nx, ny
      if d < 1e-6 then nx, ny = 0, -1 else nx, ny = dx / d, dy / d end
      ball.x, ball.y = p.x + nx * min, p.y + ny * min
      local vn = ball.vx * nx + ball.vy * ny
      if vn < 0 then
        ball.vx = ball.vx - (1 + cfg.restitution) * vn * nx
        ball.vy = ball.vy - (1 + cfg.restitution) * vn * ny
        local speed = math.sqrt(ball.vx * ball.vx + ball.vy * ball.vy)
        ball.vx = ball.vx + (rng() - 0.5) * 2 * cfg.jitter * speed
        if cfg.maxVx then ball.vx = math.max(-cfg.maxVx, math.min(cfg.maxVx, ball.vx)) end
        ball.hitPeg = p
        if onPeg then onPeg(ball, p) end
      end
    end
  end
  local lo, hi = br - b.pad, b.width + b.pad - br
  if ball.x < lo then ball.x = lo; ball.vx = math.abs(ball.vx) * cfg.restitution end
  if ball.x > hi then ball.x = hi; ball.vx = -math.abs(ball.vx) * cfg.restitution end
  local speed = math.sqrt(ball.vx * ball.vx + ball.vy * ball.vy)
  local cap = cfg.maxSpeed or MAX_SPEED
  if speed > cap then ball.vx, ball.vy = ball.vx / speed * cap, ball.vy / speed * cap end
  -- stall guard: a ball balanced on a peg gets a sideways nudge
  if speed < 5 then ball.slowT = ball.slowT + SUB else ball.slowT = 0 end
  if ball.slowT >= 0.25 then
    local s = cfg.pegSpacing
    local sign
    if ball.x < s then sign = 1 elseif ball.x > b.width - s then sign = -1  -- wedged at a wall: push inward
    else
      local r = rng()
      if r == 0.5 then sign = ball.flip; ball.flip = -ball.flip else sign = r < 0.5 and -1 or 1 end
    end
    ball.vx = sign * 30
    ball.slowT = 0
  end
end

-- Advances all balls; returns { {ball, bucketIndex}, ... } for balls that landed (and removes them).
-- onPeg(ball, peg), if given, is called on each peg bounce.
function board.step(b, dt, rng, onPeg)
  local landed = {}
  b.acc = b.acc + dt
  while b.acc >= SUB do
    b.acc = b.acc - SUB
    for i = #b.balls, 1, -1 do
      local ball = b.balls[i]
      substep(b, ball, rng, onPeg)
      if ball.y >= b.bottom then
        table.remove(b.balls, i)
        landed[#landed + 1] = { ball = ball, bucketIndex = board.bucketAt(b, ball.x) }
      end
    end
  end
  return landed
end

-- Runs every ball in flight to a bucket (used when leaving the table so paid balls always pay out).
function board.settle(b, rng)
  local landed = {}
  for _ = 1, 60 * 30 do -- at most 30 simulated seconds
    if #b.balls == 0 then break end
    for _, l in ipairs(board.step(b, 1 / 60, rng)) do landed[#landed + 1] = l end
  end
  for i = #b.balls, 1, -1 do -- anything still up there lands where it is
    landed[#landed + 1] = { ball = b.balls[i], bucketIndex = board.bucketAt(b, b.balls[i].x) }
    b.balls[i] = nil
  end
  return landed
end

function board.nextPrice(save, cfg) return economy.price(cfg.baseCost, cfg.growth, save.ballsBought) end

function board.tryBuy(save, cfg)
  local price = board.nextPrice(save, cfg)
  if save.chips < price then return false, price end
  save.chips = save.chips - price
  save.ballsBought = save.ballsBought + 1
  return true, price
end

function board.award(save, bucket)
  save.upgrades[bucket.stat] = (save.upgrades[bucket.stat] or 0) + bucket.amount
end

return board
