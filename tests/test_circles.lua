local circles = require("src.game.circles")
local save = require("src.save")
return {
  three_circles_in_order = function()
    T.eq(circles.count(), 3)
    T.eq(circles.get(1).boss, "pit_boss"); T.eq(circles.get(2).boss, "lady_luck"); T.eq(circles.get(3).boss, "whale")
    T.eq(circles.get(1).scale.hp, 1); T.eq(circles.get(2).scale.hp, 1.45); T.eq(circles.get(3).scale.hp, 1.2)
    T.ok(circles.get(2).mixShift == 1 and circles.get(3).mixShift == 2, "deeper circles bring the harder tiers sooner")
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
  every_sprite_a_circle_names_exists = function()
    local maps = require("data.sprites")
    local function exists(name)
      if maps[name] then return true end
      local f = io.open("assets/sprites/" .. name .. ".png", "rb"); if f then f:close(); return true end
      return false
    end
    local enemies, bosses = require("data.enemies"), require("data.boss")
    for n = 1, circles.count() do
      local c = circles.get(n)
      T.ok(exists(enemies.kinds[c.boss].sprite), c.boss .. "'s sprite")
      T.ok(c.boss == "pit_boss" or enemies.kinds[c.boss].sprite ~= "pit_boss", c.boss .. " has its own sprite")
      for kind, img in pairs(c.look.sprites) do
        for _, one in ipairs(type(img) == "table" and img or { img }) do T.ok(exists(one), c.id .. " swaps " .. kind .. " for missing " .. one) end
      end
      for _, d in ipairs(c.look.decals or {}) do T.ok(exists("arena_" .. d), c.id .. " decal " .. d) end
      T.ok(exists(c.relic.icon), c.relic.icon)
      for _, k in ipairs(c.kinds) do T.ok(exists(enemies.kinds[k].sprite), k) end
      for _, key in ipairs({ "fan", "gapRing", "burst", "spiral", "ring" }) do
        local p = bosses[c.boss][key]
        if p and p.look then T.ok(exists("bullet_" .. p.look), "bullet_" .. p.look) end
      end
    end
  end,
  every_circle_has_its_music = function()
    local music = require("data.music")
    for n = 1, circles.count() do T.ok(music[circles.get(n).music], circles.get(n).music) end
    T.ok(circles.get(2).music ~= "run" and circles.get(3).music ~= "run" and circles.get(2).music ~= circles.get(3).music, "each deeper circle has its own track")
  end,
  circle_one_looks_as_before = function()
    local l = circles.get(1).look
    T.eq(l.floor[1], 1); T.eq(l.floor[2], 1); T.eq(l.floor[3], 1); T.eq(next(l.sprites), nil); T.eq(l.decals, nil)
    local l2 = circles.get(2).look; T.ok(l2.floor[1] ~= 1 or l2.floor[2] ~= 1, "the velvet room is tinted")
  end,
  opening_a_circle_makes_it_the_default = function()
    local s = save.defaults()
    circles.recordWin(s, 1)
    T.eq(circles.current(s), 2, "the circle pick starts on the deepest open circle")
    circles.choose(s, 1); circles.recordWin(s, 1)
    T.eq(circles.current(s), 1, "a later win doesn't move a remembered choice")
  end,
  a_save_that_has_played_skips_the_new_players_intro = function()
    local old = save.defaults(); old.stats.runs = 7
    circles.migrate(old)
    T.eq(old.story.seen, true, "no opening story for a player who has played"); T.eq(old.circle.seen[1], true)
    T.eq(old.circle.seen[2], false)
    local fresh = save.defaults(); circles.migrate(fresh)
    T.eq(fresh.story.seen, false); T.eq(fresh.circle.seen[1], false)
  end,
  the_level_select_card_shows_the_relic_not_the_boss = function()
    local pick = require("src.scenes.pick_circle")
    local s = save.defaults(); s.circle.wins[1] = 3; s.bossRelics.keyring = true
    local c = pick.card(s, 1)
    T.eq(c.label, "CIRCLE 1"); T.eq(c.name, "THE PIT"); T.eq(c.relicIcon, "relic_keyring")
    T.eq(c.relicName, "Pit Boss's Keyring"); T.eq(c.held, true); T.eq(c.wins, 3)
    T.eq(c.boss, nil); T.eq(c.bossName, nil); T.eq(c.sin, nil)
  end,
  an_unwon_circle_shows_a_dim_trophy_and_a_shadow_relic = function()
    local s = save.defaults(); s.circle.open = 2
    local c = require("src.scenes.pick_circle").card(s, 2)
    T.eq(c.held, false); T.eq(c.wins, 0); T.eq(c.relicName, "Lady Luck's Favor")
  end,
  the_level_select_lists_every_circle_and_hides_the_locked_ones = function()
    local pick = require("src.scenes.pick_circle")
    local s = save.defaults(); s.circle.open = 2
    local cards = pick.cards(s)
    T.eq(#cards, circles.count(), "one card per circle, open or not")
    T.eq(cards[2].locked, false); T.eq(cards[2].name, "THE VELVET ROOM")
    local c = cards[3]
    T.eq(c.locked, true); T.eq(c.label, "CIRCLE 3"); T.eq(c.name, "???"); T.eq(c.relicName, "???")
    T.eq(c.relicIcon, nil); T.eq(c.wins, nil)
  end,
  there_is_a_trophy_sprite = function() T.ok(require("data.sprites").trophy) end,
}
