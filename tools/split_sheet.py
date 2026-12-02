# Splits a sprite sheet with separate pieces (on a transparent background) into one PNG per piece,
# each cropped to exactly that piece's pixels. Used for assets/art/devil_sheet.png:
#   python3 tools/split_sheet.py assets/art/devil_sheet.png assets/sprites devil_face devil_hand_left devil_hand_right
# Pieces are named largest first, then left to right.
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from pngio import read_png, write_png

def components(w, h, px):
    seen = [[False] * w for _ in range(h)]; comps = []
    for y in range(h):
        for x in range(w):
            if px[y][x][3] and not seen[y][x]:
                stack, pts = [(x, y)], []; seen[y][x] = True
                while stack:
                    cx, cy = stack.pop(); pts.append((cx, cy))
                    for dx in (-1, 0, 1):
                        for dy in (-1, 0, 1):
                            nx, ny = cx + dx, cy + dy
                            if 0 <= nx < w and 0 <= ny < h and not seen[ny][nx] and px[ny][nx][3]:
                                seen[ny][nx] = True; stack.append((nx, ny))
                comps.append(pts)
    return comps

def crop(px, pts):
    xs, ys = [p[0] for p in pts], [p[1] for p in pts]
    x0, y0, x1, y1 = min(xs), min(ys), max(xs), max(ys)
    keep = set(pts)
    rows = [[px[y][x] if (x, y) in keep else (0, 0, 0, 0) for x in range(x0, x1 + 1)] for y in range(y0, y1 + 1)]
    return rows, (x0, y0, x1, y1)

if __name__ == '__main__':
    src, outdir, names = sys.argv[1], sys.argv[2], sys.argv[3:]
    w, h, px = read_png(src)
    comps = components(w, h, px)
    comps.sort(key=lambda c: -len(c))
    big, rest = comps[0], sorted(comps[1:], key=lambda c: min(p[0] for p in c))
    for name, pts in zip(names, [big] + rest):
        rows, box = crop(px, pts)
        write_png(os.path.join(outdir, name + '.png'), rows)
        cx, cy = (box[0] + box[2]) / 2, (box[1] + box[3]) / 2
        print('%s.png  %dx%d  centre in sheet (%.1f, %.1f)' % (name, len(rows[0]), len(rows), cx, cy))
