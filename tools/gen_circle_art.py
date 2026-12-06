# Generates the deeper circles' arena art from data/palette.lua colours only (step 9):
#   The Velvet Room: velvet_floor_1..4 (32x32 carpet, dark-rose seams and gold studs), velvet_wall (160x32 tufted
#   velvet over a gilt rail), velvet_corner (32x32), velvet_beyond (128x128, near-black past the wall).
#   The Buffet: buffet_floor_1..4 (32x32 greasy checks, some stained), buffet_wall (160x32 grimy kitchen tile over a
#   counter edge), buffet_corner (32x32), buffet_beyond (128x128).
# Walls: the bottom of the strip faces the floor (src/run/arena_view.lua rotates it for each side). Corners: the floor
# is below and to the right. The Pit keeps the arena art from tools/gen_arena_art.py.
# Usage: python3 tools/gen_circle_art.py
import math, os, random, re, sys
sys.path.insert(0, os.path.dirname(__file__))
from pngio import write_png

ROOT = os.path.join(os.path.dirname(__file__), '..')
OUT = os.path.join(ROOT, 'assets', 'sprites')
PAL = {}
for ch, hx in re.findall(r'(\w) = hex\("([0-9a-f]{6})"\)', open(os.path.join(ROOT, 'data', 'palette.lua')).read()):
    PAL[ch] = tuple(int(hx[i:i + 2], 16) for i in (0, 2, 4)) + (255,)

def blank(w, h, fill=None): return [[fill] * w for _ in range(h)]
def save(name, im): write_png(os.path.join(OUT, name + '.png'), [[PAL[c] if c else (0, 0, 0, 0) for c in row] for row in im])

def wall_strip(face, rail):
    """160x32: face(x, y) above the rail; rail: colours for the bottom rows, top to bottom."""
    im = blank(160, 32)
    top = 32 - len(rail)
    for x in range(160):
        for y in range(top): im[y][x] = face(x, y)
        for i, c in enumerate(rail): im[top + i][x] = c
    return im

def wall_corner(face, rail, post):
    """32x32: the face fills it; the rail runs along the bottom and the right and meets at a post."""
    im = blank(32, 32)
    for y in range(32):
        for x in range(32): im[y][x] = face(x, y)
    top = 32 - len(rail)
    for i in range(32):
        for k, c in enumerate(rail):
            j = top + k
            if i <= j: im[j][i] = c; im[i][j] = c
    for y in range(top - 3, 30):
        for x in range(top - 3, 30): im[y][x] = post(x, y)
    return im

def beyond(seed, fleck):
    """128x128 near-black past the wall, faintly mottled so it isn't a flat hole."""
    rnd = random.Random(seed)
    im = blank(128, 128, 'k')
    waves = [(rnd.uniform(0, 6.28), rnd.choice([1, 2, 3]), rnd.choice([1, 2])) for _ in range(5)]
    for y in range(128):
        for x in range(128):
            h = sum(math.sin(2 * math.pi * (a * x + b * y) / 128 + ph) for ph, a, b in waves) / 5
            if h + (rnd.random() - 0.5) * 0.25 > 0.8: im[y][x] = fleck
    return im

# ---------- the Velvet Room ----------
def velvet_floor(seed, wear):
    rnd = random.Random(seed)
    im = blank(32, 32, 'c')
    for y in range(32):
        for x in range(32):
            r = rnd.random()
            im[y][x] = 'C' if r < 0.12 else ('d' if r < 0.22 else 'c')   # the pile
    for y in range(32):
        for x in range(32):
            u, v = (x + y) % 32, (x - y) % 32
            if u == 0 or v == 0: im[y][x] = 'd' if rnd.random() < wear else 'C'   # dark-rose seams, 32 px diamonds
            if u == 0 and v == 0: im[y][x] = 'o'
            elif u == 16 and v == 16: im[y][x] = 'r'
    for (x, y) in [(0, 0), (16, 16)]:                                    # gold studs where the seams cross
        for dx, dy in [(1, 0), (-1, 0), (0, 1), (0, -1)]:
            im[(y + dy) % 32][(x + dx) % 32] = 'y' if (dx + dy) > 0 else 'o'
    return im

