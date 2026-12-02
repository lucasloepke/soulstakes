# Procedurally draws a clawed devil hand (left hand, fingers hooking to the right) as a pixel map.
# Each part gets its own id so creases between fingers are drawn. pose 0 = open, 1 = clenching.
import math, sys
W, H = 64, 56

def capsule(ids, x0, y0, x1, y1, r0, r1, pid):
    steps = int(max(abs(x1 - x0), abs(y1 - y0)) * 3) + 1
    for i in range(steps + 1):
        t = i / steps
        cx, cy, r = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, r0 + (r1 - r0) * t
        for y in range(int(cy - r - 1), int(cy + r + 2)):
            for x in range(int(cx - r - 1), int(cx + r + 2)):
                if 0 <= x < W and 0 <= y < H and (x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2 <= r * r:
                    ids[y][x] = pid

def draw(pose):
    ids = [[0] * W for _ in range(H)]
    curl = 0.32 * pose
    # forearm stub and palm (id 1)
    capsule(ids, -2, 38, 14, 33, 7.5, 8, 1)
    for dy in range(-9, 10):
        for dx in range(-10, 11):
            if (dx / 10.5) ** 2 + (dy / 9.5) ** 2 <= 1:
                y, x = 32 + dy, 21 + dx
                if 0 <= x < W and 0 <= y < H: ids[y][x] = 1
    tips = []
    # four fingers fanning from the palm's right edge (ids 2..5): out, forward, then hooking down
    for i in range(4):
        bx, by = 28 + (1 if i in (1, 2) else 0), 24 + i * 5.2
        a1 = math.radians(-44 + i * 15) + curl * 0.25
        a2 = math.radians(-12 + i * 7) + curl
        a3 = math.radians(22 + i * 9) + curl * 1.6
        l1, l2, l3 = ((9, 8, 5), (10.5, 9.5, 6), (10, 8.5, 5.5), (8, 7, 4.5))[i]
        x1, y1 = bx + math.cos(a1) * l1, by + math.sin(a1) * l1
        x2, y2 = x1 + math.cos(a2) * l2, y1 + math.sin(a2) * l2
        x3, y3 = x2 + math.cos(a3) * l3, y2 + math.sin(a3) * l3
        pid = 2 + i
        capsule(ids, bx, by, x1, y1, 2.5, 2.3, pid)
        capsule(ids, x1, y1, x2, y2, 2.3, 2.0, pid)
        capsule(ids, x2, y2, x3, y3, 2.0, 1.7, pid)
        tips.append((x3, y3, a3 + 0.3, pid))
    # thumb along the bottom (id 6)
    tx0, ty0 = 24, 39
    ta = math.radians(12) - curl * 0.5
    tx1, ty1 = tx0 + math.cos(ta) * 10, ty0 + math.sin(ta) * 10
    tb = ta - math.radians(30) - curl
    tx2, ty2 = tx1 + math.cos(tb) * 6, ty1 + math.sin(tb) * 6
    capsule(ids, tx0, ty0, tx1, ty1, 2.9, 2.5, 6)
    capsule(ids, tx1, ty1, tx2, ty2, 2.5, 2.0, 6)
    tips.append((tx2, ty2, tb - 0.1, 6))
    # claws (ids 20+): thin, tapering, slightly hooked
    for n, (cx, cy, a, pid) in enumerate(tips):
        for k in range(7):
            r = 1.5 * (1 - k / 7)
            aa = a + k * 0.04
            px, py = cx + math.cos(aa) * (k + 1), cy + math.sin(aa) * (k + 1)
            for y in range(int(py - 2), int(py + 3)):
                for x in range(int(px - 2), int(px + 3)):
                    if 0 <= x < W and 0 <= y < H and (x + 0.5 - px) ** 2 + (y + 0.5 - py) ** 2 <= max(0.35, r * r):
                        ids[y][x] = 20 + n
    # colour: lit from below by the fire, shadow from above; claws bone with a light edge
    g = [['.'] * W for _ in range(H)]
    def at(x, y): return ids[y][x] if 0 <= x < W and 0 <= y < H else 0
    for y in range(H):
        for x in range(W):
            p = ids[y][x]
            if p == 0: continue
            if p >= 20:
                g[y][x] = 'w' if at(x, y - 1) == 0 else 'G'
                continue
            if at(x, y + 1) != p and at(x, y + 1) < 20: g[y][x] = 'R'       # underside catches the fire
            elif at(x, y - 1) == 0: g[y][x] = 'd'                           # top edge in shadow
            elif p == 1 and y < 30: g[y][x] = 'd'                           # back of the hand in shadow
            else: g[y][x] = 'r'
    # creases between parts and an outline around everything
    out = [row[:] for row in g]
    for y in range(H):
        for x in range(W):
            p = ids[y][x]
            for dx, dy in ((1, 0), (0, 1), (-1, 0), (0, -1)):
                q = at(x + dx, y + dy)
                if p == 0 and q != 0: out[y][x] = 'k'; break
                if p != 0 and q != 0 and p != q and p < 20 and q < 20 and p != 1 and (dy < 0 or dx < 0): out[y][x] = 'k'; break
    # the wrist dissolves into the dark (dithered fade on the left)
    for y in range(H):
        for x in range(W):
            if x < 4 or (x < 8 and (x + y) % 2 == 0) or (x < 12 and (x + y) % 4 == 0): out[y][x] = '.'
            elif x < 13 and out[y][x] in 'rR': out[y][x] = 'd'
    return [''.join(r) for r in out]

if __name__ == '__main__':
    mode = sys.argv[1]
    if mode == 'files':
        for p in (0, 1): open(sys.argv[2 + p], 'w').write('\n'.join(draw(p)) + '\n')
    else:
        def block(name, rs): return "  %s = { rows = {\n%s,\n  }},\n" % (name, ",\n".join('    "%s"' % r for r in rs))
        sys.stdout.write(block('devil_hand', draw(0)) + block('devil_hand_grip', draw(1)))
