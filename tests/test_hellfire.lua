local hellfire = require("src.fx.hellfire")
local function heatAbove(rowsUp)
  local f, total = hellfire.grid(), 0
  for x = 1, f.cols do total = total + f.heat[f.rows - rowsUp][x] end
  return total
end
return {
  the_casino_tables_sit_in_the_casino_not_the_fire = function()
    for _, name in ipairs({ "blackjack", "plinko", "slots" }) do
      local src = io.open("src/scenes/" .. name .. ".lua"):read("*a")
      T.ok(src:find("backdrop.casino(", 1, true), name .. " uses the casino backdrop")
      T.ok(not src:find("backdrop.draw(", 1, true), name .. " has no hellfire")
    end
    T.eq(type(require("src.ui.backdrop").casino), "function")
  end,
  the_backdrop_steps_the_fire_gently = function()
    local backdrop = require("src.ui.backdrop")
    backdrop.reset()
    T.eq(backdrop.step(5), 0, "the first draw doesn't jump the fire")
    T.ok(math.abs(backdrop.step(5.016) - 0.016) < 1e-9, "a frame")
    T.eq(backdrop.step(9), 0.1, "a jump between screens is capped")
    T.eq(backdrop.step(0), 0, "a new screen's clock restarting never runs it backwards")
  end,
  reset_is_unlit = function() hellfire.reset(); T.eq(hellfire.lit(), false); for i = 1, 30 do hellfire.update(1 / 30) end; T.eq(heatAbove(5), 0) end,
  ignite_warm_starts_burning = function() hellfire.reset(); hellfire.ignite(true); T.eq(hellfire.lit(), true); T.ok(heatAbove(10) > 0) end,
  ensure_lights_an_unlit_fire_warm = function() hellfire.reset(); hellfire.ensureLit(); T.ok(heatAbove(10) > 0) end,
  ensure_keeps_a_burning_fire = function()
    hellfire.reset(); hellfire.ignite(false); for i = 1, 40 do hellfire.update(1 / 30) end
    local before = hellfire.grid(); hellfire.ensureLit(); T.eq(hellfire.grid(), before)
  end,
  embers_spawn_by_time_not_frames = function()
    hellfire.reset(); hellfire.ignite(true)
    local n60 = hellfire.emberCountAfter(1.0, 1 / 60)
    hellfire.reset(); hellfire.ignite(true)
    local n144 = hellfire.emberCountAfter(1.0, 1 / 144)
    T.ok(math.abs(n60 - n144) <= 3, n60 .. " vs " .. n144)
  end,
}
