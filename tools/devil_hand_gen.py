# The devil's left hand (viewer's left) as in the reference photo: pointing toward the viewer and
# inward, so we see the BACK of the hand and its knuckles, not the palm. The thumb juts straight in
# toward the middle; the four fingers reach in and loosely claw down, nails toward the viewer.
# The wrist dissolves into the dark behind (left). pose 0 = loose claw, 1 = snatching tighter.
import math, sys
W, H = 64, 62

def capsule(ids, x0, y0, x1, y1, r0, r1, pid):
    steps = int(max(abs(x1 - x0), abs(y1 - y0)) * 3) + 1
    for i in range(steps + 1):
        t = i / steps
        cx, cy, r = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, r0 + (r1 - r0) * t
        for y in range(int(cy - r - 1), int(cy + r + 2)):
            for x in range(int(cx - r - 1), int(cx + r + 2)):
                if 0 <= x < W and 0 <= y < H and (x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2 <= r * r:
                    ids[y][x] = pid

def chain(ids, x, y, segs, r0, r1, pid):
    pts = [(x, y)]
    n = len(segs)
    for k, (ang, ln) in enumerate(segs):
        a = math.radians(ang)
        nx, ny = x + math.cos(a) * ln, y + math.sin(a) * ln
        capsule(ids, x, y, nx, ny, r0 + (r1 - r0) * k / n, r0 + (r1 - r0) * (k + 1) / n, pid)
        x, y = nx, ny
        pts.append((x, y))
    return x, y, math.radians(segs[-1][0])

def draw(pose):
    ids = [[0] * W for _ in range(H)]
    c = 18 * pose  # extra curl in degrees when snatching
    # wrist (behind, fading into the dark) and the back of the hand (id 1)
    capsule(ids, -2, 40, 16, 33, 6.5, 8, 1)
    for dy in range(-10, 11):
        for dx in range(-11, 12):
            if (dx / 11.5) ** 2 + (dy / 10) ** 2 <= 1:
                y, x = 31 + dy, 22 + dx
                if 0 <= x < W and 0 <= y < H: ids[y][x] = 1
    tips = []
    # thumb: juts in toward the middle, nearly straight, a little up (id 2)
    tips.append(chain(ids, 28, 22, [(-14, 11), (-4 + c * 0.3, 9)], 3.1, 2.3, 2) + (2,))
    # four fingers from the knuckle line, reaching in and loosely clawing down (ids 3..6)
    fingers = [
        (31, 26, [(-2, 11), (32 + c, 8), (74 + c, 5.5)]),   # index: in, then a sharp claw down
        (33, 31, [(6, 13), (40 + c, 9), (82 + c, 5.5)]),    # middle (longest)
        (32, 36, [(20, 10), (56 + c, 7), (98 + c, 5)]),     # ring
        (29, 40, [(36, 7), (74 + c, 6), (118 + c, 4.5)]),   # little finger, curling under
    ]
    for i, (bx, by, segs) in enumerate(fingers):
        tips.append(chain(ids, bx, by, segs, 2.8, 2.0, 3 + i) + (3 + i,))
    # claws: continue past each fingertip, hooking a little further (ids 20+)
    for n, (tx, ty, a, pid) in enumerate(tips):
        for k in range(7):
            r = 1.6 * (1 - k / 7)
            aa = a + math.radians(8) * k / 7
            px, py = tx + math.cos(aa) * (k + 1), ty + math.sin(aa) * (k + 1)
            for y in range(int(py - 2), int(py + 3)):
                for x in range(int(px - 2), int(px + 3)):
                    if 0 <= x < W and 0 <= y < H and (x + 0.5 - px) ** 2 + (y + 0.5 - py) ** 2 <= max(0.35, r * r):
                        ids[y][x] = 20 + n
    def at(x, y): return ids[y][x] if 0 <= x < W and 0 <= y < H else 0
    g = [['.'] * W for _ in range(H)]
    for y in range(H):
        for x in range(W):
            p = ids[y][x]
            if p == 0: continue
            if p >= 20: g[y][x] = 'w' if at(x, y - 1) == 0 else 'G'; continue
            if at(x, y + 1) != p and at(x, y + 1) < 20: g[y][x] = 'R'     # undersides lit by the fire
            elif at(x, y - 1) == 0 or at(x, y - 1) != p: g[y][x] = 'r'     # top surfaces
            elif p == 1: g[y][x] = 'd'                                     # back of the hand in shadow
            else: g[y][x] = 'r'
    # knuckle bumps across the back of the hand
    for (kx, ky) in ((29, 24), (30, 29), (29, 34), (26, 38)):
        for dx in (-1, 0, 1):
            if g[ky][kx + dx] in 'dr': g[ky][kx + dx] = 'R'
    out = [row[:] for row in g]
    for y in range(H):
        for x in range(W):
            p = ids[y][x]
            for dx, dy in ((1, 0), (0, 1), (-1, 0), (0, -1)):
                q = at(x + dx, y + dy)
                if p == 0 and q != 0: out[y][x] = 'k'; break
                if p != 0 and q != 0 and p != q and p < 20 and q < 20 and (dx < 0 or dy < 0) and q != 1: out[y][x] = 'k'; break
    for y in range(H):  # the wrist dissolves into the dark behind
        for x in range(W):
            if x < 4 or (x < 8 and (x + y) % 2 == 0) or (x < 12 and (x + y) % 4 == 0): out[y][x] = '.'
            elif x < 13 and out[y][x] in 'rR': out[y][x] = 'd'
    return [''.join(r) for r in out]

if __name__ == '__main__':
    if sys.argv[1] == 'files':
        for p in (0, 1): open(sys.argv[2 + p], 'w').write('\n'.join(draw(p)) + '\n')
    else:
        def block(name, rs): return "  %s = { rows = {\n%s,\n  }},\n" % (name, ",\n".join('    "%s"' % r for r in rs))
        sys.stdout.write(block('devil_hand', draw(0)) + block('devil_hand_grip', draw(1)))
