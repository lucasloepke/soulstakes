-- Keyboard + gamepad input. Reads love.* inside functions only.
local input = {}

local function pad()
  local sticks = love.joystick and love.joystick.getJoysticks() or {}
  for _, j in ipairs(sticks) do if j:isGamepad() then return j end end
end

function input.moveVector()
  local kd = love.keyboard.isDown
  local dx, dy = 0, 0
  if kd("a", "left") then dx = dx - 1 end
  if kd("d", "right") then dx = dx + 1 end
  if kd("w", "up") then dy = dy - 1 end
  if kd("s", "down") then dy = dy + 1 end
  local j = pad()
  if j then
    local ax, ay = j:getGamepadAxis("leftx"), j:getGamepadAxis("lefty")
    if math.abs(ax) > 0.2 or math.abs(ay) > 0.2 then dx, dy = dx + ax, dy + ay end
    if j:isGamepadDown("dpleft") then dx = dx - 1 end
    if j:isGamepadDown("dpright") then dx = dx + 1 end
    if j:isGamepadDown("dpup") then dy = dy - 1 end
    if j:isGamepadDown("dpdown") then dy = dy + 1 end
  end
  local len = math.sqrt(dx * dx + dy * dy)
  if len > 1 then dx, dy = dx / len, dy / len end
  return dx, dy
end

local keyMap = {
  up = "up", w = "up", down = "down", s = "down", left = "left", a = "left", right = "right", d = "right",
  ["return"] = "confirm", kpenter = "confirm", space = "confirm", escape = "back", backspace = "back",
  r = "aim", -- cycles the aim style (in a run and in Options)
}
local padMap = { dpup = "up", dpdown = "down", dpleft = "left", dpright = "right", a = "confirm", b = "back", start = "pause", y = "aim" }

function input.menuAction(source, key)
  if source == "key" then return keyMap[key] end
  if source == "pad" then return padMap[key] end
end

-- Left-stick menu navigation: call from love.update; returns an action on stick "flicks".
local stickHeld = false
function input.stickAction()
  local j = pad()
  if not j then return nil end
  local ax, ay = j:getGamepadAxis("leftx"), j:getGamepadAxis("lefty")
  local mag = math.max(math.abs(ax), math.abs(ay))
  if mag < 0.5 then stickHeld = false return nil end
  if stickHeld then return nil end
  stickHeld = true
  if math.abs(ay) >= math.abs(ax) then return ay < 0 and "up" or "down" end
  return ax < 0 and "left" or "right"
end

return input
