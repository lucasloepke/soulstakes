-- Speech bubbles: a short line over a character's head. It types out, holds, then fades; the game keeps going.
-- A queue says several lines in turn. Logic is pure; draw needs love.
local speakers = require("data.speakers")
local bubble = {}

local CPS, HOLD, FADE, BLIP_EVERY = 30, 1.6, 0.35, 2

-- opts: who (a speaker id), hold (seconds after the text is out).
function bubble.new(text, opts)
  opts = opts or {}
  return { text = text, who = opts.who or "fixer", hold = opts.hold or HOLD, t = 0, shown = 0, blipAt = 0, dead = false }
end

function bubble.text(b) return b.text:sub(1, math.floor(b.shown)) end

-- 0..1: fades in its last FADE seconds.
function bubble.alpha(b)
  local typed = #b.text / CPS
  local left = typed + b.hold + FADE - b.t
  return math.max(0, math.min(1, left / FADE))
end

-- Returns true on a frame a voice blip should play.
function bubble.update(b, dt)
  if b.dead then return false end
  b.t = b.t + dt
  local before = math.floor(b.shown)
  b.shown = math.min(#b.text, b.t * CPS)
  if b.t >= #b.text / CPS + b.hold + FADE then b.dead = true end
  local now = math.floor(b.shown)
  if now > before and now >= b.blipAt and b.text:sub(now, now):match("%S") then b.blipAt = now + BLIP_EVERY; return true end
  return false
end

function bubble.queue() return { items = {} } end
function bubble.push(q, text, opts) q.items[#q.items + 1] = bubble.new(text, opts) end
function bubble.current(q) return q.items[1] end
function bubble.busy(q) return q.items[1] ~= nil end

-- Updates the front bubble; the next starts once it's gone. Returns the speaker id on a blip frame.
function bubble.updateQueue(q, dt)
  local b = q.items[1]
  if not b then return nil end
  local blip = bubble.update(b, dt)
  if b.dead then table.remove(q.items, 1) end
  return blip and b.who or nil
end

-- Drawn with its tail's tip at (x, y), above a head.
function bubble.draw(b, x, y)
  if not b or b.dead then return end
  local colors = require("src.ui.colors")
  local font = Game.fonts.small
  local a = bubble.alpha(b)
  local w = math.max(18, font:getWidth(b.text) + 10)
  local h = font:getHeight() + 6
  local bx = math.floor(math.max(4, math.min(636 - w, x - w / 2)))
  local by = math.floor(y - 5 - h)
  local s = speakers[b.who] or speakers.fixer
  colors.set("k", a); love.graphics.rectangle("fill", bx - 1, by - 1, w + 2, h + 2, 3, 3)
  colors.set("w", a); love.graphics.rectangle("fill", bx, by, w, h, 3, 3)
  local tx = math.floor(math.max(bx + 4, math.min(bx + w - 4, x)))
  colors.set("k", a); love.graphics.polygon("fill", tx - 4, by + h, tx + 4, by + h, tx, by + h + 5)
  colors.set("w", a); love.graphics.polygon("fill", tx - 3, by + h - 1, tx + 3, by + h - 1, tx, by + h + 3)
  love.graphics.setFont(font)
  colors.set(b.who == "devil" and "r" or "k", a); love.graphics.print(bubble.text(b), bx + 5, by + 3)
  love.graphics.setColor(1, 1, 1, 1)
end

function bubble.drawQueue(q, x, y) bubble.draw(q.items[1], x, y) end

return bubble
