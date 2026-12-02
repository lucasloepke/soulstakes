local lairs = require("src.game.lairs")
local cfg = require("data.arena")
local L = cfg.lairs

local SPOTS = { { x = -800, y = -400 }, { x = 800, y = 400 } }
-- Steps the lairs dt at a time for `secs`, with the player at (px, py); returns t and the event kinds seen.
local function step(st, secs, t, px, py)
  local all = {}
  local n = math.floor(secs / 0.1 + 0.5)
  for _ = 1, n do
    t = t + 0.1
    for _, e in ipairs(lairs.update(st, 0.1, t, px, py)) do all[#all + 1] = e.kind .. e.lair.i end
  end
  return t, all
end
local function has(list, k) for _, v in ipairs(list) do if v == k then return true end end return false end

return {
  sealed_until_open_time = function()
    local st = lairs.new(SPOTS)
    local t, ev = step(st, 89.9, 0, SPOTS[1].x, SPOTS[1].y)
    T.eq(#ev, 0); T.eq(st.list[1].state, "sealed")
    t, ev = step(st, 0.2, t, 0, 0)
    T.ok(has(ev, "opened1")); T.ok(not has(ev, "opened2")); T.eq(st.list[2].state, "sealed")
    t, ev = step(st, 90, t, 0, 0)
    T.ok(has(ev, "opened2"))
  end,
  wake_only_when_open = function()
    local st = lairs.new(SPOTS)
    local t, ev = step(st, 80, 0, SPOTS[1].x + 10, SPOTS[1].y)
    T.ok(not has(ev, "woke1"))
    t, ev = step(st, 11, t, SPOTS[1].x + 10, SPOTS[1].y)
    T.ok(has(ev, "woke1")); T.eq(st.list[1].state, "awake")
  end,
  sleep_needs_five_seconds_straight = function()
    local st = lairs.new(SPOTS)
    local s = SPOTS[1]
    local t = step(st, 91, 0, s.x, s.y)
    T.eq(st.list[1].state, "awake")
    local ev
    t, ev = step(st, 4.9, t, s.x + L.radius + 50, s.y); T.ok(not has(ev, "slept1"))
    t, ev = step(st, 0.1, t, s.x, s.y)
    t, ev = step(st, 4.9, t, s.x + L.radius + 50, s.y); T.ok(not has(ev, "slept1")); T.eq(st.list[1].state, "awake")
    t, ev = step(st, 0.2, t, s.x + L.radius + 50, s.y); T.ok(has(ev, "slept1")); T.eq(st.list[1].state, "open")
  end,
  wakes_again_after_sleep = function()
    local st = lairs.new(SPOTS)
    local s = SPOTS[1]
    local t = step(st, 91, 0, s.x, s.y)
    t = step(st, 6, t, 0, 0)
    T.eq(st.list[1].state, "open")
    local ev; t, ev = step(st, 0.1, t, s.x, s.y)
    T.ok(has(ev, "woke1")); T.eq(st.list[1].outT, 0)
  end,
  beaten_lair_leaves_chest_and_never_wakes = function()
    local st = lairs.new(SPOTS)
    local s = SPOTS[1]
    local t = step(st, 91, 0, s.x, s.y)
    lairs.beat(st, st.list[1], s.x + 5, s.y - 5)
    T.eq(st.list[1].state, "beaten"); T.eq(st.list[1].chest.x, s.x + 5); T.eq(st.list[1].chest.y, s.y - 5)
    local ev; t, ev = step(st, 10, t, s.x + 40, s.y)
    t, ev = step(st, 10, t, 0, 0)
    t, ev = step(st, 1, t, s.x, s.y)
    T.ok(not has(ev, "woke1")); T.ok(not has(ev, "slept1")); T.eq(st.list[1].state, "beaten")
  end,
  take_chest_once = function()
    local st = lairs.new(SPOTS)
    local s = SPOTS[1]
    step(st, 91, 0, s.x, s.y)
    lairs.beat(st, st.list[1], s.x, s.y)
    T.eq(lairs.takeChest(st, s.x + 100, s.y), nil)
    T.eq(lairs.takeChest(st, s.x + cfg.chest.radius + 6, s.y), st.list[1])
    T.eq(st.list[1].chest, nil); T.eq(st.list[1].chestTaken.x, s.x)
    T.eq(lairs.takeChest(st, s.x, s.y), nil)
  end,
  leash_clamps = function()
    local lair = lairs.new(SPOTS).list[1]
    local x, y = lairs.leash(lair, lair.x + 500, lair.y)
    T.near(x, lair.x + L.leash, 1e-6); T.near(y, lair.y, 1e-6)
    x, y = lairs.leash(lair, lair.x + 10, lair.y - 10)
    T.eq(x, lair.x + 10); T.eq(y, lair.y - 10)
  end,
  avoid_lists_every_lair = function()
    local av = lairs.avoid(lairs.new(SPOTS))
    T.eq(#av, 2); T.eq(av[2].x, 800); T.eq(av[1].r, L.radius)
  end,
}
