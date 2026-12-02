-- The casino's customers: the run's enemies off duty, wandering the floor without their tier glow
-- (the coloured ring round each sprite turns plain black). They stroll between spots beside the
-- machines and along the front of the floor, linger a while, and move on. Machines are never
-- walked through: a stroll drops into the open lane in front of the machines, crosses, and only
-- then heads up a side aisle. x, y are a customer's feet. rng() returns 0..1.
local customers = {}

customers.RING = { imp = "G", imp_b = "G", hellhound = "v", ghost = "v", skeleton = "b", wraith = "b", demon = "R" }
-- the ring colour is also the sprite's line work inside the body: all of it goes black
customers.LINEWORK = { skeleton = true }
local KINDS = { "imp", "imp_b", "hellhound", "ghost", "skeleton", "wraith", "demon" }
local FLOAT = { ghost = true, wraith = true }
local SPEED = { hellhound = 34, ghost = 18, wraith = 16, demon = 20 }
customers.MIN_X, customers.MAX_X = 24, 616
customers.MIN_Y, customers.MAX_Y = 172, 308

-- rows with every ring-coloured pixel that touches the outside turned black ("k"); all of them
-- when all is set
function customers.unglow(rows, ring, all)
  local out = {}
  for y, row in ipairs(rows) do
    local cells = {}
    for x = 1, #row do
      local c = row:sub(x, x)
      if c == ring and all then c = "k"
      elseif c == ring then
        for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
          local r = rows[y + d[2]]
          local n = r and r:sub(x + d[1], x + d[1]) or ""
          if n == "" or n == "." then c = "k"; break end
        end
      end
      cells[x] = c
    end
    out[y] = table.concat(cells)
  end
  return out
end

-- How many empty rows sit under the sprite's feet.
function customers.footPad(rows)
  local n = 0
  for i = #rows, 1, -1 do
    if rows[i]:find("[^.]") then break end
    n = n + 1
  end
  return n
end

-- the floor around the machines: a lane in front of them, and an aisle each side
local function floor(blocks)
  local left, right, bottom = math.huge, -math.huge, -math.huge
  for _, b in ipairs(blocks) do
    left, right, bottom = math.min(left, b.x), math.max(right, b.x + b.w), math.max(bottom, b.y + b.h)
  end
  return { laneTop = bottom + 8, leftEdge = left - 20, rightEdge = right + 20 }
end

local function between(rng, a, b) return a + rng() * (b - a) end
local function inLane(f, y) return y >= f.laneTop end

local function pickSpot(list)
  local rng, f = list.rng, list.floor
  if rng() < 0.5 then
    local x = rng() < 0.5 and between(rng, customers.MIN_X + 6, f.leftEdge) or between(rng, f.rightEdge, customers.MAX_X - 6)
    return x, between(rng, customers.MIN_Y, customers.MAX_Y)
  end
  return between(rng, customers.MIN_X, customers.MAX_X), between(rng, f.laneTop, customers.MAX_Y)
end

local function setOff(list, c)
  local f = list.floor
  local tx, ty = pickSpot(list)
  local sameAisle = not inLane(f, c.y) and not inLane(f, ty) and (c.x < f.leftEdge) == (tx < f.leftEdge)
  if sameAisle then
    c.path = { { tx, ty } }
  else
    local lane = inLane(f, ty) and ty or between(list.rng, f.laneTop, customers.MAX_Y)
    c.path = { { c.x, lane }, { tx, lane }, { tx, ty } }
  end
  c.mode = "walk"
end

function customers.new(rng, n, blocks)
  local list = { rng = rng or math.random, floor = floor(blocks) }
  local pool = {}
  for i, k in ipairs(KINDS) do pool[i] = k end
  for i = 1, math.min(n, #pool) do
    local kind = table.remove(pool, math.floor(list.rng() * #pool) + 1)
    local c = { kind = kind, facing = list.rng() < 0.5 and -1 or 1, t = list.rng() * 10, mode = "wait" }
    c.x, c.y = pickSpot(list)
    c.waitT = 0.5 + list.rng() * 3
    list[i] = c
  end
  return list
end

function customers.update(list, dt)
  for _, c in ipairs(list) do
    c.t = c.t + dt
    if c.mode == "wait" then
      c.waitT = c.waitT - dt
      if c.waitT <= 0 then setOff(list, c) end
    else
      local step = (SPEED[c.kind] or 24) * dt
      while step > 0 and c.path[1] do
        local p = c.path[1]
        local dx, dy = p[1] - c.x, p[2] - c.y
        local d = math.sqrt(dx * dx + dy * dy)
        if math.abs(dx) > 0.01 then c.facing = dx > 0 and 1 or -1 end
        if d <= step then
          c.x, c.y = p[1], p[2]; step = step - d
          table.remove(c.path, 1)
        else
          c.x, c.y = c.x + dx / d * step, c.y + dy / d * step; step = 0
        end
      end
      if not c.path[1] then c.mode, c.waitT = "wait", 1.5 + list.rng() * 4 end
    end
  end
end

-- Ghosts and wraiths drift a pixel up and down; the rest rise a pixel with each step while walking.
function customers.bob(c)
  if FLOAT[c.kind] then return math.floor(math.sin(c.t * 2 * math.pi / 3) + 0.5) end
  if c.mode ~= "walk" then return 0 end
  return -math.floor(math.abs(math.sin(c.t * 9)) + 0.5)
end

-- How far above the ground the sprite is drawn: ghosts and wraiths hover over their shadows, the
-- rest stand on theirs (lifting with each step).
customers.HOVER = 5
function customers.lift(c) return (FLOAT[c.kind] and customers.HOVER or 0) - customers.bob(c) end

return customers
