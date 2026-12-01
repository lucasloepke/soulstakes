local vp = require("src.core.viewport")
return {
  exact_2x = function() local v = vp.compute(1280, 720); T.eq(v.scale, 2); T.eq(v.ox, 0); T.eq(v.oy, 0) end,
  odd_size_letterbox = function() local v = vp.compute(1500, 800); T.eq(v.scale, 2); T.eq(v.ox, 110); T.eq(v.oy, 40) end,
  tiny_window_min_scale_1 = function() local v = vp.compute(300, 200); T.eq(v.scale, 1) end,
  to_virtual = function() local v = vp.compute(1500, 800); local x, y = vp.toVirtual(v, 110 + 20, 40 + 10); T.eq(x, 10); T.eq(y, 5) end,
}
