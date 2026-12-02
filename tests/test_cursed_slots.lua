local cursed = require("src.game.cursed_slots")
local cfg = require("data.arena").cursed

return {
  cost_doubles = function()
    T.eq(cursed.cost(0), cfg.cost); T.eq(cursed.cost(1), cfg.cost * 2); T.eq(cursed.cost(3), cfg.cost * 8)
  end,
  pull_needs_the_cost = function()
    local m = { pulls = 0 }
    T.eq(cursed.pull(m, cfg.cost - 1, seededRng(1)), nil); T.eq(m.pulls, 0)
    local r = cursed.pull(m, cfg.cost, seededRng(1))
    T.ok(r); T.eq(r.cost, cfg.cost); T.eq(m.pulls, 1)
    T.eq(cursed.pull(m, cfg.cost * 2 - 1, seededRng(1)), nil); T.eq(m.pulls, 1)
  end,
  about_three_in_four_are_buffs = function()
    local rng, curses, n = seededRng(5), 0, 4000
    for _ = 1, n do if cursed.pull({ pulls = 0 }, 1e9, rng).curse then curses = curses + 1 end end
    T.ok(curses / n > 0.21 and curses / n < 0.29, "curse share " .. curses / n)
  end,
  every_result_says_what_it_did = function()
    local rng = seededRng(6)
    for _ = 1, 500 do
      local r = cursed.pull({ pulls = 0 }, 1e9, rng)
      T.ok(r.title and r.short)
      T.ok(r.mod or r.weapon, r.title)
      if r.mod then T.ok(r.mod.stat and (r.mod.mul or r.mod.add)) end
      if r.weapon then T.ok(not r.curse) end
    end
  end,
  weapon_level_buff_skipped_when_maxed = function()
    local rng, seen = seededRng(8), false
    for _ = 1, 600 do if cursed.pull({ pulls = 0 }, 1e9, rng).weapon then seen = true end end
    T.ok(seen)
    for _ = 1, 600 do T.ok(not cursed.pull({ pulls = 0 }, 1e9, rng, true).weapon) end
  end,
  buffs_help_and_curses_hurt = function()
    for _, b in ipairs(cfg.buffs) do
      if b.mod then local m = b.mod; T.ok(m.stat == "cooldownMult" and m.mul < 1 or (m.mul or 1) > 1 or (m.add or 0) > 0, b.short) end
    end
    for _, c in ipairs(cfg.curses) do
      local m = c.mod; T.ok(m.stat == "cooldownMult" and m.mul > 1 or (m.mul or 1) < 1 or (m.add or 0) < 0, c.short)
    end
  end,
}
