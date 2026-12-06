-- The chest overlay, played like a slot machine: the chest rattles and bursts open, a reel of 1 / 3 / 5 chips
-- spins and slows to a stop on the result (bigger wins get a bigger celebration), then each level-up appears.
-- Confirm skips to the landing, then to the end, then closes. Pure except draw(): timing and input are unit-tested.
local colors = require("src.ui.colors")
local chest_screen = {}

local RATTLE, SPIN = 0.7, 2.4                 -- the chest shakes, then the reel spins this long
local LOOPS = 6                               -- full turns of the strip before the result
local STRIP = { 1, 3, 5 }
local CELEBRATE = { [1] = 0.45, [3] = 0.8, [5] = 1.5 } -- after the landing, before the first line
local LINE = 0.3                              -- between lines
local RATTLE_EVERY = 0.11
local LAND_T = RATTLE + SPIN
chest_screen.RATTLE, chest_screen.LAND_T = RATTLE, LAND_T

local function stripIndex(count) for i, c in ipairs(STRIP) do if c == count then return i - 1 end end return 0 end
-- The reel shows the roll (1, 3 or 5); the Keyring's extra comes on top of it.
local function rolled(result) return result.roll or result.count end

-- What it paid, and where any extra came from: "2 LEVEL-UPS", "1 + 1 FROM THE KEYRING". An evolution is one of them.
function chest_screen.label(result)
  local n = result.count
  local main = n .. (n == 1 and " LEVEL-UP" or " LEVEL-UPS")
  if (result.bonus or 0) > 0 then return main, rolled(result) .. " + " .. result.bonus .. " FROM THE KEYRING" end
  return main, nil
end

