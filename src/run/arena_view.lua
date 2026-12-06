-- Draws the arena: flagstone floor, decals, landmarks, and the rock and lava band at the edge.
local cfg = require("data.arena")
local sprites = require("src.gfx.sprites")

local view = {}
local W, H, T = cfg.halfW, cfg.halfH, 32
local NX, NY = 2 * W / T, 2 * H / T

-- Floor variant per cell: mostly plain stone, some cracked, the ember crack rare.
local FLOOR = { 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 1, 2, 3, 4, 5, 6, 7, 8, 9, 6, 7, 10 }
local FLOOR_NAMES = {}
for i = 1, 10 do FLOOR_NAMES[i] = "arena_floor_" .. i end
local function hash(x, y)
  local v = math.sin(x * 12.9898 + y * 78.233) * 43758.5453
  return v - math.floor(v)
end

-- Decals, placed once by a fixed seed (the same arena every run).
local decals
-- The circle's dressing (data/circles.lua look): a floor tint, an edge (lava) tint, landmark sprite swaps (a
-- name, or a list taken in turn), its own decal kinds, and (step 9) its own art: floor tiles, wall, what lies beyond
-- it, and its light colours. Circle 1's look changes nothing.
local look = { floor = { 1, 1, 1 }, edge = { 1, 1, 1 }, sprites = {} }
function view.look() return look end
function view.setLook(l)
  local newDecals = (l and l.decals) ~= (look and look.decals)
  look = l or { floor = { 1, 1, 1 }, edge = { 1, 1, 1 }, sprites = {} }
  if newDecals then decals = nil end
