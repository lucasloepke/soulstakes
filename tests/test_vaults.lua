local vaults = require("src.game.vaults")
local arena = require("src.game.arena")
local cfg = require("data.arena")
local V = cfg.vaults
local W, H = cfg.halfW, cfg.halfH

local function step(st, secs, t, px, py, rng)
  local all = {}
  local n = math.floor(secs / 0.1 + 0.5)
  for _ = 1, n do
    t = t + 0.1
    for _, e in ipairs(vaults.update(st, 0.1, t, px, py, rng)) do all[#all + 1] = e.kind end
  end
  return t, all
end
local function has(list, k) for _, v in ipairs(list) do if v == k then return true end end return false end

return {
  schedule_two_or_three = function()
    local counts, rng = {}, seededRng(17)
    for _ = 1, 40 do
      local st = vaults.new(rng)
      local n = #st.schedule
      T.ok(n == 2 or n == 3, "count " .. n); counts[n] = true
      T.ok(st.schedule[1] >= V.first - V.jitter and st.schedule[1] <= V.first + V.jitter)
      for i = 2, n do T.ok(st.schedule[i] > st.schedule[i - 1]) end
      T.ok(st.schedule[n] <= 300 - V.life * 0.5)
    end
    T.ok(counts[2] and counts[3])
  end,
  vault_spot_inside_arena = function()
    local rng = seededRng(7)
    local spots = { { 0, 0 }, { W - 10, H - 10 }, { -W + 10, -H + 10 }, { W - 10, 0 }, { 0, H - 10 }, { -W + 10, H - 10 } }
    for _, s in ipairs(spots) do
      for _ = 1, 300 do
        local x, y = vaults.spot(s[1], s[2], rng)
        T.ok(arena.inside(x, y, V.radius + V.wallGap), ("vault %.0f,%.0f"):format(x, y))
        local d = math.sqrt((x - s[1]) ^ 2 + (y - s[2]) ^ 2)
        T.ok(d >= V.distMin - 1 and d <= V.distMax + 1, "distance " .. d)
      end
    end
  end,
  spawns_on_schedule = function()
    local st = vaults.new(seededRng(1))
    local t, ev = step(st, st.schedule[1] - 0.5, 0, 0, 0, seededRng(2))
    T.eq(#ev, 0); T.eq(vaults.active(st), nil)
    t, ev = step(st, 1, t, 0, 0, seededRng(2))
    T.ok(has(ev, "spawned")); T.ok(vaults.active(st))
  end,
  progress_only_while_inside = function()
    local st = vaults.new(seededRng(1))
    local t = step(st, st.schedule[1] + 0.05, 0, 0, 0, seededRng(3))
    local v = vaults.active(st)
    t = step(st, 3, t, v.x + 400, v.y, nil)
    T.near(v.progress, 0)
    local ev
    t, ev = step(st, 3, t, v.x, v.y, nil); T.near(v.progress, 3, 0.05); T.ok(not has(ev, "opened"))
    t = step(st, 2, t, v.x + 400, v.y, nil); T.near(v.progress, 3, 0.05)
    t, ev = step(st, 4.8, t, v.x + V.radius - 2, v.y, nil); T.ok(not has(ev, "opened"))
    t, ev = step(st, 0.4, t, v.x, v.y, nil); T.ok(has(ev, "opened")); T.eq(vaults.active(st), nil)
    T.eq(v.state, "opened")
  end,
  expires_after_its_life = function()
    local st = vaults.new(seededRng(1))
    local t = step(st, st.schedule[1] + 0.05, 0, 0, 0, seededRng(3))
    local v = vaults.active(st)
    local ev
    t, ev = step(st, V.life - 0.5, t, v.x + 400, v.y, nil); T.ok(not has(ev, "expired"))
    t, ev = step(st, 1, t, v.x + 400, v.y, nil); T.ok(has(ev, "expired")); T.eq(vaults.active(st), nil)
    T.eq(v.state, "expired")
  end,
  surge_while_active = function()
    local st = vaults.new(seededRng(1))
    T.eq(vaults.surge(st), 1)
    step(st, st.schedule[1] + 0.05, 0, 0, 0, seededRng(3))
    T.eq(vaults.surge(st), V.surge)
  end,
  next_vault_waits_for_the_active_one = function()
    local st = vaults.new(seededRng(1))
    st.schedule = { 1, 2 }
    local t, ev = step(st, 3, 0, 0, 0, seededRng(4))
    local n = 0
    for _, k in ipairs(ev) do if k == "spawned" then n = n + 1 end end
    T.eq(n, 1)
  end,
  open_vault_survives_when_spawning_stops = function()
    -- the boss fight stops new vaults, but one already up stays and can still be opened
    local st = vaults.new(seededRng(1))
    local t = step(st, st.schedule[1] + 0.05, 0, 0, 0, seededRng(3))
    local v = vaults.active(st)
    local ev = {}
    for _ = 1, 85 do
      t = t + 0.1
      for _, e in ipairs(vaults.update(st, 0.1, t, v.x, v.y, nil, false)) do ev[#ev + 1] = e.kind end
    end
    T.ok(has(ev, "opened")); T.eq(v.state, "opened")
  end,
  no_new_vault_once_spawning_stops = function()
    local st = vaults.new(seededRng(1))
    for _ = 1, 100 do T.eq(#vaults.update(st, 0.1, 500, 0, 0, seededRng(2), false), 0) end
    T.eq(vaults.active(st), nil)
  end,
  vault_avoids_lairs = function()
    local rng = seededRng(23)
    for _ = 1, 300 do
      local px, py = (rng() * 2 - 1) * (W - 100), (rng() * 2 - 1) * (H - 100)
      local avoid = { { x = px + 350, y = py, r = cfg.lairs.radius }, { x = px - 300, y = py + 200, r = cfg.lairs.radius } }
      local x, y = vaults.spot(px, py, rng, avoid)
      for _, a in ipairs(avoid) do
        T.ok(math.sqrt((x - a.x) ^ 2 + (y - a.y) ^ 2) >= a.r + V.radius + 20, "vault on a lair")
      end
    end
  end,
}
