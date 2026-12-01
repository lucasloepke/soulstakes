-- Scene switcher. Scene callbacks are methods: scene:enter(params), scene:update(dt), ...
local scene = {}
local scenes, currentName, current = {}, nil, nil

function scene.register(name, s) scenes[name] = s end

function scene.switch(name, params)
  local nextScene = assert(scenes[name], "unknown scene: " .. tostring(name))
  if current and current.leave then current:leave() end
  currentName, current = name, nextScene
  if current.enter then current:enter(params or {}) end
end

function scene.current() return current end
function scene.currentName() return currentName end

function scene.dispatch(cb, ...)
  if current and current[cb] then return current[cb](current, ...) end
end

return scene
