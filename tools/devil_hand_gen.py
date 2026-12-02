# The devil's hand lunging at the camera (viewer-LEFT hand), turned so the fingers lean in toward
# the middle like the reference: fingers spread around a dark back of the hand, big near fingertips,
# claws pointing at you and hooking inward. A dark wrist recedes behind, down and outward.
# The right hand is this sprite mirrored. pose 0 = loose claw, 1 = snatching (fingers pulled in).
import math, sys
W, H = 60, 60
ROT = 42  # degrees: lean the whole hand in toward the middle (clockwise)

def blob(ids, cx, cy, rx, ry, pid):
    for y in range(int(cy - ry - 1), int(cy + ry + 2)):
        for x in range(int(cx - rx - 1), int(cx + rx + 2)):
            if 0 <= x < W and 0 <= y < H and ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 <= 1: ids[y][x] = pid

def capsule(ids, x0, y0, x1, y1, r0, r1, pid):
    steps = int(max(abs(x1 - x0), abs(y1 - y0)) * 3) + 1
    for i in range(steps + 1):
        t = i / steps; r = r0 + (r1 - r0) * t
        blob(ids, x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, r, r, pid)

def draw(pose):
    ids = [[0] * W for _ in range(H)]
    cx, cy = 28, 27
    rot = math.radians(ROT)
    # wrist receding behind, down and outward (left), dissolving into the dark (id 7)
    capsule(ids, cx - 6, cy + 4, cx - 22, cy + 22, 7, 5, 7)
    blob(ids, cx, cy, 10.5, 9.5, 1)                       # back of the hand
    tips = []
    angs = [-150, -112, -78, -42, 150]                    # index, middle, ring, little, thumb
    lens = [17, 19, 18, 15, 14]
    for i, a0 in enumerate(angs):
        a = math.radians(a0) + rot
        L = lens[i] * (1 - 0.2 * pose)
        fwd = 6 + 2 * pose                                # fingertips come toward the viewer = lower
        mx, my = cx + math.cos(a) * L * 0.55, cy + math.sin(a) * L * 0.55
        tx, ty = cx + math.cos(a) * L, cy + math.sin(a) * L + fwd
        capsule(ids, cx + math.cos(a) * 5, cy + math.sin(a) * 5, mx, my, 2.8, 3.6, 2 + i)
        capsule(ids, mx, my, tx, ty, 3.6, 4.5, 2 + i)
        tips.append((tx, ty))
    # claws: point at the viewer, hooking down and in toward the middle (right)
    hook = math.radians(60 - 15 * pose)
    for n, (tx, ty) in enumerate(tips):
        for k in range(8):
            rr = 2.1 * (1 - k / 8)
            px, py = tx + 1 + math.cos(hook) * k * 0.9, ty + 3 + math.sin(hook) * k * 0.9
            for y in range(int(py - 3), int(py + 3)):
                for x in range(int(px - 3), int(px + 3)):
                    if 0 <= x < W and 0 <= y < H and (x + 0.5 - px) ** 2 + (y + 0.5 - py) ** 2 <= max(0.35, rr * rr): ids[y][x] = 20 + n
    def at(x, y): return ids[y][x] if 0 <= x < W and 0 <= y < H else 0
    g = [['.'] * W for _ in range(H)]
    for y in range(H):
        for x in range(W):
            p = ids[y][x]
            if p == 0: continue
            if p >= 20: g[y][x] = 'w' if at(x, y - 1) != p else 'G'; continue
            if p in (1, 7): g[y][x] = 'd'; continue
            dist = math.hypot(x - cx, y - cy)
            if at(x, y + 1) != p and at(x, y + 1) < 20: g[y][x] = 'R'                 # fire-lit underside
            else: g[y][x] = 'R' if dist > 15 and at(x, y - 1) != p else ('r' if dist > 9 else 'd')
    out = [row[:] for row in g]
    for y in range(H):
        for x in range(W):
            p = ids[y][x]
            for dx, dy in ((1, 0), (0, 1), (-1, 0), (0, -1)):
                q = at(x + dx, y + dy)
                if p == 0 and q != 0: out[y][x] = 'k'; break
                if p != 0 and q != 0 and p != q and p < 20 and q < 20 and q not in (1, 7) and p not in (1, 7) and dy < 0: out[y][x] = 'k'; break
    # the wrist dissolves into the dark (bottom-left)
    for y in range(H):
        for x in range(W):
            d = (cx - 10 - x) + (y - cy - 10)
            if d > 16 or (d > 11 and (x + y) % 2 == 0) or (d > 7 and (x + y) % 4 == 0): out[y][x] = '.'
    return [''.join(r) for r in out]

if __name__ == '__main__':
    if sys.argv[1] == 'files':
        for p in (0, 1): open(sys.argv[2 + p], 'w').write('\n'.join(draw(p)) + '\n')
    else:
        def block(name, rs): return "  %s = { rows = {\n%s,\n  }},\n" % (name, ",\n".join('    "%s"' % r for r in rs))
        sys.stdout.write(block('devil_hand', draw(0)) + block('devil_hand_grip', draw(1)))
