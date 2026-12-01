local spatial_hash = require("src.core.spatial_hash")
local pool = require("src.core.pool")
return {
  hash_query_finds_neighbor = function()
    local h = spatial_hash.new(32); local a = { x = 28, y = 10, radius = 3 }; h:insert(a)
    local out = h:query(34, 10, 4, {}); local found = false
    for _, o in ipairs(out) do if o == a then found = true end end
    T.ok(found, "neighbor across cell boundary must be found")
  end,
  hash_query_skips_far = function()
    local h = spatial_hash.new(32); h:insert({ x = 500, y = 500, radius = 4 })
    T.eq(#h:query(0, 0, 10, {}), 0)
  end,
  hash_no_duplicates_for_big_objects = function()
    local h = spatial_hash.new(16); local a = { x = 16, y = 16, radius = 20 }; h:insert(a)
    T.eq(#h:query(16, 16, 30, {}), 1)
  end,
  hash_clear = function() local h = spatial_hash.new(32); h:insert({ x = 0, y = 0, radius = 1 }); h:clear(); T.eq(#h:query(0, 0, 10, {}), 0) end,
  pool_reuses_released = function()
    local made = 0; local p = pool.new(function() made = made + 1; return {} end)
    local a = p:get(); p:release(a); local b = p:get()
    T.eq(a, b); T.eq(made, 1); T.eq(p:count(), 1)
  end,
  pool_each_live_only = function()
    local p = pool.new(function() return {} end); local a, b = p:get(), p:get(); p:release(a)
    local n = 0; p:each(function(o) n = n + 1; T.eq(o, b) end); T.eq(n, 1)
  end,
  pool_get_during_each_is_safe = function()
    local p = pool.new(function() return {} end); for i = 1, 3 do p:get() end
    local seen = 0; p:each(function(o) seen = seen + 1; p:release(o); p:get() end)
    T.eq(seen, 3); T.eq(p:count(), 3)
  end,
  pool_release_during_each_is_safe = function()
    local p = pool.new(function() return {} end); for i = 1, 5 do p:get() end
    p:each(function(o) p:release(o) end); T.eq(p:count(), 0)
  end,
}
