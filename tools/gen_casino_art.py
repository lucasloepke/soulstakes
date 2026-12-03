# Generates the casino floor's art from data/palette.lua colours only:
#   casino_carpet (32x32, seamless), casino_wallpaper (32x32, seamless), casino_wainscot (32x24, repeats
#   sideways), casino_frame (the High Rollers window: gilt frame and velvet curtains, open middle),
#   casino_plinko, casino_slots, casino_blackjack, casino_sconce, casino_post (velvet rope post),
#   devil_eyes (a glow for devil_face's hollow eye sockets, drawn over it pixel for pixel).
# Usage: python3 tools/gen_casino_art.py [preview.png]
import math, os, random, re, sys
sys.path.insert(0, os.path.dirname(__file__))
from pngio import write_png, read_png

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

def hline(im, x0, x1, y, c):
    for x in range(x0, x1 + 1): put(im, x, y, c)

def vline(im, x, y0, y1, c):
    for y in range(y0, y1 + 1): put(im, x, y, c)

def stamp(im, rows, x, y, wrap=False):
    for yy, row in enumerate(rows):
        for xx, c in enumerate(row):
            if c != '.':
                if wrap: im[(y + yy) % H(im)][(x + xx) % W(im)] = c
                else: put(im, x + xx, y + yy, c)

