local save = require("src.save")
local serialize = require("src.core.serialize")
local function memFs(files)
  files = files or {}
  return { files = files, read = function(p) return files[p] end, write = function(p, s) files[p] = s end }
end
return {
  roundtrip = function() local d = save.defaults(); d.chips = 42; d.upgrades.damage = 0.15; local fs = memFs(); save.write(fs, d); local l = save.load(fs); T.eq(l.chips, 42); T.near(l.upgrades.damage, 0.15) end,
  aim_style_defaults_to_movement_and_survives = function()
    local old = memFs({ ["save.lua"] = "return {chips = 3, settings = {music = 0.5}}" })
    T.eq(save.load(old).settings.aim, "movement")
    local d = save.defaults(); d.settings.aim = "mouse"
    local fs = memFs(); save.write(fs, d); T.eq(save.load(fs).settings.aim, "mouse")
  end,
  old_auto_aim_switch_becomes_auto = function()
    local old = memFs({ ["save.lua"] = "return {settings = {autoAim = true}}" })
    T.eq(save.load(old).settings.aim, "auto")
  end,
  unknown_aim_style_falls_back = function()
    local old = memFs({ ["save.lua"] = "return {settings = {aim = 'telepathy'}}" })
    T.eq(save.load(old).settings.aim, "movement")
  end,
  old_saves_gain_circles = function()
    local fs = memFs({ ["save.lua"] = "return {stats = {bossKills = 1}}" })
    local d = save.load(fs); T.eq(d.circle.open, 2); T.eq(d.bossRelics.keyring, true)
    T.eq(save.load(memFs()).circle.open, 1)
  end,
  missing_file_gives_defaults = function() T.eq(save.load(memFs()).chips, 0) end,
  test_save_corrupt_falls_back = function() local fs = memFs({ ["save.lua"] = "return {chips = 5," }); T.eq(save.load(fs).chips, 0) end,
  test_save_fills_missing_keys = function() local fs = memFs({ ["save.lua"] = "return {chips = 7}" }); local d = save.load(fs); T.eq(d.chips, 7); T.eq(d.upgrades.damage, 0); T.eq(d.stats.runs, 0) end,
  wrong_types_fall_back_per_key = function() local fs = memFs({ ["save.lua"] = "return {chips = 'lots', upgrades = 5}" }); local d = save.load(fs); T.eq(d.chips, 0); T.eq(d.upgrades.speed, 0) end,
  decode_rejects_code = function() T.eq(serialize.decode("os.exit()"), nil) end,
  decode_has_no_env = function() local t = serialize.decode("return {x = os}"); T.ok(t == nil or t.x == nil) end,
  encode_strings_escaped = function() local t = serialize.decode(serialize.encode({ s = 'a"b\nc' })); T.eq(t.s, 'a"b\nc') end,
  open_maps_survive_roundtrip = function()
    local d = save.defaults(); d.relics.horseshoe = 2; d.wedges.midas = true; d.unlocked.dice = true
    local fs = memFs(); save.write(fs, d); local l = save.load(fs)
    T.eq(l.relics.horseshoe, 2); T.eq(l.wedges.midas, true); T.eq(l.unlocked.dice, true); T.eq(l.unlocked.coin, false)
  end,
  old_save_gets_new_weapon_fields = function()
    local fs = memFs(); fs.write(save.PATH, require("src.core.serialize").encode({ chips = 5, startLevels = { deck = 3 } }))
    local l = save.load(fs)
    T.eq(l.startLevels.deck, 3); T.eq(l.startLevels.dice, 1); T.eq(l.unlocked.deck, true); T.eq(l.startWeapon, "deck")
  end,
}