end
-- The floor tile for cell (ix, iy): the look's own tiles, else the flagstones. The same every call.
function view.floorName(ix, iy)
  local h = hash(ix, iy)
  local own = look.art and look.art.floors
  if own then return own[1 + math.floor(h * #own)] end
  return FLOOR_NAMES[FLOOR[1 + math.floor(h * #FLOOR)]]
end

local function tint(c, k) love.graphics.setColor(c[1] * (k or 1), c[2] * (k or 1), c[3] * (k or 1), 1) end

local function buildDecals()
  decals = {}
  local s = 12345
  local function rnd() s = (s * 16807) % 2147483647; return (s - 1) / 2147483646 end
  local kinds = look.decals or cfg.decals.kinds
  while #decals < cfg.decals.count do
    local x, y = -W + 24 + rnd() * (2 * W - 48), -H + 24 + rnd() * (2 * H - 48)
    local ok = (x - cfg.start.x) ^ 2 + (y - cfg.start.y) ^ 2 > 90 * 90
    for _, lm in ipairs(cfg.landmarks) do
      if (x - lm.x) ^ 2 + (y - lm.y) ^ 2 < (lm.r + 10) ^ 2 then ok = false end
    end
    local kind = kinds[1 + math.floor(rnd() * #kinds)]
    if ok then decals[#decals + 1] = { kind = "arena_" .. kind, x = math.floor(x), y = math.floor(y), flip = rnd() < 0.5 and -1 or 1 } end
  end
end

local function visible(x, y, camX, camY, pad)
  return x > camX - pad and x < camX + 640 + pad and y > camY - pad and y < camY + 360 + pad
end

function view.drawFloor(camX, camY)
  if not decals then buildDecals() end
  tint(look.floor)
  local ix0 = math.max(0, math.floor((camX + W) / T))
  local iy0 = math.max(0, math.floor((camY + H) / T))
  local ix1 = math.min(NX - 1, math.floor((camX + 640 + W) / T))
  local iy1 = math.min(NY - 1, math.floor((camY + 360 + H) / T))
  for ix = ix0, ix1 do
    for iy = iy0, iy1 do
      love.graphics.draw(sprites.get(view.floorName(ix, iy)), -W + ix * T, -H + iy * T)
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
  for _, d in ipairs(decals) do
    if visible(d.x, d.y, camX, camY, 16) then sprites.draw(d.kind, d.x, d.y, { sx = d.flip }) end
  end
end

local TALL = { pillar = "arena_pillar", candelabra = "arena_candelabra" }

-- Landmarks. Tall ones are drawn in two passes around the entities so the player can pass behind them:
-- pass "back" draws those whose base is above (py), pass "front" the rest.
-- A landmark's sprite in this circle: the look's swap for its kind (a list is taken in turn), else its own.
local function landmarkImg(lm, i)
  local swap = look.sprites[lm.kind]
  if type(swap) == "table" then return swap[(i - 1) % #swap + 1] end
  return swap or TALL[lm.kind]
end
view.landmarkImg = landmarkImg

function view.drawLandmarks(camX, camY, t, py, pass)
  love.graphics.setColor(1, 1, 1, 1)
  for i, lm in ipairs(cfg.landmarks) do
    if visible(lm.x, lm.y, camX, camY, 100) then
      if lm.kind == "ruin" then
        if pass == "back" then
          love.graphics.setColor(0, 0, 0, 0.35); love.graphics.ellipse("fill", lm.x + 3, lm.y + 5, 48, 46)
          love.graphics.setColor(1, 1, 1, 1)
          sprites.draw("arena_ruin", lm.x, lm.y)
        end
      elseif (pass == "back") == (lm.y <= py) then
        local img = landmarkImg(lm, i)
        local h = sprites.get(img):getHeight()
        love.graphics.setColor(0, 0, 0, 0.4); love.graphics.ellipse("fill", lm.x, lm.y, lm.kind == "pillar" and math.max(10, sprites.get(img):getWidth() / 2 - 1) or 6, 4)
        love.graphics.setColor(1, 1, 1, 1)
        sprites.draw(img, lm.x, lm.y - h / 2 + 2)
      end
    end
  end
end

-- Light sources the arena itself provides (candelabras), appended to `out`.
function view.lights(t, out)
  for i, lm in ipairs(cfg.landmarks) do
    if lm.kind == "candelabra" then
      local f = math.sin(t * 9 + i * 1.7) * 3 + math.sin(t * 23 + i) * 2
      out[#out + 1] = { x = lm.x, y = lm.y - 14, r = 105 + f, glow = look.art and look.art.candle or { 1, 0.55, 0.2, 0.16 } }
    end
  end
  return out
end

local glowImg, quads
local function edgeGlow()
  if glowImg then return glowImg end
  local d = love.image.newImageData(1, 64)
  d:mapPixel(function(_, y) local k = 1 - y / 63; return 1, 1, 1, k * k end)
  glowImg = love.graphics.newImage(d)
  glowImg:setFilter("linear", "linear")
  return glowImg
end

-- The rock band and the lava beyond it (or the circle's own wall and what lies past it). Drawn after the darkness:
-- the lava is its own light.
function view.drawEdge(camX, camY, t)
  local x0 = -W + math.floor((camX + W) / T) * T -- cells line up with the floor's
  local y0 = -H + math.floor((camY + H) / T) * T
  local seesEdge = camX < -W + T or camX + 640 > W - T or camY < -H + T or camY + 360 > H - T
  if not seesEdge then return end
  -- lava
  local art = look.art
  local lava = sprites.get(art and art.beyond or "arena_lava")
  local LS = lava:getWidth()
  quads = quads or {}
  for x = x0, camX + 640, T do
    for y = y0, camY + 360, T do
      if x < -W or x >= W or y < -H or y >= H then
        local qx, qy = x % LS, y % LS
        local key = qx * 1000 + qy
        quads[key] = quads[key] or love.graphics.newQuad(qx, qy, T, T, LS, LS)
        if art then love.graphics.setColor(1, 1, 1, 1) -- a wall's far side doesn't pulse
        else
          local p = 0.85 + 0.15 * math.sin(t * 1.6 + x * 0.013 + y * 0.021)
          love.graphics.setColor(p * look.edge[1], p * 0.92 * look.edge[2], p * 0.85 * look.edge[3], 1)
        end
        love.graphics.draw(lava, quads[key], x, y)
      end
    end
  end
  -- glow spilling onto the floor
  local g = edgeGlow()
  local pulse = 0.22 + 0.05 * math.sin(t * 1.3)
  love.graphics.setBlendMode("add")
  if art then local c = art.wallGlow; love.graphics.setColor(c[1], c[2], c[3], pulse * 0.6)
  else love.graphics.setColor(0.9 * look.edge[1], 0.35 * look.edge[2], 0.1 * look.edge[3], pulse) end
  love.graphics.draw(g, -W, -H, 0, 2 * W, 1)                         -- top: fades downward
  love.graphics.draw(g, W, H, math.pi, 2 * W, 1)                     -- bottom
  love.graphics.draw(g, -W, H, -math.pi / 2, 2 * H, 1)               -- left
  love.graphics.draw(g, W, -H, math.pi / 2, 2 * H, 1)                -- right
  love.graphics.setBlendMode("alpha")
  -- rock band, one cell outside the floor
  local edge = sprites.get(art and art.wall or "arena_rock_edge")
  local corner = sprites.get(art and art.corner or "arena_rock_corner")
  love.graphics.setColor(0.8, 0.75, 0.75, 1)
  local L = edge:getWidth() -- the edge strip; both sides of the floor are multiples of it
  local function strip(x, y, r) if visible(x, y, camX, camY, L) then love.graphics.draw(edge, x, y, r, 1, 1, L / 2, T / 2) end end
  for x = -W + L / 2, W, L do
    strip(x, -H - T / 2, 0)
    strip(x, H + T / 2, math.pi)
  end
  for y = -H + L / 2, H, L do
    strip(-W - T / 2, y, -math.pi / 2)
    strip(W + T / 2, y, math.pi / 2)
  end
  local function cell(img, x, y, r) if visible(x, y, camX, camY, T) then love.graphics.draw(img, x, y, r, 1, 1, T / 2, T / 2) end end
  cell(corner, -W - T / 2, -H - T / 2, 0)
  cell(corner, W + T / 2, -H - T / 2, math.pi / 2)
  cell(corner, W + T / 2, H + T / 2, math.pi)
  cell(corner, -W - T / 2, H + T / 2, -math.pi / 2)
  love.graphics.setColor(1, 1, 1, 1)
end

return view
