# Generates the vault's safe and the guardian's chest from data/palette.lua colours only (step 9):
#   arena_safe (28x30, door shut, no dial), arena_safe_dial (11x11, drawn rotated on the door, centred at (12.5, 13.5)),
#   arena_safe_open (28x30, door gone, chips inside), arena_safe_door (8x24, the swung-open door, drawn to the left),
#   arena_chest (24x20) and arena_chest_open (24x20).
# Usage: python3 tools/gen_safe_chest_art.py
import math, os, re, sys
sys.path.insert(0, os.path.dirname(__file__))
from pngio import write_png

ROOT = os.path.join(os.path.dirname(__file__), '..')
OUT = os.path.join(ROOT, 'assets', 'sprites')
PAL = {}
for ch, hx in re.findall(r'(\w) = hex\("([0-9a-f]{6})"\)', open(os.path.join(ROOT, 'data', 'palette.lua')).read()):
    PAL[ch] = tuple(int(hx[i:i + 2], 16) for i in (0, 2, 4)) + (255,)

def blank(w, h): return [[None] * w for _ in range(h)]
def save(name, im): write_png(os.path.join(OUT, name + '.png'), [[PAL[c] if c else (0, 0, 0, 0) for c in row] for row in im])
def rect(im, x0, y0, x1, y1, c):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1): im[y][x] = c
def outline(im):
    """Every filled pixel touching an empty one (or the edge) turns black."""
    h, w = len(im), len(im[0])
    edge = [(x, y) for y in range(h) for x in range(w) if im[y][x] and any(
        not (0 <= x + dx < w and 0 <= y + dy < h) or im[y + dy][x + dx] is None
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))]
    for x, y in edge: im[y][x] = 'k'
    return im

# ---------- the safe ----------
def safe_body():
    im = blank(28, 30)
    rect(im, 0, 0, 27, 26, 'g')                                  # the iron box
    rect(im, 1, 1, 26, 1, 'G'); rect(im, 1, 1, 1, 25, 'G')       # lit top and left edges
    rect(im, 26, 2, 26, 25, 'p'); rect(im, 2, 25, 26, 25, 'p')   # shaded right and bottom
    for fx in (2, 22): rect(im, fx, 27, fx + 3, 29, 'k')         # feet
    rect(im, 10, 1, 17, 2, 'y'); rect(im, 11, 2, 17, 2, 'o')     # gold nameplate
    for x, y in ((2, 2), (25, 2), (2, 24), (25, 24)): im[y][x] = 'w'   # rivets
    return outline(im)

def safe_closed():
    im = safe_body()
    rect(im, 4, 4, 23, 23, 'k')                                  # the door's seam
    rect(im, 5, 5, 22, 22, 'g')
    rect(im, 5, 5, 22, 5, 'G'); rect(im, 5, 5, 5, 22, 'G')
    rect(im, 22, 6, 22, 22, 'p'); rect(im, 6, 22, 22, 22, 'p')
    for hy in (7, 18): rect(im, 2, hy, 3, hy + 2, 'G'); im[hy + 1][3] = 'k'   # hinges
    rect(im, 19, 10, 20, 17, 'y'); rect(im, 20, 11, 20, 17, 'o')             # the lever
    im[10][19] = 'w'
    rect(im, 18, 16, 21, 17, 'y'); rect(im, 18, 17, 21, 17, 'o')
    return im

def dial():
    im = blank(11, 11)
    c = 5
    for y in range(11):
        for x in range(11):
            d = math.hypot(x - c, y - c)
            if d > 5.4: continue
            if d > 4.2: im[y][x] = 'o' if (x - c) + (y - c) > 2 else 'y'     # gold ring, shaded bottom right
            elif d > 3.2: im[y][x] = 'k'
            else: im[y][x] = 'd'                                               # the face
    for (x, y) in ((5, 2), (8, 5), (5, 8), (2, 5)): im[y][x] = 'g'           # notches
    im[1][5] = 'w'; im[2][5] = 'w'                                            # the pointer, up
    rect(im, 4, 4, 6, 6, 'y'); im[5][5] = 'o'                                 # knob
    return im

