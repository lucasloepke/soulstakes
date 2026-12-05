local player = require("src.run.player")
return {
  armor_cuts_a_share_of_every_hit = function() -- Bouncer's Vest at 5: 30% off, big hits and small alike
    local p = player.new({ maxHp = 100, speed = 100 }); p.armor = 0.3
    player.hurt(p, 10); T.near(p.hp, 93, 1e-9)
    p.iframes = 0; player.hurt(p, 30); T.near(p.hp, 72, 1e-9)
  end,
  armor_never_below_one = function() -- Review Focus 4
    local p = player.new({ maxHp = 100, speed = 100 }); p.armor = 0.3
    player.hurt(p, 1); T.eq(p.hp, 99)
  end,
  regen_heals_up_to_max = function()
    local p = player.new({ maxHp = 100, speed = 100 }); p.hp, p.regen = 98, 1
    player.regen(p, 1.5); T.near(p.hp, 99.5, 1e-9); player.regen(p, 5); T.eq(p.hp, 100)
  end,
}