def tuft(x, y):
    """Quilted padding at (x, y): diamonds 32 wide, 25 tall. Returns (puff 0 at a seam .. 1 mid-diamond, button)."""
    u, v = (x / 16 + y / 12.5) % 2, (x / 16 - y / 12.5) % 2
    du, dv = min(u, 2 - u), min(v, 2 - v)
    return min(du, dv), (du < 0.09 and dv < 0.09)

def velvet_face(x, y):
    puff, button = tuft(x, y + 3)
    lit = tuft(x - 2, y + 4)[0] - puff                                   # light from above left
    if y == 0: return 'k'
    if button: return 'y' if (x + y) % 2 else 'o'
    if puff < 0.08: return 'k'                                           # deep seams
    if puff < 0.22: return 'd'
    if lit < -0.04: return 'R' if puff > 0.5 else 'r'                    # the lit slope of a puff
    return 'c' if puff < 0.5 else 'C'

VELVET_RAIL = ['n', 'y', 'y', 'o', 'N', 'n', 'k']                       # the gilt rail at the floor
def velvet_post(x, y): return 'y' if (x + y) % 3 else 'o'

# ---------- the Buffet ----------
def buffet_floor(seed, stains):
    rnd = random.Random(seed)
    im = blank(32, 32)
    for y in range(32):
        for x in range(32):
            light = ((x // 16) + (y // 16)) % 2 == 0
            r = rnd.random()
            if light: im[y][x] = 'g' if r < 0.07 else ('d' if r < 0.2 else 's')   # once-white squares, grimed nearly dark
            else: im[y][x] = 'd' if r < 0.1 else 'k'
            if x % 16 == 15 or y % 16 == 15: im[y][x] = 'k'                       # worn edges between squares
    for _ in range(stains):                                              # grease and gravy
        cx, cy, rad = rnd.randrange(32), rnd.randrange(32), rnd.uniform(2, 5)
        col = rnd.choice(['n', 'n', 'N'])                                # grease, gravy (never bright: no false pickups)
        for y in range(32):
            for x in range(32):
                dx, dy = min(abs(x - cx), 32 - abs(x - cx)), min(abs(y - cy), 32 - abs(y - cy))
                if dx * dx + dy * dy < rad * rad * rnd.uniform(0.6, 1.1): im[y][x] = col
    return im

STREAKS = random.Random(31)
STREAK_X = {x: STREAKS.randrange(6, 20) for x in range(0, 160, 1) if STREAKS.random() < 0.06}

def buffet_face(x, y):
    if y == 0: return 'k'
    gx, gy = x % 8, (y + 2) % 8
    if gx == 7 or gy == 7: tile = 'd'                                    # grout
    elif gx == 0 or gy == 0: tile = 'G'                                  # each tile's lit edge
    else: tile = 'g'
    if x in STREAK_X and y < STREAK_X[x]: tile = 'n' if y % 3 else 'N'   # grime running down
    return tile

BUFFET_RAIL = ['k', 'G', 'g', 'N', 'N', 'n', 'n', 'k']                  # a steel lip over a wooden counter
def buffet_post(x, y): return 'G' if (x + y) % 4 else 'g'

def main():
    for i, (seed, wear) in enumerate([(1, 0.08), (2, 0.18), (3, 0.3), (4, 0.12)]):
        save('velvet_floor_%d' % (i + 1), velvet_floor(seed, wear))
    save('velvet_wall', wall_strip(velvet_face, VELVET_RAIL))
    save('velvet_corner', wall_corner(velvet_face, VELVET_RAIL, velvet_post))
    save('velvet_beyond', beyond(9, 'd'))
    for i, (seed, stains) in enumerate([(11, 0), (12, 1), (13, 2), (14, 0)]):
        save('buffet_floor_%d' % (i + 1), buffet_floor(seed, stains))
    save('buffet_wall', wall_strip(buffet_face, BUFFET_RAIL))
    save('buffet_corner', wall_corner(buffet_face, BUFFET_RAIL, buffet_post))
    save('buffet_beyond', beyond(19, 'd'))
    print('wrote 16 circle tiles')

main()
