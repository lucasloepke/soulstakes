-- The SOULSTAKES title in hand-made pixel letters (data/title_font.lua): gold lit ember from the fire below,
-- a black outline and red depth, SOUL's O a casino chip that flips now and then, a devil's tail off the last S, a shine sweeping across, the letters bobbing a
-- little out of step. The intro drops the same letters in one by one (opts.offset).
local font = require("data.title_font")
local colors = require("src.ui.colors")
local title = {}

title.GLINT_EVERY, title.GLINT_TIME = 4.5, 0.9
title.FLIP_EVERY, title.FLIP_TIME = 6, 0.7
title.P = 4 -- screen pixels per title pixel
local LIT_ROWS = 5 -- rows above this are gold, below ember

-- In title pixels: fill = { x, y, glyph, c ("#" or a palette letter), tail? }, outline and depth =
-- { x, y, glyph (, d) }, boxes[i] = { x, w } per letter, chip = { glyph, x, w } (the O's slot), w and h.
function title.build(text)
  local fill, outline, depth, boxes = {}, {}, {}, {}
  local x, n, chip = 0, #text, nil
  for i = 1, n do
    local ch = text:sub(i, i)
    local mine = {}
    local function add(cx, cy, c, tail)
      fill[#fill + 1] = { x = cx, y = cy, glyph = i, c = c, tail = tail }
      mine[#mine + 1] = { cx, cy }
      mine[cx .. "," .. cy] = true
    end
    local width
    if ch == "O" then
      width = #font.chip[1]
      chip = { glyph = i, x = x, w = width }
    else
      local rows = assert(font.glyphs[ch], "no title glyph for " .. ch)
      width = #rows[1]
      for ry, row in ipairs(rows) do
        for rx = 1, width do
          local c = row:sub(rx, rx)
          if c ~= "." then add(x + rx - 1, ry - 1, c) end
        end
      end
    end
    if i == n then -- the tail curls off the last letter, bottom aligned
      local bx, by = x + width, font.height - #font.tail
      for ry, row in ipairs(font.tail) do
        for rx = 1, #row do
          local c = row:sub(rx, rx)
          if c ~= "." then add(bx + rx - 1, by + ry - 1, c, true) end
        end
      end
    end
    -- this letter's own outline and depth, so they move with it
    local seen = {}
    for _, cell in ipairs(mine) do
      local cx, cy = cell[1], cell[2]
      for d = 1, 2 do
        local k = cx .. "," .. (cy + d)
        if not mine[k] and not seen[d .. k] then
          seen[d .. k] = true
          depth[#depth + 1] = { x = cx, y = cy + d, glyph = i, d = d }
        end
      end
      for dy = -1, 1 do for dx = -1, 1 do
        local k = (cx + dx) .. "," .. (cy + dy)
        if not mine[k] and not seen["o" .. k] then
          seen["o" .. k] = true
          outline[#outline + 1] = { x = cx + dx, y = cy + dy, glyph = i }
        end
      end end
    end
    boxes[i] = { x = x, w = width }
    x = x + width + 1
  end
  local w = 0
  for _, c in ipairs(fill) do w = math.max(w, c.x + 1) end
  if chip then w = math.max(w, chip.x + chip.w) end
  return { fill = fill, outline = outline, depth = depth, boxes = boxes, chip = chip, w = w, h = font.height + 2 }
end

-- Where the shine is (in title pixels along x + y/2) at time t, or nil between sweeps.
function title.glintAt(t, w)
  local k = (t % title.GLINT_EVERY) - (title.GLINT_EVERY - title.GLINT_TIME)
  if k < 0 then return nil end
  return -4 + (w + 12) * (k / title.GLINT_TIME)
end

-- The chip's horizontal scale: 1 at rest, one full turn (through edge-on) every FLIP_EVERY seconds.
function title.chipScale(t)
  local k = (t % title.FLIP_EVERY) - (title.FLIP_EVERY - title.FLIP_TIME)
  if k < 0 then return 1 end
  return math.cos(2 * math.pi * k / title.FLIP_TIME)
end

local built
local function layout() built = built or title.build("SOULSTAKES"); return built end

-- The title's size in screen pixels, and letter i's centre x (for dust and the like) when centred on cx.
function title.size(P) P = P or title.P; local b = layout(); return b.w * P, b.h * P end
function title.letterCenter(i, cx, P)
  P = P or title.P
  local b = layout()
  return math.floor(cx - b.w * P / 2) + (b.boxes[i].x + b.boxes[i].w / 2) * P
end

-- Draws the title centred on cx with its top at y. opts (all optional):
--   P: screen pixels per title pixel; bob: false to hold the letters still;
--   offset(i): letter i's extra y, or nil to leave it out; hot(i): true to draw letter i white-hot.
function title.draw(cx, y, t, opts)
  opts = opts or {}
  local b = layout()
  local P = opts.P or title.P
  local ox = math.floor(cx - b.w * P / 2)
  local glint = title.glintAt(t, b.w)
  local dy = {}
  for i = 1, #b.boxes do
    local off = 0
    if opts.offset then off = opts.offset(i) end
    if off ~= nil and opts.bob ~= false then off = off + math.floor(math.sin(t * 2.2 - i * 0.55) * 1.5 + 0.5) end
    dy[i] = off and math.floor(off + 0.5)
  end
  local function rect(c)
    if dy[c.glyph] then love.graphics.rectangle("fill", ox + c.x * P, y + c.y * P + dy[c.glyph], P, P) end
  end
  colors.set("k")
  for _, c in ipairs(b.outline) do rect(c) end
  colors.set("d")
  for _, c in ipairs(b.depth) do if c.d == 2 then rect(c) end end
  colors.set("r")
  for _, c in ipairs(b.depth) do if c.d == 1 then rect(c) end end
  for _, c in ipairs(b.fill) do
    if dy[c.glyph] then
      local key = c.c == "#" and (c.y < LIT_ROWS and "y" or "o") or c.c
      if (glint and math.abs(c.x + c.y * 0.5 - glint) < 1.2) or (opts.hot and opts.hot(c.glyph)) then key = "w" end
      colors.set(key); rect(c)
    end
  end
  if b.chip and dy[b.chip.glyph] then title.drawChip(ox + b.chip.x * P, y + dy[b.chip.glyph], P,
    title.chipScale(t), opts.hot and opts.hot(b.chip.glyph)) end
  love.graphics.setColor(1, 1, 1, 1)
end

-- The chip as a grid of palette letters (rows of [x] = letter or nil): the chip shifted in by its
-- outline, the black outline around it, its red depth two rows below, layered like the letters'.
-- hot: the chip itself all white (falling in the intro), outline and depth as usual.
function title.chipPixels(rows, hot)
  local h, w = #rows, #rows[1]
  local grid = { w = w + 2, h = h + 3 }
  for y = 1, grid.h do grid[y] = {} end
  local function on(x, y) local r = rows[y]; return r and x >= 1 and x <= w and r:sub(x, x) ~= "." end
  for y = 1, h do for x = 1, w do
    if on(x, y) then
      for dy = -1, 1 do for dx = -1, 1 do
        if not on(x + dx, y + dy) then grid[y + 1 + dy][x + 1 + dx] = "k" end
      end end
    end
  end end
  for _, d in ipairs({ 2, 1 }) do
    for y = 1, h do for x = 1, w do
      if on(x, y) and not on(x, y + d) then grid[y + 1 + d][x + 1] = d == 1 and "r" or "d" end
    end end
  end
  for y = 1, h do for x = 1, w do if on(x, y) then grid[y + 1][x + 1] = hot and "w" or rows[y]:sub(x, x) end end end
  return grid
end

local chipImgs = {}
local function chipImage(hot)
  local key = hot and "hot" or "cold"
  if chipImgs[key] then return chipImgs[key] end
  local grid = title.chipPixels(font.chip, hot)
  local data = love.image.newImageData(grid.w, grid.h)
  for y = 1, grid.h do
    local row = grid[y]
    for x = 1, grid.w do
      local c = row[x] and colors[row[x]]
      if c then data:setPixel(x - 1, y - 1, c[1], c[2], c[3], 1) end
    end
  end
  local img = love.graphics.newImage(data)
  img:setFilter("nearest", "nearest")
  chipImgs[key] = img
  return img
end

-- The chip with its top-left (inside the outline) at (x, y), P screen pixels per pixel, turned to
-- horizontal scale k; its edge shows while it is nearly side-on.
function title.drawChip(x, y, P, k, hot)
  local img = chipImage(hot)
  local w, h = #font.chip[1], #font.chip
  local cx = x + w * P / 2
  if math.abs(k) < 0.45 then -- the chip's edge, seen as it turns
    local ew, eh = P, (h - 2) * P
    local ex, ey = math.floor(cx - ew / 2), y + P
    colors.set("k"); love.graphics.rectangle("fill", ex - 1, ey - 1, ew + 2, eh + 2)
    colors.set("r"); love.graphics.rectangle("fill", ex, ey, ew, eh)
    colors.set("w")
    for i = 0, 2 do love.graphics.rectangle("fill", ex, ey + P + i * 2 * P, ew, P) end
  end
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(img, cx, y + h * P / 2, 0, P * k, P, 1 + w / 2, 1 + h / 2)
end

return title
