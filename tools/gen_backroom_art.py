# Generates the back room's art from data/palette.lua colours only:
#   casino_door, casino_door_open (the back-room door in the casino's back wall: 36x64, shut and ajar),
#   fixer (16x28, drawn at 2x, facing left, the way he leans out of the door), fixer_portrait and
#   fixer_portrait_talk (32x32 busts for the conversation box, drawn at 2x).
# Usage: python3 tools/gen_backroom_art.py [preview.png]
import os, re, sys
sys.path.insert(0, os.path.dirname(__file__))
from pngio import write_png

ROOT = os.path.join(os.path.dirname(__file__), '..')
OUT = os.path.join(ROOT, 'assets', 'sprites')
PAL = {}
for ch, hx in re.findall(r'(\w) = hex\("([0-9a-f]{6})"\)', open(os.path.join(ROOT, 'data', 'palette.lua')).read()):
    PAL[ch] = tuple(int(hx[i:i + 2], 16) for i in (0, 2, 4)) + (255,)

def blank(w, h, fill=None): return [[fill] * w for _ in range(h)]
def rgba(im): return [[PAL[c] if c else (0, 0, 0, 0) for c in row] for row in im]
def save(name, im): write_png(os.path.join(OUT, name + '.png'), rgba(im))
def W(im): return len(im[0])
def H(im): return len(im)
def put(im, x, y, c):
    if 0 <= y < H(im) and 0 <= x < W(im): im[y][x] = c
def rect(im, x, y, w, h, c):
    for yy in range(y, y + h):
        for xx in range(x, x + w): put(im, xx, yy, c)
def from_rows(rows): return [[None if c == '.' else c for c in row] for row in rows]

