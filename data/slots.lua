-- The slots: 1 gold chip per spin. A spin first rolls for a weapon (pity: guaranteed once `pity` spins
-- in a row went without one), otherwise for relic / wedge / chips by the shares below.
return {
  cost = 1,
  weaponChance = 0.3, pity = 3,
  relic = 0.5, wedge = 0.2, chips = 0.3, -- shares of the non-weapon results
  chipsPay = 500, jackpot = 2000,        -- the jackpot replaces the weapon once every weapon is owned
  extraPay = 500,                        -- the Extra Reel cheat: chips on top of every spin
}
