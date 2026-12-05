local circles = require("src.game.circles")
local save = require("src.save")
return {
  three_circles_in_order = function()
    T.eq(circles.count(), 3)
    T.eq(circles.get(1).boss, "pit_boss"); T.eq(circles.get(2).boss, "lady_luck"); T.eq(circles.get(3).boss, "whale")
    T.eq(circles.get(1).scale.hp, 1); T.eq(circles.get(2).scale.hp, 2.2); T.eq(circles.get(3).scale.hp, 4)
    T.eq(circles.get(9).n, 3); T.eq(circles.get(0).n, 1)
  end,
  a_fresh_save_has_circle_one = function()
    local s = save.defaults(); T.eq(circles.open(s), 1); T.eq(circles.current(s), 1)
    T.eq(circles.dealSize(s), 3); T.eq(circles.chestBonus(s), 0); T.eq(circles.haulMult(s), 1)
  end,
  the_first_win_opens_the_next_and_pays_the_relic_once = function()
    local s = save.defaults()
    local r = circles.recordWin(s, 1)
    T.eq(r.first, true); T.eq(r.relic.id, "keyring"); T.eq(r.opened, 2); T.eq(circles.open(s), 2); T.eq(circles.chestBonus(s), 1)
    local again = circles.recordWin(s, 1)
    T.eq(again.first, false); T.eq(again.relic, nil); T.eq(again.opened, nil); T.eq(s.circle.wins[1], 2)
  end,
  the_third_win_seals_the_way_down = function()
    local s = save.defaults(); circles.recordWin(s, 1); circles.recordWin(s, 2)
    local r = circles.recordWin(s, 3)
    T.eq(r.opened, nil); T.eq(r.sealed, true); T.eq(circles.open(s), 3)
    T.eq(circles.dealSize(s), 4); T.eq(circles.haulMult(s), 1.25)
  end,
  a_remembered_circle_that_is_not_open_falls_back = function()
    local s = save.defaults(); s.circle.last = 5; T.eq(circles.current(s), 1)
    s.circle.open, s.circle.last = 2, 2; T.eq(circles.current(s), 2)
    circles.choose(s, 3); T.eq(circles.current(s), 2)
  end,
  an_old_winning_save_opens_circle_two_once = function()
    local s = save.defaults(); s.stats.bossKills = 4
    circles.migrate(s); circles.migrate(s)
    T.eq(circles.open(s), 2); T.eq(s.bossRelics.keyring, true); T.eq(s.circle.wins[1], 4)
    local fresh = save.defaults(); circles.migrate(fresh); T.eq(circles.open(fresh), 1); T.eq(fresh.bossRelics.keyring, nil)
  end,
}
