# Cuts assets/art/ui_sheet.png into one PNG per UI piece in assets/sprites/:
#   ui_panel, ui_ring, ui_bar, ui_button (blank, red: the normal state),
#   ui_button_hot (blank, gold: the selected state, rebuilt from the "Play" button with its text removed),
#   ui_btn_play / _back / _casino / _stats / _options / _quit (the labelled buttons, used by the main menu).
# Usage: python3 tools/split_ui.py
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
from pngio import read_png, write_png

ROOT = os.path.join(os.path.dirname(__file__), '..')
SRC = os.path.join(ROOT, 'assets', 'art', 'ui_sheet.png')
OUT = os.path.join(ROOT, 'assets', 'sprites')

# name: (x0, y0, x1, y1) inclusive, in the sheet
PIECES = {
    'ui_bar': (87, 6, 249, 26),
    'ui_ring': (7, 12, 73, 73),
    'ui_button': (160, 32, 241, 55),
    'ui_btn_back': (160, 63, 241, 87),
    'ui_panel': (15, 87, 148, 244),
    'ui_btn_play': (160, 95, 241, 119),
    'ui_btn_casino': (160, 127, 241, 151),
    'ui_btn_stats': (160, 159, 241, 183),
    'ui_btn_options': (160, 191, 241, 215),
    'ui_btn_quit': (160, 223, 241, 246),
}

def crop(px, box):
    x0, y0, x1, y1 = box
    return [row[x0:x1 + 1] for row in px[y0:y1 + 1]]

def blank_from(img, keep=16, src_col=12):
    """Keeps `keep` columns at each end and fills the middle with a text-free column."""
    w = len(img[0])
    out = []
    for row in img:
        mid = [row[src_col]] * (w - 2 * keep)
        out.append(row[:keep] + mid + row[w - keep:])
    return out

def main():
    w, h, px = read_png(SRC)
    for name, box in PIECES.items():
        write_png(os.path.join(OUT, name + '.png'), crop(px, box))
    write_png(os.path.join(OUT, 'ui_button_hot.png'), blank_from(crop(px, PIECES['ui_btn_play'])))
    print('wrote', len(PIECES) + 1, 'pieces')

main()
