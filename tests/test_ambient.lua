-- Drifting air per circle (step 9): rose petals in the Velvet Room, steam and flies at the Buffet. Pure state.
local ambient = require("src.fx.ambient")

local function run(a, secs, dt)
  for _ = 1, math.floor(secs / dt + 0.5) do ambient.update(a, dt, 0, 0) end
end

return {
  no_ambient_makes_nothing = function()
    for _, kinds in ipairs({ false, {} }) do
      local a = ambient.new(kinds or nil, 1)
      run(a, 10, 1 / 60)
      T.eq(ambient.count(a), 0)
    end
  end,
  petals_drift_and_wrap = function()
    local a = ambient.new({ "petals" }, 1)
    run(a, 60, 1 / 60)
    T.eq(ambient.count(a), 40)
    for _, p in ipairs(a.parts) do
      T.ok(p.x >= -8 and p.x <= 648 and p.y >= -8 and p.y <= 368, ("petal at %.1f,%.1f"):format(p.x, p.y))
    end
  end,
  steam_and_flies_together = function()
    local a = ambient.new({ "steam", "flies" }, 1)
    local seen = {}
    for _, p in ipairs(a.parts) do seen[p.kind] = true end
    T.ok(seen.steam, "steam"); T.ok(seen.fly, "flies")
  end,
  ambient_counts_hold_over_minutes = function()
    for _, kinds in ipairs({ { "petals" }, { "steam", "flies" } }) do
      local a = ambient.new(kinds, 3)
      run(a, 1, 1 / 30)
      local n = ambient.count(a)
      T.ok(n > 0, kinds[1])
      run(a, 300, 1 / 30)
      T.eq(ambient.count(a), n, kinds[1])
    end
  end,
  a_camera_jump_doesnt_fling_petals = function()
    local a = ambient.new({ "petals" }, 1)
    run(a, 1, 1 / 60)
    local before = {}
    for i, p in ipairs(a.parts) do before[i] = { p.x, p.y } end
    ambient.update(a, 1 / 60, 2000, 0)
    for i, p in ipairs(a.parts) do
      local dx = math.abs(p.x - before[i][1])
      if dx < 300 then T.ok(dx <= 40, "petal moved " .. dx) end -- a wrap is a jump across the screen, not a fling
    end
  end,
}
