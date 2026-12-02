# Front-facing clawed hand grabbing at the viewer: palm toward you, four fingers raised and curling
# toward you (foreshortened), claws pointing at you, thumb out to the side. Drawn as the devil's right
# hand (on the viewer's left), thumb on the right. The wrist dissolves into the dark at the bottom.
# pose 0 = open, 1 = clenching harder.
import math, sys
W, H = 52, 60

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
    curl = pose
    # wrist + palm (id 1)
    capsule(ids, 24, 62, 24, 46, 8, 9, 1)
    for dy in range(-11, 12):
        for dx in range(-13, 14):
            if (dx / 13) ** 2 + (dy / 11) ** 2 <= 1:
                y, x = 37 + dy, 24 + dx
                if 0 <= x < W and 0 <= y < H: ids[y][x] = 1
    tips = []
    # four fingers: rise from the palm to a big knuckle, then fold back down toward the viewer.
    # The folded part (ids 10..13) is drawn on top, so the fingertip and its claw hang in front.
    bases = [(13, 31), (20, 28), (28, 28), (35, 31)]
    angles = [-116, -99, -81, -64]
    rise = [11, 13, 12.5, 10]
    for i in range(4):
        bx, by = bases[i]
        a = math.radians(angles[i] + (i - 1.5) * 3 * curl)
        l1 = rise[i] * (1 - 0.15 * curl)
        kx, ky = bx + math.cos(a) * l1, by + math.sin(a) * l1
        capsule(ids, bx, by, kx, ky, 3.0, 3.2, 2 + i)
        fold = l1 * (0.5 + 0.15 * curl)
        tx, ty = kx - math.cos(a) * fold * 0.35, ky + fold        # folds down toward us
        capsule(ids, kx, ky, tx, ty, 3.0, 2.5, 10 + i)
        tips.append((tx, ty, i))
    # thumb out to the right side (id 6)
    capsule(ids, 34, 40, 43, 33 - 2 * curl, 3.2, 2.7, 6)
    capsule(ids, 43, 33 - 2 * curl, 46, 27 - 2 * curl, 2.7, 2.3, 6)
    tips.append((46, 27 - 2 * curl, 4))
    # claws: hang down from each folded fingertip, pointing at the viewer; the thumb's points up
    for n, (cx, cy, i) in enumerate(tips):
        thumb = i == 4
        for k in range(7):
            r = 1.7 * (1 - k / 7)
            px, py = (cx + k * 0.5, cy - 1 - k * 0.8) if thumb else (cx + (k * 0.15 if i >= 2 else -k * 0.15), cy + 1.5 + k * 0.95)
            for y in range(int(py - 2), int(py + 3)):
                for x in range(int(px - 2), int(px + 3)):
                    if 0 <= x < W and 0 <= y < H and (x + 0.5 - px) ** 2 + (y + 0.5 - py) ** 2 <= max(0.35, r * r):
                        ids[y][x] = 20 + n
    # colour: lit from below by the fire; fingertips catch light; palm centre in shadow (cupped)
    def at(x, y): return ids[y][x] if 0 <= x < W and 0 <= y < H else 0
    g = [['.'] * W for _ in range(H)]
    for y in range(H):
        for x in range(W):
            p = ids[y][x]
            if p == 0: continue
            if p >= 20: g[y][x] = 'w' if at(x - 1, y) == 0 or at(x, y - 1) == 0 else 'G'; continue
            if at(x, y + 1) == 0: g[y][x] = 'R'
            elif at(x, y - 1) == 0: g[y][x] = 'R' if p != 1 else 'd'     # fingertips lit
            elif 10 <= p <= 13: g[y][x] = 'R' if at(x - 1, y) != p or at(x + 1, y) != p else 'r'  # folded tips, in front
            elif 2 <= p <= 5: g[y][x] = 'd'                                 # finger backs, behind the fold
            else: g[y][x] = 'r'
    out = [row[:] for row in g]
    for y in range(H):
        for x in range(W):
            p = ids[y][x]
            for dx, dy in ((1, 0), (0, 1), (-1, 0), (0, -1)):
                q = at(x + dx, y + dy)
                if p == 0 and q != 0: out[y][x] = 'k'; break
                if p != 0 and q != 0 and p != q and p < 20 and q < 20 and not (p == 1 or q == 1) and (p >= 10 or dx < 0 or dy < 0): out[y][x] = 'k'; break
    # palm creases
    for (x, y) in ((16, 40), (17, 41), (18, 41), (19, 42), (28, 38), (29, 39), (30, 40)):
        if out[y][x] in 'rd': out[y][x] = 'k'
    # the wrist dissolves into the dark at the bottom
    for y in range(H):
        for x in range(W):
            if y > 56 or (y > 52 and (x + y) % 2 == 0) or (y > 49 and (x + y) % 4 == 0): out[y][x] = '.'
            elif y > 47 and out[y][x] in 'rR': out[y][x] = 'd'
    return [''.join(r) for r in out]

if __name__ == '__main__':
    if sys.argv[1] == 'files':
        for p in (0, 1): open(sys.argv[2 + p], 'w').write('\n'.join(draw(p)) + '\n')
    else:
        def block(name, rs): return "  %s = { rows = {\n%s,\n  }},\n" % (name, ",\n".join('    "%s"' % r for r in rs))
        sys.stdout.write(block('devil_hand', draw(0)) + block('devil_hand_grip', draw(1)))
