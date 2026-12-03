local customers = require("src.fx.customers")
local maps = require("data.sprites")
local function seq(...) local v, i = { ... }, 0; return function() i = i % #v + 1; return v[i] end end
local BLOCKS = { { x = 163, y = 170, w = 54, h = 84 }, { x = 294, y = 170, w = 52, h = 84 }, { x = 384, y = 180, w = 134, h = 74 } }
local function edgeHas(rows, ch)
  for y, row in ipairs(rows) do for x = 1, #row do
    if row:sub(x, x) == ch then
      for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
        local r = rows[y + d[2]]; local c = r and r:sub(x + d[1], x + d[1]) or "."
        if c == "" or c == "." then return true end
      end
    end
  end end
  return false
end

return {
  unglow_blackens_only_the_outer_ring = function()
    local out = customers.unglow({ "....", ".vv.", ".vr.", "...." }, "v")
    T.eq(out[2], ".kk."); T.eq(out[3], ".kr.")
    local inner = customers.unglow({ "vvv", "vrv", "vvv" }, "r")
    T.eq(inner[2], "vrv") -- a colour that is not the ring is left alone
  end,
  every_customer_loses_its_glow = function()
    for kind, ring in pairs(customers.RING) do
      T.ok(maps[kind], "no sprite " .. kind)
      T.ok(edgeHas(maps[kind].rows, ring), kind .. " has a " .. ring .. " ring to take off")
      T.ok(not edgeHas(customers.unglow(maps[kind].rows, ring, customers.LINEWORK[kind]), ring), kind .. " still glows")
    end
  end,
  the_skeleton_loses_its_blue_lines_too = function()
    for _, row in ipairs(customers.unglow(maps.skeleton.rows, "b", customers.LINEWORK.skeleton)) do
      T.ok(not row:find("b"), "blue left: " .. row)
    end
  end,
  -- the empty rows under a sprite's feet, so it can stand on its shadow instead of hovering
  foot_pad_counts_the_empty_rows_below = function()
    T.eq(customers.footPad({ "....", ".kk.", ".kk.", "....", "...." }), 2)
    T.eq(customers.footPad({ ".kk.", ".kk." }), 0)
    for kind in pairs(customers.RING) do
      local rows = maps[kind].rows
      local pad = customers.footPad(rows)
      T.ok(rows[#rows - pad]:find("[^.]"), kind .. " stands on its lowest row")
      for i = #rows - pad + 1, #rows do T.ok(not rows[i]:find("[^.]"), kind .. " row " .. i .. " is not empty") end
    end
  end,
  ghosts_hover_above_their_shadows = function()
    for _, kind in ipairs({ "ghost", "wraith" }) do
      local c = { kind = kind, mode = "walk", t = 0 }
      for i = 1, 60 do c.t = i / 10; T.ok(customers.lift(c) >= 3, kind .. " touches down") end
    end
    for _, kind in ipairs({ "imp", "imp_b", "hellhound", "skeleton", "demon" }) do
      T.eq(customers.lift({ kind = kind, mode = "wait", t = 0 }), 0, kind .. " should stand")
    end
  end,
  a_few_different_customers = function()
    local list = customers.new(seq(0.1, 0.6, 0.35, 0.8, 0.95, 0.2), 4, BLOCKS)
    T.eq(#list, 4)
    local seen = {}
    for _, c in ipairs(list) do T.ok(not seen[c.kind], "twice: " .. c.kind); seen[c.kind] = true end
  end,
  they_stay_on_the_floor_and_out_of_the_machines = function()
    local list = customers.new(seq(0.13, 0.71, 0.42, 0.88, 0.05, 0.57, 0.29, 0.94, 0.66), 4, BLOCKS)
    for _ = 1, 120 * 30 do
      customers.update(list, 1 / 30)
      for _, c in ipairs(list) do
        T.ok(c.x >= customers.MIN_X and c.x <= customers.MAX_X and c.y >= customers.MIN_Y and c.y <= customers.MAX_Y, c.kind .. " off the floor " .. c.x .. "," .. c.y)
        for _, b in ipairs(BLOCKS) do
          T.ok(not (c.x > b.x - 4 and c.x < b.x + b.w + 4 and c.y > b.y and c.y < b.y + b.h + 4), c.kind .. " walked into a machine at " .. c.x .. "," .. c.y)
        end
      end
    end
  end,
  they_wander_and_linger = function()
    local list = customers.new(seq(0.13, 0.71, 0.42, 0.88, 0.05, 0.57, 0.29, 0.94, 0.66), 4, BLOCKS)
    local moved, waited = {}, {}
    for _ = 1, 60 * 30 do
      local before = {}
      for i, c in ipairs(list) do before[i] = { c.x, c.y } end
      customers.update(list, 1 / 30)
      for i, c in ipairs(list) do
        moved[i] = (moved[i] or 0) + math.abs(c.x - before[i][1]) + math.abs(c.y - before[i][2])
        if c.mode == "wait" then waited[i] = true end
      end
    end
    for i, c in ipairs(list) do T.ok(moved[i] > 150, c.kind .. " barely moved"); T.ok(waited[i], c.kind .. " never stopped") end
  end,
  ghosts_float_the_rest_step = function()
    local list = customers.new(seq(0.5), 1, BLOCKS)
    local c = list[1]
    for _, kind in ipairs({ "ghost", "wraith" }) do
      c.kind, c.mode = kind, "walk"
      for i = 1, 60 do c.t = i / 10; local b = customers.bob(c); T.ok(b >= -1 and b <= 1) end
    end
    c.kind, c.mode = "skeleton", "wait"; T.eq(customers.bob(c), 0)
  end,
}
