# Generates the arena's tiles and big props from data/palette.lua colours only:
#   arena_floor_1..10 (32x32 flagstones, some cracked, one with an ember crack),
#   arena_rock_edge / arena_rock_corner (the wall band; drawn rotated for each side),
#   arena_lava (32x32, seamless), arena_ruin (96x96 broken roulette table), arena_pillar.
# Usage: python3 tools/gen_arena_art.py [preview.png]
import math, os, random, re, sys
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

# ---------- floor ----------
LAYOUTS = {
    'A': [(0, 0, 16, 16), (16, 0, 16, 16), (0, 16, 16, 16), (16, 16, 16, 16)],
    'B': [(0, 0, 32, 16), (0, 16, 16, 16), (16, 16, 16, 16)],
    'C': [(0, 0, 16, 32), (16, 0, 16, 16), (16, 16, 16, 16)],
    'D': [(0, 0, 32, 32)],
    'E': [(0, 0, 20, 12), (20, 0, 12, 12), (0, 12, 12, 20), (12, 12, 20, 20)],
    'F': [(0, 0, 12, 32), (12, 0, 20, 20), (12, 20, 20, 12)],
}

def crack(im, rnd, color='k', side='d', length=14):
    x, y = rnd.randrange(4, 28), rnd.randrange(4, 28)
    dx, dy = rnd.choice([(1, 0), (0, 1), (1, 1), (-1, 1)])
    for _ in range(length):
        if 0 <= x < 32 and 0 <= y < 32:
            im[y][x] = color
            if side and 0 <= x + 1 < 32 and im[y][x + 1] not in ('k', color): im[y][x + 1] = side
        if rnd.random() < 0.45: dx, dy = rnd.choice([(1, 0), (0, 1), (1, 1), (-1, 1), (1, -1)])
        x, y = x + dx, y + dy

def floor_tile(seed, layout, cracks=0, ember=False):
    rnd = random.Random(seed)
    im = blank(32, 32, 's')
    for (x, y, w, h) in LAYOUTS[layout]:
        tone = rnd.choice(['s', 's', 's', 's', 's', 'c'])
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                r = rnd.random()
                im[yy][xx] = 'd' if r < 0.09 else ('p' if r < 0.11 else tone)
        for xx in range(x + 1, x + w - 2):
            if rnd.random() < 0.45: im[y][xx] = 'p'
        for yy in range(y + 1, y + h - 2):
            if rnd.random() < 0.3: im[yy][x] = 'p'
        for xx in range(x, x + w - 1): im[y + h - 2][xx] = 'd'
        for yy in range(y, y + h - 1): im[yy][x + w - 2] = 'd'
        for xx in range(x, x + w): im[y + h - 1][xx] = 'k'
        for yy in range(y, y + h): im[yy][x + w - 1] = 'k'
        im[y][x] = 'd'  # chipped corner
    for _ in range(cracks): crack(im, rnd)
    if ember:
        crack(im, rnd, 'r', None, 16)
        for yy in range(32):
            for xx in range(32):
                if im[yy][xx] == 'r' and rnd.random() < 0.3: im[yy][xx] = 'o'
    return im

# ---------- rock band ----------
def periodic(x, seed, amp, base, period=32):
    rnd = random.Random(seed)
    v = base
    ks = (1, 2, 3, 5) if period == 32 else (3, 5, 8, 13, 21)
    for i, k in enumerate(ks):
        v += amp / (i + 1) * math.sin(2 * math.pi * k * x / period + rnd.random() * 6.28)
    return v

def boulders(seed, n, wrap, length=32):
    rnd = random.Random(seed)
    return [(rnd.uniform(0, length), rnd.uniform(3, 29), rnd.uniform(4.5, 10)) for _ in range(n)]

ROCK_LEVELS = ['k', 'd', 's', 'p', 'g']

def rock_pixel(x, y, bs, wrap, length=32):
    best = None
    for (bx, by, r) in bs:
        dx = x + 0.5 - bx
        if wrap: dx = (dx + length / 2) % length - length / 2
        dy = y + 0.5 - by
        d = math.hypot(dx, dy)
        h = r - d
        if h > 0 and (best is None or h > best[0]): best = (h, dx / r, dy / r)
    if best is None or best[0] < 0.8: return 'k'
    h, nx, ny = best
    lit = 0.55 - 0.45 * ny - 0.2 * nx  # light from the lava above
    lit -= 0.25 if h < 1.8 else 0
    i = max(0, min(4, int(lit * 4.2)))
    return ROCK_LEVELS[i]

