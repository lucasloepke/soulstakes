-- Builds images from data/sprites.lua pixel maps; assets/sprites/<name>.png overrides a map, and any
-- other PNG in assets/sprites/ is loaded too under its file name (e.g. hand-drawn art with no map).
local maps = require("data.sprites")
local palette = require("data.palette")
local sprites = { images = {}, fromArt = {} }
local flashShader

local function build(name, def)
  local scale = def.scale or 1
  local h, w = #def.rows, #def.rows[1]
  local img = love.image.newImageData(w * scale, h * scale)
  for y, row in ipairs(def.rows) do
    if #row ~= w then error("sprite '" .. name .. "' row " .. y .. " has length " .. #row .. ", expected " .. w) end
    for x = 1, w do
      local c = palette[row:sub(x, x)]
      if c then
        for dy = 0, scale - 1 do for dx = 0, scale - 1 do
          img:setPixel((x - 1) * scale + dx, (y - 1) * scale + dy, c[1], c[2], c[3], 1)
        end end
      end
    end
  end
  return love.graphics.newImage(img)
end

function sprites.load()
  for name, def in pairs(maps) do sprites.images[name] = build(name, def) end
  for _, file in ipairs(love.filesystem.getDirectoryItems("assets/sprites")) do
    local name = file:match("^(.+)%.png$")
    if name then
      sprites.images[name] = love.graphics.newImage("assets/sprites/" .. file)
      sprites.fromArt[name] = true
    end
  end
  flashShader = love.graphics.newShader([[
    vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
      return vec4(1.0, 1.0, 1.0, Texel(tex, tc).a * color.a);
    }
  ]])
end

-- True when the sprite comes from a PNG in assets/sprites/ rather than a placeholder map.
function sprites.isArt(name) return sprites.fromArt[name] == true end

-- The sprite and x scale for a facing (1 right, -1 left): "<name>_left" art when there is some,
-- otherwise the right-facing sprite mirrored.
function sprites.faced(name, facing)
  if facing < 0 and sprites.images[name .. "_left"] then return name .. "_left", 1 end
  return name, facing
end

function sprites.has(name) return sprites.images[name] ~= nil end

function sprites.get(name) return assert(sprites.images[name], "unknown sprite " .. tostring(name)) end

-- Draws centered at (x, y). opts: r (rotation), sx, sy (scale; negative sx flips), flash, alpha.
function sprites.draw(name, x, y, opts)
  local img = sprites.get(name)
  opts = opts or {}
  local w, h = img:getDimensions()
  if opts.flash then love.graphics.setShader(flashShader) end
  local r, g, b = love.graphics.getColor()
  love.graphics.setColor(r, g, b, opts.alpha or 1)
  love.graphics.draw(img, math.floor(x + 0.5), math.floor(y + 0.5), opts.r or 0, opts.sx or 1, opts.sy or opts.sx and math.abs(opts.sx) or 1, w / 2, h / 2)
  love.graphics.setColor(r, g, b, 1)
  if opts.flash then love.graphics.setShader() end
end

return sprites
