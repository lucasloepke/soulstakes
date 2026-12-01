local save = require("src.save")
local serialize = require("src.core.serialize")
local function memFs(files)
  files = files or {}
  return { files = files, read = function(p) return files[p] end, write = function(p, s) files[p] = s end }
end
return {
  roundtrip = function() local d = save.defaults(); d.chips = 42; d.upgrades.damage = 0.15; local fs = memFs(); save.write(fs, d); local l = save.load(fs); T.eq(l.chips, 42); T.near(l.upgrades.damage, 0.15) end,
  missing_file_gives_defaults = function() T.eq(save.load(memFs()).chips, 0) end,
  test_save_corrupt_falls_back = function() local fs = memFs({ ["save.lua"] = "return {chips = 5," }); T.eq(save.load(fs).chips, 0) end,
  test_save_fills_missing_keys = function() local fs = memFs({ ["save.lua"] = "return {chips = 7}" }); local d = save.load(fs); T.eq(d.chips, 7); T.eq(d.upgrades.damage, 0); T.eq(d.stats.runs, 0) end,
  wrong_types_fall_back_per_key = function() local fs = memFs({ ["save.lua"] = "return {chips = 'lots', upgrades = 5}" }); local d = save.load(fs); T.eq(d.chips, 0); T.eq(d.upgrades.speed, 0) end,
  decode_rejects_code = function() T.eq(serialize.decode("os.exit()"), nil) end,
  decode_has_no_env = function() local t = serialize.decode("return {x = os}"); T.ok(t == nil or t.x == nil) end,
  encode_strings_escaped = function() local t = serialize.decode(serialize.encode({ s = 'a"b\nc' })); T.eq(t.s, 'a"b\nc') end,
}