ROCK_LEN = 160  # the edge strip repeats every 160 px (2400 and 1600 are both multiples)

def rock_edge():
    """Floor below (y=31), lava above (y=0). Tiles seamlessly along x."""
    L = ROCK_LEN
    im = blank(L, 32)
    bs = boulders(7, 52, True, L)
    rnd = random.Random(8)
    for x in range(L):
        top = int(round(periodic(x, 1, 1.6, 3.5, L)))
        bot = int(round(periodic(x, 2, 1.4, 28.5, L)))
        for y in range(max(0, top), min(32, bot + 1)):
            c = rock_pixel(x, y, bs, True, L)
            if y - top < 2: c = 'r' if (y == top and c != 'k') or rnd.random() < 0.3 else ('o' if c in ('p', 'g') else c)
            if y == bot: c = 'k'
            im[y][x] = c
    return im

def rock_corner():
    """Lava on the top and the left; the floor touches the bottom-right corner."""
    im = blank(32, 32)
    bs = boulders(17, 12, False)
    for y in range(32):
        for x in range(32):
            top = periodic(x, 3, 2.0, 4.0)
            left = periodic(y, 4, 2.0, 4.0)
            if y < top or x < left: continue
            c = rock_pixel(x, y, bs, False)
            if y - top < 1.5 or x - left < 1.5: c = 'r' if c != 'k' else 'k'
            im[y][x] = c
    return im

# ---------- lava ----------
def value_noise(seed, cells, size):
    rnd = random.Random(seed)
    g = [[rnd.random() for _ in range(cells)] for _ in range(cells)]
    def at(x, y):
        fx, fy = x / size * cells, y / size * cells
        x0, y0 = int(math.floor(fx)), int(math.floor(fy))
        tx, ty = fx - x0, fy - y0
        tx, ty = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)
        a = g[y0 % cells][x0 % cells]; b = g[y0 % cells][(x0 + 1) % cells]
        c = g[(y0 + 1) % cells][x0 % cells]; d = g[(y0 + 1) % cells][(x0 + 1) % cells]
        return (a + (b - a) * tx) * (1 - ty) + (c + (d - c) * tx) * ty
    return at

def lava():
    S = 128
    im = blank(S, S)
    n1, n2, w = value_noise(51, 6, S), value_noise(52, 13, S), value_noise(53, 5, S)
    for y in range(S):
        for x in range(S):
            wx = (w(x, y) - 0.5) * 18
            v = 0.7 * n1(x + wx, y) + 0.3 * n2(x, y + wx)
            v = (v - 0.5) * 3.2
            if v < -0.8: c = 'k' if v < -1.05 else 'd'
            elif v < -0.15: c = 'r'
            elif v < 0.35: c = 'R'
            elif v < 0.7: c = 'o'
            else: c = 'y'
            im[y][x] = c
    return im

# ---------- the ruined roulette table ----------
def ruin():
    S, cx, cy = 96, 47.5, 47.5
    im = blank(S, S)
    rnd = random.Random(31)
    gone = lambda a: 3.55 < a < 4.25  # the smashed wedge of the rim
    for y in range(S):
        for x in range(S):
            dx, dy = x + 0.5 - cx, y + 0.5 - cy
            r = math.hypot(dx, dy)
            a = math.atan2(dy, dx) % (2 * math.pi)
            if r > 46: continue
            if r > 30 and gone(a + rnd.uniform(-0.05, 0.05) * (r - 30) / 8): continue
            if r > 45: c = 'k'
            elif r > 40:  # wooden rim, lit from the top-left
                c = 'N' if (dx + dy) < -20 and rnd.random() < 0.8 else 'n'
                if r > 44.2: c = 'n'
                if r < 41: c = 'k'
            elif r > 31:  # pockets
                seg = int(a / (2 * math.pi) * 18)
                frac = (a / (2 * math.pi) * 18) % 1
                c = 'v' if seg == 0 else ('r' if seg % 2 else 'k')
                if frac < 0.09: c = 'y'
                if r > 38.8: c = 'd' if c != 'y' else 'o'
            elif r > 29.5: c = 'y'
            elif r > 9:  # the cone with spokes
                spoke = (a / (2 * math.pi) * 8) % 1
                c = 'N' if dy < 0 else 'n'
                if spoke < 0.08: c = 'o' if r < 20 else 'n'
            elif r > 3: c = 'y' if dx + dy < 0 else 'o'
            else: c = 'w'
            if c not in ('k', 'y', 'w') and rnd.random() < 0.08: c = 'd'  # soot
            im[y][x] = c
    # radial cracks
    for start in (0.4, 2.2, 5.3):
        a, r = start, 10.0
        while r < 45:
            x, y = int(cx + math.cos(a) * r), int(cy + math.sin(a) * r)
            if im[y][x]: im[y][x] = 'k'
            a += rnd.uniform(-0.06, 0.06); r += 0.7
    # rubble from the missing wedge
    for _ in range(26):
        a, r = rnd.uniform(3.5, 4.3), rnd.uniform(33, 47)
        x, y = int(cx + math.cos(a) * r), int(cy + math.sin(a) * r)
        if 0 <= x < S - 1 and 0 <= y < S - 1 and not im[y][x]:
            col = rnd.choice(['n', 'N', 'r', 'k', 'y'])
            im[y][x] = col
            if rnd.random() < 0.5: im[y][x + 1] = 'k'
    return im

