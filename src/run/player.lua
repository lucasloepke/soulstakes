local balance = require("data.balance")
local input = require("src.core.input")
local aim = require("src.game.aim")
local player = {}

function player.new(stats)
  return { x = 0, y = 0, radius = balance.player.radius, hp = stats.maxHp, maxHp = stats.maxHp,
    speed = stats.speed, iframes = 0, facing = 1, walkT = 0, aimX = 1, aimY = 0, aimStyle = "movement" }
end

function player.update(p, dt)
  local dx, dy = input.moveVector()
  p.x, p.y = p.x + dx * p.speed * dt, p.y + dy * p.speed * dt
  if dx ~= 0 then p.facing = dx < 0 and -1 or 1 end
  if p.aimStyle == "movement" then p.aimX, p.aimY = aim.follow(p.aimX, p.aimY, dx, dy) end -- mouse: the run aims
  p.moving = dx ~= 0 or dy ~= 0
  if p.moving then p.walkT = p.walkT + dt end
  p.iframes = math.max(0, p.iframes - dt)
end

-- Returns true if damage was taken. Armor (Bouncer's Vest) is the share taken off every hit, never below 1.
function player.hurt(p, dmg, god)
  if p.iframes > 0 or god then return false end
  dmg = math.max(1, dmg * (1 - (p.armor or 0)))
  p.hp = math.max(0, p.hp - dmg)
  p.iframes = balance.player.iframes
  require("src.audio.bus").play("player_hurt")
  return true
end

-- Regen (Comp Drinks): heals p.regen HP a second, up to max HP. Called only while run time passes.
function player.regen(p, dt)
  if (p.regen or 0) > 0 then p.hp = math.min(p.maxHp, p.hp + p.regen * dt) end
end

-- assets/sprites/player.png is 32x32 art (facing right): 1.15x in a run, 2x in the casino and menu
-- (SHOW_SCALE). FEET and TOP are where its soles and hat sit relative to the sprite's centre at 1x;
-- player.feet(scale) and player.top(scale) give them in screen pixels at a scale.
player.SCALE, player.SHOW_SCALE = 1.15, 2
player.FEET, player.TOP = 15, -16
function player.feet(scale) return math.floor(player.FEET * (scale or player.SCALE) + 0.5) end
function player.top(scale) return math.floor(player.TOP * (scale or player.SCALE) + 0.5) end

-- The player sprite centred at (x, y), facing 1 (right) or -1 (left), at scale (default SCALE).
function player.drawSprite(sprites, x, y, facing, scale)
  scale = scale or player.SCALE
  local name, sx = sprites.faced("player", facing or 1)
  sprites.draw(name, x, y, { sx = sx * scale })
end

-- The whole pixel the player stands on, rounded the way the camera and sprites round, so anything
-- drawn around the player moves with the sprite instead of slipping a pixel every other frame.
function player.anchor(p)
  return math.floor(p.x + 0.5), math.floor(p.y + 0.5)
end

function player.draw(p, sprites)
  if p.iframes > 0 and math.floor(p.iframes * 20) % 2 == 0 then return end
  local x, y = player.anchor(p)
  local bob = p.moving and math.floor(math.abs(math.sin(p.walkT * 12)) * -1.5 + 0.5) or 0
  -- shadow
  love.graphics.setColor(0, 0, 0, 0.4)
  love.graphics.ellipse("fill", x, y + player.feet(), 9, 3)
  love.graphics.setColor(1, 1, 1, 1)
  player.drawSprite(sprites, x, y + bob, p.facing)
end

-- A small chevron ahead of the player showing where the weapon fires (not with the "auto" style).
function player.drawAim(p, t)
  if p.aimStyle == "auto" then return end
  local d = 20
  local px, py = player.anchor(p)
  local x, y = px + p.aimX * d, py + 4 + p.aimY * d
  local ang = math.atan2(p.aimY, p.aimX)
  local c, s = math.cos(ang), math.sin(ang)
  local function pt(fx, fy) return x + c * fx - s * fy, y + s * fx + c * fy end
  local ax, ay = pt(3, 0)
  local bx, by = pt(-2, -3.5)
  local cx, cy = pt(-2, 3.5)
  love.graphics.setColor(0.95, 0.76, 0.31, 0.55 + 0.15 * math.sin(t * 5))
  love.graphics.setLineWidth(1.5)
  love.graphics.line(bx, by, ax, ay, cx, cy)
  love.graphics.setLineWidth(1)
  love.graphics.setColor(1, 1, 1, 1)
end

return player
