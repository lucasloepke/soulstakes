-- Drives the run end headless: a win records the circle, the first one reveals its boss relic, the Wallet pays.
local save = require("src.save")
local function withEnd(s, params, fn)
  local oldLove, oldGame = love, Game
  love = { math = { random = seededRng(5) } }
  Game = { save = s, saveNow = function() end }
  package.loaded["src.scenes.run_end"] = nil
  local sc = require("src.scenes.run_end")
  local ok, err = pcall(function() sc:enter(params); fn(sc) end)
  love, Game = oldLove, oldGame
  if not ok then error(err, 0) end
end

return {
  a_first_win_records_and_reveals_the_relic = function()
    local s = save.defaults()
    withEnd(s, { won = true, circle = 1, haul = 100, kills = 1, time = 300 }, function(sc)
      T.eq(s.circle.open, 2); T.eq(s.bossRelics.keyring, true); T.eq(s.circle.wins[1], 1)
      T.eq(sc.relic.id, "keyring"); T.eq(sc.opened, 2)
    end)
  end,
  the_wallet_scales_the_haul = function()
    local s = save.defaults(); s.bossRelics.wallet = true
    withEnd(s, { won = true, circle = 1, haul = 100, kills = 1, time = 300 }, function() T.eq(s.chips, 125) end)
    local d = save.defaults()
    withEnd(d, { won = true, circle = 1, haul = 100, kills = 1, time = 300 }, function() T.eq(d.chips, 100) end)
  end,
  replaying_a_beaten_circle_awards_nothing = function()
    local s = save.defaults(); require("src.game.circles").recordWin(s, 1)
    withEnd(s, { won = true, circle = 1, haul = 10, kills = 1, time = 300 }, function(sc)
      T.eq(sc.relic, nil); T.eq(sc.opened, nil); T.eq(s.circle.open, 2); T.eq(s.circle.wins[1], 2)
    end)
  end,
  a_death_records_no_win = function()
    local s = save.defaults()
    withEnd(s, { won = false, circle = 2, haul = 10, kills = 1, time = 100 }, function(sc)
      T.eq(s.circle.wins[2], 0); T.eq(sc.relic, nil)
    end)
  end,
}
