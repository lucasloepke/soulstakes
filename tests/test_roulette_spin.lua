local spin = require("src.run.roulette_spin")
local wedges = require("data.roulette")

return {
  respin_once = function()
    local s = spin.new(wedges, seededRng(4), nil, { respin = true })
    for _ = 1, 400 do spin.update(s, 1 / 60) end
    T.ok(s.landT); T.eq(s.choice, 1) -- TAKE IT is picked by default
    spin.action(s, "right"); T.eq(s.choice, 2)
    spin.action(s, "confirm"); T.eq(s.done, false); T.eq(s.landT, nil); T.eq(s.respun, true)
    for _ = 1, 400 do spin.update(s, 1 / 60) end
    T.ok(s.landT); T.eq(s.choice, nil, "no second re-spin")
    spin.action(s, "right"); spin.action(s, "confirm"); T.eq(s.done, true)
  end,
  without_respin_there_is_no_choice = function()
    local s = spin.new(wedges, seededRng(4))
    for _ = 1, 400 do spin.update(s, 1 / 60) end
    T.eq(s.choice, nil); spin.action(s, "confirm"); T.eq(s.done, true)
  end,
  a_weighted_spin_still_lands_under_the_pointer = function()
    local roulette = require("src.game.roulette")
    local w = roulette.wheel(wedges, {})
    for seed = 1, 20 do
      local s = spin.new(w, seededRng(seed), nil, { weights = roulette.weights(w, 3) })
      for _ = 1, 400 do spin.update(s, 1 / 60) end
      T.eq(s.under, s.index); T.eq(roulette.indexAt(s.angle, #w, s.weights), s.index)
    end
  end,
  lands_on_the_picked_wedge = function()
    local s = spin.new(wedges, constRng(0), "thick_skin")
    for _ = 1, 400 do spin.update(s, 1 / 60) end
    T.ok(s.landT ~= nil); T.eq(s.under, s.index); T.eq(spin.wedge(s).id, "thick_skin")
  end,
  press_during_spin_skips_but_does_not_start = function()
    local s = spin.new(wedges, constRng(0))
    spin.update(s, 0.1)
    spin.action(s, "confirm")
    spin.update(s, 1 / 60)
    T.ok(s.landT ~= nil, "landed"); T.eq(s.done, false)
    spin.action(s, "confirm") -- too soon after landing
    T.eq(s.done, false)
  end,
  press_after_landing_starts = function()
    local s = spin.new(wedges, constRng(0))
    spin.action(s, "confirm"); spin.update(s, 0.01); spin.update(s, 0.5)
    spin.action(s, "confirm")
    T.eq(s.done, true)
  end,
  other_keys_do_nothing = function()
    local s = spin.new(wedges, constRng(0))
    spin.action(s, "left"); spin.update(s, 0.01)
    T.eq(s.landT, nil)
  end,
}
