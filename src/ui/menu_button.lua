-- The main menu's casino-marquee buttons: a dark plaque with a black outline and the title's red depth
-- under it, a ring of bulbs round the border and a pixel-font label (data/ui_font.lua). The selected
-- one lights up: gold trim, gold-to-ember label, and a light chasing round its bulbs. It never slides;
-- pressing pushes it down onto its depth. Layout helpers are pure (tested).
local font = require("data.ui_font")
local colors = require("src.ui.colors")
local mb = {}

mb.W, mb.H = 164, 28
mb.STEP = 8          -- bulb spacing (px)
mb.CHASE_SPEED = 14  -- bulbs the light moves per second
mb.SCALE = 2         -- label pixel size
local DEPTH = 4      -- the red edge under the plaque (2 red, 2 dark)

local function glyph(ch) return ch ~= " " and assert(font.glyphs[ch], "no menu glyph for " .. ch) or nil end

-- Label width in screen pixels: each letter one wider than drawn (the bold), one pixel apart.
function mb.textWidth(text, scale)
  scale = scale or mb.SCALE
  local w = 0
  for i = 1, #text do
    local g = glyph(text:sub(i, i))
    w = w + (g and #g[1] + 1 or font.space) + (i > 1 and 1 or 0)
  end
  return w * scale
end

-- Draws text in the pixel font with its top-left at (x, y). top/bottom: palette letters for the upper
-- and lower rows; the shadow (k) falls one pixel below.
function mb.drawText(text, x, y, scale, top, bottom, alpha)
  scale = scale or mb.SCALE
  local function pass(ox, oy, k)
    local cx = x
    for i = 1, #text do
      local g = glyph(text:sub(i, i))
      if g then
        for ry, row in ipairs(g) do
          colors.set(k or (ry <= 3 and top or bottom), alpha)
          for rx = 1, #row do
            if row:sub(rx, rx) == "#" then
              love.graphics.rectangle("fill", cx + (rx - 1) * scale + ox, y + (ry - 1) * scale + oy, 2 * scale, scale)
            end
          end
        end
        cx = cx + (#g[1] + 2) * scale
      else
        cx = cx + (font.space + 1) * scale
      end
    end
  end
  pass(0, scale, "k")
  pass(0, 0)
end

-- Bulb positions (2x2, top-left corners) round a w x h plaque, clockwise from the top left.
function mb.bulbs(w, h, step)
  local out = {}
  local function line(n, from, to) -- n evenly spaced positions from..to inclusive
    local t = {}
    for i = 0, n - 1 do t[#t + 1] = math.floor(from + (to - from) * i / (n - 1) + 0.5) end
    return t
  end
  local nx = math.floor((w - 4) / step) + 1
  local ny = math.max(2, math.floor((h - 4) / step) + 1)
  local xs, ys = line(nx, 1, w - 3), line(ny, 1, h - 3)
  for i = 1, nx do out[#out + 1] = { x = xs[i], y = 1 } end
  for i = 2, ny - 1 do out[#out + 1] = { x = w - 3, y = ys[i] } end
  for i = nx, 1, -1 do out[#out + 1] = { x = xs[i], y = h - 3 } end
  for i = ny - 1, 2, -1 do out[#out + 1] = { x = 1, y = ys[i] } end
  return out
end

-- Whether bulb i is the bright one of the chase at time t (every fourth bulb, moving on).
function mb.chaseLit(i, t)
  return (i - math.floor(t * mb.CHASE_SPEED)) % 4 == 1
end

local ringCache = {}

-- opts: selected, pressed, alpha (0..1), t (seconds, for the chase).
function mb.draw(x, y, label, opts)
  opts = opts or {}
  local w, h, a = mb.W, mb.H, opts.alpha or 1
  local sel = opts.selected
  x, y = math.floor(x), math.floor(y)
  if opts.pressed then y = y + 2 end
  local depth = opts.pressed and DEPTH - 2 or DEPTH
  -- outline, depth, plaque
  colors.set("k", a); love.graphics.rectangle("fill", x - 1, y - 1, w + 2, h + depth + 2)
  colors.set("d", a); love.graphics.rectangle("fill", x, y + h + depth - 2, w, 2)
  if depth > 2 then colors.set("r", a); love.graphics.rectangle("fill", x, y + h, w, depth - 2) end
  colors.set(sel and "C" or "c", a); love.graphics.rectangle("fill", x, y, w, h)
  colors.set(sel and "R" or "C", sel and 0.5 * a or a); love.graphics.rectangle("fill", x, y, w, 1) -- top bevel
  if sel then -- gold trim inside the bulbs
    colors.set("y", a); love.graphics.rectangle("line", x + 4.5, y + 4.5, w - 9, h - 9)
  end
  -- bulbs
  local key = w .. "x" .. h
  ringCache[key] = ringCache[key] or mb.bulbs(w, h, mb.STEP)
  for i, b in ipairs(ringCache[key]) do
    if sel then colors.set(mb.chaseLit(i, opts.t or 0) and "w" or "y", a)
    else colors.set("n", a) end
    love.graphics.rectangle("fill", x + b.x, y + b.y, 2, 2)
  end
  -- label
  local text = label:upper()
  local tw = mb.textWidth(text)
  local th = font.height * mb.SCALE
  local tx, ty = math.floor(x + (w - tw) / 2), math.floor(y + (h - th) / 2) - 1
  if sel then mb.drawText(text, tx, ty, mb.SCALE, "y", "o", a)
  else mb.drawText(text, tx, ty, mb.SCALE, "G", "g", 0.85 * a) end
  love.graphics.setColor(1, 1, 1, 1)
end

return mb
