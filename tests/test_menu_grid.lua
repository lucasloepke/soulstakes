local grid = require("src.ui.menu_grid")

-- The main menu: Play and Casino big side by side, Statistics, Options and Quit in a row under them.
local R = {
  { x = 148, y = 122, w = 164, h = 50 }, -- Play
  { x = 328, y = 122, w = 164, h = 50 }, -- Casino
  { x = 187, y = 186, w = 82, h = 25 },  -- Statistics
  { x = 279, y = 186, w = 82, h = 25 },  -- Options
  { x = 371, y = 186, w = 82, h = 25 },  -- Quit
}

return {
  left_right_within_a_row = function()
    T.eq(grid.move(R, 1, "right"), 2); T.eq(grid.move(R, 2, "left"), 1)
    T.eq(grid.move(R, 3, "right"), 4); T.eq(grid.move(R, 4, "right"), 5); T.eq(grid.move(R, 5, "left"), 4)
  end,
  edges_stay_put = function()
    T.eq(grid.move(R, 1, "left"), 1); T.eq(grid.move(R, 5, "right"), 5); T.eq(grid.move(R, 1, "up"), 1)
    T.eq(grid.move(R, 4, "down"), 4)
  end,
  up_and_down_go_to_what_is_nearest_beneath_or_above = function()
    T.eq(grid.move(R, 1, "down"), 3); T.eq(grid.move(R, 2, "down"), 5)
    T.eq(grid.move(R, 3, "up"), 1); T.eq(grid.move(R, 5, "up"), 2)
    T.eq(grid.move(R, 4, "up"), 1) -- Options sits under the gap, as near one as the other: the first wins
  end,
  pointer_finds_the_button_under_it = function()
    T.eq(grid.at(R, 150, 130), 1); T.eq(grid.at(R, 400, 170), 2); T.eq(grid.at(R, 300, 200), 4)
    T.eq(grid.at(R, 320, 140), nil, "the gap between Play and Casino"); T.eq(grid.at(R, 10, 10), nil)
  end,
}
