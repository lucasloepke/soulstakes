local cs = require("src.run.chest_screen")

local function result(count, n, fallback)
  local lines = {}
  for i = 1, n do lines[i] = { title = "Item " .. i, level = "Lv " .. i .. " > " .. (i + 1) } end
  return { count = count, lines = lines, fallback = fallback or 0 }
end

-- Runs the screen at 60 fps; returns every event with the time it came.
local function play(s, secs)
  local out = {}
  for _ = 1, math.floor(secs * 60) do
    local ev = cs.update(s, 1 / 60)
    if ev then out[#out + 1] = { ev = ev, t = s.t } end
  end
  return out
end
local function only(evs, name) local o = {}; for _, e in ipairs(evs) do if e.ev == name then o[#o + 1] = e end end; return o end

return {
  -- 2026-12-06: with the Keyring the reel showed 1 and the label said 2. The reel shows the roll; the label says
  -- what you get and where the extra one came from.
  the_reel_shows_the_roll_and_the_label_the_keyring = function()
    local r = result(2, 2); r.roll, r.bonus = 1, 1
    local s = cs.new(r)
    play(s, 10)
    T.eq(cs.reelSymbol(s), 1)
    local main, sub = cs.label(r)
    T.eq(main, "2 LEVEL-UPS"); T.eq(sub, "1 + 1 FROM THE KEYRING")
    local plain = result(3, 3); plain.roll, plain.bonus = 3, 0
    main, sub = cs.label(plain)
    T.eq(main, "3 LEVEL-UPS"); T.eq(sub, nil)
    T.eq((cs.label(result(1, 1))), "1 LEVEL-UP")
  end,
  reel_lands_on_the_result = function()
    for _, c in ipairs({ 1, 3, 5 }) do
      local s = cs.new(result(c, c))
      play(s, 10)
      T.eq(cs.reelSymbol(s), c, "landed on " .. c)
    end
  end,
  ticks_slow_down_before_landing = function()
    local s = cs.new(result(3, 3))
    local ticks = only(play(s, 10), "tick")
    T.ok(#ticks >= 15, "ticks " .. #ticks)
    local first = ticks[2].t - ticks[1].t
    local last = ticks[#ticks].t - ticks[#ticks - 1].t
    T.ok(last > first * 3, ("first gap %.3f, last %.3f"):format(first, last))
  end,
  events_in_order = function()
    local s = cs.new(result(5, 4, 1))
    local evs = play(s, 12)
    local lands, lines = only(evs, "land"), only(evs, "line")
    T.eq(#lands, 1); T.eq(#lines, 5); T.eq(evs[#evs].ev, "done")
    T.ok(only(evs, "tick")[1].t < lands[1].t)
    T.ok(lands[1].t < lines[1].t)
    for i = 2, #lines do T.ok(lines[i].t > lines[i - 1].t) end
    T.eq(cs.shown(s), 5); T.ok(cs.finished(s))
  end,
  confirm_skips_to_the_landing_then_lines_then_closes = function()
    local s = cs.new(result(3, 3))
    cs.update(s, 0.1)
    T.eq(cs.action(s, "confirm"), nil)
    T.eq(cs.update(s, 1 / 60), "land") -- a skip still lands with a bang
    T.eq(cs.reelSymbol(s), 3)
    T.eq(cs.action(s, "confirm"), nil)
    T.ok(cs.finished(s)); T.eq(cs.shown(s), 3)
    T.eq(cs.action(s, "left"), nil)
    T.eq(cs.action(s, "confirm"), "closed")
  end,
  bigger_wins_celebrate_longer = function()
    local function firstLine(c)
      local s = cs.new(result(c, c))
      local evs = play(s, 12)
      return only(evs, "line")[1].t - only(evs, "land")[1].t
    end
    T.ok(firstLine(5) > firstLine(3)); T.ok(firstLine(3) > firstLine(1))
  end,
  evolution_is_the_first_row = function()
    local s = cs.new({ count = 1, lines = { { title = "Weighted Felt", icon = "icon_felt", level = "Lv 1 > 2" } }, fallback = 0,
      evolution = { from = "Dice Bombs", to = "Snake Eyes", icon = "icon_snake_eyes" } })
    T.ok(s.rows[1].evolution); T.eq(#s.rows, 2)
  end,
  evolution_row_fires_evolve = function()
    local s = cs.new({ count = 1, lines = {}, fallback = 0, evolution = { from = "Deck of Cards", to = "Stacked Deck", icon = "icon_stacked_deck" } })
    local seen; for _ = 1, 600 do local ev = cs.update(s, 1 / 60); if ev == "evolve" then seen = true end end
    T.ok(seen)
  end,
  evolution_waits_at_least_as_long_as_a_jackpot = function()
    local function firstLineT(evolution)
      local s = cs.new({ count = 1, lines = { { title = "A", level = "Lv 1 > 2" } }, fallback = 0, evolution = evolution })
      local landT
      for _ = 1, 600 do
        local ev = cs.update(s, 1 / 60)
        if ev == "land" then landT = s.t end
        if ev == "line" or ev == "evolve" then return s.t - landT end
      end
    end
    local five = cs.new(result(5, 1, 0))
    local t5
    do local landT; for _ = 1, 600 do local ev = cs.update(five, 1 / 60); if ev == "land" then landT = five.t end
      if ev == "line" then t5 = five.t - landT break end end end
    T.ok(firstLineT({ from = "Deck of Cards", to = "Stacked Deck", icon = "icon_stacked_deck" }) >= t5 - 1e-6)
    T.ok(firstLineT(nil) < t5)
  end,
}
