local save = require("src.save")
local pick = require("src.scenes.pick_weapon")
local blackjack = require("src.scenes.blackjack")
return {
  picker_skips_locked_weapons = function()
    local s = save.defaults(); s.unlocked.coin = true -- order: deck, dice, coin, aura
    T.eq(pick.step(s, 1, 1), 3); T.eq(pick.step(s, 3, 1), 1); T.eq(pick.step(s, 1, -1), 3)
  end,
  picker_only_needed_with_two_weapons = function()
    local s = save.defaults(); T.eq(pick.unlockedCount(s), 1)
    s.unlocked.aura = true; T.eq(pick.unlockedCount(s), 2)
  end,
  blackjack_switch_cycles_unlocked = function()
    local s = save.defaults()
    T.eq(blackjack.nextWeapon(s, "deck"), nil)
    s.unlocked.dice, s.unlocked.aura = true, true
    T.eq(blackjack.nextWeapon(s, "deck"), "dice"); T.eq(blackjack.nextWeapon(s, "dice"), "aura"); T.eq(blackjack.nextWeapon(s, "aura"), "deck")
  end,
}