def outline(im, c='k'):
    h, w = H(im), W(im)
    out = [row[:] for row in im]
    for y in range(h):
        for x in range(w):
            if im[y][x] is None and any(0 <= y + dy < h and 0 <= x + dx < w and im[y + dy][x + dx] not in (None, c)
                                        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                out[y][x] = c
    return out

def pad(im, n=1):
    w, h = W(im), H(im)
    out = blank(w + 2 * n, h + 2 * n)
    for y in range(h):
        for x in range(w): out[y + n][x + n] = im[y][x]
    return out

# ---------- carpet: a deep red casino carpet, gold-studded lattice, a small suit in each diamond ----------
SUITS = {
    'spade':   ["..r..", ".rrr.", "rrrrr", "r.r.r", "..r.."],
    'heart':   [".r.r.", "rrrrr", "rrrrr", ".rrr.", "..r.."],
    'diamond': ["..r..", ".rrr.", "rrrrr", ".rrr.", "..r.."],
    'club':    ["..r..", ".rrr.", "r.r.r", "rrrrr", "..r.."],
}

def carpet():
    rnd = random.Random(7)
    im = blank(32, 32, 'c')
    for y in range(32):
        for x in range(32):
            if rnd.random() < 0.06: im[y][x] = 'd'
            if (x + y) % 32 == 0 or (x - y) % 32 == 0: im[y][x] = 'd'
    for (x, y) in ((0, 0), (16, 16)):
        for dx, dy in ((1, 0), (0, 1), (-1, 0), (0, -1)):
            im[(y + dy) % 32][(x + dx) % 32] = 'd'
        im[y][x] = 'o'
    # one suit in each diamond, dark into the pile rather than printed on top
    stamp(im, [r.replace('r', 'd') for r in SUITS['spade']], 14, 2, wrap=True)
    stamp(im, [r.replace('r', 'd') for r in SUITS['heart']], 14, 25, wrap=True)
    stamp(im, [r.replace('r', 'C') for r in SUITS['diamond']], -2, 14, wrap=True)
    return im

# ---------- wallpaper: dark damask ----------
DAMASK = [
    "....C....",
    "...CrC...",
    "..C.r.C..",
    ".C..r..C.",
    "C..CrC..C",
    "C.C.r.C.C",
    ".C..r..C.",
    "..CCrCC..",
    "....r....",
    "...CrC...",
    "..C...C..",
]

def wallpaper():
    im = blank(32, 32, 'd')
    for y in range(32):
        for x in range(32):
            if x % 16 == 15: im[y][x] = 'c'  # faint stripe
    stamp(im, DAMASK, 4, 2, wrap=True)
    stamp(im, DAMASK, 20, 18, wrap=True)
    return im

def wainscot():
    im = blank(32, 24, 'n')
    hline(im, 0, 31, 0, 'y'); hline(im, 0, 31, 1, 'o')
    hline(im, 0, 31, 2, 'N'); hline(im, 0, 31, 3, 'N'); hline(im, 0, 31, 4, 'k')
    # a raised panel between two stiles
    rect(im, 3, 7, 26, 13, 'N')
    hline(im, 3, 28, 7, 'o'); vline(im, 3, 7, 19, 'o')       # lit edges
    hline(im, 3, 28, 19, 'k'); vline(im, 28, 7, 19, 'k')     # shadowed edges
    rect(im, 6, 10, 20, 7, 'n'); hline(im, 6, 25, 10, 'k'); hline(im, 6, 25, 16, 'N')
    hline(im, 0, 31, 22, 'k'); hline(im, 0, 31, 23, 'k')
    return im

# ---------- the High Rollers window ----------
def frame(w=136, h=104):
    im = blank(w, h)
    B = 7  # gilt border
    for y in range(h):
        for x in range(w):
            d = min(x, y, w - 1 - x, h - 1 - y)
            if d < B:
                c = ['k', 'o', 'y', 'y', 'o', 'n', 'k'][d]
                if d in (2, 3) and (x + y) % 6 == 0: c = 'w'       # glints along the gilt
                if d == 4 and (x // 3 + y // 3) % 2 == 0: c = 'y'   # beading
                im[y][x] = c
    for (cx, cy) in ((3, 3), (w - 4, 3), (3, h - 4), (w - 4, h - 4)):  # corner rosettes
        for dy in range(-4, 5):
            for dx in range(-4, 5):
                r = math.hypot(dx, dy)
                if r <= 4.3: put(im, cx + dx, cy + dy, 'k' if r > 3.4 else ('w' if (dx, dy) == (-1, -1) else ('y' if r < 1.8 else 'o')))
    # velvet curtains: a scalloped valance and two drapes gathered to the sides
    top = B
    for x in range(B, w - B):
        sc = 10 + int(3 * abs(math.sin((x - B) * math.pi / 16)))
        for y in range(top, top + sc):
            fold = (x - B) % 8
            im[y][x] = 'R' if fold in (2, 3) else ('d' if fold == 7 else 'r')
        put(im, x, top + sc, 'y' if x % 2 == 0 else 'o')        # gold fringe
        put(im, x, top + sc + 1, 'o' if x % 2 == 0 else None)
    for side in (0, 1):
        for y in range(top + 8, h - B):
            k = (y - top - 8) / (h - B - top - 8)
            width = int(18 - 10 * math.sin(k * math.pi * 0.9))     # pinched by a tie-back
            for i in range(width):
                x = B + i if side == 0 else w - B - 1 - i
                fold = i % 6
                c = 'R' if fold == 1 else ('d' if fold == 5 else 'r')
                if i == width - 1: c = 'k'
                im[y][x] = c
        ty = top + 8 + int((h - B - top - 8) * 0.55)              # gold tie-back
        for i in range(10):
            x = B + i if side == 0 else w - B - 1 - i
            put(im, x, ty, 'y'); put(im, x, ty + 1, 'o')
    return im

# ---------- plinko cabinet ----------
def plinko():
    w, h = 52, 82
    im = blank(w, h)
    # arched marquee with bulbs
    for y in range(0, 14):
        for x in range(4, 48):
            if (x - 26) ** 2 / 22 ** 2 + (y - 14) ** 2 / 14 ** 2 <= 1: im[y][x] = 'r'
    for a in range(0, 181, 15):
        t = math.radians(a)
        put(im, int(26 - 19 * math.cos(t)), int(14 - 11.5 * math.sin(t)), 'y' if a % 30 == 0 else 'w')
    for y in range(5, 12):  # gold chip emblem
        for x in range(21, 32):
            r = math.hypot(x - 26, y - 8.5)
            if r <= 3.6: put(im, x, y, 'k' if r > 2.8 else ('y' if r > 1.4 else 'o'))
    # body
    rect(im, 3, 14, 46, 52, 'r')
    vline(im, 3, 14, 65, 'R'); vline(im, 4, 14, 65, 'R'); vline(im, 48, 14, 65, 'd'); vline(im, 47, 14, 65, 'd')
    hline(im, 3, 48, 14, 'y')
    # the board behind glass
    rect(im, 7, 17, 38, 34, 'p')
    for x in range(7, 45): put(im, x, 17, 'y'); put(im, x, 50, 'y')
    for y in range(17, 51): put(im, 7, y, 'y'); put(im, 44, y, 'o')
    for row in range(7):
        y = 21 + row * 4
        off = 2 if row % 2 else 0
        for x in range(11 + off, 42, 4):
            put(im, x, y, 'G')
    for (bx, by) in ((26, 27), (17, 38)):  # balls on their way down
        put(im, bx, by, 'w'); put(im, bx + 1, by, 'w'); put(im, bx, by + 1, 'G'); put(im, bx + 1, by + 1, 'w')
    for i, x in enumerate(range(9, 44, 5)):  # prize bins
        vline(im, x, 45, 49, 'y')
        if x + 1 < 44:
            rect(im, x + 1, 47, 4, 3, ['R', 'o', 'y', 'V', 'y', 'o', 'R'][i % 7])
    for y in range(18, 50, 3): put(im, 9, y, 'B')  # glass sheen
    # control shelf and lower cabinet
    rect(im, 2, 52, 48, 4, 'N'); hline(im, 2, 49, 52, 'o'); hline(im, 2, 49, 55, 'k')
    rect(im, 22, 53, 8, 2, 'R'); hline(im, 22, 29, 53, 'w')
    rect(im, 4, 57, 44, 21, 'd')
    for x in range(8, 44): put(im, x, 60, 'o'); put(im, x, 74, 'o')
    for y in range(60, 75): put(im, 8, y, 'o'); put(im, 43, y, 'o')
    rect(im, 22, 64, 8, 3, 'k'); hline(im, 22, 29, 64, 'n')  # chip slot
    for y in range(62, 73, 2): put(im, 12, y, 'r'); put(im, 39, y, 'r')
    rect(im, 5, 78, 6, 4, 'k'); rect(im, 41, 78, 6, 4, 'k'); hline(im, 5, 46, 78, 'n')
    return outline(pad(im))

# ---------- slot machine ----------
def slots():
    w, h = 50, 82
    im = blank(w, h)
    # crown marquee
    for y in range(0, 15):
        for x in range(3, 41):
            if (x - 22) ** 2 / 19 ** 2 + (y - 15) ** 2 / 15 ** 2 <= 1: im[y][x] = 'R' if y < 4 else 'r'
    for a in range(0, 181, 12):
        t = math.radians(a)
        put(im, int(22 - 16 * math.cos(t)), int(15 - 12 * math.sin(t)), 'y' if a % 24 == 0 else 'w')
    SEVEN = ["yyyyy", "....y", "...y.", "..y..", "..y..", ".y..."]
    stamp(im, SEVEN, 20, 4)
    # body
    rect(im, 2, 15, 41, 52, 'r')
    vline(im, 2, 15, 66, 'R'); vline(im, 3, 15, 66, 'R'); vline(im, 42, 15, 66, 'd'); vline(im, 41, 15, 66, 'd')
    hline(im, 2, 42, 15, 'y')
    # reel window
    rect(im, 5, 19, 35, 22, 'y')
    rect(im, 6, 20, 33, 20, 'o')
    rect(im, 7, 21, 31, 18, 'k')
    for i in range(3):
        x0 = 8 + i * 10
        for y in range(22, 38):
            shade = 'G' if y in (22, 23, 36, 37) else 'w'
            hline(im, x0, x0 + 8, y, shade)
    CHERRY = ["...v.", "..v.v", ".v..v", "RR.RR", "RR.RR"]
    SEVEN_R = ["RRRRR", "....R", "...R.", "..R..", ".R..."]
    BAR = ["kkkkk", "kwkwk", "kkkkk"]
    stamp(im, CHERRY, 10, 27); stamp(im, SEVEN_R, 20, 27); stamp(im, BAR, 30, 28)
    for x0 in (8, 18, 28):  # the symbols above and below, cut off by the reel's curve
        hline(im, x0 + 2, x0 + 6, 23, 'g'); hline(im, x0 + 2, x0 + 6, 36, 'g')
    hline(im, 7, 37, 30, 'R') if False else None
    put(im, 6, 30, 'R'); put(im, 38, 30, 'R')  # payline marks
    # buttons, coin slot, tray
    for i, c in enumerate(('y', 'o', 'R')):
        rect(im, 9 + i * 9, 44, 6, 3, c); hline(im, 9 + i * 9, 14 + i * 9, 44, 'w')
    rect(im, 34, 44, 4, 4, 'k'); vline(im, 35, 45, 46, 'g')
    rect(im, 5, 50, 35, 13, 'd'); hline(im, 5, 39, 50, 'o')
    rect(im, 9, 55, 27, 6, 'k'); hline(im, 9, 35, 55, 'n')
    for x in (12, 15, 18, 25, 28):  # coins in the tray
        put(im, x, 59, 'y'); put(im, x + 1, 59, 'o'); put(im, x, 60, 'o')
    # lower cabinet
    rect(im, 3, 66, 39, 12, 'd')
    for x in range(6, 39): put(im, x, 68, 'o'); put(im, x, 75, 'o')
    for y in range(68, 76): put(im, 6, y, 'o'); put(im, 38, y, 'o')
    rect(im, 4, 78, 6, 4, 'k'); rect(im, 35, 78, 6, 4, 'k'); hline(im, 4, 40, 78, 'n')
    # the lever
    rect(im, 43, 34, 3, 6, 'g'); vline(im, 43, 34, 39, 'G')
    for y in range(12, 35): put(im, 46, y, 'G'); put(im, 47, y, 'g')
    for dy in range(-3, 4):
        for dx in range(-3, 4):
            r = math.hypot(dx, dy)
            if r <= 3.2: put(im, 46 + dx, 9 + dy, 'w' if (dx, dy) == (-1, -1) else ('R' if r < 2.2 else 'r'))
    return outline(pad(im))

# ---------- blackjack table ----------
def card(im, x, y, pip, c):
    rect(im, x, y, 6, 8, 'w'); hline(im, x, x + 5, y + 7, 'G'); vline(im, x + 5, y, y + 7, 'G')
    stamp(im, pip, x + 1, y + 2)

def blackjack():
    w, h = 132, 72
    im = blank(w, h)
    cx, top, rx, ry = 66, 10, 64, 46
    def inside(x, y, shrink=0):
        return y >= top + shrink * 0.5 and ((x - cx) / (rx - shrink)) ** 2 + ((y - top) / (ry - shrink)) ** 2 <= 1
    for y in range(h):
        for x in range(w):
            if inside(x, y): im[y][x] = 'n'          # padded leather rail
            if inside(x, y, 2) and not inside(x, y, 4): im[y][x] = 'N'
            if inside(x, y, 6): im[y][x] = 'r'       # felt
    hline(im, cx - rx + 2, cx + rx - 2, top, 'k')
    # printed arcs
    for a in range(8, 173):
        t = math.radians(a)
        put(im, round(cx - 40 * math.cos(t)), round(top + 3 + 22 * math.sin(t)), 'y')
        if a % 3 == 0: put(im, round(cx - 30 * math.cos(t)), round(top + 3 + 16 * math.sin(t)), 'o')
    # player spots: cards dealt at three, a bet at the other two
    HEART = ["R.R", "RRR", ".R."]
    SPADE = [".k.", "kkk", ".k."]
    spots = []
    for a in (22, 56, 90, 124, 158):
        t = math.radians(a)
        spots.append((round(cx - 48 * math.cos(t)), round(top + 4 + 30 * math.sin(t))))
    for i, (x, y) in enumerate(spots):
        if i in (0, 2, 4):
            card(im, x - 6, y - 4, HEART if i != 2 else SPADE, 'R')
            card(im, x - 1, y - 6, SPADE if i != 2 else HEART, 'k')
        else:
            for j in range(3):
                yy = y + 1 - j * 2
                hline(im, x - 3, x + 3, yy, 'R' if i == 1 else 'b'); hline(im, x - 3, x + 3, yy + 1, 'k')
                put(im, x, yy, 'w')
    # dealer's cards, one face down
    card(im, cx - 7, top + 10, SPADE, 'k')
    rect(im, cx, top + 10, 6, 8, 'b'); rect(im, cx + 1, top + 11, 4, 6, 'B'); put(im, cx + 2, top + 13, 'b'); put(im, cx + 3, top + 14, 'b')
    # dealer's chip rack along the straight edge
    rect(im, 36, top - 6, 60, 9, 'k')
    rect(im, 37, top - 5, 58, 7, 'n')
    for i, c in enumerate(('R', 'b', 'v', 'y', 'w', 'R', 'b', 'v', 'y', 'w', 'R')):
        x = 38 + i * 5
        rect(im, x, top - 5, 4, 7, c)
        hline(im, x, x + 3, top - 5, 'w' if c != 'w' else 'G')
        for yy in range(top - 3, top + 2, 2): hline(im, x, x + 3, yy, 'd' if c in ('R', 'b', 'v') else 'o' if c == 'y' else 'G')
    # card shoe
    rect(im, 102, top - 3, 10, 8, 'k'); rect(im, 103, top - 2, 8, 6, 'R'); rect(im, 104, top - 2, 5, 4, 'w'); hline(im, 103, 110, top + 3, 'd')
    # apron under the rail and legs
    for y in range(top + 1, h):
        for x in range(w):
            if im[y][x] is None and inside(x, y - 5) and y > top + 14:
                im[y][x] = 'd' if y < h - 6 else None
    for y in range(h - 14, h):
        for x0 in (28, 101):
            for x in range(x0, x0 + 3):
                if im[y][x] in (None, 'd'): im[y][x] = 'n' if x == x0 + 1 else 'k'
    return outline(pad(im))

SCONCE = [
    "..o.....o..",
    ".oyo...oyo.",
    ".oyo...oyo.",
    "..w.....w..",
    ".kwk...kwk.",
    ".kwk...kwk.",
    ".kGk...kGk.",
    "kyyyk.kyyyk",
    ".koyyyyyok.",
    "...kyyyk...",
    "....kyk....",
    "...kyoyk...",
    "..kyoNoyk..",
    "..kyNnNyk..",
    "..kyoNoyk..",
    "...kyoyk...",
    "....kyk....",
    ".....k.....",
]

POST = [
    "..kkk..",
    ".kyyok.",
    ".kywok.",
    ".kyyok.",
    "..kok..",
    "...y...",
    "..kyk..",
    "..kyk..",
    "..kyk..",
    "..kyk..",
    "..kyk..",
    "..kyk..",
    "..kyk..",
    "..kyk..",
    "..kyk..",
    "..kyk..",
    "..kyk..",
    "..kyk..",
    ".kyyok.",
    "kyyyook",
    "kkkkkkk",
]

def from_rows(rows):
    w = len(rows[0])
    for i, r in enumerate(rows): assert len(r) == w, (i, r, len(r), w)
    return [[None if c == '.' else c for c in r] for r in rows]

# The face's eye sockets are see-through slits; these fill them, white-hot in the middle of each.
EYE_SLITS = (
    [(16, 34), (16, 35), (17, 35), (17, 36), (18, 36), (18, 37), (19, 37), (20, 37), (20, 38)],
    [(35, 34), (34, 35), (35, 35), (33, 36), (34, 36), (31, 37), (32, 37), (33, 37), (31, 38)],
)

def devil_eyes():
    w, h, px = read_png(os.path.join(OUT, 'devil_face.png'))
    im = blank(w, h)
    for slit in EYE_SLITS:
        mid = (len(slit) - 1) / 2
        for i, (x, y) in enumerate(slit):
            assert px[y][x][3] == 0, ('not a socket', x, y)
            k = abs(i - mid) / mid
            im[y][x] = 'w' if k < 0.3 else ('y' if k < 0.75 else 'o')
    return im

def main():
    os.makedirs(OUT, exist_ok=True)
    art = {
        'casino_carpet': carpet(),
        'casino_wallpaper': wallpaper(),
        'casino_wainscot': wainscot(),
        'casino_frame': frame(),
        'casino_plinko': plinko(),
        'casino_slots': slots(),
        'casino_blackjack': blackjack(),
        'casino_sconce': from_rows(SCONCE),
        'casino_post': from_rows(POST),
        'devil_eyes': devil_eyes(),
    }
    for name, im in art.items(): save(name, im)
    if len(sys.argv) > 1:  # contact sheet at 4x
        Z, gap = 4, 4
        items = list(art.values())
        Wt = sum(W(i) for i in items) + gap * len(items)
        Ht = max(H(i) for i in items)
        sheet = blank(Wt * Z, Ht * Z, 'g')
        ox = 0
        for im in items:
            for y, row in enumerate(im):
                for x, c in enumerate(row):
                    for yy in range(Z):
                        for xx in range(Z): sheet[y * Z + yy][(ox + x) * Z + xx] = c or 's'
            ox += W(im) + gap
        write_png(sys.argv[1], rgba(sheet))
    print('wrote', len(art), 'images')

main()
