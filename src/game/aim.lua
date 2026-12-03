-- Aim styles (Options > Aim style): "auto" picks the nearest enemy, "movement" fires the way you last moved,
-- "mouse" fires toward the cursor. Pure.
local aim = {}

aim.STYLES = { "auto", "movement", "mouse" }
aim.DEFAULT = "movement"
aim.LABELS = { auto = "Auto", movement = "Movement", mouse = "Mouse" }
aim.HINTS = { auto = "Weapons fire at the nearest enemy", movement = "Weapons fire the way you move",
  mouse = "Weapons fire toward the cursor" }

function aim.valid(style)
  for _, s in ipairs(aim.STYLES) do if s == style then return true end end
  return false
end

-- The next style in the list (dir 1) or the previous one (dir -1); an unknown style gives the default.
function aim.cycle(style, dir)
  for i, s in ipairs(aim.STYLES) do
    if s == style then return aim.STYLES[(i - 1 + dir) % #aim.STYLES + 1] end
  end
  return aim.DEFAULT
end

aim.DICE_REACH = 0.55   -- aimed dice land this share of the weapon's range ahead
aim.DICE_SPREAD = 36    -- degrees across several aimed dice
aim.COIN_SPREAD = 20    -- degrees across several aimed coins

-- The aim after moving by (dx, dy): that direction, normalised; standing still keeps (ax, ay).
function aim.follow(ax, ay, dx, dy)
  local len = math.sqrt(dx * dx + dy * dy)
  if len < 1e-6 then return ax, ay end
  return dx / len, dy / len
end

-- The aim from (px, py) toward (tx, ty), normalised; a target on the player keeps (ax, ay).
function aim.toward(ax, ay, px, py, tx, ty) return aim.follow(ax, ay, tx - px, ty - py) end

-- Angle of shot i of n spread evenly across `spreadDeg` around `base`.
function aim.spread(base, i, n, spreadDeg)
  if n <= 1 then return base end
  return base + math.rad(spreadDeg) * ((i - 1) / (n - 1) - 0.5)
end

-- Angle of shot i of n spaced evenly around a full circle, starting at `base` (the Stacked Deck's ring).
function aim.ring(base, i, n) return base + (i - 1) * 2 * math.pi / n end

-- The player's aim, or nothing with the "auto" style (weapons then pick the nearest enemy).
function aim.of(player)
  if player.aimStyle == "auto" or not player.aimX then return nil end
  return player.aimX, player.aimY
end

return aim
