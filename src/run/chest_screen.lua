-- The chest overlay: a counter spins and lands on the number of level-ups, then each one appears in turn.
-- Confirm skips to the end, then closes. Pure except draw(): timing and input are unit-tested.
local colors = require("src.ui.colors")
local chest_screen = {}

local SPIN, LINE = 1.0, 0.25          -- counter spin, then one line every LINE seconds after it lands
local COUNTS = { 1, 3, 5 }
local PW = 300

-- result: chest.open(...) -> { count, lines = { {title, icon, level} }, fallback }
function chest_screen.new(result)
  local rows = {}
  for i, l in ipairs(result.lines) do rows[i] = l end
  if result.fallback > 0 then
    rows[#rows + 1] = { title = "Chips", icon = "chip_blue", level = "+" .. result.fallback * 2, chips = true }
  end
  return { t = 0, result = result, rows = rows, stopped = false, seen = 0, doneSent = false }
end

local function endT(s) return SPIN + #s.rows * LINE end
function chest_screen.finished(s) return s.t >= endT(s) end

function chest_screen.shown(s)
  if s.t < SPIN then return 0 end
  return math.min(#s.rows, math.floor((s.t - SPIN) / LINE + 1e-9)) -- the first line follows the counter by LINE
end

-- Advances the reveal. Returns "stop" when the counter lands or a line appears, "done" once at the end.
function chest_screen.update(s, dt)
  s.t = s.t + dt
  if not s.stopped and s.t >= SPIN then s.stopped = true; s.seen = chest_screen.shown(s); return "stop" end
  local n = chest_screen.shown(s)
  if n > s.seen then s.seen = n; return "stop" end
  if not s.doneSent and chest_screen.finished(s) then s.doneSent = true; return "done" end
end

function chest_screen.action(s, a)
  if a ~= "confirm" then return nil end
  if not chest_screen.finished(s) then
    s.t, s.stopped, s.seen = endT(s), true, #s.rows
    return nil
  end
  return "closed"
end

function chest_screen.draw(s)
  local button = require("src.ui.button")
  local sprites = require("src.gfx.sprites")
  colors.set("k", 0.55); love.graphics.rectangle("fill", 0, 0, 640, 360)
  local PH = math.max(150, 128 + #s.rows * 18) -- the panel fits the lines
  local PX, PY = 320 - PW / 2, 180 - PH / 2 + 4
  local pop = math.min(1, s.t / 0.15)
  button.panel(PX, PY + (1 - pop) * 12, PW, PH, pop)
  love.graphics.setFont(Game.fonts.big)
  colors.set("k", pop); love.graphics.printf("CHEST", PX + 1, PY + 19, PW, "center")
  colors.set("y", pop); love.graphics.printf("CHEST", PX, PY + 18, PW, "center")
  -- the counter: 1 · 3 · 5, the landed number lit
  love.graphics.setFont(Game.fonts.normal)
  local lit = s.stopped and s.result.count or COUNTS[math.floor(s.t * 14) % 3 + 1]
  for i, c in ipairs(COUNTS) do
    local x = 320 + (i - 2) * 40
    local on = c == lit
    colors.set(on and "y" or "g", on and 1 or 0.6)
    love.graphics.printf(tostring(c), x - 20, PY + 46, 40, "center")
    if on and s.stopped then love.graphics.rectangle("line", x - 11.5, PY + 44.5, 23, 19) end
  end
  colors.set("G", 0.8); love.graphics.printf(s.stopped and (s.result.count == 1 and "LEVEL-UP" or "LEVEL-UPS") or "", PX, PY + 66, PW, "center")
  -- the lines
  love.graphics.setFont(Game.fonts.small)
  local n = chest_screen.shown(s)
  for i = 1, n do
    local row = s.rows[i]
    local y = PY + 84 + (i - 1) * 18
    local k = math.min(1, (s.t - SPIN - i * LINE) / 0.15)
    if chest_screen.finished(s) then k = 1 end
    local dx = (1 - k) * 10
    if row.icon then love.graphics.setColor(1, 1, 1, k); sprites.draw(row.icon, PX + 44 + dx, y + 6, { sx = 1, alpha = k }) end
    colors.set(row.chips and "B" or "w", k); love.graphics.print(row.title, PX + 58 + dx, y)
    colors.set(row.level == "NEW" and "V" or "y", k); love.graphics.printf(row.level, PX + 120 + dx, y, PW - 160, "right")
  end
  if chest_screen.finished(s) then
    colors.set("y", 0.65 + 0.35 * math.sin(s.t * 5)); love.graphics.printf("ENTER  TAKE", PX, PY + PH - 30, PW, "center")
  end
  love.graphics.setColor(1, 1, 1, 1)
end

return chest_screen
