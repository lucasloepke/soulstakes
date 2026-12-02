local economy = {}
function economy.price(baseCost, growth, n) return math.floor(baseCost * growth ^ n + 1e-9) end
-- What a run banks. A won run keeps everything; a death keeps deathKeep of it. With double or nothing
-- (bet), a win doubles the haul and a death keeps nothing.
function economy.bank(haul, won, deathKeep, bet)
  if bet then return won and haul * 2 or 0 end
  if won then return haul end
  return math.floor(haul * deathKeep)
end
return economy
