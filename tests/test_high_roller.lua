local hr = require("src.fx.high_roller")
local function seq(...) local v, i = { ... }, 0; return function() i = i % #v + 1; return v[i] end end
local function run(s, secs, f) for _ = 1, math.floor(secs * 60) do hr.update(s, 1 / 60); if f then f(s) end end end

return {
  paces_inside_the_window = function()
    local s = hr.new(seq(0.1, 0.9, 0.5, 0.3, 0.7))
    local lo, hi = 0, 0
    run(s, 60, function(s) lo, hi = math.min(lo, s.x), math.max(hi, s.x); T.ok(s.x >= hr.MIN_X and s.x <= hr.MAX_X, "x " .. s.x) end)
    T.ok(hi - lo > (hr.MAX_X - hr.MIN_X) / 2, "covers the window: " .. lo .. ".." .. hi)
  end,
  faces_the_way_he_walks = function()
    local s = hr.new(seq(0.5))
    run(s, 30, function(s)
      if s.mode == "pace" and s.target ~= s.x then T.eq(s.facing, s.target > s.x and 1 or -1) end
    end)
  end,
  looks_at_you_now_and_then = function()
    local s = hr.new(seq(0.5))
    local looks, was = 0, false
    run(s, 60, function(s)
      local now = hr.pose(s) == "face"
      if now and not was then looks = looks + 1 end
      was = now
    end)
    T.ok(looks >= 3 and looks <= 8, "looks in a minute: " .. looks)
  end,
  first_look_comes_soon = function()
    local s = hr.new(seq(0.99)); local t = 0
    while hr.pose(s) ~= "face" and t < 20 do hr.update(s, 1 / 60); t = t + 1 / 60 end
    T.ok(t <= 6, "first look after " .. t)
  end,
  eyes_glow_only_while_he_looks = function()
    local s = hr.new(seq(0.5)); local peak = 0
    run(s, 60, function(s)
      local g = hr.glow(s)
      T.ok(g >= 0 and g <= 1)
      if hr.pose(s) ~= "face" then T.eq(g, 0) end
      peak = math.max(peak, g)
    end)
    T.eq(peak, 1)
  end,
  stands_still_while_looking = function()
    local s = hr.new(seq(0.5)); local lx
    run(s, 60, function(s)
      if hr.pose(s) == "face" then if lx then T.eq(s.x, lx) end; lx = s.x else lx = nil end
    end)
  end,
  -- he floats: a slow drift of a pixel, the same whether he is walking, waiting or looking
  floats_instead_of_stepping = function()
    local s = hr.new(seq(0.5)); local last, lo, hi, changes = nil, 0, 0, 0
    run(s, 30, function(s)
      local f = hr.float(s); T.eq(f, math.floor(f)); lo, hi = math.min(lo, f), math.max(hi, f)
      if last and f ~= last then T.eq(math.abs(f - last), 1); changes = changes + 1 end
      last = f
    end)
    T.ok(hi - lo <= 2 and hi > lo, "drifts a little: " .. lo .. ".." .. hi)
    T.ok(changes <= 30, "slowly, not a bounce: " .. changes .. " moves in 30 s")
  end,
}
