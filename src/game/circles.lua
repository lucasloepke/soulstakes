-- Circles: which are open, what a first win awards, and what the boss relics you hold change. Pure.
-- Save fields: save.circle = { open, last, wins = {n...}, seen = {bool...} }, save.bossRelics = { id = true }.
local defs = require("data.circles")
local circles = {}

local function clamp(n, lo, hi) return math.max(lo, math.min(hi, math.floor(tonumber(n) or lo))) end

function circles.count() return #defs end
function circles.get(n) return defs[clamp(n, 1, #defs)] end

function circles.open(save) return clamp(save.circle.open, 1, #defs) end
function circles.current(save) return clamp(save.circle.last, 1, circles.open(save)) end
function circles.choose(save, n) save.circle.last = clamp(n, 1, circles.open(save)) end

-- A win in circle n. The first one pays the circle's relic and opens the next circle (or seals the way down).
function circles.recordWin(save, n)
  n = clamp(n, 1, #defs)
  local wins = save.circle.wins
  wins[n] = (wins[n] or 0) + 1
  local out = { first = wins[n] == 1 }
  if not out.first then return out end
  local relic = defs[n].relic
  if not save.bossRelics[relic.id] then save.bossRelics[relic.id] = true; out.relic = relic end
  if n < #defs then
    if circles.open(save) <= n then save.circle.open, save.circle.last = n + 1, n + 1; out.opened = n + 1 end
  else out.sealed = true end
  return out
end

function circles.has(save, id) return save.bossRelics[id] == true end
function circles.dealSize(save) return circles.has(save, "favor") and 4 or 3 end
function circles.chestBonus(save) return circles.has(save, "keyring") and 1 or 0 end
function circles.haulMult(save) return circles.has(save, "wallet") and 1.25 or 1 end

-- The way into a run: pick a circle (once two are open), pick a weapon (once two are won), then the circle's
-- intro panel the first time, then the run. Each step returns the scene to switch to and its params.
local function weaponsWon(save)
  local n = 0
  for _, id in ipairs(require("data.weapons").order) do if save.unlocked[id] then n = n + 1 end end
  return n
end

function circles.afterWeapon(save)
  local n = circles.current(save)
  if save.circle.seen[n] then return "run", {} end
  local c = defs[n]
  local boss = require("data.enemies").kinds[c.boss].sprite
  return "panels", {
    list = { { title = c.panel.title, text = c.panel.line,
               art = { { id = "devil_small", x = -70, y = 4, s = 2 }, { id = boss, x = 50, y = 0, s = 1 } } } },
    next = "run",
    onDone = function() save.circle.seen[n] = true end,
  }
end
function circles.afterCircle(save)
  if weaponsWon(save) > 1 then return "pick_weapon", {} end
  return circles.afterWeapon(save)
end
function circles.startFlow(save)
  if circles.open(save) > 1 then return "pick_circle", {} end
  return circles.afterCircle(save)
end

-- After the title: a new save hears how it lost its soul (data/story.lua), once.
function circles.afterIntro(save)
  if not save or save.story.seen then return "menu", {} end
  return "panels", { list = require("data.story"), next = "menu", onDone = function() save.story.seen = true end }
end

-- Saves from before the circles: a Pit Boss already beaten counts as circle 1 won, and a player who has played
-- has been to the Pit already: no opening story or circle 1 panel meant for a new save.
function circles.migrate(save)
  if (save.stats.runs or 0) > 0 then save.story.seen, save.circle.seen[1] = true, true end
  local kills = save.stats.bossKills or 0
  if kills > 0 and (save.circle.wins[1] or 0) == 0 then
    save.circle.wins[1] = kills
    save.circle.open = math.max(circles.open(save), 2)
    save.bossRelics[defs[1].relic.id] = true
  end
end

return circles
