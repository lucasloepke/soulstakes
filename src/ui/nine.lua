-- Nine-slice drawing: an image's corners stay their size, edges stretch (or tile) and the middle fills.
local sprites = require("src.gfx.sprites")
local nine = {}
local quads = {}

local function quad(img, x, y, w, h)
  local key = tostring(img) .. ":" .. x .. ":" .. y .. ":" .. w .. ":" .. h
  local q = quads[key]
  if not q then q = love.graphics.newQuad(x, y, w, h, img:getDimensions()); quads[key] = q end
  return q
end

-- Repeats the source strip (sx, sy, sw, sh) along a length, cutting the last copy short.
local function tile(img, sx, sy, sw, sh, dx, dy, len, horizontal, scaleOther)
  local pos = 0
  while pos < len do
    local n = math.min(horizontal and sw or sh, len - pos)
    if horizontal then love.graphics.draw(img, quad(img, sx, sy, n, sh), dx + pos, dy, 0, 1, scaleOther)
    else love.graphics.draw(img, quad(img, sx, sy, sw, n), dx, dy + pos, 0, scaleOther, 1) end
    pos = pos + n
  end
end

-- Draws sprite `name` at (x, y) sized w x h. l, t, r, b: border sizes in pixels.
-- opts.tile: repeat the edges instead of stretching them (textured frames).
function nine.draw(name, x, y, w, h, l, t, r, b, opts)
  local img = sprites.get(name)
  local iw, ih = img:getDimensions()
  x, y, w, h = math.floor(x + 0.5), math.floor(y + 0.5), math.floor(w + 0.5), math.floor(h + 0.5)
  local mw, mh = iw - l - r, ih - t - b        -- source middle
  local dw, dh = math.max(0, w - l - r), math.max(0, h - t - b) -- destination middle
  local g = love.graphics
  -- corners
  g.draw(img, quad(img, 0, 0, l, t), x, y)
  g.draw(img, quad(img, iw - r, 0, r, t), x + w - r, y)
  g.draw(img, quad(img, 0, ih - b, l, b), x, y + h - b)
  g.draw(img, quad(img, iw - r, ih - b, r, b), x + w - r, y + h - b)
  if opts and opts.tile then
    tile(img, l, 0, mw, t, x + l, y, dw, true, 1)
    tile(img, l, ih - b, mw, b, x + l, y + h - b, dw, true, 1)
    tile(img, 0, t, l, mh, x, y + t, dh, false, 1)
    tile(img, iw - r, t, r, mh, x + w - r, y + t, dh, false, 1)
  else
    g.draw(img, quad(img, l, 0, mw, t), x + l, y, 0, dw / mw, 1)
    g.draw(img, quad(img, l, ih - b, mw, b), x + l, y + h - b, 0, dw / mw, 1)
    g.draw(img, quad(img, 0, t, l, mh), x, y + t, 0, 1, dh / mh)
    g.draw(img, quad(img, iw - r, t, r, mh), x + w - r, y + t, 0, 1, dh / mh)
  end
  -- middle: a small flat patch from the centre, stretched
  local cx, cy = l + math.floor(mw / 2) - 1, t + math.floor(mh / 2) - 1
  g.draw(img, quad(img, cx, cy, 2, 2), x + l, y + t, 0, dw / 2, dh / 2)
end

return nine
