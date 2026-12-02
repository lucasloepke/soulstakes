local colors = require("src.ui.colors")
local chip_counter = require("src.ui.chip_counter")
local deal = require("src.game.deal")
local hud = {}

local TOP = 12           -- everything else sits below the luck bar
local pulseT, shownFrac, drainT, slotT = 0, 0, 0, 0

function hud.reset() pulseT, shownFrac, drainT, slotT = 0, 0, 0, 0 end
function hud.slotFlash() slotT = 0.35 end
function hud.drainFlash() drainT = 0.35 end
function hud.pulse() pulseT = 0.15 end

local function bar(x, y, w, h, frac, fill)
  colors.set("k"); love.graphics.rectangle("fill", x - 1, y - 1, w + 2, h + 2)
  colors.set("d"); love.graphics.rectangle("fill", x, y, w, h)
  colors.set(fill); love.graphics.rectangle("fill", x, y, math.floor(w * math.max(0, math.min(1, frac)) + 0.5), h)
end

local function shadowText(text, x, y, w, align)
  colors.set("k"); love.graphics.printf(text, x + 1, y + 1, w, align)
  colors.set("w"); love.graphics.printf(text, x, y, w, align)
end

-- Full-width luck bar across the top: fills as chips come in; the deal opens when it's full.
local function luckBar(run, dt, t)
  local need = deal.needed(run.deal.picks)
  local frac = math.max(0, math.min(1, run.deal.meter / need))
  if frac < shownFrac then shownFrac = frac end -- a level-up empties it at once
  shownFrac = shownFrac + (frac - shownFrac) * math.min(1, dt * 12)
  pulseT = math.max(0, pulseT - dt)
  drainT = math.max(0, drainT - dt)
  colors.set("k"); love.graphics.rectangle("fill", 0, 0, 640, 11)
  colors.set("d"); love.graphics.rectangle("fill", 1, 1, 638, 9)
  colors.set(pulseT > 0 and "w" or "y"); love.graphics.rectangle("fill", 1, 1, math.floor(638 * shownFrac + 0.5), 9)
  colors.set("o", 0.6); love.graphics.rectangle("fill", 1, 8, math.floor(638 * shownFrac + 0.5), 2) -- shading
  if drainT > 0 then -- level-up: the whole bar flashes white as it empties
    colors.set("w", drainT / 0.35); love.graphics.rectangle("fill", 1, 1, 638, 9)
  end
  if frac >= 0.8 then -- nearly there: the frame glows
    colors.set("w", 0.35 + 0.35 * math.sin(t * 12)); love.graphics.setLineWidth(2)
    love.graphics.rectangle("line", 1, 1, 638, 9); love.graphics.setLineWidth(1)
  end
  love.graphics.setFont(Game.fonts.small)
  shadowText(math.floor(run.deal.meter) .. " / " .. need .. "  NEXT PICK", 534, 1, 100, "right")
end

