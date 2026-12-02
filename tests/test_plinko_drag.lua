-- Drives the plinko scene headless with a stubbed love/Game.
local save = require("src.save")
local function withPlinko(fn)
  local oldLove, oldGame = love, Game
  love = { math = { random = seededRng(3) }, keyboard = { isDown = function() return false end }, joystick = { getJoysticks = function() return {} end } }
  Game = { save = save.defaults(), saveNow = function() end }; Game.save.chips = 1000
  package.loaded["src.scenes.plinko"] = nil
  local pl = require("src.scenes.plinko")
  local ok, err = pcall(function() pl:enter(); pl:update(0.5); fn(pl) end) -- past the input grace
  love, Game = oldLove, oldGame
  if not ok then error(err, 0) end
end
local BX = 96
return {
  test_plinko_hover_does_not_move = function()
    withPlinko(function(pl) local x0 = pl.dropX; pl:mousemoved(BX + pl.minX + 2, 100); T.eq(pl.dropX, x0) end)
  end,
  test_plinko_drag_moves_and_release_drops = function()
    withPlinko(function(pl)
      pl:mousepressed(BX + 100, 100, 1)
      pl:mousemoved(BX + pl.minX + 4, 100); T.eq(pl.dropX, pl.minX + 4)
      T.eq(Game.save.ballsBought, 0)
      pl:mousereleased(BX + pl.minX + 4, 100, 1)
      T.eq(Game.save.ballsBought, 1); T.eq(#pl.board.balls, 1)
    end)
  end,
  test_plinko_release_outside_no_drop = function()
    withPlinko(function(pl)
      pl:mousepressed(BX + 100, 100, 1); pl:mousemoved(600, 300); pl:mousereleased(600, 300, 1)
      T.eq(Game.save.ballsBought, 0)
      local x = pl.dropX; pl:mousemoved(BX + pl.minX + 10, 100); T.eq(pl.dropX, x) -- drag ended
    end)
  end,
}
