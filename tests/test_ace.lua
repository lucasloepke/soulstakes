local ace = require("src.game.ace")
local save = require("src.save")
local cheats = require("src.game.cheats")

local function owned() local s = save.defaults(); s.cheats.ace_in_the_hole = 1; return s end
local function dying() return { hp = 0, maxHp = 120, iframes = 0, x = 0, y = 0 } end

return {
  without_the_cheat_death_is_death = function()
    local st, p = ace.new(save.defaults()), dying()
    T.eq(ace.revive(st, p), false); T.eq(p.hp, 0)
  end,
  the_ace_brings_you_back_once_at_half_hp = function()
    local st, p = ace.new(owned()), dying()
    T.eq(ace.revive(st, p), true); T.eq(p.hp, 60); T.ok(p.iframes >= 1.5, "a moment to get clear")
    p.hp = 0
    T.eq(ace.revive(st, p), false); T.eq(p.hp, 0)
  end,
  it_waits_for_a_killing_blow = function()
    local st, p = ace.new(owned()), dying(); p.hp = 5
    T.eq(ace.revive(st, p), false); T.eq(st.ready, true)
  end,
  nearby_enemies_are_blasted_out_to_the_edge = function()
    local list = { { x = 10, y = 0 }, { x = 0, y = -30 }, { x = 500, y = 0 }, { x = 20, y = 0, stats = { boss = true } } }
    ace.blast(list, 0, 0, 140)
    T.near(list[1].x, 140, 1e-6); T.near(list[2].y, -140, 1e-6)
    T.eq(list[3].x, 500, "far ones stay"); T.eq(list[4].x, 20, "the boss doesn't budge")
  end,
  lined_pockets_show_on_the_end_screen_share = function()
    local s = save.defaults(); s.chips = 99999
    cheats.buy(s, "lined_pockets")
    T.near(cheats.deathKeep(s), 0.8, 1e-9)
  end,
}