function hud.draw(run)
  local dt = love.timer.getDelta()
  if run.deal then luckBar(run, dt, run.t) end
  local t = math.min(run.t, run.length)
  love.graphics.setFont(Game.fonts.normal)
  local bossTime = run.phase == "boss" or run.phase == "victory"
  colors.set(bossTime and "R" or "w")
  love.graphics.printf(bossTime and "BOSS" or string.format("%d:%02d", math.floor(t / 60), math.floor(t % 60)), 0, TOP + 4, 640, "center")
  love.graphics.setColor(1, 1, 1, 1)
  if run.haul then chip_counter.draw(632, TOP + 6, run.haul, nil, "haul") end
  -- kills under the chips: a skull and the count
  love.graphics.setFont(Game.fonts.small)
  local kills = tostring(run.kills)
  local kw = Game.fonts.small:getWidth(kills)
  colors.set("G"); love.graphics.print(kills, 632 - kw, TOP + 22)
  love.graphics.setColor(1, 1, 1, 0.85)
  require("src.gfx.sprites").draw("arena_skull", 632 - kw - 8, TOP + 27)
  love.graphics.setColor(1, 1, 1, 1)
  if run.bet then colors.set("y", 0.7 + 0.3 * math.sin(run.t * 6)); love.graphics.printf("DOUBLE OR NOTHING", 432, TOP + 36, 200, "right") end
  if run.mod then -- this run's roulette modifier
    colors.set(({ blessing = "y", pair = "o", curse = "V" })[run.mod.kind] or "G")
    love.graphics.print(run.mod.name:upper(), 8, TOP + 4)
  end
  -- active power-ups and cursed slot results
  local y = TOP + 18
  love.graphics.setFont(Game.fonts.small)
  for _, k in ipairs({ "damage", "speed" }) do
    local left = run.powers and run.powers[k] or 0
    if left > 0 then
      local blink = left < 3 and math.floor(left * 6) % 2 == 0
      love.graphics.setColor(1, 1, 1, blink and 0.4 or 1)
      require("src.gfx.sprites").draw("pickup_power_" .. k, 14, y + 5, { sx = 0.8 })
      colors.set(k == "damage" and "R" or "y", blink and 0.4 or 1)
      love.graphics.print((k == "damage" and "DOUBLE DAMAGE " or "HASTE ") .. math.ceil(left), 24, y)
      y = y + 12
    end
  end
  local v = run.vaults and run.vaults.current
  if v then
    local cfgV = require("data.arena").vaults
    colors.set("y", 0.75 + 0.25 * math.sin(run.t * 5))
    love.graphics.printf(v.inside and string.format("OPENING %d%%", math.floor(v.progress / cfgV.need * 100))
      or string.format("VAULT  %ds", math.ceil(cfgV.life - v.age)), 0, run.barUp and TOP + 66 or TOP + 32, 640, "center")
  end
  for _, m in ipairs(run.cursedLog or {}) do
    colors.set(m.curse and "V" or "y", 0.85); love.graphics.print(m.short, 8, y); y = y + 10
  end
  love.graphics.setColor(1, 1, 1, 1)
  -- loadout icons, bottom-left
  if run.deal then
    local w = require("src.ui.loadout").draw(8, 360 - 8 - 22, run.deal)
    if slotT > 0 then -- the picked card just landed in the loadout
      slotT = math.max(0, slotT - dt)
      colors.set("w", slotT / 0.35 * 0.8); love.graphics.rectangle("fill", 6, 360 - 10 - 22, w + 4, 26)
      love.graphics.setColor(1, 1, 1, 1)
    end
  end
end

-- The boss's health across the top; its name slams in large when it arrives (bannerT counts down).
-- bannerColor: the big name's colour while the banner shows (red for the Pit Boss, purple for a guardian).
function hud.bossBar(b, name, bannerT, bannerColor)
  local w, x, y = 300, 170, TOP + 46
  local ix, iy, iw, ih = require("src.ui.button").bar(x, y - 6, w)
  colors.set("R"); love.graphics.rectangle("fill", ix, iy, math.floor(iw * math.max(0, b.hp / b.maxHp) + 0.5), ih)
  colors.set("o", 0.6); love.graphics.rectangle("fill", ix, iy + ih - 2, math.floor(iw * math.max(0, b.hp / b.maxHp) + 0.5), 2)
  love.graphics.setFont(Game.fonts.small)
  shadowText(name, x, y - 16, w, "center")
  if bannerT > 0 then
    local a = math.min(1, bannerT / 0.4)
    love.graphics.setFont(Game.fonts.big)
    colors.set("k", a); love.graphics.printf(name, 1, 101, 640, "center")
    colors.set(bannerColor or "R", a); love.graphics.printf(name, 0, 100, 640, "center")
  end
  love.graphics.setColor(1, 1, 1, 1)
end

-- The player's health: a small bar over their head, in world coordinates (drawn above the darkness).
function hud.playerHealth(p)
  local w, h = 24, 3
  local x, y = math.floor(p.x - w / 2), math.floor(p.y - 30)
  bar(x, y, w, h, p.hp / p.maxHp, p.hp / p.maxHp > 0.3 and "R" or (math.floor(love.timer.getTime() * 6) % 2 == 0 and "R" or "o"))
  love.graphics.setColor(1, 1, 1, 1)
end

return hud
