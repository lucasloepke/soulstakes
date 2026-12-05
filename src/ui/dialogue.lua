-- Conversations: a box along the bottom with the speaker's portrait and name. Each line types out with voice
-- blips, pausing on punctuation; confirm finishes the line, then moves to the next, then ends.
-- new/update/advance/text/line/typing are pure; draw needs love.
local speakers = require("data.speakers")
local dialogue = {}

dialogue.CPS = 42           -- letters a second
dialogue.BLIP_EVERY = 2     -- a voice blip every this many letters
local PAUSE = { ["."] = 0.28, ["!"] = 0.28, ["?"] = 0.28, [","] = 0.12 }

-- lines: { "text" | { who, text } }; onDone(): called once after the last line; who: default speaker.
function dialogue.new(lines, onDone, who)
  local list = {}
  for i, l in ipairs(lines) do list[i] = type(l) == "table" and l or { who = who or "fixer", text = l } end
  return { lines = list, i = 1, shown = 0, wait = 0, blipAt = 0, onDone = onDone, done = false, t = 0 }
end

function dialogue.line(d) return d.lines[d.i] end
function dialogue.text(d) return d.lines[d.i].text:sub(1, math.floor(d.shown)) end
function dialogue.typing(d) return not d.done and math.floor(d.shown) < #d.lines[d.i].text end

-- Types on; returns true on a frame a voice blip should play.
function dialogue.update(d, dt)
  d.t = d.t + dt
  if d.done or not dialogue.typing(d) then return false end
  if d.wait > 0 then d.wait = d.wait - dt; return false end
  local text, before = d.lines[d.i].text, math.floor(d.shown)
  d.shown = math.min(#text, d.shown + dialogue.CPS * dt)
  local now = math.floor(d.shown)
  if now > before then
    local ch = text:sub(now, now)
    if PAUSE[ch] and now < #text then d.wait = PAUSE[ch] end
    if now >= d.blipAt and ch:match("%S") then d.blipAt = now + dialogue.BLIP_EVERY; return true end
  end
  return false
end

-- Confirm: "finish" (shows the rest of the line), "next" (a new line) or "done" (the last line was read).
function dialogue.advance(d)
  if d.done then return "done" end
  if dialogue.typing(d) then d.shown, d.wait = #d.lines[d.i].text, 0; return "finish" end
  if d.i < #d.lines then d.i, d.shown, d.wait, d.blipAt = d.i + 1, 0, 0, 0; return "next" end
  d.done = true
  if d.onDone then d.onDone() end
  return "done"
end

-- The voice blip for the current speaker: sfx name and a pitch.
function dialogue.voice(who, rng)
  local s = speakers[who] or speakers.fixer
  local lo, hi = s.pitch[1], s.pitch[2]
  return s.voice, lo + (rng or math.random)() * (hi - lo)
end

dialogue.BOX = { x = 8, y = 268, w = 624, h = 84 }

function dialogue.draw(d)
  if d.done then return end
  local colors = require("src.ui.colors")
  local sprites = require("src.gfx.sprites")
  local b, line = dialogue.BOX, d.lines[d.i]
  local s = speakers[line.who] or speakers.fixer
  colors.set("k", 0.92); love.graphics.rectangle("fill", b.x, b.y, b.w, b.h)
  colors.set("y"); love.graphics.rectangle("line", b.x + 0.5, b.y + 0.5, b.w - 1, b.h - 1)
  colors.set("n"); love.graphics.rectangle("line", b.x + 2.5, b.y + 2.5, b.w - 5, b.h - 5)
  -- portrait in its own frame
  local px, py = b.x + 8, b.y + 8
  colors.set("d"); love.graphics.rectangle("fill", px, py, 68, 68)
  colors.set("y", 0.7); love.graphics.rectangle("line", px + 0.5, py + 0.5, 67, 67)
  love.graphics.setColor(1, 1, 1, 1)
  local talking = dialogue.typing(d) and math.floor(d.t * 10) % 2 == 0
  sprites.draw(s.portrait .. (talking and sprites.has and sprites.has(s.portrait .. "_talk") and "_talk" or ""), px + 34, py + 34, { sx = 2 })
  love.graphics.setFont(Game.fonts.normal)
  colors.set(s.color); love.graphics.print(s.name, b.x + 86, b.y + 8)
  colors.set("w"); love.graphics.printf(dialogue.text(d), b.x + 86, b.y + 26, b.w - 100, "left")
  if not dialogue.typing(d) then -- a nudge to press on
    love.graphics.setFont(Game.fonts.small)
    colors.set("y", 0.5 + 0.5 * math.sin(d.t * 6))
    love.graphics.print(d.i < #d.lines and "[ENTER] >" or "[ENTER]", b.x + b.w - 62, b.y + b.h - 14)
  end
  love.graphics.setColor(1, 1, 1, 1)
end

return dialogue
