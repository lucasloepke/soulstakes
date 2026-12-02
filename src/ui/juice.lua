-- Screen shake and freeze-frame. Pure: main.lua feeds dt through update() and offsets the canvas.
local juice = {}
local FREEZE_CAP = 0.12
local freezeLeft, shakeAmt, shakeLeft, shakeDur = 0, 0, 0, 1

function juice.reset() freezeLeft, shakeAmt, shakeLeft, shakeDur = 0, 0, 0, 1 end

-- Overlapping freezes don't stack: the longest wins, capped.
function juice.freeze(seconds) freezeLeft = math.min(FREEZE_CAP, math.max(freezeLeft, seconds)) end

function juice.shake(amount, seconds)
  if amount >= shakeAmt * (shakeLeft / shakeDur) then shakeAmt, shakeLeft, shakeDur = amount, seconds, seconds end
end

-- Returns the dt scenes should use: 0 while frozen.
function juice.update(dt)
  shakeLeft = math.max(0, shakeLeft - dt)
  if freezeLeft > 0 then freezeLeft = math.max(0, freezeLeft - dt) return 0 end
  return dt
end

-- Integer pixel offset for this frame.
function juice.offset(rng)
  if shakeLeft <= 0 then return 0, 0 end
  local a = shakeAmt * (shakeLeft / shakeDur)
  return math.floor((rng() * 2 - 1) * a + 0.5), math.floor((rng() * 2 - 1) * a + 0.5)
end

return juice
