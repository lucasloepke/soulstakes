-- Manual aim: weapons fire the way you last moved (unless auto-aim is on in Options). Pure.
local aim = {}

aim.DICE_REACH = 0.55   -- aimed dice land this share of the weapon's range ahead
aim.DICE_SPREAD = 36    -- degrees across several aimed dice
aim.COIN_SPREAD = 20    -- degrees across several aimed coins

-- The aim after moving by (dx, dy): that direction, normalised; standing still keeps (ax, ay).
function aim.follow(ax, ay, dx, dy)
  local len = math.sqrt(dx * dx + dy * dy)
  if len < 1e-6 then return ax, ay end
  return dx / len, dy / len
end

-- Angle of shot i of n spread evenly across `spreadDeg` around `base`.
function aim.spread(base, i, n, spreadDeg)
  if n <= 1 then return base end
  return base + math.rad(spreadDeg) * ((i - 1) / (n - 1) - 0.5)
end

-- The player's aim, or nothing when auto-aim is on (weapons then pick the nearest enemy).
function aim.of(player)
  if player.autoAim or not player.aimX then return nil end
  return player.aimX, player.aimY
end

return aim
