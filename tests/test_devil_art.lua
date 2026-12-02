local devil = require("data.devil")
local function pngSize(path)
  local f = assert(io.open(path, "rb"), "missing " .. path); local d = f:read(24); f:close()
  T.eq(d:sub(2, 4), "PNG", path .. " is a PNG")
  local function u32(i) local a, b, c, e = d:byte(i, i + 3); return ((a * 256 + b) * 256 + c) * 256 + e end
  return u32(17), u32(21)
end
return {
  art_pieces_exist_with_their_sizes = function()
    local w, h = pngSize("assets/sprites/devil_face.png"); T.eq(w, devil.face.w); T.eq(h, devil.face.h)
    for side, hand in pairs(devil.hands) do
      local hw, hh = pngSize("assets/sprites/" .. hand.file .. ".png"); T.eq(hw, hand.w, side); T.eq(hh, hand.h, side)
    end
  end,
  small_head_exists = function() local w, h = pngSize("assets/sprites/devil_small.png"); T.ok(w <= 32 and h <= 32) end,
  source_sheet_kept = function() local w, h = pngSize("assets/art/devil_sheet.png"); T.eq(w, 128); T.eq(h, 128) end,
  hands_sit_below_and_beside_the_face = function()
    T.ok(devil.hands.left.dx < 0 and devil.hands.right.dx > 0 and devil.hands.left.dy > 0)
  end,
}
