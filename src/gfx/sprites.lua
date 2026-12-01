-- Builds images from data/sprites.lua pixel maps; assets/sprites/<name>.png overrides a map.
local maps = require("data.sprites")
local palette = require("data.palette")
local sprites = { images = {} }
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
  for name, def in pairs(maps) do
    local path = "assets/sprites/" .. name .. ".png"
    if love.filesystem.getInfo(path) then sprites.images[name] = love.graphics.newImage(path)
    else sprites.images[name] = build(name, def) end
  end
  flashShader = love.graphics.newShader([[
    vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
      return vec4(1.0, 1.0, 1.0, Texel(tex, tc).a * color.a);
    }
  ]])
end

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
