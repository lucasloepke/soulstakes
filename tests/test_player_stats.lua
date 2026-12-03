local player = require("src.run.player")
return {
  armor_softens_every_hit = function()
    local p = player.new({ maxHp = 100, speed = 100 }); p.armor = 4
    player.hurt(p, 10); T.eq(p.hp, 94)
  end,
  armor_never_below_one = function() -- Review Focus 4
    local p = player.new({ maxHp = 100, speed = 100 }); p.armor = 5
    player.hurt(p, 1); T.eq(p.hp, 99)
  end,
  regen_heals_up_to_max = function()
    local p = player.new({ maxHp = 100, speed = 100 }); p.hp, p.regen = 98, 1
    player.regen(p, 1.5); T.near(p.hp, 99.5, 1e-9); player.regen(p, 5); T.eq(p.hp, 100)
  end,
}
