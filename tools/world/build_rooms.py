"""Compiles tools/world/rooms.py -> scripts/data/rooms.gd, validates connectivity, renders a map preview."""
import os, sys, json
sys.path.insert(0, os.path.dirname(__file__))
from rooms import ROOMS
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
FILL = set('# .,~w^')
SOLID = set('#BGVD')

def trim(row, W):
    # remove surplus chars from the longest interior run of filler so edges stay intact
    import re
    while len(row) > W:
        runs = [(m.end() - m.start(), m.start()) for m in re.finditer(r'(\.+| +|#+|~+|w+|\^+)', row[1:-1])]
        if not runs: return row[:W]
        L, st = max(runs)
        row = row[:st + 1] + row[st + 2:]
    return row

def normalize(r):
    W, H = r['size']
    rows = []
    for i, row in enumerate(r['rows']):
        if '|' in row:
            left, right = row.split('|', 1)
            fc = left[-1] if left and left[-1] in FILL else r['bg']
            if len(left) + len(right) > W:
                print('!! %s row %d too long' % (r['id'], i))
            row = left + fc * (W - len(left) - len(right)) + right
        else:
            fc = row[-1] if row and row[-1] in FILL else r['bg']
            if len(row) > W:
                row = trim(row, W)
            row = row + fc * (W - len(row))
        rows.append(row)
    while len(rows) < H:
        rows.append(r['bg'] * W)
    if len(r['rows']) != H:
        print('!! %s has %d rows, expected %d' % (r['id'], len(r['rows']), H))
    r['rows'] = rows[:H]

def main():
    for r in ROOMS: normalize(r)
    # overlap check + global occupancy
    occ = {}
    for r in ROOMS:
        x0, y0 = r['pos']; W, H = r['size']
        for y in range(H):
            for x in range(W):
                k = (x0 + x, y0 + y)
                if k in occ: print('!! overlap %s / %s at %s' % (occ[k], r['id'], k)); break
                occ[k] = r['id']
    cell = {}
    for r in ROOMS:
        x0, y0 = r['pos']
        for y, row in enumerate(r['rows']):
            for x, ch in enumerate(row):
                cell[(x0 + x, y0 + y)] = ch
    PASS_BLOCK = set('#')
    def openings(r, side):
        W, H = r['size']; rows = r['rows']
        cells = []
        if side in 'WE':
            x = 0 if side == 'W' else W - 1
            cells = [rows[y][x] not in PASS_BLOCK for y in range(H)]
        else:
            y = 0 if side == 'N' else H - 1
            cells = [rows[y][x] not in PASS_BLOCK for x in range(W)]
        runs, st = [], None
        for i, o in enumerate(cells + [False]):
            if o and st is None: st = i
            if not o and st is not None: runs.append((st, i - 1)); st = None
        return runs
    opp = {'W': 'E', 'E': 'W', 'N': 'S', 'S': 'N'}
    byid = {r['id']: r for r in ROOMS}
    for r in ROOMS:
        r['exits'] = []
    for r in ROOMS:
        x0, y0 = r['pos']; W, H = r['size']
        for side in 'WENS':
            for (a0, a1) in openings(r, side):
                best = None
                for q in ROOMS:
                    if q is r: continue
                    qx, qy = q['pos']; qW, qH = q['size']
                    if side == 'E' and qx != x0 + W: continue
                    if side == 'W' and qx + qW != x0: continue
                    if side == 'S' and qy != y0 + H: continue
                    if side == 'N' and qy + qH != y0: continue
                    for (b0, b1) in openings(q, opp[side]):
                        if side in 'WE':
                            A0, A1, B0, B1 = y0 + a0, y0 + a1, qy + b0, qy + b1
                        else:
                            A0, A1, B0, B1 = x0 + a0, x0 + a1, qx + b0, qx + b1
                        d = max(0, max(A0, B0) - min(A1, B1))
                        # vertical links need a real overlap (no sideways warps); horizontal doors tolerate a small offset
                        if (d <= 7 if side in 'WE' else d == 0) and (best is None or d < best[0]):
                            best = (d, q['id'], b0, b1)
                if best:
                    r['exits'].append(dict(side=side, a0=a0, a1=a1, to=best[1], b0=best[2], b1=best[3]))
                else:
                    sky = r['bg'] == ' ' and side in 'WE' and a0 == 0
                    if not sky and not (side == 'N' and r['bg'] == ' '):
                        print('   %s: sealed unlinked %s opening %d-%d' % (r['id'], side, a0, a1))
                        for i in range(a0, a1 + 1):
                            if side in 'WE':
                                x = 0 if side == 'W' else W - 1
                                r['rows'][i] = r['rows'][i][:x] + '#' + r['rows'][i][x + 1:]
                            else:
                                y = 0 if side == 'N' else H - 1
                                r['rows'][y] = r['rows'][y][:i] + '#' + r['rows'][y][i + 1:]
        print('%-20s -> %s' % (r['id'], ', '.join('%s:%s' % (e['side'], e['to']) for e in r['exits'])))
    # emit gdscript
    out = {}
    for r in ROOMS:
        out[r['id']] = dict(region=r['region'], pos=list(r['pos']), size=list(r['size']), name=r['name'], music=r['music'],
                            rows=r['rows'], legend=r['legend'], dark=r['dark'], weather=r['weather'] or '', exits=r['exits'], gates=r['gates'], bg=r['bg'])
    with open(os.path.join(ROOT, 'scripts', 'data', 'rooms.gd'), 'w') as f:
        f.write('# AUTO-GENERATED by tools/world/build_rooms.py from tools/world/rooms.py\nextends RefCounted\nconst ROOMS := ')
        f.write(json.dumps(out))
        f.write('\n')
    # preview
    xs = [p[0] for p in occ]; ys = [p[1] for p in occ]
    mx, my = min(xs), min(ys)
    img = Image.new('RGB', (max(xs) - mx + 1, max(ys) - my + 1), (0, 0, 0))
    col = {'parish': (120, 110, 100), 'orchard': (150, 140, 140), 'reservoir': (40, 110, 120), 'underchoir': (140, 50, 60), 'lastbell': (90, 80, 160)}
    for (x, y), ch in cell.items():
        rr = ROOMS[[q['id'] for q in ROOMS].index(occ[(x, y)])]
        c = col[rr['region']]
        if ch in SOLID: c = tuple(int(v * 0.45) for v in c)
        elif ch == '=': c = (220, 200, 120)
        elif ch in '^w': c = (255, 60, 60)
        elif ch == '~': c = (60, 160, 255)
        elif ch.isalnum() and ch not in 'GBVD': c = (255, 255, 255)
        img.putpixel((x - mx, y - my), c)
    img = img.resize((img.size[0] * 4, img.size[1] * 4), Image.NEAREST)
    img.save(sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, 'tools', 'world', 'map_preview.png'))

if __name__ == '__main__':
    main()
