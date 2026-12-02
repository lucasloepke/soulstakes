local casino = require("src.scenes.casino")
local function pngSize(path)
  local f = assert(io.open(path, "rb"), "missing " .. path); local d = f:read(24); f:close()
  local function u32(i) local a, b, c, e = d:byte(i, i + 3); return ((a * 256 + b) * 256 + c) * 256 + e end
  return u32(17), u32(21)
end
return {
  -- each machine is clicked where it is drawn: its art fills its hotspot exactly
  machine_art_matches_its_hotspot = function()
    for _, h in ipairs(casino.hotspots) do
      local w, ht = pngSize("assets/sprites/" .. h.sprite .. ".png")
      T.eq(w, h.w, h.id .. " width"); T.eq(ht, h.h, h.id .. " height")
      T.eq(h.cx, h.x + h.w / 2, h.id .. " centre")
    end
  end,
  machines_do_not_overlap = function()
    local hs = casino.hotspots
    for i = 2, #hs do T.ok(hs[i].x > hs[i - 1].x + hs[i - 1].w, hs[i].id .. " clear of " .. hs[i - 1].id) end
  end,
  tiles_repeat_on_32 = function()
    for _, name in ipairs({ "casino_carpet", "casino_wallpaper", "casino_wainscot" }) do
      local w = pngSize("assets/sprites/" .. name .. ".png"); T.eq(w, 32, name)
    end
  end,
}
