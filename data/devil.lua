-- The devil as drawn in assets/art/devil_sheet.png: where each separate piece sits relative to the
-- face, in sheet pixels (from tools/split_sheet.py). Scale these by the drawing scale.
return {
  face = { file = "devil_face", w = 53, h = 58 },
  hands = {
    left  = { file = "devil_hand_left",  w = 27, h = 27, dx = 37.0 - 62.0, dy = 83.0 - 55.5 },
    right = { file = "devil_hand_right", w = 28, h = 27, dx = 86.5 - 62.0, dy = 83.0 - 55.5 },
  },
}
