-- The devil behind the High Rollers window: he floats back and forth (devil_pace / devil_pace_left),
-- stops now and then to turn and look straight at you (devil_face) while his eyes ignite, then
-- goes back to pacing. x is his offset from the window's centre. rng() returns 0..1.
local hr = {}

hr.MIN_X, hr.MAX_X = -30, 30
hr.SPEED = 14                       -- px per second
hr.LOOK_TIME = 2.8                  -- turned toward you, glow included
hr.GLOW_IN_AT, hr.GLOW_IN = 0.35, 0.3
hr.GLOW_OUT, hr.GLOW_OFF_BEFORE = 0.45, 0.3 -- fades over GLOW_OUT, out this long before he turns away
local LOOK_EVERY, LOOK_SPREAD = 6, 6
local FIRST_LOOK, FIRST_SPREAD = 3, 2

local function pickTarget(s)
  local t = hr.MIN_X + s.rng() * (hr.MAX_X - hr.MIN_X)
  if math.abs(t - s.x) < 12 then -- too short a stroll: cross to the other side
    t = s.x < 0 and hr.MAX_X - s.rng() * 10 or hr.MIN_X + s.rng() * 10
  end
  s.target, s.mode = t, "pace"
  if t ~= s.x then s.facing = t > s.x and 1 or -1 end
end

function hr.new(rng)
  local s = { x = 0, facing = 1, mode = "pace", t = 0, rng = rng or math.random }
  s.untilLook = FIRST_LOOK + s.rng() * FIRST_SPREAD
  pickTarget(s)
  return s
end

function hr.update(s, dt)
  s.t = s.t + dt
  if s.mode == "look" then
    s.lookT = s.lookT + dt
    if s.lookT >= hr.LOOK_TIME then
      s.mode, s.waitT = "wait", 0.5
      s.untilLook = LOOK_EVERY + s.rng() * LOOK_SPREAD
    end
    return
  end
  s.untilLook = s.untilLook - dt
  if s.untilLook <= 0 then s.mode, s.lookT = "look", 0; return end
  if s.mode == "wait" then
    s.waitT = s.waitT - dt
    if s.waitT <= 0 then pickTarget(s) end
  else
    local d = s.target - s.x
    local step = hr.SPEED * dt
    if math.abs(d) <= step then
      s.x, s.mode, s.waitT = s.target, "wait", 0.4 + s.rng() * 1.2
    else
      s.x = s.x + (d > 0 and step or -step)
      s.facing = d > 0 and 1 or -1
    end
  end
end

function hr.pose(s) return s.mode == "look" and "face" or "pace" end

-- The eyes' glow, 0..1: they light a moment after he turns and go out before he turns away.
function hr.glow(s)
  if s.mode ~= "look" then return 0 end
  local k = s.lookT
  local up = math.min(1, math.max(0, (k - hr.GLOW_IN_AT) / hr.GLOW_IN))
  local down = math.min(1, math.max(0, (hr.LOOK_TIME - hr.GLOW_OFF_BEFORE - k) / hr.GLOW_OUT))
  return math.min(up, down)
end

-- He floats rather than walks: a slow drift of a pixel up and down, whatever he is doing.
hr.FLOAT_PERIOD = 5
function hr.float(s) return math.floor(math.sin(s.t * 2 * math.pi / hr.FLOAT_PERIOD) + 0.5) end

return hr
