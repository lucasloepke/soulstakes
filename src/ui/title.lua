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
-- { x, y, glyph (, d) }, boxes[i] = { x, w } per letter, chip = { glyph, x, w } (the O's slot), w and h,
-- lw (the letters' width without the tail).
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
      width = font.chipSlot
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
  local last = boxes[n]
  return { fill = fill, outline = outline, depth = depth, boxes = boxes, chip = chip, w = w, h = font.height + 2,
    lw = last.x + last.w } -- lw: the letters alone; the title centres on them and the tail hangs right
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
  return math.floor(cx - b.lw * P / 2) + (b.boxes[i].x + b.boxes[i].w / 2) * P
end

-- Draws the title's letters centred on cx (the tail hangs off to the right) with its top at y. opts (all optional):
--   P: screen pixels per title pixel; bob: false to hold the letters still;
--   offset(i): letter i's extra y, or nil to leave it out; hot(i): true to draw letter i white-hot.
function title.draw(cx, y, t, opts)
  opts = opts or {}
  local b = layout()
  local P = opts.P or title.P
  local ox = math.floor(cx - b.lw * P / 2)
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
  if b.chip and dy[b.chip.glyph] then
    title.drawChip(ox + (b.chip.x + b.chip.w / 2) * P, y + font.height * P / 2 + dy[b.chip.glyph],
      font.chipScale * P / title.P, title.chipScale(t), opts.hot and opts.hot(b.chip.glyph))
  end
  love.graphics.setColor(1, 1, 1, 1)
end

-- The chip picture with the letters' red depth under it, as a grid ([y][x] = { r, g, b, a } from the
-- picture, or "r" / "d" for the depth, or nil), two rows taller than the picture. src = { w, h,
-- get(x, y) -> { r, g, b, a } or nil }. hot: everything but the dark outline turns white ("w").
function title.chipComposite(src, hot)
  local grid = { w = src.w, h = src.h + 2 }
  for y = 1, grid.h do grid[y] = {} end
  local function on(x, y) return y >= 1 and y <= src.h and src.get(x, y) ~= nil end
  for _, d in ipairs({ 2, 1 }) do
    for y = 1, src.h do for x = 1, src.w do
      if on(x, y) and not on(x, y + d) then grid[y + d][x] = d == 1 and "r" or "d" end
    end end
  end
  for y = 1, src.h do for x = 1, src.w do
    local c = src.get(x, y)
    if c then grid[y][x] = (hot and c[1] + c[2] + c[3] > 0.25) and "w" or c end
  end end
  -- the picture's drawn part, for centring
  local x0, x1, y0, y1 = math.huge, -math.huge, math.huge, -math.huge
  for y = 1, src.h do for x = 1, src.w do
    if on(x, y) then x0, x1, y0, y1 = math.min(x0, x), math.max(x1, x), math.min(y0, y), math.max(y1, y) end
  end end
  grid.box = { x0 = x0, x1 = x1, y0 = y0, y1 = y1 }
  return grid
end

local chipImgs = {}
local function chipImage(hot)
  local key = hot and "hot" or "cold"
  if chipImgs[key] then return chipImgs[key], chipImgs.box end
  local pic = love.image.newImageData("assets/sprites/title_chip.png")
  local src = { w = pic:getWidth(), h = pic:getHeight(), get = function(x, y)
    local r, g, b, a = pic:getPixel(x - 1, y - 1)
    if a > 0 then return { r, g, b, a } end
  end }
  local grid = title.chipComposite(src, hot)
  local data = love.image.newImageData(grid.w, grid.h)
  for y = 1, grid.h do
    for x = 1, grid.w do
      local c = grid[y][x]
      if type(c) == "string" then c = colors[c] end
      if c then data:setPixel(x - 1, y - 1, c[1], c[2], c[3], 1) end
    end
  end
  local img = love.graphics.newImage(data)
  img:setFilter("nearest", "nearest")
  chipImgs[key], chipImgs.box = img, grid.box
  return img, grid.box
end

-- The chip centred on (cx, cy), s screen pixels per picture pixel, turned to horizontal scale k; its
-- edge shows while it is nearly side-on.
function title.drawChip(cx, cy, s, k, hot)
  local img, box = chipImage(hot)
  local cw, ch = box.x1 - box.x0 + 1, box.y1 - box.y0 + 1
  -- whole-pixel top-left at rest, so the picture lands on the screen grid
  local left, top = math.floor(cx - cw * s / 2 + 0.5), math.floor(cy - ch * s / 2 + 0.5)
  local mx = left + cw * s / 2
  if math.abs(k) < 0.45 then -- the chip's edge, seen as it turns
    local ew, eh = 2 * s, (ch - 4) * s
    local ex, ey = math.floor(mx - ew / 2), top + 2 * s
    colors.set("k"); love.graphics.rectangle("fill", ex - s, ey - s, ew + 2 * s, eh + 2 * s)
    colors.set("r"); love.graphics.rectangle("fill", ex, ey, ew, eh)
    colors.set("y")
    for i = 0, 2 do love.graphics.rectangle("fill", ex, ey + math.floor((i + 0.5) * eh / 3 - s / 2), ew, s) end
  end
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(img, mx, top, 0, s * k, s, box.x0 - 1 + cw / 2, box.y0 - 1)
end

return title