CHIP_STACKS = [('R', 'r'), ('B', 'b'), ('V', 'v'), ('R', 'r'), ('y', 'o')]
def safe_open():
    im = safe_body()
    rect(im, 4, 4, 23, 23, 'k')                                  # the dark inside
    rect(im, 5, 5, 22, 22, 'd')
    rect(im, 5, 13, 22, 13, 'g'); rect(im, 5, 14, 22, 14, 'k')   # a shelf
    for i in range(4):                                           # gold bars on the shelf
        x = 6 + i * 4
        rect(im, x, 10, x + 2, 12, 'y'); rect(im, x, 12, x + 2, 12, 'o'); im[10][x] = 'w'
    for i, (hi, lo) in enumerate(CHIP_STACKS):                   # chip stacks below
        x = 6 + i * 3 + (1 if i > 1 else 0)
        top = 17 + (i * 2) % 4
        for y in range(top, 23):
            rect(im, x, y, x + 1, y, hi if y % 2 == top % 2 else lo)
    return im

def safe_door():
    """The door swung open toward the viewer's left: a narrow slab, its inside edge lit."""
    im = blank(8, 24)
    for y in range(24):
        for x in range(8):
            if abs(y - 11.5) <= 11.5 - (7 - x) * 0.25: im[y][x] = 'g'
    for y in range(24):
        if im[y][7]: im[y][7] = 'G'
    for y in range(9, 14): im[y][2] = 'y'                          # the dial's rim, seen edge-on
    return outline(im)

# ---------- the chest ----------
LID_INSET = [5, 3, 2, 1, 1, 0, 0, 0]
def chest_base(im):
    rect(im, 0, 9, 23, 19, 'N')
    for y in (12, 15): rect(im, 1, y, 22, y, 'n')                 # planks
    rect(im, 1, 18, 22, 18, 'n')
    for sx in (4, 17): rect(im, sx, 9, sx + 2, 19, 'P'); rect(im, sx + 2, 9, sx + 2, 19, 'p')   # purple straps
    for cx in (0, 20):                                           # gold corners
        rect(im, cx, 16, cx + 3, 19, 'y'); rect(im, cx, 19, cx + 3, 19, 'o')
    rect(im, 0, 9, 23, 9, 'y'); rect(im, 0, 10, 23, 10, 'o')     # the gold rim under the lid
    return im

def chest_closed():
    im = blank(24, 20)
    for y, inset in enumerate(LID_INSET):
        y += 1
        rect(im, inset, y, 23 - inset, y, 'N')
    for sx in (4, 17):
        for y in range(1, 9):
            if im[y][sx]: rect(im, sx, y, sx + 2, y, 'P'); im[y][sx + 2] = 'p'
    rect(im, 3, 6, 20, 6, 'n')
    rect(im, 6, 2, 8, 2, 'w'); im[3][6] = 'w'                     # a glint on the lid
    chest_base(im)
    rect(im, 10, 8, 13, 13, 'y'); rect(im, 13, 9, 13, 13, 'o'); rect(im, 10, 13, 13, 13, 'o')   # the lock
    im[10][11] = 'k'; im[10][12] = 'k'; im[11][11] = 'k'
    return outline(im)

def chest_open():
    im = blank(24, 20)
    for y in range(0, 6):                                        # the lid thrown back: its inside, seen low
        inset = [6, 4, 3, 3, 2, 2][y]
        rect(im, inset, y, 23 - inset, y, 'n')
    rect(im, 4, 1, 19, 1, 'N')
    rect(im, 1, 6, 22, 8, 'y')                                   # the gold heaped inside
    for x, y in ((4, 6), (9, 7), (15, 6), (19, 7)): im[y][x] = 'w'
    for x, c in ((6, 'R'), (12, 'B'), (17, 'R')): im[7][x] = c; im[7][x + 1] = c
    chest_base(im)
    rect(im, 10, 10, 13, 13, 'y'); rect(im, 13, 10, 13, 13, 'o'); rect(im, 10, 13, 13, 13, 'o')
    im[11][11] = 'k'; im[11][12] = 'k'
    return outline(im)

def main():
    save('arena_safe', safe_closed())
    save('arena_safe_dial', dial())
    save('arena_safe_open', safe_open())
    save('arena_safe_door', safe_door())
    save('arena_chest', chest_closed())
    save('arena_chest_open', chest_open())
    print('wrote the safe and the chest')

main()
