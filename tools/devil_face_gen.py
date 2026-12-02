# Procedurally draws the devil's face as a 64x64 pixel map using the game's palette chars.
import math, sys
W = H = 64
CX = 31.5
g = [['.'] * W for _ in range(H)]
eyes = [['.'] * W for _ in range(H)]
def put(x, y, c, grid=None):
    grid = grid or g
    if 0 <= x < W and 0 <= y < H: grid[y][x] = c
def get(x, y): return g[y][x] if 0 <= x < W and 0 <= y < H else '.'

def hw(y):  # head half-width profile: forehead, cheekbones, jaw, pointed chin
    pts = [(15, 9), (18, 13), (24, 15.5), (31, 17.5), (37, 16.5), (43, 14), (48, 10.5), (53, 6), (58, 2)]
    if y < pts[0][0] or y > pts[-1][0]: return None
    for (y0, w0), (y1, w1) in zip(pts, pts[1:]):
        if y0 <= y <= y1: return w0 + (w1 - w0) * (y - y0) / (y1 - y0)

# --- horns (drawn first; the head covers their roots) ---
def bez(p0, p1, p2, t): return tuple((1-t)**2*a + 2*(1-t)*t*b + t*t*c for a, b, c in zip(p0, p1, p2))
for side in (-1, 1):
    p0, p1, p2 = (9, 20), (27, 15), (25, 1)
    for i in range(600):
        t = i / 599
        u, v = bez(p0, p1, p2, t)
        r = 4.2 * (1 - t) ** 0.9 + 0.5
        for dx in range(-6, 7):
            for dy in range(-6, 7):
                d2 = dx * dx + dy * dy
                if d2 <= r * r:
                    x, y = int(round(CX + side * u + dx)), int(round(v + dy))
                    # underside (lit by the fire) is lighter; ridges every few px
                    ridge = int(t * 11) % 2 == 0 and t < 0.9
                    c = 'G' if dy > 0 else 'g'
                    if ridge and d2 > (r - 1.2) ** 2: c = 's'
                    if t > 0.8: c = 'k' if dy < 0 else 'g'
                    put(x, y, c)

# --- ears: swept-back points ---
def in_tri(px, py, a, b, c):
    def s(p, q, r): return (p[0]-r[0])*(q[1]-r[1]) - (q[0]-r[0])*(p[1]-r[1])
    d1, d2, d3 = s((px,py),a,b), s((px,py),b,c), s((px,py),c,a)
    return not ((d1 < 0 or d2 < 0 or d3 < 0) and (d1 > 0 or d2 > 0 or d3 > 0))
for y in range(H):
    for x in range(W):
        u = abs(x - CX)
        if in_tri(u, y, (15, 27), (17, 36), (27, 21)):
            put(x, y, 'd' if in_tri(u, y, (17, 29), (18, 33), (24, 24)) else 'r')

# --- head with lighting from below (dithered bands) ---
for y in range(H):
    w = hw(y)
    if w is None: continue
    for x in range(W):
        u = abs(x - CX)
        if u <= w:
            chk = (x + y) % 2 == 0
            if y < 21: c = 'd'
            elif y < 24: c = 'd' if chk else 'r'
            elif y < 40: c = 'r'
            elif y < 43: c = 'R' if chk else 'r'
            else: c = 'R'
            if u > w - 2.5 and y < 40: c = 'd'            # side shadow
            if 11 <= u <= 15.5 and 27 + (u - 11) * 0.6 <= y <= 30 + (u - 11) * 0.9: c = 'R'  # slanted cheekbone
            if 7 <= u <= 12 and 33 + (u - 7) * 0.5 <= y <= 35 + (u - 7) * 0.7: c = 'd'      # hollow below it
            put(x, y, c)

# --- brow: angry V, heavy ---
for x in range(W):
    u = abs(x - CX)
    if u <= 14.5:
        by = 21 + (14.5 - u) * 0.33
        put(x, int(by), 'R'); put(x, int(by) + 1, 'd'); put(x, int(by) + 2, 'k')
# --- eye sockets + slit eyes on their own layer ---
for x in range(W):
    u = abs(x - CX)
    if 3.5 <= u <= 12.5:
        sy = int(21 + (14.5 - u) * 0.33) + 3
        for dy in range(0, 4): put(x, sy + dy, 'k')
        if 4.5 <= u <= 11.5:
            put(x, sy + 1, 'y', eyes)
            if 6 <= u <= 10: put(x, sy + 2, 'o', eyes)
# --- nose ---
for y in range(31, 39): put(31, y, 'd'); put(32, y, 'r' if y < 36 else 'd')
for x, c in ((29, 'k'), (30, 'd'), (33, 'd'), (34, 'k')): put(x, 38, c)
# --- grin: wide, open, corners curling up; upper teeth, dark mouth, two long fangs ---
for x in range(W):
    u = abs(x - CX)
    if u <= 14.5:
        top = int(round(43.5 - (u * u) / 26))
        depth = max(0, int(round(3.2 - u * 0.2)))     # mouth is open widest in the middle
        put(x, top - 1, 'k')
        put(x, top, 'w' if u < 13.5 else 'k')            # upper teeth
        if int(u + 0.5) % 3 == 0 and u < 12: put(x, top, 'G')  # gaps between teeth
        for dy in range(1, depth + 1): put(x, top + dy, 'k')     # dark inside of the mouth
        put(x, top + depth + 1, 'k')
        if depth > 0 and u < 11: put(x, top + depth, 'w' if int(u + 0.5) % 3 == 1 else 'k')  # a few lower teeth
        if 6 <= u <= 7.6: put(x, top + 1, 'w'); put(x, top + 2, 'w'); put(x, top + 3, 'w')  # fangs
        if u > 12.5: put(x, top - 2, 'k')                 # corner creases
# brow furrow
for y in range(23, 28): put(31, y, 'k' if y % 2 else 'd'); put(32, y, 'd')
# --- goatee: pointed, below the chin ---
for y in range(50, 63):
    w = max(0.5, 4.5 - (y - 50) * 0.36)
    for x in range(W):
        if abs(x - CX) <= w: put(x, y, 'k' if (x + y) % 3 else 'd')
# --- outline ---
out = [row[:] for row in g]
for y in range(H):
    for x in range(W):
        if g[y][x] == '.' and any(get(x + dx, y + dy) not in '.k' for dx, dy in ((1,0),(-1,0),(0,1),(0,-1))):
            out[y][x] = 'k'
g = out
rows, erows = [''.join(r) for r in g], [''.join(r) for r in eyes]
mode = sys.argv[1] if len(sys.argv) > 1 else 'files'
if mode == 'files':
    open(sys.argv[2], 'w').write('\n'.join(rows) + '\n'); open(sys.argv[3], 'w').write('\n'.join(erows) + '\n')
else:
    def block(name, rs): return "  %s = { rows = {\n%s,\n  }},\n" % (name, ",\n".join('    "%s"' % r for r in rs))
    sys.stdout.write(block('devil_face', rows) + block('devil_eyes', erows))
