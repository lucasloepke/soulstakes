-- Save data: load/write through an injected fs ({read(path), write(path, str)}).
local serialize = require("src.core.serialize")
local save = { PATH = "save.lua" }

function save.defaults()
  return {
    version = 1, chips = 0, ballsBought = 0,
    upgrades = { damage = 0, fireRate = 0, area = 0, health = 0, speed = 0, magnet = 0, chipDrops = 0 },
    stats = { runs = 0, wins = 0, bestHaul = 0 },
  }
end

-- Copies values from src over defaults, keeping the default wherever types disagree.
local function merge(defaults, src)
  if type(src) ~= "table" then return defaults end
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
  return merge(save.defaults(), data)
end

function save.write(fs, data) fs.write(save.PATH, serialize.encode(data)) end

-- The game's fs, backed by love.filesystem.
function save.loveFs()
  return {
    read = function(p) if love.filesystem.getInfo(p) then return love.filesystem.read(p) end end,
    write = function(p, s) love.filesystem.write(p, s) end,
  }
end

return save
