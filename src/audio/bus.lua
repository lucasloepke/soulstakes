-- Sound event bus: game code calls these; the audio engine (or a test) installs the handler. Pure.
local bus = {}
local handler

function bus.setHandler(h) handler = h end
function bus.play(name, opts) if handler then handler.play(name, opts or {}) end end
function bus.music(track) if handler then handler.music(track) end end
function bus.duck(seconds) if handler then handler.duck(seconds) end end

return bus
