-- The menu title in hand-made pixel letters (data/title_font.lua): gold lit ember from the fire below,
-- a black outline and red depth, SOUL's O a casino chip that flips now and then, a devil's tail off
-- the last S, a shine sweeping across, and the letters bobbing a little out of step.
local font = require("data.title_font")
local colors = require("src.ui.colors")
local title = {}

title.GLINT_EVERY, title.GLINT_TIME = 4.5, 0.9
title.FLIP_EVERY, title.FLIP_TIME = 6, 0.7
local LIT_ROWS = 5 -- rows above this are gold, below ember

-- Cells in title pixels: fill = { x, y, glyph, c (palette letter or "#"), chip?, tail? },
-- outline and depth = { x, y, glyph }. w, h: the title's size in title pixels.
function title.build(text)
  local fill, outline, depth = {}, {}, {}
  local x, n = 0, #text
  local chipX
  for i = 1, n do
    local ch = text:sub(i, i)
    local rows = ch == "O" and font.chip or assert(font.glyphs[ch], "no title glyph for " .. ch)
    local mine = {}
    local function add(cx, cy, c, extra)
      local cell = { x = cx, y = cy, glyph = i, c = c }
      if extra then for k, v in pairs(extra) do cell[k] = v end end
      fill[#fill + 1] = cell
      mine[cx .. "," .. cy] = true
    end
    for ry, row in ipairs(rows) do
      for rx = 1, #row do
        local c = row:sub(rx, rx)
        if c ~= "." then add(x + rx - 1, ry - 1, c, ch == "O" and { chip = true } or nil) end
      end
    end
    if ch == "O" then chipX = x + (#rows[1] - 1) / 2 end
    if i == n then -- the tail curls off the last letter, bottom aligned
      local bx, by = x + #rows[1], font.height - #font.tail
      for ry, row in ipairs(font.tail) do
        for rx = 1, #row do
          local c = row:sub(rx, rx)
          if c ~= "." then add(bx + rx - 1, by + ry - 1, c, { tail = true }) end
        end
      end
    end
    -- this letter's own outline and depth, so they bob with it
    local seen = {}
    for key in pairs(mine) do
      local cx, cy = key:match("(-?%d+),(-?%d+)"); cx, cy = tonumber(cx), tonumber(cy)
      for _, d in ipairs({ 1, 2 }) do
        local k = cx .. "," .. (cy + d)
        if not seen["d" .. d .. k] and not mine[k] then seen["d" .. d .. k] = true; depth[#depth + 1] = { x = cx, y = cy + d, glyph = i, d = d } end
      end
      for dy = -1, 1 do for dx = -1, 1 do
        local k = (cx + dx) .. "," .. (cy + dy)
        if not mine[k] and not seen["o" .. k] then
          seen["o" .. k] = true
          outline[#outline + 1] = { x = cx + dx, y = cy + dy, glyph = i, chip = ch == "O" or nil }
        end
      end end
    end
    for _, c in ipairs(depth) do if c.glyph == i and ch == "O" then c.chip = true end end
    x = x + #rows[1] + 1
  end
  local w = 0
  for _, c in ipairs(fill) do w = math.max(w, c.x + 1) end
  return { fill = fill, outline = outline, depth = depth, w = w, h = font.height + 2, chipX = chipX }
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
-- Draws the title centred on cx with its top at y, P screen pixels per title pixel.
function title.draw(cx, y, t, P)
  built = built or title.build("SOULSTAKES")
  P = P or 4
  local ox = math.floor(cx - built.w * P / 2)
  local glint = title.glintAt(t, built.w)
  local scale = title.chipScale(t)
  local bob = {}
  for i = 1, 10 do bob[i] = math.floor(math.sin(t * 2.2 - i * 0.55) * 1.5 + 0.5) end
  local function rect(c)
    local px, w = ox + c.x * P, P
    if c.chip then -- squeeze toward the chip's centre line
      local mid = ox + (built.chipX + 0.5) * P
      local a, b = mid + (c.x * P + ox - mid) * scale, mid + (c.x * P + P + ox - mid) * scale
      px, w = math.floor(math.min(a, b) + 0.5), math.max(1, math.floor(math.abs(b - a) + 0.5))
    end
    love.graphics.rectangle("fill", px, y + c.y * P + (bob[c.glyph] or 0), w, P)
  end
  colors.set("k")
  for _, c in ipairs(built.outline) do rect(c) end
  colors.set("d")
  for _, c in ipairs(built.depth) do if c.d == 2 then rect(c) end end
  colors.set("r")
  for _, c in ipairs(built.depth) do if c.d == 1 then rect(c) end end
  for _, c in ipairs(built.fill) do
    local key = c.c == "#" and (c.y < LIT_ROWS and "y" or "o") or c.c
    if glint and not c.chip and math.abs(c.x + c.y * 0.5 - glint) < 1.2 then key = "w" end
    colors.set(key); rect(c)
  end
  love.graphics.setColor(1, 1, 1, 1)
end

return title
