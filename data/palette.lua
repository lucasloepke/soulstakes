-- Placeholder palette: char -> {r, g, b} (0..1). '.' is transparent.
local function hex(h) return { tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255 } end
return {
  k = hex("0e0709"), -- black
  d = hex("2a1416"), -- dark red-black
  r = hex("8c1c1c"), -- red
  R = hex("d13a2a"), -- bright red
  o = hex("e07a2e"), -- ember
  y = hex("f2c14e"), -- gold
  w = hex("f4e9d8"), -- bone white
  g = hex("7d7a80"), -- grey
  G = hex("b5b2b8"), -- light grey
  p = hex("4a2a4f"), -- smoke purple
  P = hex("b06ad0"), -- lair purple
  s = hex("3a2024"), -- floor stone
  v = hex("4f9a3a"), -- green tier
  V = hex("8fd16a"), -- light green
  b = hex("2f5fb8"), -- blue tier
  B = hex("84aef0"), -- light blue
  n = hex("4a2a18"), -- dark wood
  N = hex("7a4a26"), -- wood
  c = hex("3a1418"), -- carpet
  C = hex("5c1f24"), -- carpet light
}