-- result: chest.open(...) -> { count, lines = { {title, icon, level} }, fallback, evolution = {from, to, icon}? }
-- An evolution is the first row, and one of the count.
function chest_screen.new(result)
  local rows = {}
  local evo = result.evolution
  if evo then rows[1] = { title = evo.from .. " > " .. evo.to:upper(), icon = evo.icon, level = "", evolution = true } end
  for _, l in ipairs(result.lines) do rows[#rows + 1] = l end
  if result.fallback > 0 then
    rows[#rows + 1] = { title = "Chips", icon = "chip_blue", level = "+" .. result.fallback * 2, chips = true }
  end
  return { t = 0, result = result, rows = rows, final = LOOPS * #STRIP + stripIndex(rolled(result)),
    tick = 0, rattles = 0, opened = false, landed = false, seen = 0, doneSent = false }
end

local function celebrate(s)
  local c = CELEBRATE[rolled(s.result)] or 0.5
  if s.result.evolution then c = math.max(c, CELEBRATE[5]) end -- an evolution gets at least the jackpot's wait
  return c
end
local function firstLineT(s) return LAND_T + celebrate(s) end
local function endT(s) return firstLineT(s) + math.max(0, #s.rows - 1) * LINE + 0.2 end

-- How far the reel has turned, in symbols (0 .. final), easing out so the last few crawl past.
function chest_screen.reelPos(s)
  if s.landed then return s.final end
  local k = math.max(0, math.min(1, (s.t - RATTLE) / SPIN))
  return (1 - (1 - k) ^ 3) * s.final
end
function chest_screen.symbolAt(n) return STRIP[math.floor(n) % #STRIP + 1] end
function chest_screen.reelSymbol(s) return chest_screen.symbolAt(chest_screen.reelPos(s) + 1e-9) end
-- 0 .. 1 through the spin (for the ticks' pitch).
function chest_screen.spinProgress(s) return math.max(0, math.min(1, (s.t - RATTLE) / SPIN)) end

function chest_screen.finished(s) return s.t >= endT(s) end
function chest_screen.shown(s)
  if not s.landed or s.t < firstLineT(s) then return 0 end
  return math.min(#s.rows, math.floor((s.t - firstLineT(s)) / LINE + 1e-9) + 1)
end

-- Advances the show. Returns at most one event: "rattle" (the chest shakes), "open" (it bursts open), "tick"
-- (a symbol passes the payline), "land" (the reel stops on the result), "evolve" (the evolution row appears; sent
-- even when confirm skipped ahead), "line" (a level-up appears), "done".
function chest_screen.update(s, dt)
  s.t = s.t + dt
  if not s.landed then
    if s.t >= LAND_T then s.landed = true; return "land" end
    if s.t < RATTLE then
      local n = math.floor(s.t / RATTLE_EVERY)
      if n > s.rattles then s.rattles = n; return "rattle" end
      return nil
    end
    if not s.opened then s.opened = true; return "open" end
    local n = math.floor(chest_screen.reelPos(s))
    if n > s.tick then s.tick = n; return "tick" end
    return nil
  end
  local n = chest_screen.shown(s)
  if n >= 1 and s.rows[1].evolution and not s.evolveSent then
    s.evolveSent, s.seen = true, math.max(s.seen, 1)
    return "evolve"
  end
  if n > s.seen then s.seen = n; return "line" end
  if not s.doneSent and chest_screen.finished(s) then s.doneSent = true; return "done" end
end

function chest_screen.action(s, a)
  if a ~= "confirm" then return nil end
  if not s.landed then -- skip the spin: the next update lands
    s.t, s.opened = math.max(s.t, LAND_T - 1e-6), true
    return nil
  end
  if not chest_screen.finished(s) then
    s.t, s.seen, s.doneSent = endT(s), #s.rows, true
    return nil
  end
  return "closed"
end

-- Drawing ---------------------------------------------------------------------------------------------------

local CHIP_SPRITE = { [1] = "chip_grey", [3] = "chip_blue", [5] = "chip_red" }
local PW = 300
local RW, RH = 62, 54          -- the reel window
local FRAME = 12               -- the reel's stone border around the window (the panel's own art, smaller)

-- A pixel chip (the game's 8x8 chip sprites at 5x) with its value stamped on it.
local function drawChip(n, x, y, a, sprites)
  love.graphics.setColor(1, 1, 1, a)
  sprites.draw(CHIP_SPRITE[n], x, y, { sx = 5, alpha = a })
  love.graphics.setFont(Game.fonts.normal)
  colors.set("k", a)
  for _, o in ipairs({ { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }) do love.graphics.printf(tostring(n), x - 20 + o[1], y - 8 + o[2], 40, "center") end
  colors.set("w", a); love.graphics.printf(tostring(n), x - 20, y - 8, 40, "center")
end

local function drawRays(cx, cy, t, n, len, color, a)
  for i = 0, n - 1 do
    local ang = t * 0.8 + i / n * math.pi * 2
    colors.set(color, a)
    love.graphics.polygon("fill", cx, cy, cx + math.cos(ang - 0.09) * len, cy + math.sin(ang - 0.09) * len,
      cx + math.cos(ang + 0.09) * len, cy + math.sin(ang + 0.09) * len)
  end
end

-- Chips thrown out of the reel when it lands on 3 or 5 (a fixed pattern per chip, so it needs no state).
local function drawBurst(s, cx, cy, sprites)
  local count = rolled(s.result)
  if count < 3 or not s.landed then return end
  local age = s.t - LAND_T
  if age > 1.6 then return end
  local n = count == 5 and 28 or 12
  for i = 1, n do
    local ang = (i * 2.399) % (math.pi * 2)
    local sp = 80 + (i * 37) % 90
    local x = cx + math.cos(ang) * sp * age
    local y = cy + math.sin(ang) * sp * age - 120 * age + 160 * age * age
    local a = math.max(0, 1 - age / 1.6)
    love.graphics.setColor(1, 1, 1, a)
    sprites.draw(count == 5 and (i % 3 == 0 and "chip_gold" or "chip_red") or "chip_blue", x, y, { alpha = a })
  end
end

function chest_screen.draw(s)
  local button = require("src.ui.button")
  local sprites = require("src.gfx.sprites")
  local count, t = rolled(s.result), s.t
  local jackpot = s.landed and count == 5
  local label, sub = chest_screen.label(s.result)
  local extra = sub and 12 or 0 -- room for the Keyring's line
  local PH = 190 + #s.rows * 17 + extra
  local PX, PY = 320 - PW / 2, math.floor(180 - PH / 2)
  local cx, cy = 320, PY + 86 -- reel centre

  colors.set("k", 0.6); love.graphics.rectangle("fill", 0, 0, 640, 360)
  local pop = math.min(1, t / 0.15)
  button.panel(PX, PY + (1 - pop) * 12, PW, PH, pop)

  -- title: CHEST, or JACKPOT on a 5
  love.graphics.setFont(Game.fonts.big)
  local title = jackpot and "JACKPOT" or "CHEST"
  local tc = jackpot and (math.floor(t * 8) % 2 == 0 and "y" or "R") or "y"
  colors.set("k", pop); love.graphics.printf(title, PX + 1, PY + 17, PW, "center")
  colors.set(tc, pop); love.graphics.printf(title, PX, PY + 16, PW, "center")

  if t < RATTLE then
    -- the chest shakes harder and harder, glowing
    local k = t / RATTLE
    colors.set("y", 0.12 + 0.25 * k); love.graphics.circle("fill", cx, cy, 18 + 14 * k)
    love.graphics.setColor(1, 1, 1, 1)
    local shake = math.sin(t * 70) * (0.5 + 3 * k)
    local popped = k > 0.88 -- the lid flies open just before the reel takes over
    sprites.draw(popped and "arena_chest_open" or "arena_chest", cx + (popped and 0 or shake),
      cy + (popped and -3 or math.abs(math.sin(t * 35)) * -2 * k), { sx = 2.5 })
  else
    -- lights behind the reel once it lands (wider and gold-red for a 5)
    if s.landed and count >= 3 then
      love.graphics.setScissor(PX + 10, PY + 10, PW - 20, PH - 20)
      drawRays(cx, cy, t, jackpot and 16 or 10, jackpot and 170 or 100, jackpot and "y" or "B", jackpot and 0.09 or 0.07)
      love.graphics.setScissor()
    end
    -- the reel's frame: the panel's stone, lava and gold corners, in miniature
    local rx, ry = cx - RW / 2, cy - RH / 2
    local fx, fy, fw, fh = rx - FRAME, ry - FRAME, RW + FRAME * 2, RH + FRAME * 2
    require("src.ui.nine").draw("ui_panel", fx, fy, fw, fh, 24, 24, 24, 24, { tile = true })
    love.graphics.setColor(1, 1, 1, 1)
    -- the window: the panel's dark red-black, warming up on the payline once it lands (gold on a 5)
    colors.set("d"); love.graphics.rectangle("fill", rx, ry, RW, RH)
    if s.landed then
      colors.set(jackpot and "y" or "o", (jackpot and 0.3 or 0.14) * math.min(1, (t - LAND_T) / 0.2))
      love.graphics.rectangle("fill", rx, cy - 22, RW, 44)
    end
    love.graphics.setScissor(rx, ry, RW, RH)
    local pos = chest_screen.reelPos(s)
    local base = math.floor(pos)
    local f = pos - base
    local bounce = s.landed and math.max(0, 1 - (t - LAND_T) / 0.18) * 5 or 0
    drawChip(chest_screen.symbolAt(base), cx, cy + f * RH + bounce, 1, sprites)
    drawChip(chest_screen.symbolAt(base + 1), cx, cy + (f - 1) * RH + bounce, 1, sprites)
    if not s.landed then drawChip(chest_screen.symbolAt(base - 1), cx, cy + (f + 1) * RH, 1, sprites) end
    love.graphics.setScissor()
    -- the reel curves away top and bottom
    colors.set("k", 0.7); love.graphics.rectangle("fill", rx, ry, RW, 6); love.graphics.rectangle("fill", rx, ry + RH - 6, RW, 6)
    colors.set("k", 0.4); love.graphics.rectangle("fill", rx, ry + 6, RW, 5); love.graphics.rectangle("fill", rx, ry + RH - 11, RW, 5)
    -- marquee lights along the frame's top and bottom stone
    local speed = s.landed and (jackpot and 14 or 8) or (4 + 20 * (1 - chest_screen.spinProgress(s)))
    for i = 0, 4 do
      for side = 0, 1 do
        local bx, by = rx + 8 + i * (RW - 16) / 4, side == 0 and fy + 5 or fy + fh - 6
        local on = (math.floor(t * speed) + i + side) % 2 == 0
        if jackpot then on = math.floor(t * speed) % 2 == 0 end
        colors.set(on and ((jackpot and i % 2 == 0) and "R" or "y") or "o", on and 1 or 0.35)
        love.graphics.rectangle("fill", math.floor(bx) - 1, by - 1, 2, 2)
      end
    end
    -- payline arrows
    for _, side in ipairs({ { fx - 4, 1 }, { fx + fw + 4, -1 } }) do
      local ax, d = side[1], side[2]
      colors.set("k"); love.graphics.polygon("fill", ax - d * 2, cy - 7, ax - d * 2, cy + 7, ax + d * 7, cy)
      colors.set("y"); love.graphics.polygon("fill", ax - d * 1, cy - 5, ax - d * 1, cy + 5, ax + d * 5, cy)
    end
    -- the burst of light as the chest opens
    local flash = 1 - (t - RATTLE) / 0.2
    if flash > 0 then colors.set("w", flash * 0.8); love.graphics.rectangle("fill", PX + 8, PY + 8, PW - 16, PH - 16) end
    love.graphics.setScissor(PX + 10, PY + 10, PW - 20, PH - 20)
    drawBurst(s, cx, cy, sprites)
    love.graphics.setScissor()
  end

  -- what it paid
  love.graphics.setFont(Game.fonts.normal)
  if s.landed then
    local k = math.min(1, (t - LAND_T) / 0.2)
    local scale = 1 + (1 - k) * 0.4
    colors.set(jackpot and "y" or "w", k)
    love.graphics.printf(label, PX, PY + 131 - (scale - 1) * 8, PW, "center")
    if sub then
      love.graphics.setFont(Game.fonts.small)
      colors.set("G", k); love.graphics.printf(sub, PX, PY + 149, PW, "center")
    end
  end
  -- the lines
  love.graphics.setFont(Game.fonts.small)
  local n = chest_screen.shown(s)
  for i = 1, n do
    local row = s.rows[i]
    local y = PY + 156 + extra + (i - 1) * 17
    local k = chest_screen.finished(s) and 1 or math.min(1, (t - firstLineT(s) - (i - 1) * LINE) / 0.15)
    local dx = (1 - k) * 12
    if row.evolution then -- gold, a little bigger, with light rays behind its icon
      love.graphics.setScissor(PX + 10, PY + 10, PW - 20, PH - 20)
      drawRays(PX + 44 + dx, y + 6, t, 10, 22, "y", 0.22 * k)
      love.graphics.setScissor()
    end
    if row.icon then love.graphics.setColor(1, 1, 1, k); sprites.draw(row.icon, PX + 44 + dx, y + 6, { sx = row.evolution and 1.5 or 1, alpha = k }) end
    colors.set(row.chips and "B" or (row.evolution and "y" or "w"), k); love.graphics.print(row.title, PX + 58 + dx, y)
    colors.set(row.level == "NEW" and "V" or "y", k); love.graphics.printf(row.level, PX + 120 + dx, y, PW - 160, "right")
  end
  if chest_screen.finished(s) then
    colors.set("y", 0.65 + 0.35 * math.sin(t * 5)); love.graphics.printf("ENTER  TAKE", PX, PY + PH - 28, PW, "center")
  elseif not s.landed then
    colors.set("G", 0.5); love.graphics.printf("ENTER  SKIP", PX, PY + PH - 28, PW, "center")
  end
  love.graphics.setColor(1, 1, 1, 1)
end

return chest_screen