# ---------- broken pillar (3/4 view) ----------
def pillar():
    W, H = 24, 44
    im = blank(W, H)
    rnd = random.Random(41)
    shaft = ['k', 'G', 'G', 'G', 'g', 'G', 'g', 'g', 'g', 'p', 'g', 'p', 'p', 'p', 'd', 'k']  # 16 wide, lit from the left
    top = [int(round(periodic(x * 2, 9, 3.0, 9))) for x in range(16)]
    for x in range(16):
        for y in range(top[x], 36):
            c = shaft[x]
            if x in (4, 8, 12) and c != 'k': c = 'p' if c in ('g', 'G') else 'd'  # flutes
            if y == top[x]: c = 'G' if x < 9 else 'g'
            elif y == top[x] + 1 and 0 < x < 15: c = 'd'
            if 0 < x < 15 and y > top[x] + 1 and rnd.random() < 0.05: c = 'p'
            im[y][x + 4] = c
    for y in range(36, 44):  # plinth
        for x in range(W):
            if y == 36: c = 'G' if 1 < x < 22 else 'k'
            elif y == 43 or x in (0, 23): c = 'k'
            elif y < 39: c = 'g' if x < 16 else 'p'
            else: c = 'p' if x < 16 else 'd'
            im[y][x] = c
    for x in range(1, 23): im[37][x] = 'k' if x in (1, 22) else im[37][x]
    for _ in range(6):  # chips off the plinth
        x = rnd.randrange(1, 23); im[36][x] = 'k' if rnd.random() < 0.5 else 'g'
    return im


# ---------- props (pixel maps, plus a few drawn shapes) ----------
def from_rows(rows):
    w = len(rows[0])
    for i, r in enumerate(rows): assert len(r) == w, (i, r, len(r), w)
    return [[None if c == '.' else c for c in r] for r in rows]

CANDELABRA = [
    "......o......",
    ".o...oyo...o.",
    ".y...oyo...y.",
    ".w....w....w.",
    ".w....w....w.",
    ".G....w....G.",
    "yyy...w...yyy",
    ".oy..yyy..yo.",
    "..oyyyoyyyo..",
    "......y......",
    ".....yoy.....",
    "......y......",
    "......o......",
    "......y......",
    "......o......",
    ".....yoy.....",
    "......y......",
    "......o......",
    "....yyoyy....",
    "...yoooooy...",
    "..kkkkkkkkk..",
]
BONES = [
    "ww.......ww.",
    "wGwwwwwwwGw.",
    ".wGGGGGGGwG.",
    "..........w.",
    "..w....ww...",
    ".wGwwwwGww..",
    "..G....w....",
]
SKULL = [
    "..wwww..",
    ".wwwwww.",
    "wwwwwwwG",
    "wkkwwkkG",
    "wkkwwkkG",
    ".wwkkwG.",
    "..wGwG..",
    "..G.G...",
]
CHIPS_SPILL = [
    "....kkk.....",
    "...kRwRk....",
    "...kRRRk.kk.",
    "kkk.kkk.kyyk",
    "kGwk...kywyk",
    "kGGk....kkk.",
    ".kk.kkk.....",
    "....kbBk....",
    "....kkk.....",
]
POTION = [
    "...kkk...",
    "...kNk...",
    "...kGk...",
    "..kGwGk..",
    ".kRRRRRk.",
    "kRwRRRRrk",
    "kRwRRRRrk",
    "kRRRRRrrk",
    "kRRRRrrrk",
    ".krrrrrk.",
    "..kkkkk..",
]
MAGNET = [
    "..kkkkkkk...",
    ".kRRRRRRRk..",
    "kRRwkkkkRRk.",
    "kRRk....kRk.",
    "kRRk....kRk.",
    "kRRk....kRk.",
    "kRRk....kRk.",
    "kGGk....kGk.",
    "kwGk....kwk.",
    "kkkk....kkk.",
]
SWORD = [
    "..........kk",
    ".........kwk",
    "........kwGk",
    ".......kwGk.",
    "......kwGk..",
    ".....kwGk...",
    "..k.kwGk....",
    "..kkwGk.....",
    "...kyk......",
    "..kykkk.....",
    ".kyk........",
    "kyk.........",
    "kk..........",
]
BOLT = [
    "......kkkk",
    ".....kyyk.",
    "....kyyk..",
    "...kyyk...",
    "..kyyykkk.",
    ".kyyyyyyk.",
    ".kkkkyyk..",
    "....kyk...",
    "...kyk....",
    "..kok.....",
    "..kk......",
]

