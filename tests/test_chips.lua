local chips = require("src.run.chips")
return {
  drop_count_whole = function() T.eq(chips.dropCount(1, constRng(0.99)), 1); T.eq(chips.dropCount(2, constRng(0.0)), 2) end,
  drop_count_fractional_probability = function() T.eq(chips.dropCount(1.5, constRng(0.4)), 2); T.eq(chips.dropCount(1.5, constRng(0.6)), 1) end,
  chip_pulled_inside_magnet = function()
    local c = { x = 20, y = 0 }; local got = chips.step(c, 0, 0, 24, 300, 10, 0.01)
    T.eq(got, false); T.near(c.x, 17, 1e-9)
  end,
  chip_ignored_outside_magnet = function() local c = { x = 30, y = 0 }; chips.step(c, 0, 0, 24, 300, 10, 0.01); T.eq(c.x, 30) end,
  chip_collected_at_pickup_radius = function() local c = { x = 9, y = 0 }; T.eq(chips.step(c, 0, 0, 24, 300, 10, 0.01), true) end,
  chip_once_pulled_keeps_coming = function()
    local c = { x = 20, y = 0 }; chips.step(c, 0, 0, 24, 300, 10, 0.01)
    c.x = 40; chips.step(c, 0, 0, 24, 300, 10, 0.01); T.near(c.x, 37, 1e-9)
  end,
}
