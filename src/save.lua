-- Save data: load/write through an injected fs ({read(path), write(path, str)}).
local serialize = require("src.core.serialize")
local save = { PATH = "save.lua", BACKUP = "save.bak" }

function save.defaults()
  return {
    version = 1, chips = 0, goldChips = 0, ballsBought = 0,
    upgrades = { damage = 0, fireRate = 0, area = 0, health = 0, speed = 0, magnet = 0, chipDrops = 0 },
    stats = { runs = 0, wins = 0, bestHaul = 0, bossKills = 0, betsWon = 0, betsLost = 0 },
    startLevels = { deck = 1, dice = 1, coin = 1, aura = 1 },
    unlocked = { deck = true, dice = false, coin = false, aura = false }, -- weapons won at the slots
    startWeapon = "deck",
    relics = {},                        -- relic id -> how many you hold
    wedges = {},                        -- extra roulette wedge id -> true once the slots pay it
    slots = { spins = 0, sinceWeapon = 0 },
    blackjack = { hands = 0, lossStreak = 0, wins = 0 },
    cheats = {},                        -- the back room's cheat tree: node id -> level bought
    backRoom = { revealed = false, met = false }, -- the door has opened on the floor; the fixer's introduction
    circle = { open = 1, last = 1, wins = { 0, 0, 0 }, seen = { false, false, false } }, -- step 8's circles
    bossRelics = {},                    -- boss relic id -> true (the first win in each circle)
    story = { seen = false },           -- the opening panels have played
    settings = { music = 0.6, sfx = 0.8, muted = false, fullscreen = false, aim = "movement" },
  }
end

-- Copies values from src over defaults, keeping the default wherever types disagree.
-- An empty default table is an open map (relics, wedges): every string-keyed scalar in src is kept.
local function merge(defaults, src)
  if type(src) ~= "table" then return defaults end
  if next(defaults) == nil then
    for k, v in pairs(src) do
      if type(k) == "string" and (type(v) == "number" or type(v) == "boolean") then defaults[k] = v end
    end
    return defaults
  end
  for k, dv in pairs(defaults) do
    local sv = src[k]
    if type(dv) == "table" then defaults[k] = merge(dv, sv)
    elseif type(sv) == type(dv) then defaults[k] = sv end
  end
  return defaults
end

function save.load(fs)
  local str = fs.read(save.PATH)
  local data = str and serialize.decode(str)
  if not data then -- main file missing or damaged: try the previous good save
    local bak = fs.read(save.BACKUP)
    data = bak and serialize.decode(bak)
  end
  local out = merge(save.defaults(), data)
  local old = type(data) == "table" and type(data.settings) == "table" and data.settings or {}
  if old.aim == nil and old.autoAim == true then out.settings.aim = "auto" end -- the earlier on/off switch
  if not require("src.game.aim").valid(out.settings.aim) then out.settings.aim = "movement" end
  require("src.game.circles").migrate(out) -- a Pit Boss beaten before the circles counts as circle 1 won
  return out
end

-- Keeps the previous save as a backup before writing, so a damaged write never loses everything.
function save.write(fs, data)
  local prev = fs.read(save.PATH)
  if prev and serialize.decode(prev) then fs.write(save.BACKUP, prev) end
  fs.write(save.PATH, serialize.encode(data))
end

-- The game's fs, backed by love.filesystem.
function save.loveFs()
  return {
    read = function(p) if love.filesystem.getInfo(p) then return love.filesystem.read(p) end end,
    write = function(p, s) love.filesystem.write(p, s) end,
  }
end

return save
