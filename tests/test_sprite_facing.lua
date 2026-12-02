local sprites = require("src.gfx.sprites")

return {
  -- Art drawn for both directions is used as is; a sprite with no left-facing art is mirrored.
  left_art_is_used_instead_of_a_mirror = function()
    local saved = sprites.images
    sprites.images = { player = {}, player_left = {}, imp = {} }
    local n, sx = sprites.faced("player", -1); T.eq(n, "player_left"); T.eq(sx, 1)
    n, sx = sprites.faced("player", 1); T.eq(n, "player"); T.eq(sx, 1)
    n, sx = sprites.faced("imp", -1); T.eq(n, "imp"); T.eq(sx, -1)
    sprites.images = saved
  end,
}
