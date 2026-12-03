local crit = require("src.game.crit")
return {
  crit_doubles_on_the_roll = function()
    T.eq(crit.apply(10, 0.5, function() return 0.2 end), 20); T.eq(crit.apply(10, 0.5, function() return 0.7 end), 10)
  end,
  crit_and_flip_double_once = function() T.eq(crit.apply(20, 1, function() return 0 end, true), 20) end,
  no_chance_no_roll = function() T.eq(crit.apply(10, 0, function() error("rolled") end), 10) end,
}
