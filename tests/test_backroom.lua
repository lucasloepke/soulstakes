local casino = require("src.scenes.casino")
local backroom = require("src.scenes.backroom")
local save = require("src.save")
local defs = require("data.cheats")
local function pngSize(path)
  local f = assert(io.open(path, "rb"), "missing " .. path); local d = f:read(24); f:close()
  local function u32(i) local a, b, c, e = d:byte(i, i + 3); return ((a * 256 + b) * 256 + c) * 256 + e end
  return u32(17), u32(21)
end

return {
  the_door_is_a_stop_once_the_room_is_open = function()
    local s = save.defaults()
    T.eq(#casino.stops(s), #casino.hotspots)
    s.slots.spins = 1
    local stops = casino.stops(s)
    T.eq(#stops, #casino.hotspots + 1); T.eq(stops[#stops].id, "backroom"); T.eq(stops[#stops].scene, "backroom")
  end,
  the_door_art_fills_its_spot_in_the_wall = function()
    local d = casino.door
    local w, h = pngSize("assets/sprites/casino_door.png")
    T.eq(w, d.w); T.eq(h, d.h)
    T.eq(d.y + d.h, 150, "it stands on the floor line")
    local ow, oh = pngSize("assets/sprites/casino_door_open.png"); T.eq(ow, w); T.eq(oh, h)
  end,
  the_door_clears_the_window_and_the_sconces = function()
    T.ok(casino.door.x > 252 + 136 and casino.door.x > 520 + 6, "right of the window and the last sconce")
    T.ok(casino.door.x + casino.door.w <= 640)
  end,
  arrows_move_to_the_nearest_node_that_way = function()
    local pts = { { x = 0, y = 0 }, { x = 50, y = 0 }, { x = 0, y = 50 }, { x = -50, y = 5 } }
    T.eq(backroom.step(pts, 1, "right"), 2); T.eq(backroom.step(pts, 1, "down"), 3)
    T.eq(backroom.step(pts, 1, "left"), 4); T.eq(backroom.step(pts, 1, "up"), 1) -- nothing up there: stay
  end,
  the_tree_shows_every_root_and_hides_far_nodes = function()
    local s = save.defaults()
    local ids = {}
    for _, n in ipairs(backroom.visible(s)) do ids[n.id] = true end
    T.ok(ids.sleeve_holster and ids.peek and ids.magnet and ids.held_reel and ids.weighted_wheel, "every branch's root")
    T.ok(ids.marked_deck, "one step past: a question mark"); T.eq(ids.card_swap, nil)
  end,
  every_node_fits_on_screen = function()
    for _, n in ipairs(defs.nodes) do
      local x, y = backroom.HUB.x + n.x, backroom.HUB.y + n.y
      T.ok(x - 14 >= 200 and x + 14 <= 640 and y - 14 >= 24 and y + 30 <= 290, n.id .. " on screen")
    end
  end,
  no_node_covers_the_title = function()
    for _, n in ipairs(defs.nodes) do -- "THE BACK ROOM" spans about x 325-535, down to y 40
      local x, y = backroom.HUB.x + n.x, backroom.HUB.y + n.y
      T.ok(x + 14 < 325 or x - 14 > 535 or y - 14 >= 42, n.id .. " clear of the title")
    end
  end,
}
