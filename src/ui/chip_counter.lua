-- Chip sprite + amount, right-aligned at (x, y). Amounts roll toward their new value with clinks:
-- each counter `key` ("save" by default, "haul" in runs) keeps its own ticker across screens.
local sprites = require("src.gfx.sprites")
local colors = require("src.ui.colors")
local ticker = require("src.ui.ticker")
local bus = require("src.audio.bus")
local chip_counter = {}
local tickers = {}

local function get(key, amount)
  if not tickers[key] then tickers[key] = ticker.new(amount) end
  return tickers[key]
end

-- Jump a counter straight to a value (e.g. a new run's haul starts at 0) without rolling.
function chip_counter.reset(key, amount) tickers[key] = ticker.new(amount) end

-- Called once per frame from main.lua.
function chip_counter.update(dt)
  for _, t in pairs(tickers) do
    if t:update(dt) > 0 then bus.play("chip_grey", { pitch = 0.9 + math.random() * 0.25, volume = 0.6 }) end
  end
end

function chip_counter.draw(x, y, amount, label, key)
  local t = get(key or "save", amount)
  t:set(amount)
  local font = Game.fonts.normal
  love.graphics.setFont(font)
  local text = (label or "") .. tostring(t.shown)
  local w = font:getWidth(text)
  colors.set(t.value ~= t.target and "w" or "y")
  love.graphics.print(text, x - w, y)
  love.graphics.setColor(1, 1, 1, 1)
  sprites.draw("chip_grey", x - w - 8, y + 7)
end

return chip_counter
