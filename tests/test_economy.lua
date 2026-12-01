local economy = require("src.game.economy")
return {
  price_first_ball = function() T.eq(economy.price(10, 1.2, 0), 10) end,
  price_grows = function() T.eq(economy.price(10, 1.2, 5), 24) end,
  bank_win_keeps_all = function() T.eq(economy.bank(137, true, 0.5), 137) end,
  bank_death_keeps_half_floor = function() T.eq(economy.bank(137, false, 0.5), 68) end,
}