def outline(im, c='k'):
    h, w = H(im), W(im)
    out = [row[:] for row in im]
    for y in range(h):
        for x in range(w):
            if im[y][x] is None and any(0 <= y + dy < h and 0 <= x + dx < w and im[y + dy][x + dx] not in (None, c)
                                        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                out[y][x] = c
    return out

def ellipse(im, cx, cy, rx, ry, c):
    for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
        for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
            if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1.0: put(im, x, y, c)

# ---------- the door: dark wood in a heavy frame, two sunk panels, a brass knob; ajar shows black ----------
def door(open_=False):
    w, h = 36, 64
    im = blank(w, h)
    rect(im, 0, 0, w, h, 'n')                 # frame
    rect(im, 1, 1, w - 2, 2, 'N')             # lintel highlight
    rect(im, 4, 5, w - 8, h - 5, 'k')         # the opening
    if not open_:
        rect(im, 5, 6, w - 10, h - 6, 'n')    # the door
        for (py, ph) in ((10, 20), (35, 24)):  # sunk panels
            rect(im, 8, py, w - 16, ph, 'd'); rect(im, 9, py + 1, w - 18, ph - 2, 'n')
            rect(im, 9, py + 1, w - 18, 1, 'N')
        put(im, w - 10, 34, 'y'); put(im, w - 9, 34, 'y'); put(im, w - 10, 35, 'o')
        rect(im, 5, 6, 1, h - 6, 'N')         # the leading edge catches the light
    else:
        rect(im, 4, 5, w - 8, h - 5, 'k')
        for y in range(8, h, 7): put(im, 10 + (y % 3), y, 'd')   # dust in the dark
        rect(im, w - 11, 6, 6, h - 6, 'n')    # the door, swung in: a narrow slab against the hinge side
        rect(im, w - 11, 6, 1, h - 6, 'N')
        put(im, w - 10, 34, 'y')
        rect(im, 5, h - 3, 18, 3, 'd')        # a strip of lamp light on the floor inside
        rect(im, 7, h - 2, 12, 2, 'o')
    rect(im, 0, h - 1, w, 1, 'k')
    return im

# ---------- the fixer, small: hunched, flat cap low over his eyes, one eye glinting, a cigarette ----------
FIXER = [
    "................",
    "......kkkkk.....",
    "....kkgggGgk....",
    "...kgggggGggk...",
    ".kkkkkkkkkkkk...",
    "...kgggggggk....",
    "...kgykggggk....",
    "...kGwGGGGGk....",
    "..kGGgGgGgGk....",
    "owwwkgGgGgk.....",
    "...kkGgGgGk.....",
    "..knnkkkkknk....",
    ".knppnpppnppk...",
    ".kpppnpppppppk..",
    "kppppnpppppppk..",
    "kppppnpppppppk..",
    "kpppypppppppppk.",
    "kppppnpppppkppk.",
    ".kpppnppppppkpk.",
    ".kpppnpppppppkk.",
    ".kpppnpppppppk..",
    ".kpppnppppppppk.",
    ".kpppnpppppppk..",
    "..kpppppppppk...",
    "..kdkk...kdk....",
    "..kdk.....kdk...",
    ".kkkk....kkkk...",
    "................",
]

# ---------- the fixer's portrait: the same face, close ----------
def portrait(talk=False):
    im = blank(32, 32)
    # coat and upturned collar
    for y in range(22, 32):
        half = 8 + (y - 22)
        for x in range(16 - half, 16 + half): put(im, x, y, 'p')
    for y in range(18, 28):
        for x in (7, 8, 9, 22, 23, 24):
            if abs(x - 16) - (y - 18) // 2 < 9: put(im, x, y, 'n')
    rect(im, 15, 23, 2, 9, 'n')                     # the lapels meet
    rect(im, 13, 20, 6, 4, 'G')                     # neck
    # face: grey and weathered, lit from his right
    ellipse(im, 16, 16, 7.2, 8.0, 'G')
    for y in range(9, 25):
        for x in range(20, 25):
            if im[y][x] == 'G' and x >= 22 - (1 if y > 18 else 0): im[y][x] = 'g'   # the shadow side
    rect(im, 10, 15, 2, 1, 'w'); rect(im, 19, 15, 2, 1, 'w')                      # cheekbones
    for y in range(19, 24):                         # stubble on the jaw
        for x in range(9, 24):
            if im[y][x] in ('G', 'w') and (x + 2 * y) % 3 == 0: im[y][x] = 'g'
    # the cap: a flat cap pulled low, its peak out over his eyes
    ellipse(im, 15, 8, 9.5, 3.6, 'g')
    rect(im, 8, 6, 14, 1, 'G')                      # a seam catching the light
    rect(im, 4, 10, 22, 2, 'k')                     # the peak, longer on his left
    rect(im, 9, 12, 15, 2, 'g')                     # its shadow across the eyes
    rect(im, 11, 13, 3, 1, 'k')                     # the eye in shadow
    put(im, 19, 13, 'y'); put(im, 20, 13, 'y'); put(im, 19, 12, 'o')  # the one that glints
    put(im, 16, 15, 'g'); put(im, 16, 16, 'g'); put(im, 17, 17, 'k')  # nose
    put(im, 10, 17, 'g'); put(im, 22, 17, 'k')                       # creases
    # mouth: a crooked grin and a gold tooth; open when talking
    if talk:
        rect(im, 13, 19, 7, 2, 'k'); put(im, 17, 19, 'y')
    else:
        rect(im, 13, 19, 6, 1, 'k'); put(im, 19, 18, 'k'); put(im, 17, 19, 'y')
    # cigarette from the corner of his mouth, ember and smoke
    for x in range(6, 13): put(im, x, 20 if not talk else 21, 'w')
    put(im, 5, 20 if not talk else 21, 'o'); put(im, 4, 20 if not talk else 21, 'R')
    for (x, y) in ((4, 17), (5, 16), (4, 14), (3, 13), (4, 11)): put(im, x, y, 'g')
    return outline(im)

def main():
    art = {
        'casino_door': door(False),
        'casino_door_open': door(True),
        'fixer': outline(from_rows(FIXER)),
        'fixer_portrait': portrait(False),
        'fixer_portrait_talk': portrait(True),
    }
    for name, im in art.items(): save(name, im)
    if len(sys.argv) > 1:  # contact sheet at 4x
        Z, gap = 4, 4
        items = list(art.values())
        Wt = sum(W(i) for i in items) + gap * len(items)
        Ht = max(H(i) for i in items)
        sheet = blank(Wt * Z, Ht * Z, 'c')
        ox = 0
        for im in items:
            for y, row in enumerate(im):
                for x, c in enumerate(row):
                    for yy in range(Z):
                        for xx in range(Z): sheet[y * Z + yy][(ox + x) * Z + xx] = c or 'c'
            ox += W(im) + gap
        write_png(sys.argv[1], rgba(sheet))
    print('wrote', len(art), 'images')

main()
