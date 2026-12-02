-- The run-start roulette overlay: the wheel spins, ticks past each wedge, lands, and shows the modifier.
-- A press during the spin skips to the result; a press after it lands starts the run.
-- Pure except draw(): timing and input are unit-tested.
local roulette = require("src.game.roulette")
local colors = require("src.ui.colors")
local bus = require("src.audio.bus")
local spin = {}

spin.DURATION, spin.TURNS = 3.2, 4
local READY_AFTER = 0.35          -- after landing, presses are ignored this long (a skip press can't also start)
local CX, CY, R = 320, 150, 92

local KIND_COLOR = { blessing = "y", pair = "o", curse = "V" }

function spin.new(wedges, rng, forced)
  local i = roulette.pick(wedges, rng, forced)
  return { wedges = wedges, index = i, final = roulette.landingAngle(i, #wedges, spin.TURNS),
    t = 0, angle = 0, under = 1, landT = nil, done = false }
end

function spin.wedge(s) return s.wedges[s.index] end

function spin.update(s, dt)
  s.t = s.t + dt
  s.angle = roulette.spinAngle(s.t, spin.DURATION, s.final)
  local under = roulette.indexAt(s.angle, #s.wedges)
  if under ~= s.under and not s.landT then
    s.under = under
    bus.play("roulette_tick", { pitch = 0.8 + 0.6 * math.min(1, s.t / spin.DURATION) })
  end
  if s.t >= spin.DURATION and not s.landT then
    s.landT, s.under = 0, s.index
    bus.play("roulette_land")
  elseif s.landT then s.landT = s.landT + dt end
end

function spin.action(s, a)
  if a ~= "confirm" then return end
  if not s.landT then s.t = spin.DURATION -- skip: lands on the next update
  elseif s.landT >= READY_AFTER then s.done = true; bus.play("ui_press") end
end

local function wedgeColor(w, i)
  if w.kind == "curse" then return "v" end
  return i % 2 == 1 and "r" or "k"
end

function spin.draw(s)
  local n = #s.wedges
  local step = math.pi * 2 / n
  colors.set("k", 0.6); love.graphics.rectangle("fill", 0, 0, 640, 360)
  -- rim
  colors.set("n"); love.graphics.circle("fill", CX, CY, R + 10)
  colors.set("y"); love.graphics.setLineWidth(2); love.graphics.circle("line", CX, CY, R + 10)
  for i = 1, n do
    local a0 = -math.pi / 2 + s.angle + (i - 1) * step
    colors.set(wedgeColor(s.wedges[i], i))
    love.graphics.arc("fill", CX, CY, R, a0, a0 + step, 12)
    colors.set("y", 0.8)
    love.graphics.line(CX, CY, CX + math.cos(a0) * R, CY + math.sin(a0) * R)
    -- a pip near the rim, in the wedge's kind colour
    local am = a0 + step / 2
    colors.set(KIND_COLOR[s.wedges[i].kind])
    love.graphics.circle("fill", CX + math.cos(am) * (R - 12), CY + math.sin(am) * (R - 12), 3)
  end
  love.graphics.setLineWidth(1)
  colors.set("y"); love.graphics.circle("line", CX, CY, R)
  colors.set("N"); love.graphics.circle("fill", CX, CY, 18)
  colors.set("y"); love.graphics.circle("fill", CX, CY, 6)
  -- pointer
  colors.set("w")
  love.graphics.polygon("fill", CX - 8, CY - R - 16, CX + 8, CY - R - 16, CX, CY - R + 4)
  colors.set("k"); love.graphics.polygon("line", CX - 8, CY - R - 16, CX + 8, CY - R - 16, CX, CY - R + 4)
  -- readout
  local w = s.wedges[s.under]
  local pop = s.landT and math.max(0, 1 - s.landT / 0.25) or 0
  love.graphics.setFont(Game.fonts.big)
  colors.set("k"); love.graphics.printf(w.name:upper(), 1, 262 + 1 - pop * 4, 640, "center")
  colors.set(s.landT and KIND_COLOR[w.kind] or "G"); love.graphics.printf(w.name:upper(), 0, 262 - pop * 4, 640, "center")
  love.graphics.setFont(Game.fonts.normal)
  if s.landT then
    colors.set("w"); love.graphics.printf(w.desc .. " this run", 0, 294, 640, "center")
    if s.landT >= READY_AFTER then
      colors.set("G", 0.6 + 0.4 * math.sin(s.landT * 5))
      love.graphics.setFont(Game.fonts.small)
      love.graphics.printf("PRESS TO START", 0, 318, 640, "center")
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
end

return spin
