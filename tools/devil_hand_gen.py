# The devil's hand (viewer-LEFT) lunging at the camera. Its wrist points up and in, back toward the
# devil, and dissolves into the dark; the fingers fan out the other way (down and outward), toward
# the viewer, each ending in one clean tapered claw hooking down. The right hand is the mirror image.
# pose 0 = loose claw, 1 = snatching (fingers shorter and more curled).
import math, sys
W, H = 62, 60
WRIST_DIR = -42   # degrees, screen coords (y down): up and to the right = toward the devil
CX, CY = 35, 24

def blob(ids, cx, cy, r, pid):
    for y in range(int(cy - r - 1), int(cy + r + 2)):
        for x in range(int(cx - r - 1), int(cx + r + 2)):
            if 0 <= x < W and 0 <= y < H and (x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2 <= r * r: ids[y][x] = pid

def capsule(ids, x0, y0, x1, y1, r0, r1, pid):
    steps = int(max(abs(x1 - x0), abs(y1 - y0)) * 3) + 1
    for i in range(steps + 1):
        t = i / steps
        blob(ids, x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, r0 + (r1 - r0) * t, pid)

def draw(pose):
    ids = [[0] * W for _ in range(H)]
    wd = math.radians(WRIST_DIR)
    # wrist: back toward the devil (id 7), then the back of the hand (id 1)
    capsule(ids, CX + math.cos(wd) * 6, CY + math.sin(wd) * 6, CX + math.cos(wd) * 30, CY + math.sin(wd) * 30, 7.5, 6, 7)
    blob(ids, CX, CY, 9.5, 1)
    fd = WRIST_DIR + 180                      # fingers point away from the wrist: down and outward
    digits = [  # (angle offset from fd, length) — thumb on the inner (lower-right) side
        (-78, 12), (-38, 17), (-10, 19), (18, 18), (46, 14),
    ]
    tips = []
    for i, (off, ln) in enumerate(digits):
        a = math.radians(fd + off)
        L = ln * (1 - 0.18 * pose)
        bend = math.radians(-22 - 16 * pose) * (1 if off >= -40 else -1)  # last joint curls in
        kx, ky = CX + math.cos(a) * 6, CY + math.sin(a) * 6
        mx, my = CX + math.cos(a) * (6 + L * 0.55), CY + math.sin(a) * (6 + L * 0.55)
        a2 = a + bend
        tx, ty = mx + math.cos(a2) * L * 0.45, my + math.sin(a2) * L * 0.45
        r = 2.4 if i == 0 else 2.7
        capsule(ids, kx, ky, mx, my, r + 0.4, r, 2 + i)
        capsule(ids, mx, my, tx, ty, r, r - 0.4, 2 + i)
        tips.append((tx, ty, a2 + bend * 0.8))
    # one clean claw per digit: a tapered 2-px line that keeps curling, ending in a point
    for n, (tx, ty, a) in enumerate(tips):
        for k in range(7):
            aa = a + math.radians(6) * k
            px, py = tx + math.cos(aa) * (k + 2), ty + math.sin(aa) * (k + 2)
            r = 1.3 * (1 - k / 7) + 0.35
            for y in range(int(py - 2), int(py + 3)):
                for x in range(int(px - 2), int(px + 3)):
                    if 0 <= x < W and 0 <= y < H and (x + 0.5 - px) ** 2 + (y + 0.5 - py) ** 2 <= r * r and ids[y][x] < 20:
                        ids[y][x] = 20 + n
    def at(x, y): return ids[y][x] if 0 <= x < W and 0 <= y < H else 0
    g = [['.'] * W for _ in range(H)]
    for y in range(H):
        for x in range(W):
            p = ids[y][x]
            if p == 0: continue
            if p >= 20: g[y][x] = 'w' if at(x, y - 1) != p else 'G'; continue
            if p in (1, 7): g[y][x] = 'd' if at(x, y + 1) != 0 else 'r'; continue
            if at(x, y + 1) == 0 or (at(x, y + 1) != p and at(x, y + 1) < 20): g[y][x] = 'R'   # fire-lit underside
            else: g[y][x] = 'r'
    out = [row[:] for row in g]
    for y in range(H):
        for x in range(W):
            p = ids[y][x]
            for dx, dy in ((1, 0), (0, 1), (-1, 0), (0, -1)):
                q = at(x + dx, y + dy)
                if p == 0 and q != 0: out[y][x] = 'k'; break
    # a single dark crease where each finger meets the back of the hand
    for y in range(H):
        for x in range(W):
            if 2 <= ids[y][x] <= 6 and any(at(x + dx, y + dy) == 1 for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                out[y][x] = 'd'
    # the wrist dissolves into the dark toward the devil (top-right)
    for y in range(H):
        for x in range(W):
            d = (x - CX) * math.cos(wd) + (y - CY) * math.sin(wd)   # distance along the wrist
            if d > 26 or (d > 21 and (x + y) % 2 == 0) or (d > 16 and (x + y) % 4 == 0): out[y][x] = '.'
    return [''.join(r) for r in out]

if __name__ == '__main__':
    if sys.argv[1] == 'files':
        for p in (0, 1): open(sys.argv[2 + p], 'w').write('\n'.join(draw(p)) + '\n')
    else:
        def block(name, rs): return "  %s = { rows = {\n%s,\n  }},\n" % (name, ",\n".join('    "%s"' % r for r in rs))
        sys.stdout.write(block('devil_hand', draw(0)) + block('devil_hand_grip', draw(1)))
