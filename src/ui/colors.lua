-- Palette colors for drawing UI (same palette as sprites).
local p = require("data.palette")
local c = {}
for k, v in pairs(p) do c[k] = v end
function c.set(name, a) local v = p[name]; love.graphics.setColor(v[1], v[2], v[3], a or 1) end
return c
