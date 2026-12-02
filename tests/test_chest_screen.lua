local cs = require("src.run.chest_screen")

local function result(n, fallback)
  local lines = {}
  for i = 1, n do lines[i] = { title = "Item " .. i, level = "Lv " .. i .. " > " .. (i + 1) } end
  return { count = n + (fallback or 0), lines = lines, fallback = fallback or 0 }
end

return {
  lines_appear_in_order = function()
    local s = cs.new(result(3))
    T.eq(cs.shown(s), 0)
    local events = {}
    for _ = 1, 100 do
      local before = cs.shown(s)
      local ev = cs.update(s, 0.02)
      T.ok(cs.shown(s) >= before, "lines never disappear")
      if ev then events[#events + 1] = ev end
    end
    T.eq(cs.shown(s), 3)
    T.eq(events[1], "stop"); T.eq(events[#events], "done")
    T.eq(#events, 5) -- the counter stops, three lines, done
  end,
  fallback_counts_as_a_line = function()
    local s = cs.new(result(1, 2))
    for _ = 1, 200 do cs.update(s, 0.02) end
    T.eq(cs.shown(s), 2); T.ok(cs.finished(s))
  end,
  confirm_skips_then_closes = function()
    local s = cs.new(result(5))
    cs.update(s, 0.3)
    T.eq(cs.action(s, "confirm"), nil)
    T.ok(cs.finished(s)); T.eq(cs.shown(s), 5)
    T.eq(cs.action(s, "left"), nil)
    T.eq(cs.action(s, "confirm"), "closed")
  end,
}
