-- Routes a key or pad press to the current scene: first as a raw press, then as a menu action.
-- If the raw press changed scenes (e.g. skipping the intro), it is not reused as an action in the new one.
local scene = require("src.core.scene")
local route = {}

function route.key(key, action)
  local before = scene.current()
  scene.dispatch("keypressed", key)
  if scene.current() ~= before then return end
  if action then scene.dispatch("action", action) end
end

function route.pad(joystick, button, action)
  local before = scene.current()
  scene.dispatch("gamepadpressed", joystick, button)
  if scene.current() ~= before then return end
  if action then scene.dispatch("action", action) end
end

return route
