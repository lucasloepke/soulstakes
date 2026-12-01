function love.conf(t)
  t.identity = "soulstakes"
  -- dev screenshot runs (--shot) use their own save so they never touch the player's
  for _, a in ipairs(arg or {}) do if a == "--shot" then t.identity = "soulstakes-dev" end end
  t.version = "11.5"
  t.window.title = "Soulstakes"
  t.window.width = 1280
  t.window.height = 720
  t.window.resizable = true
  t.window.minwidth = 640
  t.window.minheight = 360
  t.window.vsync = 1
  t.modules.physics = false
end
