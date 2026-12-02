local levelup = require("src.run.levelup")
local function collect(lu, seconds, dt)
  local all, scales = {}, {}
  for i = 1, math.floor(seconds / dt + 0.5) do
    local scale, events = lu:update(dt)
    scales[#scales + 1] = scale
    for _, e in ipairs(events) do all[#all + 1] = e end
  end
  return all, scales
end
local function idx(list, name) for i, e in ipairs(list) do if e == name then return i end end end
return {
  timeline_order_and_slowmo = function()
    local lu = levelup.new(); lu:start()
    local ev, scales = collect(lu, 0.6, 1 / 60)
    T.ok(idx(ev, "burst") and idx(ev, "flash") and idx(ev, "text"), "start events")
    T.ok(idx(ev, "burst") < idx(ev, "open_deal"), "burst before the deal")
    T.near(scales[2], 0.2, 1e-9)
    T.eq(lu.active, false)
    local n = 0; for _, e in ipairs(ev) do if e == "open_deal" then n = n + 1 end end; T.eq(n, 1)
  end,
  slowmo_lasts_about_point_three = function()
    local lu = levelup.new(); lu:start()
    local t = 0; while lu.active do lu:update(1 / 60); t = t + 1 / 60 end
    T.ok(t >= 0.28 and t <= 0.36, "lasted " .. t)
  end,
  idle_runs_at_full_speed = function() local lu = levelup.new(); local s, ev = lu:update(1 / 60); T.eq(s, 1); T.eq(#ev, 0) end,
  test_levelup_chain = function()
    local lu = levelup.new()
    local opened = 0
    for pick = 1, 2 do
      lu:start()
      local ev = collect(lu, 0.6, 1 / 60)
      for _, e in ipairs(ev) do if e == "open_deal" then opened = opened + 1 end end
    end
    T.eq(opened, 2)
  end,
  test_levelup_pause_safe = function()
    local lu = levelup.new(); lu:start(); lu:update(0.1)
    -- paused: no update calls for a while; state must still be mid-sequence, then finish normally
    T.eq(lu.active, true)
    local ev = collect(lu, 0.6, 1 / 60)
    T.ok(idx(ev, "open_deal"))
  end,
  start_while_active_is_ignored = function()
    local lu = levelup.new(); lu:start(); lu:update(0.1); lu:start()
    local ev = collect(lu, 0.6, 1 / 60)
    local n = 0; for _, e in ipairs(ev) do if e == "open_deal" then n = n + 1 end end; T.eq(n, 1)
  end,
}