def crate():
    im = blank(16, 16, 'n')
    for i in range(16):
        for j in range(16):
            if i in (0, 15) or j in (0, 15): im[i][j] = 'k'
            elif i in (1, 2, 13, 14) or j in (1, 2, 13, 14): im[i][j] = 'N'
            elif i in (6, 10): im[i][j] = 'k'
    for x in range(3, 13):  # diagonal brace
        y = 15 - x
        im[y][x] = 'N'; im[y - 1][x] = 'N'
        if y + 1 < 13: im[y + 1][x] = 'k'
    for x in range(1, 15): im[1][x] = 'o'; im[14][x] = 'n'
    for (x, y) in ((2, 2), (13, 2), (2, 13), (13, 13)): im[y][x] = 'y'
    return im

def outline(im):
    h, w = len(im), len(im[0])
    out = [row[:] for row in im]
    for y in range(h):
        for x in range(w):
            if im[y][x] is None and any(0 <= y + dy < h and 0 <= x + dx < w and im[y + dy][x + dx] not in (None, 'k')
                                        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                out[y][x] = 'k'
    return out

def urn():
    widths = [4, 6, 4, 4, 6, 8, 10, 10, 10, 10, 9, 8, 6, 4, 6]  # rim, neck, belly, foot
    W = 12
    im = blank(W, len(widths) + 2)
    for y, w in enumerate(widths):
        x0 = (W - w) // 2
        for i in range(w):
            f = i / max(1, w - 1)
            c = 'o' if f < 0.25 else ('N' if f < 0.7 else 'n')
            if y in (6, 9): c = 'y' if i % 2 == 0 else 'k'  # painted bands
            im[y + 1][x0 + i] = c
    return outline(im)

def coffin():
    widths = [6, 8, 10, 12, 12, 12, 12, 11, 11, 10, 10, 9, 9, 8, 8, 8, 7, 7, 6, 6, 6]
    W = 14
    im = blank(W, len(widths) + 2)
    for y, w in enumerate(widths):
        x0 = (W - w) // 2
        for i in range(w):
            edge = i in (0, w - 1) or y in (0, len(widths) - 1)
            im[y + 1][x0 + i] = 'N' if edge else ('n' if (i + y) % 7 else 'd')
    for y in range(4, 13): im[y][7] = 'G'  # the cross on the lid
    for x in range(5, 10): im[6][x] = 'G'
    im[5][7] = 'w'
    return outline(im)

def cursed_slot():
    rows = [
        "....pppppppppppp....",
        "...pVpVpVpVpVpVpVp..",
        "...pppppppppppppppp.",
        "...pddddddddddddddp.",
        "...pdkkkkkkkkkkkkdp.",
        "...pdkwwkwwwkwwwkdpk",
        "...pdkwVkwkwkwVwkdpk",
        "...pdkwwkwwwkwwwkdpV",
        "...pdkkkkkkkkkkkkdpk",
        "...pddddddddddddddpk",
        "...pddvvvvvvvvvvddpk",
        "...pddddddddddddddpk",
        "...prrrrrrrrrrrrrrpk",
        "...prddddddddddddrp.",
        "...prdkkkkkkkkkkdrp.",
        "...prdkVVVVVVVVkdrp.",
        "...prdkkkkkkkkkkdrp.",
        "...prddddddddddddrp.",
        "...prrrrrrrrrrrrrrp.",
        "...pppppppppppppppp.",
        "....kkkkkkkkkkkkkk..",
        "....kp..........pk..",
        "....kk..........kk..",
    ]
    return from_rows(rows)

VAULT = [
    "...kkkkkkkkkkkkkkkk...",
    "..kNNNNNNNNNNNNNNNNk..",
    ".kNoNNNNNNNNNNNNNNNnk.",
    ".kGGGGGGGGGGGGGGGGGgk.",
    ".kNnnnnnnnnnnnnnnnnnk.",
    ".kNnnnnnnnnnnnnnnnnnk.",
    ".kGGGGGGGkyykGGGGGGgk.",
    ".kkkkkkkkkyykkkkkkkkk.",
    ".kGgggggkyooykgggggpk.",
    ".kNnnnnnkyyyykknnnnnk.",
    ".kNnnnnnnkkkknnnnnnnk.",
    ".kNnnnnnnnnnnnnnnnnnk.",
    ".kGGGGGGGGGGGGGGGGGgk.",
    ".kNnnnnnnnnnnnnnnnnnk.",
    ".kNnnnnnnnnnnnnnnnnnk.",
    ".kgggggggggggggggggpk.",
    "..kkkkkkkkkkkkkkkkkk..",
]

CANDLE_LIT = [
    "..o..",
    ".oyo.",
    ".oyo.",
    "..w..",
    ".kwk.",
    ".kwk.",
    ".kGk.",
    "kPPPk",
    ".kkk.",
]
CANDLE_OUT = [
    ".....",
    "..g..",
    "..k..",
    "..k..",
    ".kwk.",
    ".kGk.",
    ".kGk.",
    "kpppk",
    ".kkk.",
]
CHEST = [
    "...kkkkkkkkkkkk...",
    "..kNNNNNNNNNNNNk..",
    ".kNoNNNNNNNNNNNnk.",
    ".kPPPPPPPPPPPPPPk.",
    ".kNnnnnnnnnnnnnnk.",
    ".kPPPPPPkyykPPPPk.",
    ".kkkkkkkkyykkkkkk.",
    ".kNnnnnkyooykNnnk.",
    ".kNnnnnkyyyykNnnk.",
    ".kNnnnnnkkkknNnnk.",
    ".kPPPPPPPPPPPPPPk.",
    ".kNnnnnnnnnnnnnnk.",
    ".kppppppppppppppk.",
    "..kkkkkkkkkkkkkk..",
]

def main():
    os.makedirs(OUT, exist_ok=True)
    plan = [('A', 0, False), ('B', 0, False), ('C', 0, False), ('E', 0, False), ('F', 0, False),
            ('A', 1, False), ('D', 1, False), ('B', 2, False), ('E', 1, False), ('F', 0, True)]
    tiles = {}
    for i, (lay, cr, em) in enumerate(plan, 1):
        tiles['arena_floor_%d' % i] = floor_tile(100 + i, lay, cr, em)
    tiles['arena_rock_edge'] = rock_edge()
    tiles['arena_rock_corner'] = rock_corner()
    tiles['arena_lava'] = lava()  # 128x128
    tiles['arena_ruin'] = ruin()
    tiles['arena_pillar'] = pillar()
    tiles['arena_candelabra'] = from_rows(CANDELABRA)
    tiles['arena_bones'] = from_rows(BONES)
    tiles['arena_skull'] = from_rows(SKULL)
    tiles['arena_chips_spill'] = from_rows(CHIPS_SPILL)
    tiles['arena_crate'] = crate()
    tiles['arena_urn'] = urn()
    tiles['arena_coffin'] = coffin()
    tiles['arena_cursed_slot'] = cursed_slot()
    tiles['arena_vault'] = from_rows(VAULT)
    tiles['arena_candle_lit'] = from_rows(CANDLE_LIT)
    tiles['arena_candle_out'] = from_rows(CANDLE_OUT)
    tiles['arena_chest'] = from_rows(CHEST)
    tiles['pickup_potion'] = from_rows(POTION)
    tiles['pickup_vacuum'] = from_rows(MAGNET)
    tiles['pickup_power_damage'] = from_rows(SWORD)
    tiles['pickup_power_speed'] = from_rows(BOLT)
    for name, im in tiles.items(): save(name, im)
    if len(sys.argv) > 1:  # contact sheet at 4x
        Z, pad = 4, 4
        items = list(tiles.values())
        Wt = sum(len(i[0]) for i in items) + pad * len(items)
        Ht = max(len(i) for i in items)
        sheet = blank(Wt * Z, Ht * Z, 'g')
        ox = 0
        for im in items:
            for y, row in enumerate(im):
                for x, c in enumerate(row):
                    for yy in range(Z):
                        for xx in range(Z): sheet[y * Z + yy][(ox + x) * Z + xx] = c or 'w'
            ox += len(im[0]) + pad
        write_png(sys.argv[1], rgba(sheet))
    print('wrote', len(tiles), 'images')

main()
