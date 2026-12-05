local scene = require("src.core.scene")
local save = require("src.save")
return {
  menu_ignores_input_right_after_opening = function()
    local oldGame = Game
    Game = { save = save.defaults(), saveNow = function() end }
    Game.save.circle.seen[1] = true -- straight from Play to the run (no circle panel)
    local runs = 0
    scene.register("run", { enter = function() runs = runs + 1 end })
    package.loaded["src.scenes.menu"] = nil
    local menu = require("src.scenes.menu")
    scene.register("menu", menu); scene.switch("menu")
    menu:action("confirm"); menu:update(0.2)
    local early = runs
    menu:update(0.3); menu:action("confirm"); menu:update(0.2)
    Game = oldGame
    T.eq(early, 0, "a press leaking in from the intro must not start a run"); T.eq(runs, 1)
  end,
  key_that_changes_scene_is_not_reused_as_action = function()
    local route = require("src.core.route")
    local actions = 0
    scene.register("b", { action = function() actions = actions + 1 end })
    scene.register("a", { keypressed = function() scene.switch("b") end })
    scene.switch("a")
    route.key("return", "confirm")
    T.eq(actions, 0)
    route.key("return", "confirm") -- now in b: normal keys still become actions
    T.eq(actions, 1)
  end,
  plinko_keyboard_drop_mid_drag_buys_one_ball = function()
    local oldLove, oldGame = love, Game
    love = { math = { random = seededRng(3) }, keyboard = { isDown = function() return false end }, joystick = { getJoysticks = function() return {} end } }
    Game = { save = save.defaults(), saveNow = function() end }; Game.save.chips = 1000
    package.loaded["src.scenes.plinko"] = nil
    local pl = require("src.scenes.plinko")
    local ok, err = pcall(function()
      pl:enter(); pl:update(0.5)
      pl:mousepressed(196, 100, 1); pl:action("confirm"); pl:update(0.2); pl:mousereleased(196, 100, 1)
    end)
    local bought = Game.save.ballsBought
    love, Game = oldLove, oldGame
    if not ok then error(err, 0) end
    T.eq(bought, 1)
  end,
}
