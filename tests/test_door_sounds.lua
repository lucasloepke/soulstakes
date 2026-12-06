-- Going through a door (a game's table, the back room) is one low noise burst, not a tune (2026-12-06: "it should
-- just be a deeper noise", like an old handheld's building-entry thump).
local sfx = require("data.sfx")

return {
  doors_are_a_low_noise_burst = function()
    for _, name in ipairs({ "door_in", "door_out", "backroom_in", "backroom_out" }) do
      local r = sfx[name]
      local noise = false
      for _, l in ipairs(r.layers) do
        if l.wave == "noise" then noise = true
        else T.ok(l.freq <= 200, name .. ": a tone at " .. l.freq .. " Hz is not deep") end
      end
      T.ok(noise, name .. " has a noise burst")
      local long = 0
      for _, l in ipairs(r.layers) do long = math.max(long, (l.at or 0) + l.dur + (l.release or 0)) end
      T.ok(long <= 0.4, name .. " lasts " .. long .. " s")
    end
  end,
}
