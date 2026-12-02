local spin = require("src.run.roulette_spin")
local wedges = require("data.roulette")

return {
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
