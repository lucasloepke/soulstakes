-- Drives the blackjack scene headless with a stubbed love/Game.
local save = require("src.save")
local menu_list = require("src.ui.menu_list")

local function withScene(fn)
  local oldLove, oldGame = love, Game
  love = { math = { random = seededRng(5) } }
  Game = { save = save.defaults(), saveNow = function() end }
  Game.save.chips = 1000
  package.loaded["src.scenes.blackjack"] = nil
  local bjScene = require("src.scenes.blackjack")
  local ok, err = pcall(fn, bjScene)
  love, Game = oldLove, oldGame
  if not ok then error(err, 0) end
end

local function scripted(sc, ranks)
  local rules = require("src.blackjack.rules")
  sc:deal()
  sc.hand = rules.deal(deckFrom(ranks)); sc.shown = 1; sc.revealT = 0.35
  sc:afterAction()
end

return {
  empty_menu_ignores_confirm = function() local m = menu_list.new({}, {}); m:action("confirm"); m:action("down"); m:update(0.1) end,
  confirm_during_dealer_reveal_does_not_crash = function()
    withScene(function(sc)
      sc:enter(); scripted(sc, { 10, 10, 7, 6, 5 })
      sc:update(0.5) -- past the deal grace
      sc:action("confirm") -- Hit selected: draws, then stand/resolve
      sc.list:update(0.2)
      T.eq(sc.hand.phase, "done")
      sc:action("confirm"); sc:action("down"); sc:mousepressed(500, 240, 1) -- mashing during the reveal
    end)
  end,
  no_accidental_deal_right_after_settle = function()
    withScene(function(sc)
      sc:enter(); scripted(sc, { 10, 10, 9, 7 })
      sc:update(0.5); sc.list.selected = 2; sc:action("confirm"); sc.list:update(0.2) -- Stand
      for i = 1, 10 do sc:update(0.1) end
      T.eq(sc.hand.phase, "settled")
      local hands = Game.save.blackjack.hands
      sc:action("confirm"); sc.list:update(0.2)
      T.eq(Game.save.blackjack.hands, hands, "a mashed confirm right after settling must not deal")
    end)
  end,
  double_hint_only_when_short_on_chips = function()
    withScene(function(sc)
      sc:enter(); scripted(sc, { 2, 10, 3, 7, 2 })
      sc:update(0.5); sc:action("confirm"); sc.list:update(0.2) -- Hit
      T.eq(sc.hand.phase, "player")
      T.eq(sc.list.items[3].hint, nil)
    end)
  end,
}
