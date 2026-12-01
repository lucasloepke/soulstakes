local economy = {}
function economy.price(baseCost, growth, n) return math.floor(baseCost * growth ^ n + 1e-9) end
function economy.bank(haul, won, deathKeep) if won then return haul end return math.floor(haul * deathKeep) end
return economy
