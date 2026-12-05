"""THE LAST HYMN 4.2 — environment art.

* A distinct terrain material per region (tilesets keep the same atlas layout as gen_world.py):
  Parish ashlar, Orchard loam, Reservoir wet slabs, Underchoir carved umber stone, Last Bell slate & bronze.
* Per-room painted backdrops and surface dressing laid out from each room's real geometry
  (tools/world/rooms.py): architecture behind the play plane (columns, vaults, windows, niches, pipes,
  beams), ambient occlusion, supports for every one-way platform (chains, posts, trunks, brackets: nothing
  floats), grass/moss/algae/wax/frost on walkable tops, roots and drips under ledges, exterior street and
  orchard midgrounds standing on the actual ground line.
* New painted parallax backgrounds and foreground silhouette strips per region.

Run: python3 gen_v42.py [tiles|rooms|bg|fg|all] [room_id]
"""
import sys, os, math, random, json
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'world'))
from pix import *  # noqa
from rooms import ROOMS
from build_rooms import normalize

H = hexc

# ------------------------------------------------------------------ palettes
PAL = {
    'parish': dict(
        st=['121118', '1d1b24', '2b2833', '3d3946', '545062', '736e82'],
        wall=['0b0a10', '121019', '1a1723', '231f2e', '2e293b'],
        top=['3b4a33', '56683f', '7d8c58'], wood=['20150e', '3a261a', '5a3c26', '7c5634'],
        metal=['1c1c22', '34343e', '5a5a68', '8a8a9a'], acc='d9a441', glass=['3a5a9a', '9a3a4a', 'c9a446', '4a8a6a'],
        mid=['15141c', '1d1b27', '262333'], warm='ffcf7a'),
    'orchard': dict(
        st=['140f0d', '211915', '30241d', '433328', '5b4637', '77604c'],
        wall=['0d0a09', '15100d', '1d1612', '271d17', '32261d'],
        top=['5c5a3a', '8a8458', 'b8ad7a'], wood=['1a1310', '2c211b', '433228', '5e4738'],
        metal=['22201e', '3a3633', '5c5650', '8a827a'], acc='e6d3a8', glass=['d8c890', 'b89870', 'e8dcc0', 'a8a080'],
        mid=['3a3236', '4a4044', '5c5054'], warm='ffd89a'),
    'reservoir': dict(
        st=['081416', '0e2023', '16302f', '20443f', '2f5e55', '467d70'],
        wall=['050c0e', '081316', '0c1b1e', '112428', '172e32'],
        top=['2f6b4a', '4f9a62', '86c88a'], wood=['16201c', '24302a', '34443a', '4a5c50'],
        metal=['0f1d1c', '1d3331', '345048', '5e7a62'], acc='8fe0d6', glass=['6ac8c0', '3a8a8a', 'a8f0e8', '4aa098'],
        mid=['0a1a1c', '0f2427', '153033'], warm='bff5ea'),
    'underchoir': dict(
        st=['150a0c', '231115', '34191e', '4a242a', '64323a', '864a50'],
        wall=['0c0507', '13080b', '1b0c10', '241116', '2e161c'],
        top=['a89a80', 'd8cdb0', 'f2ead6'], wood=['1f1010', '361c1a', '52302a', '70443a'],
        metal=['5a3e1c', '8a6428', 'b8913f', 'e6c46a'], acc='e6c46a', glass=['b8913f', 'e6c46a', 'a83a3a', 'd8cdb0'],
        mid=['1c0b0f', '261015', '30151b'], warm='ffc27a'),
    'lastbell': dict(
        st=['0c0b16', '161426', '221f38', '312d4f', '453f6b', '5e588e'],
        wall=['07060d', '0c0a15', '12101f', '19162a', '211d36'],
        top=['6b4a22', 'a8773a', 'dcb46a'], wood=['1a1418', '2c2228', '42343a', '5c4a50'],
        metal=['4a3218', '7a5428', 'a8773a', 'dcb46a'], acc='dcb46a', glass=['a6b8ff', '6a78c8', 'e8eeff', 'dcb46a'],
        mid=['0e0c1a', '141226', '1c1932'], warm='e8eeff'),
}

def C(h, a=255):
    return H(h, a)

def P(region, key, i):
    return C(PAL[region][key][i])

# ================================================================== TILES
def _noise(rnd, n):
    return [rnd.random() for _ in range(n)]

def mat_ashlar(c, ox, oy, pal, mask, rnd, v, deep=0.0):
    st = [C(x) for x in pal['st']]
    c.rect(ox, oy, 16, 16, st[2])
    rows = [(0, 8), (8, 8)]
    for ri, (y0, hh) in enumerate(rows):
        off = ((ri + v) % 2) * 8
        for bx in (-16, 0, 16):
            x0 = bx + off
            a, b = max(0, x0), min(16, x0 + 16)
            if b <= a: continue
            base = st[2] if rnd.random() > 0.35 else st[1] if rnd.random() > 0.5 else st[3]
            c.rect(ox + a, oy + y0, b - a, hh, base)
            c.rect(ox + a, oy + y0, b - a, 1, shade_ramp(base, 1.35))
            c.rect(ox + a, oy + y0 + hh - 1, b - a, 1, st[0])
            if x0 >= 0 and x0 < 16: c.rect(ox + x0, oy + y0, 1, hh, st[0]); c.px(ox + x0 + 1, oy + y0 + 1, shade_ramp(base, 1.25))
            for _ in range(4):
                c.px(ox + rnd.randint(a, b - 1), oy + y0 + rnd.randint(1, hh - 2), shade_ramp(base, rnd.choice([0.8, 1.15])))
    if rnd.random() < 0.35:
        x, y = ox + rnd.randint(2, 13), oy + rnd.randint(2, 12)
        c.line(x, y, x + rnd.randint(-3, 3), y + rnd.randint(2, 4), st[0])

def mat_loam(c, ox, oy, pal, mask, rnd, v, deep=0.0):
    st = [C(x) for x in pal['st']]
    for y in range(16):
        for x in range(16):
            n = rnd.random()
            col = st[2] if n > 0.3 else st[1] if n > 0.08 else st[3]
            c.px(ox + x, oy + y, col)
    for _ in range(3):  # pebbles
        px, py = ox + rnd.randint(1, 13), oy + rnd.randint(1, 13)
        c.rect(px, py, 3, 2, st[3]); c.px(px, py, st[4]); c.rect(px, py + 2, 3, 1, st[0])
    if rnd.random() < 0.6:  # root
        x, y = ox + rnd.randint(0, 15), oy
        for k in range(16):
            c.px(x, y + k, st[0] if k % 3 else st[1])
            x += rnd.choice([-1, 0, 0, 1])
            if x < ox or x > ox + 15: break

def mat_slab(c, ox, oy, pal, mask, rnd, v, deep=0.0):
    st = [C(x) for x in pal['st']]
    c.rect(ox, oy, 16, 16, st[2])
    c.rect(ox, oy, 16, 1, st[3]); c.rect(ox, oy, 1, 16, st[3])
    c.rect(ox, oy + 15, 16, 1, st[0]); c.rect(ox + 15, oy, 1, 16, st[0])
    if v % 2: c.rect(ox, oy + 8, 16, 1, st[1])
    # wet stain bands and mineral streaks
    for y in range(16):
        if (y + v * 3) % 7 == 0:
            for x in range(1, 15):
                if rnd.random() > 0.3: c.px(ox + x, oy + y, st[1])
    for _ in range(2):
        x = ox + rnd.randint(2, 13)
        for y in range(rnd.randint(3, 10)):
            c.px(x, oy + 1 + y, st[3] if y % 2 else st[1])
    for _ in range(5):
        c.px(ox + rnd.randint(1, 14), oy + rnd.randint(1, 14), st[rnd.choice([1, 3])])

def mat_carved(c, ox, oy, pal, mask, rnd, v, deep=0.0):
    st = [C(x) for x in pal['st']]
    c.rect(ox, oy, 16, 16, st[2])
    for by in (0, 8):
        for bx in (0, 8):
            k = rnd.random()
            base = st[2] if k > 0.3 else st[1]
            c.rect(ox + bx, oy + by, 8, 8, base)
            c.rect(ox + bx, oy + by, 8, 1, shade_ramp(base, 1.3)); c.rect(ox + bx, oy + by, 1, 8, shade_ramp(base, 1.15))
            c.rect(ox + bx, oy + by + 7, 8, 1, st[0]); c.rect(ox + bx + 7, oy + by, 1, 8, st[0])
            if (bx // 8 + by // 8 + v) % 3 == 0:  # incised quatrefoil
                cx, cy = ox + bx + 4, oy + by + 4
                for dx, dy in ((0, -2), (2, 0), (0, 2), (-2, 0)): c.px(cx + dx, cy + dy, st[0])
                c.px(cx, cy, st[3])

def mat_slate(c, ox, oy, pal, mask, rnd, v, deep=0.0):
    st = [C(x) for x in pal['st']]
    c.rect(ox, oy, 16, 16, st[2])
    for i, y0 in enumerate((0, 5, 11)):
        hh = 5 if i < 2 else 5
        off = ((i + v) % 2) * 6
        for bx in (-12, 0, 12):
            a, b = max(0, bx + off), min(16, bx + off + 12)
            if b <= a: continue
            base = st[2] if rnd.random() > 0.4 else st[1]
            c.rect(ox + a, oy + y0, b - a, hh, base)
            c.rect(ox + a, oy + y0, b - a, 1, shade_ramp(base, 1.3))
            c.rect(ox + a, oy + y0 + hh - 1, b - a, 1, st[0])
    if v == 1:  # bronze band with rivets
        m = [C(x) for x in pal['metal']]
        c.rect(ox, oy + 7, 16, 3, m[1]); c.rect(ox, oy + 7, 16, 1, m[2])
        for x in (2, 8, 13): c.px(ox + x, oy + 8, m[3])

MATERIAL = {'parish': mat_ashlar, 'orchard': mat_loam, 'reservoir': mat_slab, 'underchoir': mat_carved, 'lastbell': mat_slate}

def edges(c, ox, oy, region, mask, rnd):
    pal = PAL[region]
    st = [C(x) for x in pal['st']]
    up, right, down, left = mask & 1, mask & 2, mask & 4, mask & 8
    if left:
        c.rect(ox, oy, 1, 16, st[0]); c.rect(ox + 1, oy, 1, 16, st[4])
        for y in range(0, 16, 3):
            if rnd.random() > 0.6: c.px(ox + 1, oy + y, st[3])
    if right:
        c.rect(ox + 15, oy, 1, 16, st[0]); c.rect(ox + 14, oy, 1, 16, st[1])
    if down:
        c.rect(ox, oy + 15, 16, 1, st[0]); c.rect(ox, oy + 14, 16, 1, st[1])
        if region == 'reservoir':
            for x in range(0, 16):
                if rnd.random() > 0.7: c.px(ox + x, oy + 15, C(pal['top'][0]))
    if up:
        t = [C(x) for x in pal['top']]
        if region == 'parish':     # worn capstone with moss in the joints
            c.rect(ox, oy, 16, 4, st[3]); c.rect(ox, oy, 16, 1, st[5]); c.rect(ox, oy + 4, 16, 1, st[0])
            for x in range(16):
                if rnd.random() > 0.72: c.px(ox + x, oy + rnd.choice([0, 1]), t[rnd.randint(0, 2)])
                if rnd.random() > 0.9: c.px(ox + x, oy + 2, st[4])
        elif region == 'orchard':  # dark humus under a pale straw fringe
            c.rect(ox, oy, 16, 3, st[1])
            for x in range(16):
                c.px(ox + x, oy, t[1] if rnd.random() > 0.35 else t[0])
                if rnd.random() > 0.6: c.px(ox + x, oy + 1, t[0])
                if rnd.random() > 0.85: c.px(ox + x, oy + 2, st[3])
        elif region == 'reservoir':  # slick algae lip
            c.rect(ox, oy, 16, 3, st[3]); c.rect(ox, oy, 16, 1, st[5])
            for x in range(16):
                if rnd.random() > 0.45: c.px(ox + x, oy + 1, t[0])
                if rnd.random() > 0.8: c.px(ox + x, oy, t[2])
                if rnd.random() > 0.88: c.rect(ox + x, oy + 2, 1, rnd.randint(1, 3), t[0])
        elif region == 'underchoir':  # gilded frieze band
            m = [C(x) for x in pal['metal']]
            c.rect(ox, oy, 16, 4, st[3]); c.rect(ox, oy, 16, 1, m[2]); c.rect(ox, oy + 3, 16, 1, m[0])
            for x in range(1, 16, 4): c.px(ox + x, oy + 1, m[1]); c.px(ox + x + 1, oy + 2, m[1])
        else:  # lastbell: bronze rim with frost
            m = [C(x) for x in pal['metal']]
            c.rect(ox, oy, 16, 3, m[1]); c.rect(ox, oy, 16, 1, m[3]); c.rect(ox, oy + 3, 16, 1, st[0])
            for x in range(16):
                if rnd.random() > 0.8: c.px(ox + x, oy, C(pal['glass'][2]))
            for x in (3, 11): c.px(ox + x, oy + 1, m[3])
        if left: c.px(ox, oy, (0, 0, 0, 0))
        if right: c.px(ox + 15, oy, (0, 0, 0, 0))

def platform(c, ox, oy, region, part, rnd):
    """One-way platform tile (L=0, M=1, R=2); only the top 6 px are drawn."""
    pal = PAL[region]
    w = [C(x) for x in pal['wood']]; m = [C(x) for x in pal['metal']]; st = [C(x) for x in pal['st']]
    if region == 'parish':     # oak plank with iron straps
        c.rect(ox, oy, 16, 5, w[2]); c.rect(ox, oy, 16, 1, w[3]); c.rect(ox, oy + 4, 16, 1, w[0])
        for x in range(0, 16, 4): c.px(ox + x + rnd.randint(0, 2), oy + 2, w[1])
        c.rect(ox + 6, oy, 2, 5, m[1]); c.px(ox + 6, oy + 2, m[3])
    elif region == 'orchard':  # a gnarled limb
        for x in range(16):
            y = int(round(math.sin((ox + x) * 0.45) * 0.6))
            c.rect(ox + x, oy + y, 1, 5, w[1]); c.px(ox + x, oy + y, w[3]); c.px(ox + x, oy + y + 4, w[0])
            if rnd.random() > 0.75: c.px(ox + x, oy + y + 2, w[2])
    elif region == 'reservoir':  # rusted iron grating
        c.rect(ox, oy, 16, 2, m[2]); c.rect(ox, oy, 16, 1, m[3]); c.rect(ox, oy + 4, 16, 1, m[1])
        for x in range(0, 16, 3): c.rect(ox + x, oy + 2, 1, 2, m[1])
        c.rect(ox, oy + 5, 16, 1, m[0])
    elif region == 'underchoir':  # carved stone ledge with gilt line
        c.rect(ox, oy, 16, 5, st[3]); c.rect(ox, oy, 16, 1, C(pal['metal'][2])); c.rect(ox, oy + 4, 16, 1, st[0])
        for x in range(2, 16, 5): c.px(ox + x, oy + 2, st[1])
    else:  # lastbell: bronze-shod beam
        c.rect(ox, oy, 16, 5, w[2]); c.rect(ox, oy, 16, 1, m[3]); c.rect(ox, oy + 1, 16, 1, m[1]); c.rect(ox, oy + 4, 16, 1, w[0])
        for x in (4, 12): c.px(ox + x, oy + 2, m[3])
    if part == 0: c.rect(ox, oy, 1, 5, (0, 0, 0, 0)); c.px(ox + 1, oy + 4, (0, 0, 0, 0))
    if part == 2: c.rect(ox + 15, oy, 1, 5, (0, 0, 0, 0)); c.px(ox + 14, oy + 4, (0, 0, 0, 0))

def darken(c, ox, oy, k):
    for y in range(16):
        for x in range(16):
            p = c.get(ox + x, oy + y)
            if p[3]: c.px(ox + x, oy + y, shade_ramp(p, k))

def build_tiles():
    old = {}
    for name in PAL:
        old[name] = Image.open(os.path.join(OUT, 'tiles', name + '.png')).convert('RGBA')
    for name, pal in PAL.items():
        rnd = random.Random(4200 + len(name))
        c = Canvas(16 * 16, 16 * 3)
        c.img.alpha_composite(old[name])  # keep special tiles (spikes, water, breakable, veil, gate, seal)
        mat = MATERIAL[name]
        for m in range(16):
            c.rect(m * 16, 0, 16, 16, (0, 0, 0, 0))
            mat(c, m * 16, 0, pal, m, rnd, m % 2)
            edges(c, m * 16, 0, name, m, rnd)
        for v in range(4):
            c.rect(v * 16, 16, 16, 16, (0, 0, 0, 0))
            mat(c, v * 16, 16, pal, 0, rnd, v)
        for i in range(3):
            c.rect((4 + i) * 16, 16, 16, 16, (0, 0, 0, 0))
            platform(c, (4 + i) * 16, 16, name, i, rnd)
        # backwall cols 8-11 (only used where a room has no painted backdrop)
        wl = [C(x) for x in pal['wall']]
        for v in range(4):
            ox = (8 + v) * 16
            c.rect(ox, 16, 16, 16, wl[2])
            c.rect(ox, 16, 16, 1, wl[1]); c.rect(ox, 24, 16, 1, wl[1]); c.rect(ox + (v % 2) * 8, 16, 1, 16, wl[1])
        # breakable: re-skin in the region material with a cracked face
        ox = 12 * 16
        c.rect(ox, 16, 16, 16, (0, 0, 0, 0))
        mat(c, ox, 16, pal, 15, rnd, 1); edges(c, ox, 16, name, 15, rnd)
        st = [C(x) for x in pal['st']]
        c.line(ox + 3, 18, ox + 8, 24, st[0]); c.line(ox + 8, 24, ox + 6, 30, st[0]); c.line(ox + 8, 24, ox + 13, 27, st[0])
        c.line(ox + 4, 18, ox + 9, 24, st[4])
        # row 2, cols 6-9: inner / deep fill (solid mass recedes into darkness)
        for i, k in enumerate((0.72, 0.72, 0.46, 0.46)):
            ox = (6 + i) * 16
            c.rect(ox, 32, 16, 16, (0, 0, 0, 0))
            mat(c, ox, 32, pal, 0, rnd, i)
            darken(c, ox, 32, k)
        save_img(c, 'tiles/%s.png' % name)
    print('tiles ok')

# ================================================================== ROOMS
SOLID = set('#')
OCC = set('#BGVD')

class Room:
    def __init__(self, r):
        self.r = r
        self.id = r['id']; self.region = r['region']
        self.rows = r['rows']; self.W, self.H = r['size']
        self.interior = r['bg'] == '.'
        self.pal = PAL[self.region]
        self.rnd = random.Random(sum(map(ord, self.id)) * 7 + 42)

    def ch(self, x, y):
        if x < 0 or y < 0 or x >= self.W or y >= self.H:
            return '#' if self.interior else ' '
        return self.rows[y][x]

    def solid(self, x, y):
        return self.ch(x, y) in SOLID

    def walled(self, x, y):
        c = self.ch(x, y)
        if c in SOLID: return False
        return self.interior or c in '.,'

    def air(self, x, y):
        return self.ch(x, y) not in OCC and self.ch(x, y) not in '~w'

    def up_to_solid(self, x, y):
        """rows of air above (x, y) before a solid; None if open to the room top."""
        n = 0
        yy = y - 1
        while yy >= 0:
            if self.solid(x, yy): return n
            n += 1; yy -= 1
        return None

    def down_to_floor(self, x, y):
        n = 0
        yy = y + 1
        while yy < self.H:
            if self.ch(x, yy) in '#=BGD~w^': return n, self.ch(x, yy)
            n += 1; yy += 1
        return None, None

# ------------------------------------------------------------ wall textures
def wall_texture(region, rnd):
    pal = PAL[region]
    wl = [C(x) for x in pal['wall']]
    c = Canvas(64, 64)
    c.rect(0, 0, 64, 64, wl[2])
    if region == 'parish':      # large plastered ashlar, flaking
        for row in range(4):
            y = row * 16; off = (row % 2) * 16
            for bx in range(-32, 64, 32):
                x = bx + off
                c.rect(x, y, 32, 16, wl[2] if rnd.random() > 0.3 else lerp_c(wl[1], wl[2], 0.5))
                c.rect(x, y, 32, 1, lerp_c(wl[2], wl[3], 0.6)); c.rect(x, y, 1, 16, wl[1]); c.rect(x, y + 15, 32, 1, wl[1])
        for _ in range(30): c.px(rnd.randint(0, 63), rnd.randint(0, 63), wl[rnd.choice([1, 3])])
        for _ in range(4):   # flaked plaster patches
            x, y = rnd.randint(0, 56), rnd.randint(0, 56)
            c.rect(x, y, rnd.randint(3, 8), rnd.randint(2, 5), wl[3])
    elif region == 'orchard':   # packed earth with root threads
        for y in range(64):
            for x in range(64):
                if rnd.random() > 0.7: c.px(x, y, wl[rnd.choice([1, 3])])
        for _ in range(7):
            x, y = rnd.randint(0, 63), 0
            for k in range(64):
                c.px(x % 64, y + k, wl[0] if k % 4 else wl[1]); x += rnd.choice([-1, 0, 0, 1])
    elif region == 'reservoir':  # glazed cistern tiles with grout and water marks
        for y in range(0, 64, 8):
            for x in range(0, 64, 8):
                b = wl[2] if rnd.random() > 0.25 else wl[3]
                c.rect(x, y, 8, 8, b); c.rect(x, y, 8, 1, wl[1]); c.rect(x, y, 1, 8, wl[1])
                if rnd.random() > 0.8: c.px(x + 3, y + 3, wl[4])
        for _ in range(6):
            x = rnd.randint(0, 63)
            for y in range(rnd.randint(8, 40)): c.px(x, y, wl[1])
    elif region == 'underchoir':  # rough-hewn ossuary stone
        for row in range(8):
            y = row * 8; off = (row % 2) * 6
            for bx in range(-12, 64, 12):
                x = bx + off
                b = wl[2] if rnd.random() > 0.3 else wl[1]
                c.rect(x, y, 12, 8, b); c.rect(x, y, 12, 1, wl[3]); c.rect(x, y + 7, 12, 1, wl[0])
    else:  # lastbell: slate courses and bronze seams
        for row in range(8):
            y = row * 8; off = (row % 2) * 10
            for bx in range(-20, 64, 20):
                x = bx + off
                b = wl[2] if rnd.random() > 0.35 else wl[1]
                c.rect(x, y, 20, 8, b); c.rect(x, y, 20, 1, wl[3]); c.rect(x, y + 7, 20, 1, wl[0])
        m = C(pal['metal'][0])
        c.rect(0, 31, 64, 2, m)
    return np.array(c.img, dtype=np.float32)

def box_blur(a, r):
    """separable box blur on a 2-D float array (twice ~ gaussian)."""
    for _ in range(2):
        k = 2 * r + 1
        p = np.pad(a, ((0, 0), (r + 1, r)), mode='edge')
        cs = np.cumsum(p, axis=1)
        a = (cs[:, k:] - cs[:, :-k]) / k
        p = np.pad(a, ((r + 1, r), (0, 0)), mode='edge')
        cs = np.cumsum(p, axis=0)
        a = (cs[k:, :] - cs[:-k, :]) / k
    return a

# ------------------------------------------------------------ architecture helpers
def col_runs(R, x):
    """vertical runs of walled cells in column x: [(y0, y1)] inclusive."""
    runs = []; y = 0
    while y < R.H:
        if R.walled(x, y):
            y0 = y
            while y < R.H and R.walled(x, y): y += 1
            runs.append((y0, y - 1))
        else:
            y += 1
    return runs

def draw_column(d, R, px, y0, y1, style):
    pal = R.pal; wl = [C(x) for x in pal['wall']]; st = [C(x) for x in pal['st']]
    top, bot = y0 * 16, (y1 + 1) * 16
    w = 14 if style != 'reservoir' else 18
    x0 = px - w // 2
    shaft = shade_ramp(st[1], 0.95); light = shade_ramp(st[2], 0.9); dark = wl[0]
    d.rectangle([x0, top, x0 + w - 1, bot - 1], fill=shaft)
    d.rectangle([x0 + 2, top, x0 + 3, bot - 1], fill=light)
    d.rectangle([x0 + w - 3, top, x0 + w - 1, bot - 1], fill=dark)
    if style in ('parish', 'underchoir'):   # clustered shafts (gothic)
        for k in (5, 9):
            d.line([x0 + k, top, x0 + k, bot - 1], fill=dark)
    # capital and base
    d.rectangle([x0 - 3, top, x0 + w + 2, top + 5], fill=light)
    d.rectangle([x0 - 3, top + 5, x0 + w + 2, top + 6], fill=dark)
    d.rectangle([x0 - 4, bot - 6, x0 + w + 3, bot - 1], fill=light)
    d.rectangle([x0 - 4, bot - 6, x0 + w + 3, bot - 6], fill=shade_ramp(st[3], 0.9))
    d.rectangle([x0 - 4, bot - 1, x0 + w + 3, bot - 1], fill=dark)
    if style == 'lastbell':
        m = C(pal['metal'][1])
        for yy in range(top + 20, bot - 10, 28):
            d.rectangle([x0 - 1, yy, x0 + w, yy + 2], fill=m)

def draw_arch(d, R, xa, xb, ytop, depth, style):
    """moulded arch between two column centres springing from y=ytop+depth up to ytop (pixels)."""
    pal = R.pal; st = [C(x) for x in pal['st']]; wl = [C(x) for x in pal['wall']]
    span = xb - xa
    band = shade_ramp(st[1], 0.95); hi = shade_ramp(st[2], 0.85)
    pts_o, pts_i = [], []
    for i in range(41):
        t = i / 40.0
        x = xa + span * t
        if style in ('parish', 'underchoir'):   # pointed (two arcs)
            u = abs(t - 0.5) * 2
            y = ytop + depth * (1 - math.sqrt(max(0.0, 1 - u * u * 0.98))) ** 0.9
        else:                                   # round barrel vault
            y = ytop + depth * (1 - math.sin(math.pi * t))
        pts_o.append((x, y)); pts_i.append((x, y + 7))
    # fill above the arch with darker spandrel
    poly = [(xa, ytop - 2)] + pts_o + [(xb, ytop - 2)]
    d.polygon(poly, fill=wl[1])
    for (a, b) in zip(pts_o, pts_o[1:]):
        d.line([a, b], fill=hi, width=2)
    for (a, b) in zip(pts_i, pts_i[1:]):
        d.line([a, b], fill=band, width=5)
    for (a, b) in zip(pts_i, pts_i[1:]):
        d.line([(a[0], a[1] + 3), (b[0], b[1] + 3)], fill=wl[0], width=1)

def draw_lancet(d, R, cx, ytop, ybot, w, rnd, glow):
    """tall pointed window with tracery; returns the shaft source rect."""
    pal = R.pal; g = [C(x) for x in pal['glass']]; st = [C(x) for x in pal['st']]; wl = [C(x) for x in pal['wall']]
    x0, x1 = cx - w // 2, cx + w // 2
    # deep reveal
    d.rectangle([x0 - 3, ytop + w // 2, x1 + 3, ybot + 3], fill=shade_ramp(st[1], 0.9))
    d.pieslice([x0 - 3, ytop - 3, x1 + 3, ytop + w + 3], 180, 360, fill=shade_ramp(st[1], 0.9))
    # glass
    d.rectangle([x0, ytop + w // 2, x1, ybot], fill=g[0])
    d.pieslice([x0, ytop, x1, ytop + w], 180, 360, fill=g[0])
    for yy in range(ytop + 2, ybot, 3):
        for xx in range(x0 + 1, x1, 3):
            col = g[rnd.randint(0, 3)]
            if rnd.random() > 0.4:
                d.rectangle([xx, yy, xx + 1, yy + 1], fill=shade_ramp(col, 0.75 + 0.35 * glow))
    # lead tracery
    d.line([cx, ytop + 2, cx, ybot], fill=wl[0], width=1)
    for yy in range(ytop + w, ybot, 10):
        d.line([x0, yy, x1, yy], fill=wl[0], width=1)
    d.ellipse([cx - 3, ytop + 3, cx + 3, ytop + 9], outline=wl[0])
    d.rectangle([x0 - 4, ybot + 1, x1 + 4, ybot + 4], fill=shade_ramp(st[2], 0.9))

def draw_niche(d, R, cx, by, rnd, kind):
    """arched wall niche with a relic: 'skull' rows, 'candle', 'saint'."""
    pal = R.pal; wl = [C(x) for x in pal['wall']]; st = [C(x) for x in pal['st']]
    d.rectangle([cx - 7, by - 16, cx + 7, by], fill=wl[0])
    d.pieslice([cx - 7, by - 23, cx + 7, by - 9], 180, 360, fill=wl[0])
    d.arc([cx - 8, by - 24, cx + 8, by - 8], 180, 360, fill=shade_ramp(st[2], 0.9))
    d.rectangle([cx - 9, by, cx + 9, by + 2], fill=shade_ramp(st[2], 0.9))
    bone = C(pal['top'][1]); bone2 = C(pal['top'][0])
    if kind == 'skull':
        for k, ox in enumerate((-4, 1)):
            d.rectangle([cx + ox, by - 6, cx + ox + 3, by - 2], fill=bone2)
            d.point([(cx + ox + 1, by - 4), (cx + ox + 3, by - 4)], fill=wl[0])
        d.rectangle([cx - 2, by - 11, cx + 1, by - 7], fill=bone)
        d.point([(cx - 1, by - 9), (cx + 1, by - 9)], fill=wl[0])
    elif kind == 'candle':
        d.rectangle([cx - 1, by - 7, cx, by - 1], fill=C('d8cdb0'))
        d.point([(cx, by - 8)], fill=C('ffcf7a'))
    else:
        d.rectangle([cx - 2, by - 14, cx + 2, by - 1], fill=shade_ramp(st[3], 0.8))
        d.ellipse([cx - 2, by - 18, cx + 2, by - 14], fill=shade_ramp(st[3], 0.9))

def draw_chain(d, x, y0, y1, col, col2):
    y = y0
    k = 0
    while y < y1:
        if k % 2 == 0:
            d.rectangle([x - 1, y, x + 1, y + 3], outline=col)
        else:
            d.line([x, y - 1, x, y + 4], fill=col2)
        y += 3; k += 1

def draw_rope(d, x, y0, y1, col, col2):
    for y in range(int(y0), int(y1)):
        d.point([(x + (1 if (y // 3) % 2 else 0), y)], fill=col if y % 3 else col2)

def draw_trunk(d, R, x, ytop, ybot, rnd, w=6):
    wd = [C(c) for c in R.pal['wood']]
    xx = float(x)
    for y in range(int(ytop), int(ybot)):
        xx += rnd.choice([-0.35, 0, 0, 0.35])
        xx = max(x - 3, min(x + 3, xx))
        ww = w + (2 if y > ybot - 6 else 0) + (3 if y > ybot - 3 else 0)
        d.line([xx - ww / 2, y, xx + ww / 2, y], fill=wd[1])
        d.point([(xx - ww / 2 + 1, y)], fill=wd[2])
        d.point([(xx + ww / 2, y)], fill=wd[0])
        if rnd.random() > 0.9: d.point([(xx, y)], fill=wd[0])

# ------------------------------------------------------------ supports
def supports(R, d_back, rnd):
    """Every one-way platform gets something holding it up. Returns list of anchor kinds for debugging."""
    pal = R.pal; m = [C(x) for x in pal['metal']]; wd = [C(x) for x in pal['wood']]; st = [C(x) for x in pal['st']]
    log = []
    for y in range(R.H):
        x = 0
        while x < R.W:
            if R.ch(x, y) != '=':
                x += 1; continue
            x0 = x
            while x < R.W and R.ch(x, y) == '=': x += 1
            x1 = x - 1
            ly = y * 16 + 5
            lw = R.solid(x0 - 1, y); rw = R.solid(x1 + 1, y)
            ends = []
            if lw:
                log.append('bracket')
                d_back.polygon([(x0 * 16, ly), (x0 * 16 + 9, ly), (x0 * 16, ly + 10)], fill=shade_ramp(st[2], 0.9))
                d_back.line([(x0 * 16, ly + 10), (x0 * 16 + 9, ly)], fill=st[0])
            else:
                ends.append(x0 * 16 + 3)
            if rw:
                log.append('bracket')
                xr = (x1 + 1) * 16
                d_back.polygon([(xr, ly), (xr - 9, ly), (xr, ly + 10)], fill=shade_ramp(st[2], 0.9))
                d_back.line([(xr, ly + 10), (xr - 9, ly)], fill=st[0])
            else:
                ends.append((x1 + 1) * 16 - 4)
            if not ends:
                continue
            length = x1 - x0 + 1
            if length >= 8 and not (lw or rw):
                ends.append((x0 + x1 + 1) * 8)
            for ex in ends:
                tx = int(ex // 16)
                up = R.up_to_solid(tx, y)
                down, what = R.down_to_floor(tx, y)
                if R.region == 'orchard' and not R.interior:
                    if ex != ends[0] and len(ends) > 1 and (ex == ends[-1] and len(ends) == 3):
                        continue
                    if ex != ends[0]:
                        continue
                    # the walkway is the limb of one old tree: a trunk under its middle, forking to both ends
                    mx = (x0 + x1 + 1) * 8
                    tx2 = int(mx // 16)
                    down2, _w = R.down_to_floor(tx2, y)
                    yb = (y + 1 + down2) * 16 if down2 is not None else R.H * 16
                    fork = ly + 16
                    draw_trunk(d_back, R, mx, fork, yb + 2, rnd, 7)
                    for (endx) in ([x0 * 16 + 3] if not lw else []) + ([(x1 + 1) * 16 - 4] if not rw else []):
                        steps = 24
                        for i in range(steps + 1):
                            t = i / steps
                            px_ = mx + (endx - mx) * t
                            py_ = fork - (fork - ly - 2) * (t ** 0.7)
                            wth = 5 - 3 * t
                            d_back.line([px_, py_ - wth / 2, px_, py_ + wth / 2], fill=wd[1])
                            d_back.point([(px_, py_ - wth / 2)], fill=wd[2])
                    for k in range(4):   # a few twigs hanging below
                        sx_ = mx + rnd.randint(-int((x1 - x0) * 6), int((x1 - x0) * 6))
                        d_back.line([sx_, ly + 4, sx_ + rnd.randint(-5, 5), ly + 10 + rnd.randint(0, 8)], fill=wd[1])
                    log.append('tree')
                elif up is not None and (R.interior and up <= 12):
                    yt = (y - up) * 16
                    if R.region in ('parish', 'underchoir', 'reservoir'):
                        draw_chain(d_back, ex, yt, ly, shade_ramp(m[2], 0.75), shade_ramp(m[1], 0.7))
                    else:
                        draw_rope(d_back, ex, yt, ly, wd[3], wd[1])
                    log.append('chain')
                elif down is not None and down <= 12:
                    yb = (y + 1 + down) * 16
                    if R.region == 'reservoir':
                        d_back.rectangle([ex - 1, ly, ex + 1, yb], fill=m[1]); d_back.line([ex - 1, ly, ex - 1, yb], fill=m[2])
                        for yy in range(int(ly) + 10, yb, 14): d_back.line([ex - 4, yy, ex + 4, yy - 6], fill=m[1])
                    elif R.region == 'parish' and not R.interior:
                        # the stump of an older wall the walkway was laid across
                        pw = 9
                        d_back.rectangle([ex - pw // 2, ly, ex + pw // 2, yb], fill=shade_ramp(st[2], 0.8))
                        for yy in range(int(ly) + 2, yb, 6):
                            off = 0 if (yy // 6) % 2 else 4
                            d_back.line([ex - pw // 2, yy, ex + pw // 2, yy], fill=st[1])
                            d_back.line([ex - pw // 2 + off, yy, ex - pw // 2 + off, yy + 5], fill=st[1])
                        d_back.line([ex - pw // 2, ly, ex - pw // 2, yb], fill=shade_ramp(st[3], 0.8))
                        d_back.line([ex + pw // 2, ly, ex + pw // 2, yb], fill=st[0])
                    elif R.region in ('underchoir', 'parish') and R.interior:
                        d_back.rectangle([ex - 3, ly, ex + 3, yb], fill=shade_ramp(st[2], 0.85))
                        d_back.line([ex - 2, ly, ex - 2, yb], fill=shade_ramp(st[3], 0.8))
                        d_back.line([ex + 3, ly, ex + 3, yb], fill=st[0])
                    else:
                        d_back.rectangle([ex - 2, ly, ex + 2, yb], fill=wd[1])
                        d_back.line([ex - 2, ly, ex - 2, yb], fill=wd[2])
                        d_back.line([ex + 2, ly, ex + 2, yb], fill=wd[0])
                    log.append('post')
                else:
                    # hang from the top of the room (it continues out of sight above)
                    yt = (y - up) * 16 if up is not None else 0
                    if R.region in ('parish', 'underchoir', 'reservoir'):
                        draw_chain(d_back, ex, yt, ly, shade_ramp(m[2], 0.75), shade_ramp(m[1], 0.7))
                    else:
                        draw_rope(d_back, ex, yt, ly, wd[3], wd[1])
                    log.append('chain-top')
    return log

# ------------------------------------------------------------ dressing (front, above tiles)
def dressing(R, d, rnd):
    pal = R.pal; t = [C(x) for x in pal['top']]; st = [C(x) for x in pal['st']]; wd = [C(x) for x in pal['wood']]
    for y in range(R.H):
        for x in range(R.W):
            if not R.solid(x, y): continue
            above = R.ch(x, y - 1)
            below = R.ch(x, y + 1)
            X, Y = x * 16, y * 16
            # ---- walkable tops
            if y > 0 and above not in OCC and above not in '=^~w' and not (above.isalpha() and above in 'CbkD'):
                if R.region == 'orchard':
                    for k in range(16):
                        if rnd.random() > 0.45:
                            hgt = rnd.randint(1, 5 if not R.interior else 3)
                            col = t[rnd.randint(0, 2)]
                            lean = rnd.choice([-1, 0, 0, 1])
                            d.line([X + k, Y, X + k + lean, Y - hgt], fill=col)
                    if rnd.random() > 0.93:
                        fx = X + rnd.randint(3, 12)
                        d.line([fx, Y, fx, Y - 6], fill=t[0]); d.point([(fx - 1, Y - 7), (fx + 1, Y - 7), (fx, Y - 8)], fill=C('e8e0d0'))
                elif R.region == 'parish':
                    if rnd.random() > 0.55:
                        k = rnd.randint(0, 12)
                        for j in range(rnd.randint(2, 4)):
                            d.point([(X + k + j, Y - (1 if rnd.random() > 0.5 else 0))], fill=t[rnd.randint(0, 2)])
                    if rnd.random() > 0.85:   # rubble
                        k = rnd.randint(1, 12)
                        d.rectangle([X + k, Y - 2, X + k + 2, Y - 1], fill=st[3]); d.point([(X + k, Y - 2)], fill=st[4])
                    if not R.interior and R.r.get('weather') == 'rain' and rnd.random() > 0.8:   # puddle glint
                        k = rnd.randint(1, 10)
                        d.line([X + k, Y + 1, X + k + 4, Y + 1], fill=C('8a9ab8', 200))
                elif R.region == 'reservoir':
                    if rnd.random() > 0.6:
                        k = rnd.randint(0, 12)
                        d.line([X + k, Y - 1, X + k + rnd.randint(2, 4), Y - 1], fill=t[0])
                    if rnd.random() > 0.9:
                        k = rnd.randint(2, 12)
                        d.line([X + k, Y, X + k, Y - 3], fill=t[1]); d.point([(X + k + 1, Y - 2)], fill=t[1])
                elif R.region == 'underchoir':
                    if rnd.random() > 0.75:   # wax pools and stubs
                        k = rnd.randint(1, 12)
                        d.rectangle([X + k, Y - 1, X + k + 3, Y - 1], fill=t[1])
                        if rnd.random() > 0.5: d.rectangle([X + k + 1, Y - 4, X + k + 1, Y - 2], fill=t[2])
                    if rnd.random() > 0.93:   # a fallen skull
                        k = rnd.randint(2, 11)
                        d.rectangle([X + k, Y - 3, X + k + 3, Y - 1], fill=t[0]); d.point([(X + k + 1, Y - 2)], fill=st[0])
                else:
                    if rnd.random() > 0.7:
                        k = rnd.randint(1, 13)
                        d.point([(X + k, Y - 1)], fill=C(pal['glass'][2], 200))
                    if rnd.random() > 0.9:
                        k = rnd.randint(1, 12)
                        d.rectangle([X + k, Y - 2, X + k + 2, Y - 1], fill=C(pal['metal'][1]))
            # ---- under ledges
            if y < R.H - 1 and R.air(x, y + 1) and below not in '=':
                if R.region == 'orchard':
                    if rnd.random() > 0.45:
                        k = X + rnd.randint(1, 14); L = rnd.randint(4, 14 if R.interior else 10)
                        xx = k
                        for j in range(L):
                            d.point([(xx, Y + 16 + j)], fill=wd[1] if j < L - 2 else wd[2])
                            if rnd.random() > 0.7: xx += rnd.choice([-1, 1])
                elif R.region == 'reservoir':
                    if rnd.random() > 0.5:
                        k = X + rnd.randint(1, 14); L = rnd.randint(2, 7)
                        d.line([k, Y + 16, k, Y + 16 + L], fill=t[0])
                        d.point([(k, Y + 17 + L)], fill=C(pal['glass'][2], 180))
                elif R.region == 'parish':
                    if rnd.random() > 0.75:
                        k = X + rnd.randint(1, 14)
                        d.line([k, Y + 16, k, Y + 16 + rnd.randint(1, 4)], fill=t[0])
                elif R.region == 'underchoir':
                    if rnd.random() > 0.8:
                        k = X + rnd.randint(1, 14)
                        d.line([k, Y + 16, k, Y + 18 + rnd.randint(0, 3)], fill=t[1])
                else:
                    if rnd.random() > 0.75:
                        k = X + rnd.randint(1, 14); L = rnd.randint(2, 6)
                        d.polygon([(k - 1, Y + 16), (k + 1, Y + 16), (k, Y + 16 + L)], fill=C('5a8a7a'))
            # ---- cobwebs in inner corners (interiors)
            if R.interior and R.region in ('parish', 'underchoir', 'lastbell') and y < R.H - 1:
                if R.air(x + 1, y + 1) and R.solid(x + 1, y) and R.solid(x, y + 1) is False and False:
                    pass
    # cobwebs where a ceiling meets a wall
    if R.interior and R.region in ('parish', 'underchoir', 'lastbell'):
        web = C('b8b0c0', 110)
        for y in range(1, R.H - 1):
            for x in range(1, R.W - 1):
                if not R.air(x, y): continue
                for sx in (-1, 1):
                    if R.solid(x + sx, y) and R.solid(x, y - 1) and rnd.random() > 0.55:
                        cx = x * 16 + (0 if sx < 0 else 16); cy = y * 16
                        L = rnd.randint(7, 12)
                        for k in range(0, L, 3):
                            d.line([cx, cy + k, cx - sx * k, cy], fill=web)
                        d.line([cx, cy, cx - sx * L * 0.7, cy + L * 0.7], fill=web)

# ------------------------------------------------------------ interior architecture per region
def interior_arch(R, img, d, rnd, meta):
    region = R.region
    pal = R.pal; wl = [C(x) for x in pal['wall']]; st = [C(x) for x in pal['st']]
    # column positions: designer pillars (',') first, else a regular rhythm
    cols = sorted({x for y in range(R.H) for x in range(R.W) if R.ch(x, y) == ','})
    if not cols:
        step = 10 if region != 'lastbell' else 12
        cols = list(range(5, R.W - 3, step))
    xs = [c * 16 + 8 for c in cols]
    # tall columns from floor to ceiling where the wall run is tall
    colspans = []
    for c, px in zip(cols, xs):
        for (y0, y1) in col_runs(R, c):
            if y1 - y0 >= 3:
                colspans.append((px, y0, y1))
    # arches between neighbouring columns of the topmost hall
    tops = {}
    for (px, y0, y1) in colspans:
        tops.setdefault(px, []).append((y0, y1))
    pxs = sorted(tops)
    for a, b in zip(pxs, pxs[1:]):
        for (ya0, ya1) in tops[a]:
            for (yb0, yb1) in tops[b]:
                if ya0 == yb0 and abs(b - a) <= 16 * 16:
                    ytop = ya0 * 16
                    depth = min(48, (b - a) * 0.38, (min(ya1, yb1) - ya0) * 16 * 0.5)
                    if depth > 12:
                        draw_arch(d, R, a, b, ytop, depth, region)
                        # window or feature in the bay
                        cx = (a + b) // 2
                        bay_top = ytop + int(depth) + 10
                        floor_y = (min(ya1, yb1) + 1) * 16
                        if region in ('parish', 'lastbell') and floor_y - bay_top > 70 and rnd.random() > 0.25:
                            wtop = bay_top; wbot = min(floor_y - 36, wtop + 110)
                            ww = 14 if (b - a) > 96 else 10
                            if wbot - wtop > 40:
                                draw_lancet(d, R, cx, wtop, wbot, ww, rnd, 0.8)
                                meta['shafts'].append([cx, wtop + ww // 2, ww, floor_y - wtop])
                        elif region == 'underchoir' and floor_y - bay_top > 30:
                            # ossuary: rows of niches with skulls and candles
                            for row_y in range(bay_top + 22, floor_y - 18, 26):
                                for nx in range(a + 22, b - 16, 20):
                                    draw_niche(d, R, nx, row_y, rnd, 'skull' if rnd.random() > 0.3 else 'candle')
                        elif region == 'reservoir' and floor_y - bay_top > 24:
                            # dark culvert mouth with a waterline stain
                            cw = min(40, (b - a) // 2)
                            d.rectangle([cx - cw // 2, floor_y - 30, cx + cw // 2, floor_y - 1], fill=wl[0])
                            d.pieslice([cx - cw // 2, floor_y - 30 - cw // 2, cx + cw // 2, floor_y - 30 + cw // 2], 180, 360, fill=wl[0])
                            for k in range(0, cw, 4):
                                d.line([cx - cw // 2 + k, floor_y - 6, cx - cw // 2 + k, floor_y - 1], fill=C(pal['metal'][1]))
                        elif region == 'orchard' and floor_y - bay_top > 30:
                            pass
    for (px, y0, y1) in colspans:
        draw_column(d, R, px, y0, y1, region)
    # region storytelling layers
    if region == 'reservoir':
        # horizontal pipes and valve wheels along the upper walls, high-water marks
        for y in range(2, R.H - 2, 5):
            run = [x for x in range(R.W) if R.walled(x, y)]
            if len(run) > 8 and rnd.random() > 0.3:
                py = y * 16 + 6
                for x in run:
                    d.rectangle([x * 16, py, x * 16 + 15, py + 5], fill=C(pal['metal'][1]))
                    d.line([x * 16, py, x * 16 + 15, py], fill=C(pal['metal'][2]))
                    if x % 7 == 0:
                        d.rectangle([x * 16 + 4, py - 1, x * 16 + 7, py + 6], fill=C(pal['metal'][0]))
                    if x % 13 == 5:
                        d.ellipse([x * 16 + 2, py - 7, x * 16 + 12, py + 3], outline=C(pal['metal'][3]))
        for y in range(R.H):
            for x in range(R.W):
                if R.walled(x, y) and R.ch(x, y + 1) in '~w' or (R.walled(x, y) and R.ch(x, y + 2) in '~w'):
                    d.line([x * 16, y * 16 + 4, x * 16 + 15, y * 16 + 4], fill=C(pal['top'][0], 90))
    if region == 'parish':
        # faded frescoes and memorial plaques in wide wall bays at eye level
        for y in range(2, R.H - 1):
            for x in range(2, R.W - 4, 9):
                if all(R.walled(x + k, y) and R.walled(x + k, y - 1) for k in range(4)) and R.solid(x + 1, y + 1) and rnd.random() > 0.55:
                    X, Y = x * 16 + 6, y * 16 - 14
                    d.rectangle([X, Y, X + 18, Y + 12], fill=st[1])
                    d.rectangle([X + 1, Y + 1, X + 17, Y + 11], fill=wl[3])
                    for k in range(3): d.line([X + 3, Y + 3 + k * 3, X + 15, Y + 3 + k * 3], fill=st[2])
    if region == 'lastbell':
        # great timber frame and turning wheels in the dark
        for x in range(4, R.W - 4, 14):
            runs = col_runs(R, x)
            for (y0, y1) in runs:
                if y1 - y0 >= 5:
                    cx, cy = x * 16, (y0 + 2) * 16
                    r = 22
                    d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=C(pal['wood'][2]), width=3)
                    for k in range(8):
                        a = k * math.pi / 4
                        d.line([cx, cy, cx + math.cos(a) * r, cy + math.sin(a) * r], fill=C(pal['wood'][1]), width=1)
                        d.rectangle([cx + math.cos(a) * (r + 2) - 1, cy + math.sin(a) * (r + 2) - 1, cx + math.cos(a) * (r + 2) + 1, cy + math.sin(a) * (r + 2) + 1], fill=C(pal['wood'][2]))
                    draw_rope(d, cx + r, cy, (y1 + 1) * 16 - 10, C(pal['wood'][3]), C(pal['wood'][1]))
                    break
    if region == 'orchard':
        # the Hollow of Names: strings of name tags hung across the earth vault
        for y in range(2, R.H - 3, 4):
            run = [x for x in range(R.W) if R.walled(x, y)]
            if len(run) > 10:
                xa, xb = run[0] * 16 + 4, run[-1] * 16 + 12
                for k in range(xa, xb):
                    t = (k - xa) / max(1, xb - xa)
                    yy = y * 16 + 8 * math.sin(math.pi * t)
                    d.point([(k, yy)], fill=C(pal['wood'][3]))
                    if (k - xa) % 11 == 5:
                        d.line([k, yy, k, yy + 4], fill=C(pal['wood'][3]))
                        d.rectangle([k - 1, yy + 4, k + 2, yy + 8], fill=C('c8bca0'))

def ao_and_light(R, arr, meta):
    """ambient occlusion against solids and a gentle vertical light falloff, on walled pixels only."""
    Hh, Ww = arr.shape[:2]
    solid = np.zeros((R.H, R.W), np.float32)
    for y in range(R.H):
        for x in range(R.W):
            if R.solid(x, y): solid[y, x] = 1.0
    sm = np.kron(solid, np.ones((16, 16), np.float32))
    occ = box_blur(sm, 7)
    k = 1.0 - 0.62 * np.clip(occ * 1.6, 0, 1)
    ys = np.linspace(0, 1, Hh)[:, None]
    k = k * (0.78 + 0.22 * ys)
    arr[..., :3] *= k[..., None]
    # warm light pools around candles/candelabras/lanterns (baked into the wall, the live lights add on top)
    glow = np.zeros((Hh, Ww), np.float32)
    for (lx, ly, s) in meta['lamps']:
        y0, y1 = max(0, int(ly - 60 * s)), min(Hh, int(ly + 60 * s))
        x0, x1 = max(0, int(lx - 60 * s)), min(Ww, int(lx + 60 * s))
        if y1 <= y0 or x1 <= x0: continue
        yy, xx = np.mgrid[y0:y1, x0:x1]
        dd = np.sqrt((xx - lx) ** 2 + (yy - ly) ** 2) / (55.0 * s)
        glow[y0:y1, x0:x1] += np.clip(1 - dd, 0, 1) ** 2
    warm = np.array([c / 255.0 for c in C(R.pal['warm'])[:3]], np.float32)
    arr[..., :3] += (glow[..., None] * 26.0 * warm)
    return arr

LAMPS = {'c': 0.7, 'L': 1.0, 'l': 0.9, 'W': 0.6, 'a': 0.5}

def exterior_mid(R, d, rnd, meta):
    """midground structures standing on the real ground line of exterior rooms."""
    pal = R.pal; mid = [C(x) for x in pal['mid']]
    ground = []
    for x in range(R.W):
        g = None
        for y in range(1, R.H):
            if R.solid(x, y) and not R.solid(x, y - 1) and R.ch(x, y - 1) not in '.,':
                g = y; break
        ground.append(g)
    x = 0
    while x < R.W:
        if ground[x] is None:
            x += 1; continue
        if R.region == 'parish':
            bw = rnd.randint(4, 7)
            seg = [ground[k] for k in range(x, min(R.W, x + bw)) if ground[k] is not None]
            if len(seg) < 3:
                x += 1; continue
            gy = max(seg) * 16
            hgt = rnd.randint(3, 6) * 16 + rnd.randint(0, 8)
            X0, X1 = x * 16 + rnd.randint(0, 6), (x + bw) * 16 - rnd.randint(2, 8)
            body = mid[rnd.randint(0, 1)]
            edge = mid[2]
            d.rectangle([X0, gy - hgt, X1, gy], fill=body)
            d.line([X1, gy - hgt, X1, gy], fill=mid[0])
            pitch = rnd.uniform(0.7, 1.0)
            apex = gy - hgt - (X1 - X0) * pitch
            if rnd.random() > 0.25:      # steep gable with a slate edge
                d.polygon([(X0 - 3, gy - hgt), ((X0 + X1) / 2, apex), (X1 + 3, gy - hgt)], fill=body)
                d.line([(X0 - 3, gy - hgt), ((X0 + X1) / 2, apex)], fill=edge)
                if rnd.random() > 0.5:   # chimney
                    cx = X0 + (X1 - X0) * 0.7
                    d.rectangle([cx, apex + (X1 - X0) * 0.25 - 10, cx + 4, apex + (X1 - X0) * 0.35], fill=body)
            else:                        # a roof fallen in: broken rafters against the sky
                d.polygon([(X0, gy - hgt), (X0 + (X1 - X0) * 0.35, gy - hgt - 12), (X0 + (X1 - X0) * 0.55, gy - hgt - 4), (X1, gy - hgt - 16), (X1, gy - hgt)], fill=body)
                for k in range(3):
                    rx = X0 + 6 + k * (X1 - X0) / 3
                    d.line([rx, gy - hgt, rx + 6, gy - hgt - 14 - k * 3], fill=edge)
            # half-timbering and leaded windows; only a few are lit (most of the parish has gone quiet)
            for yy in range(gy - hgt + 8, gy - 20, 17):
                d.line([X0, yy - 3, X1, yy - 3], fill=mid[0])
                for xx in range(X0 + 5, X1 - 6, 12):
                    lit = rnd.random() > 0.84
                    if lit:
                        col = C(pal['warm'], 215)
                        d.rectangle([xx, yy, xx + 3, yy + 6], fill=col)
                        d.line([xx, yy + 3, xx + 3, yy + 3], fill=shade_ramp(col, 0.55))
                        meta['windows'].append([xx + 2, yy + 3])
                    else:
                        d.rectangle([xx, yy, xx + 3, yy + 6], fill=mid[0])
                        d.point([(xx + 1, yy + 1)], fill=edge)
            dx = X0 + (X1 - X0) // 2
            d.rectangle([dx - 4, gy - 13, dx + 4, gy], fill=mid[0])
            d.pieslice([dx - 4, gy - 17, dx + 4, gy - 9], 180, 360, fill=mid[0])
            d.line([X0, gy - hgt, X0, gy], fill=edge)
            x += bw + rnd.randint(1, 4)
        elif R.region == 'orchard':
            gy = ground[x] * 16
            if rnd.random() > 0.35:
                tx = x * 16 + rnd.randint(2, 12)
                h = rnd.randint(70, 120)
                draw_trunk(d, R, tx, gy - h, gy + 2, rnd, rnd.randint(5, 8))
                # crooked crown of bare branches
                def branch(px, py, a, L, w, depth):
                    if depth == 0 or L < 3: return
                    ex, ey = px + math.cos(a) * L, py + math.sin(a) * L
                    d.line([px, py, ex, ey], fill=C(pal['wood'][1]), width=max(1, int(round(w))))
                    n = 2 if rnd.random() > 0.3 else 3
                    for j in range(n):
                        branch(ex, ey, a + rnd.uniform(-0.8, 0.8), L * rnd.uniform(0.62, 0.78), w * 0.68, depth - 1)
                for k in range(3):
                    branch(tx, gy - h + k * 8, -math.pi / 2 + (k - 1) * 0.7 + rnd.uniform(-0.2, 0.2), rnd.randint(16, 24), 3.5, 6)
                # the orchard's mourners tie ribbons to the branches
                if rnd.random() > 0.5:
                    rx, ry = tx + rnd.randint(-10, 10), gy - h + rnd.randint(-8, 10)
                    d.line([rx, ry, rx + 1, ry + 7], fill=C('a83a3a')); d.line([rx + 1, ry, rx + 3, ry + 6], fill=C('a83a3a'))
                x += rnd.randint(4, 8)
            else:
                # a fence post with a name tag
                px = x * 16 + 8
                d.rectangle([px - 1, gy - 18, px + 1, gy], fill=C(pal['wood'][1]))
                d.rectangle([px - 3, gy - 14, px + 3, gy - 10], fill=C('b8ad90'))
                x += rnd.randint(2, 5)
        else:
            x += 1

# ------------------------------------------------------------ guardian arenas (set pieces)
def main_floor(R):
    cx = R.W // 2
    for y in range(1, R.H):
        if R.solid(cx, y) and not R.solid(cx, y - 1):
            return y
    return R.H - 4

def rose_window(d, cx, cy, r, glass, lead, rnd):
    d.ellipse([cx - r - 4, cy - r - 4, cx + r + 4, cy + r + 4], fill=lead)
    for ring in range(r, 0, -1):
        k = ring / r
        col = glass[int(k * 3.99) % 4]
        d.ellipse([cx - ring, cy - ring, cx + ring, cy + ring], fill=shade_ramp(col, 0.55 + 0.45 * (1 - k)))
    for k in range(12):
        a = k * math.pi / 6
        d.line([cx, cy, cx + math.cos(a) * r, cy + math.sin(a) * r], fill=lead, width=1)
    for k in range(12):
        a = k * math.pi / 6 + math.pi / 12
        px, py = cx + math.cos(a) * r * 0.66, cy + math.sin(a) * r * 0.66
        d.ellipse([px - r * 0.16, py - r * 0.16, px + r * 0.16, py + r * 0.16], outline=lead)
    d.ellipse([cx - r * 0.25, cy - r * 0.25, cx + r * 0.25, cy + r * 0.25], outline=lead, width=2)

def arena(R, img, d, rnd, meta):
    pal = R.pal; wl = [C(x) for x in pal['wall']]; st = [C(x) for x in pal['st']]; m = [C(x) for x in pal['metal']]
    Wp = R.W * 16; fy = main_floor(R) * 16; cx = Wp // 2
    if R.id == 'abbess_sanctum':
        # the altar wall of the Candle Abbess: a rose window over tiers of votive candles and runs of old wax
        rose_window(d, cx, 54, 34, [C(x) for x in pal['glass']], wl[0], rnd)
        meta['shafts'].append([cx, 70, 40, fy - 70])
        for tier in range(4):
            ty = fy - 20 - tier * 14
            half = 120 - tier * 22
            d.rectangle([cx - half, ty, cx + half, ty + 4], fill=shade_ramp(st[2], 0.9))
            d.line([cx - half, ty, cx + half, ty], fill=st[3])
            for x in range(cx - half + 4, cx + half - 2, 6):
                if rnd.random() > 0.2:
                    h = rnd.randint(3, 7)
                    d.rectangle([x, ty - h, x + 1, ty - 1], fill=C('e8dcc0'))
                    d.point([(x, ty - h - 1)], fill=C('ffcf7a'))
                    if rnd.random() > 0.6:
                        meta['lamps'].append((x, ty - h, 0.35))
                    if rnd.random() > 0.7:
                        d.line([x + 1, ty + 4, x + 1, ty + 4 + rnd.randint(2, 9)], fill=C('d8ccb0'))
        for sx in (-1, 1):   # tall iron candle trees flanking the altar
            bx = cx + sx * 160
            d.rectangle([bx - 1, fy - 90, bx + 1, fy], fill=m[1])
            for k in range(4):
                yy = fy - 86 + k * 18
                d.line([bx - 12, yy, bx + 12, yy], fill=m[1])
                for x in (bx - 12, bx, bx + 12):
                    d.rectangle([x, yy - 5, x + 1, yy - 1], fill=C('e8dcc0')); d.point([(x, yy - 6)], fill=C('ffcf7a'))
                    meta['lamps'].append((x, yy - 6, 0.4))
    elif R.id == 'glass_basin':
        # Ondrel's basin: a cracked glass dome of daylight and shard chandeliers on chains
        g = [C(x) for x in pal['glass']]
        d.pieslice([cx - 150, -60, cx + 150, 120], 0, 180, fill=wl[0])
        for k in range(9):
            a0 = math.pi * k / 9; a1 = math.pi * (k + 1) / 9
            pts = [(cx, 30)] + [(cx + math.cos(a) * 140, 30 + math.sin(a) * 82) for a in (a0, a1)]
            d.polygon(pts, fill=shade_ramp(g[k % 4], 0.35 + 0.15 * (k % 2)))
        for k in range(10):
            a = math.pi * k / 9
            d.line([cx, 30, cx + math.cos(a) * 140, 30 + math.sin(a) * 82], fill=wl[0], width=2)
        for k in range(5):   # cracks
            x0 = cx + rnd.randint(-120, 120); y0 = rnd.randint(40, 100)
            for j in range(4):
                x1, y1 = x0 + rnd.randint(-10, 10), y0 + rnd.randint(4, 10)
                d.line([x0, y0, x1, y1], fill=g[2]); x0, y0 = x1, y1
        meta['shafts'].append([cx, 100, 60, fy - 100])
        for k in range(4):
            hx = cx + (k - 1.5) * 110
            d.line([hx, 0, hx, 70 + (k % 2) * 16], fill=m[1])
            yy = 70 + (k % 2) * 16
            for j in range(7):
                sx_ = hx + (j - 3) * 4
                d.polygon([(sx_ - 1, yy), (sx_ + 1, yy), (sx_, yy + rnd.randint(6, 14))], fill=g[2])
    elif R.id == 'cantor_apse':
        # the Cantor's apse: a wall of organ pipes and tiers of empty choir stalls
        for k in range(34):
            x = cx - 120 + k * 7
            h = 60 + int(70 * math.sin(k / 33.0 * math.pi))
            top = fy - 40 - h
            d.rectangle([x, top, x + 4, fy - 40], fill=shade_ramp(m[0], 0.8))
            d.line([x, top, x, fy - 40], fill=m[1])
            d.polygon([(x, top), (x + 2, top - 3), (x + 4, top)], fill=m[0])
            d.rectangle([x + 1, top + 6, x + 3, top + 8], fill=wl[0])
        d.rectangle([cx - 126, fy - 40, cx + 126, fy - 30], fill=shade_ramp(st[2], 0.9))
        for tier in range(3):
            yy = fy - 8 - tier * 10
            for sx in (-1, 1):
                x0 = cx + sx * (140 + tier * 6); x1 = cx + sx * (230 - tier * 10)
                d.rectangle([min(x0, x1), yy - 8, max(x0, x1), yy], fill=shade_ramp(C(pal['wood'][1]), 1.0))
                for x in range(min(x0, x1), max(x0, x1), 9):
                    d.line([x, yy - 12, x, yy], fill=C(pal['wood'][2]))
    elif R.id == 'bell_heart':
        # inside the Bell: bronze ribs curving up into the dark, rings of inscription on the shell
        Hp = R.H * 16
        for k in range(9):
            r = 60 + k * 26
            d.arc([cx - r, fy - r * 0.9, cx + r, fy + r * 0.9], 180, 360, fill=shade_ramp(m[0], 0.5 + 0.05 * (k % 3)), width=3)
        for k in range(-6, 7):
            x = cx + k * 70
            d.line([x, fy, cx + k * 20, 0], fill=shade_ramp(m[1], 0.55), width=4)
            d.line([x + 2, fy, cx + k * 20 + 2, 0], fill=shade_ramp(m[2], 0.35), width=1)
        for k in range(160):
            a = math.pi + math.pi * k / 159
            r = 150
            px, py = cx + math.cos(a) * r, fy - 10 + math.sin(a) * r * 0.9
            if k % 3: d.point([(px, py)], fill=shade_ramp(m[3], 0.5))
    if R.id == 'warden_garden':
        # the Warden's garden: one colossal dead tree whose roots run under the whole arena
        tx = cx
        for k in range(10):
            a = math.pi + math.pi * (k + 0.5) / 10
            L = rnd.randint(80, 150)
            x0, y0 = tx, fy
            for j in range(8):
                x1 = x0 + math.cos(a) * L / 8 + rnd.randint(-3, 3)
                y1 = fy + 2 + rnd.randint(-2, 1)
                d.line([x0, y0, x1, y1], fill=C(pal['wood'][1]), width=max(1, 4 - j // 2))
                x0, y0 = x1, y1
        for y in range(fy - 150, fy):
            w = 14 + (fy - y) * 0.0 + (12 if y > fy - 14 else 0)
            wob = math.sin(y * 0.08) * 3
            d.line([tx - w / 2 + wob, y, tx + w / 2 + wob, y], fill=C('2a2024'))
            d.point([(tx - w / 2 + wob, y)], fill=C('5a4648'))
            d.point([(tx - w / 2 + wob + 1, y)], fill=C('4a3a3c'))
        def br(px, py, a, L, w, k):
            if k == 0 or L < 4: return
            ex, ey = px + math.cos(a) * L, py + math.sin(a) * L
            d.line([px, py, ex, ey], fill=C('2a2024'), width=max(1, int(w)))
            for j in range(2):
                br(ex, ey, a + rnd.uniform(-0.7, 0.7), L * rnd.uniform(0.65, 0.8), w * 0.7, k - 1)
        for k in range(4):
            br(tx, fy - 150, -math.pi / 2 + (k - 1.5) * 0.5, 40, 6, 6)
        for sx in (-1, 1):   # broken stone gateposts at the garden's edges
            gx = cx + sx * 260
            d.rectangle([gx - 8, fy - 64, gx + 8, fy], fill=C(pal['mid'][1]))
            d.rectangle([gx - 10, fy - 70, gx + 10, fy - 64], fill=C(pal['mid'][2]))

def build_room(r):
    R = Room(r)
    rnd = R.rnd
    Wp, Hp = R.W * 16, R.H * 16
    meta = {'shafts': [], 'windows': [], 'lamps': []}
    for y in range(R.H):
        for x in range(R.W):
            c = R.ch(x, y)
            if c in LAMPS and c != 'W':
                meta['lamps'].append((x * 16 + 8, y * 16 + 4, LAMPS[c]))
    back = Image.new('RGBA', (Wp, Hp), (0, 0, 0, 0))
    if R.interior or any(R.walled(x, y) for y in range(R.H) for x in range(R.W)):
        tex = wall_texture(R.region, random.Random(7))
        tiled = np.tile(tex, (Hp // 64 + 1, Wp // 64 + 1, 1))[:Hp, :Wp].copy()
        arch = Image.fromarray(tiled.astype(np.uint8), 'RGBA')
        d = ImageDraw.Draw(arch)
        interior_arch(R, arch, d, rnd, meta)
        arena(R, arch, d, rnd, meta)
        arr = np.array(arch, np.float32)
        arr = ao_and_light(R, arr, meta)
        mask = np.zeros((R.H, R.W), np.float32)
        for y in range(R.H):
            for x in range(R.W):
                if R.walled(x, y): mask[y, x] = 1
        m = np.kron(mask, np.ones((16, 16), np.float32))
        arr[..., 3] = 255 * m
        back = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), 'RGBA')
    d = ImageDraw.Draw(back)
    if not R.interior:
        if R.id == 'warden_garden':
            arena(R, back, d, rnd, meta)
        exterior_mid(R, d, rnd, meta)
    log = supports(R, d, rnd)
    front = Image.new('RGBA', (Wp, Hp), (0, 0, 0, 0))
    dressing(R, ImageDraw.Draw(front), rnd)
    os.makedirs(os.path.join(OUT, 'v42', 'rooms'), exist_ok=True)
    back.save(os.path.join(OUT, 'v42', 'rooms', R.id + '_back.png'))
    front.save(os.path.join(OUT, 'v42', 'rooms', R.id + '_front.png'))
    meta.pop('lamps')
    json.dump(meta, open(os.path.join(OUT, 'v42', 'rooms', R.id + '.json'), 'w'))
    return log

def build_rooms(only=None):
    for r in ROOMS:
        normalize(r)
    for r in ROOMS:
        if only and r['id'] != only: continue
        log = build_room(r)
        print('room', r['id'], {k: log.count(k) for k in set(log)})


# ================================================================== PARALLAX BACKGROUNDS
BW, BH = 512, 216
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]], np.float32) / 16.0 + 1 / 32.0

def dgrad(stops, h=BH, w=BW, steps=None):
    """vertical gradient with ordered dithering between palette steps (stays pixel-art)."""
    cols = [np.array(C(c)[:3], np.float32) for c in stops]
    n = len(cols) - 1
    t = np.linspace(0, 1, h)[:, None].repeat(w, 1) * n
    i = np.clip(np.floor(t).astype(int), 0, n - 1)
    f = t - i
    yy, xx = np.mgrid[0:h, 0:w]
    th = BAYER[yy % 4, xx % 4]
    pick = (f > th).astype(int)
    idx = np.clip(i + pick, 0, n)
    out = np.zeros((h, w, 4), np.float32)
    for k in range(n + 1):
        out[idx == k, :3] = cols[k]
    out[..., 3] = 255
    return out

def to_img(a):
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), 'RGBA')

def dither_blob(d, cx, cy, rx, ry, col, density=0.5, rnd=None):
    for y in range(int(cy - ry), int(cy + ry) + 1):
        for x in range(int(cx - rx), int(cx + rx) + 1):
            dd = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2
            if dd < 1 and dither_ok(x % BW, y, density * (1 - dd)):
                d.point([(x % BW, y)], fill=col)

def wrap_poly(d, pts, col):
    d.polygon(pts, fill=col)
    d.polygon([(x - BW, y) for x, y in pts], fill=col)
    d.polygon([(x + BW, y) for x, y in pts], fill=col)

def tree(d, x, y, h, col, rnd, spread=1.0, depth=6, w0=3):
    def br(px, py, a, L, w, k):
        if k == 0 or L < 2: return
        ex, ey = px + math.cos(a) * L, py + math.sin(a) * L
        for o in (-BW, 0, BW):
            d.line([px + o, py, ex + o, ey], fill=col, width=max(1, int(w)))
        n = 2 if rnd.random() > 0.25 else 3
        for j in range(n):
            na = a + rnd.uniform(-0.75, 0.75) * spread
            br(ex, ey, na, L * rnd.uniform(0.62, 0.8), w * 0.7, k - 1)
    for o in (-BW, 0, BW):
        d.line([x + o, y, x + o + rnd.randint(-2, 2), y - h * 0.45], fill=col, width=w0)
    br(x + rnd.randint(-2, 2), y - h * 0.45, -math.pi / 2 + rnd.uniform(-0.2, 0.2), h * 0.25, w0 - 1, depth)

def bg_parish():
    rnd = random.Random(11)
    # L0: storm sky over the drowned parish, the cathedral of St. Ulme on its hill
    a = dgrad(['07060c', '0d0b16', '15121f', '1f1a2b', '2a2335', '3a2f40'])
    im = to_img(a); d = ImageDraw.Draw(im)
    for k in range(5):  # heavy cloud banks
        cy = 30 + k * 22
        for j in range(9):
            dither_blob(d, rnd.randint(0, BW), cy + rnd.randint(-8, 8), rnd.randint(40, 90), rnd.randint(6, 12), C(['1c1828', '241f31', '2d2639'][k % 3]), 0.7, rnd)
    dither_blob(d, 352, 52, 26, 22, C('4a4258'), 0.55, rnd)    # moon behind cloud
    dither_blob(d, 352, 52, 12, 11, C('8a8098'), 0.65, rnd)
    hill = [(0, 200)] + [(x, 186 - 10 * math.sin(x / 80.0) - 4 * math.sin(x / 23.0)) for x in range(0, BW + 1, 8)] + [(BW, 200), (BW, BH), (0, BH)]
    d.polygon(hill, fill=C('110f18'))
    # the cathedral: nave, transept, a tall belfry with a faint rose window
    cx = 150; base = 182; col = C('131119')
    d.rectangle([cx - 60, base - 46, cx + 60, base], fill=col)
    d.polygon([(cx - 62, base - 46), (cx, base - 70), (cx + 62, base - 46)], fill=col)
    d.rectangle([cx - 12, base - 118, cx + 12, base - 40], fill=col)
    d.polygon([(cx - 14, base - 118), (cx, base - 158), (cx + 14, base - 118)], fill=col)
    for sx in (-50, 50):
        d.rectangle([cx + sx - 6, base - 78, cx + sx + 6, base - 40], fill=col)
        d.polygon([(cx + sx - 7, base - 78), (cx + sx, base - 98), (cx + sx + 7, base - 78)], fill=col)
    for k in range(-40, 41, 16):   # flying buttresses
        d.line([cx + k, base - 46, cx + k + (8 if k > 0 else -8), base - 20], fill=col, width=2)
    d.ellipse([cx - 5, base - 108, cx + 5, base - 98], fill=C('6a4a3a'))   # belfry window, a dim ember
    d.point([(cx, base - 103)], fill=C('c08a4a'))
    d.ellipse([cx - 9, base - 66, cx + 9, base - 48], fill=C('2a2030'))
    for k in range(6):
        a2 = k * math.pi / 3
        d.point([(cx + math.cos(a2) * 5, base - 57 + math.sin(a2) * 5)], fill=C('5a3a48'))
    im.save(os.path.join(OUT, 'bg', 'parish_0.png'))
    # L1: the town in the rain: steep roofs, spires, very few lit windows
    im = Image.new('RGBA', (BW, BH), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    x = 0; colb = C('1a1722'); edge = C('262232')
    while x < BW:
        w = rnd.randint(18, 38); h = rnd.randint(30, 64)
        top = 196 - h
        d.rectangle([x, top, x + w, BH], fill=colb)
        if rnd.random() > 0.2:
            d.polygon([(x - 2, top), (x + w / 2, top - w * rnd.uniform(0.6, 0.95)), (x + w + 2, top)], fill=colb)
            d.line([(x - 2, top), (x + w / 2, top - w * 0.6)], fill=edge)
        if rnd.random() > 0.8:
            sx = x + w // 2
            d.polygon([(sx - 4, top - w * 0.6), (sx, top - w * 0.6 - 34), (sx + 4, top - w * 0.6)], fill=colb)
        for yy in range(top + 6, 200, 11):
            for xx in range(x + 4, x + w - 3, 8):
                if rnd.random() > 0.9:
                    d.rectangle([xx, yy, xx + 2, yy + 3], fill=C('c8924a'))
        x += w + rnd.randint(-4, 3)
    # rain haze over the lower town
    a = np.array(im, np.float32)
    yy = np.arange(BH)[:, None]
    haze = np.clip((yy - 150) / 60.0, 0, 1)
    a[..., :3] = a[..., :3] * (1 - 0.35 * haze[..., None]) + np.array([40, 36, 52], np.float32) * 0.35 * haze[..., None]
    to_img(a).save(os.path.join(OUT, 'bg', 'parish_1.png'))
    # L2: near rooftops and a gargoyle against the rain (shown at 60%)
    im = Image.new('RGBA', (BW, BH), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    col = C('0d0b12')
    for x0 in (40, 300):
        d.rectangle([x0, 170, x0 + 90, BH], fill=col)
        d.polygon([(x0 - 4, 170), (x0 + 45, 132), (x0 + 94, 170)], fill=col)
        d.rectangle([x0 + 62, 134, x0 + 70, 152], fill=col)
        d.polygon([(x0 + 88, 168), (x0 + 104, 160), (x0 + 108, 164), (x0 + 96, 172)], fill=col)  # gargoyle
    im.save(os.path.join(OUT, 'bg', 'parish_2.png'))

def bg_orchard():
    rnd = random.Random(22)
    # L0: ash-veiled dusk: a low pale sun, smoke bands, far hills with a chapel
    a = dgrad(['2a2028', '3b2c33', '563e3e', '7a5648', '9a6e55', 'a8806a'])
    im = to_img(a); d = ImageDraw.Draw(im)
    dither_blob(d, 330, 150, 60, 40, C('b88e6e'), 0.45, rnd)
    d.ellipse([312, 132, 348, 168], fill=C('d8b08a'))
    d.ellipse([318, 138, 342, 162], fill=C('e8c8a0'))
    for k in range(6):   # ash bands drifting across the sun
        y = 70 + k * 16
        for j in range(6):
            dither_blob(d, rnd.randint(0, BW), y + rnd.randint(-5, 5), rnd.randint(50, 110), rnd.randint(3, 6), C(['4a3638', '5e4542', '6e5048'][k % 3]), 0.6, rnd)
    hill = [(x, 178 - 12 * math.sin(x / 70.0 + 1) - 6 * math.sin(x / 31.0)) for x in range(0, BW + 1, 4)]
    d.polygon([(0, BH)] + hill + [(BW, BH)], fill=C('5a4040'))
    # a far chapel and a dead windmill on the ridge
    d.rectangle([84, 150, 100, 168], fill=C('4a3436')); d.polygon([(82, 150), (92, 136), (102, 150)], fill=C('4a3436'))
    d.rectangle([90, 128, 93, 136], fill=C('4a3436'))
    d.rectangle([430, 146, 438, 172], fill=C('4a3436'))
    for k in range(4):
        aa = k * math.pi / 2 + 0.4
        d.line([434, 148, 434 + math.cos(aa) * 16, 148 + math.sin(aa) * 16], fill=C('4a3436'), width=2)
    im.save(os.path.join(OUT, 'bg', 'orchard_0.png'))
    # L1: rows of orchard trees in the haze
    im = Image.new('RGBA', (BW, BH), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.rectangle([0, 192, BW, BH], fill=C('4a3638'))
    for k in range(14):
        x = k * 37 + rnd.randint(-8, 8)
        tree(d, x, 194, rnd.randint(70, 95), C('4a3638'), rnd, 0.9, 5, 3)
    im.save(os.path.join(OUT, 'bg', 'orchard_1.png'))
    # L2: nearer gnarled trunks with tied ribbons, a fence (shown at 60%)
    im = Image.new('RGBA', (BW, BH), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    col = C('241a1c')
    d.rectangle([0, 204, BW, BH], fill=col)
    for k in range(5):
        x = 50 + k * 104 + rnd.randint(-14, 14)
        tree(d, x, 206, rnd.randint(120, 150), col, rnd, 1.1, 6, 5)
        d.line([x + 9, 150, x + 10, 160], fill=C('6a2a2a')); d.line([x + 11, 150, x + 13, 158], fill=C('6a2a2a'))
    for x in range(0, BW, 22):
        d.rectangle([x, 190, x + 2, 206], fill=col)
    d.line([0, 196, BW, 196], fill=col)
    im.save(os.path.join(OUT, 'bg', 'orchard_2.png'))

def bg_reservoir():
    rnd = random.Random(33)
    # L0: the drowned cistern: vaults receding into jade dark, a far grate of daylight
    a = dgrad(['020708', '041012', '07191c', '0b2428', '0f2e31', '0a2224'])
    im = to_img(a); d = ImageDraw.Draw(im)
    for k in range(8):
        x = k * 64 + 32
        d.rectangle([x - 6, 40, x + 6, 200], fill=C('071416'))
        d.arc([x - 32, 10, x + 32, 74], 180, 360, fill=C('0a1c1f'), width=4)
    for x in range(200, 312, 6):
        d.line([x, 0, x, 20], fill=C('2a5a58'))
    a = np.array(im, np.float32)
    yy, xx = np.mgrid[0:BH, 0:BW]
    beam = np.clip(1 - np.abs(xx - 256 - (yy * 0.35)) / (40 + yy * 0.3), 0, 1) * np.clip(1 - yy / 200.0, 0, 1)
    a[..., :3] += beam[..., None] * np.array([30, 60, 58], np.float32)
    to_img(a).save(os.path.join(OUT, 'bg', 'reservoir_0.png'))
    im = Image.new('RGBA', (BW, BH), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    for k in range(5):
        x = k * 110 + 40
        d.rectangle([x - 9, 0, x + 9, BH], fill=C('081517'))
        d.rectangle([x - 12, 0, x + 12, 8], fill=C('0b1d20'))
        for yy in range(20, BH, 30):
            d.line([x - 9, yy, x + 9, yy], fill=C('0d2225'))
    d.rectangle([0, 196, BW, BH], fill=C('0a2a2c'))
    for x in range(0, BW, 3):
        if rnd.random() > 0.6: d.point([(x, 196)], fill=C('3a8a84'))
    im.save(os.path.join(OUT, 'bg', 'reservoir_1.png'))
    im = Image.new('RGBA', (BW, BH), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    for k in range(3):
        x = k * 180 + 60
        d.rectangle([x, 0, x + 6, BH], fill=C('040b0c'))
        d.rectangle([x - 40, 30 + k * 20, x + 46, 36 + k * 20], fill=C('040b0c'))
    im.save(os.path.join(OUT, 'bg', 'reservoir_2.png'))

def bg_underchoir():
    rnd = random.Random(44)
    a = dgrad(['050203', '0b0405', '120608', '1a090c', '220c10', '1a080b'])
    im = to_img(a); d = ImageDraw.Draw(im)
    # a vast organ of pipes in the dark, lit from below by a thousand candles
    for k in range(40):
        x = 160 + k * 5 + rnd.randint(-1, 1)
        h = 40 + int(70 * math.sin(k / 39.0 * math.pi)) + rnd.randint(0, 10)
        d.rectangle([x, 200 - h - 40, x + 3, 200], fill=C('2a1410'))
        d.point([(x + 1, 200 - h - 40)], fill=C('5a3a1c'))
        d.line([x, 200 - h - 40, x, 200], fill=C('3a1e14'))
    for k in range(120):
        x, y = rnd.randint(0, BW - 1), rnd.randint(150, 210)
        d.point([(x, y)], fill=C(rnd.choice(['c8924a', '8a5a2a', 'e6c46a'])))
    im.save(os.path.join(OUT, 'bg', 'underchoir_0.png'))
    im = Image.new('RGBA', (BW, BH), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    for k in range(4):
        x = k * 128 + 64
        d.rectangle([x - 10, 0, x + 10, BH], fill=C('150709'))
        d.line([x - 10, 0, x - 10, BH], fill=C('2a1014'))
    im.save(os.path.join(OUT, 'bg', 'underchoir_1.png'))
    im = Image.new('RGBA', (BW, BH), (0, 0, 0, 0))
    im.save(os.path.join(OUT, 'bg', 'underchoir_2.png'))

def bg_lastbell():
    rnd = random.Random(55)
    a = dgrad(['040309', '08061a', '0e0b26', '151133', '1c1740', '120f2a'])
    im = to_img(a); d = ImageDraw.Draw(im)
    for k in range(70):
        d.point([(rnd.randint(0, BW - 1), rnd.randint(0, 120))], fill=C(rnd.choice(['6a78c8', 'a6b8ff', '3a3a6a'])))
    # inside the tower: the great bell hangs in the dark, its frame and ropes
    cx = 256
    d.rectangle([cx - 90, 20, cx + 90, 26], fill=C('1a1530'))
    for sx in (-80, 80): d.rectangle([cx + sx - 4, 20, cx + sx + 4, BH], fill=C('15112a'))
    d.polygon([(cx - 40, 150), (cx - 34, 60), (cx - 20, 44), (cx + 20, 44), (cx + 34, 60), (cx + 40, 150), (cx + 48, 160), (cx - 48, 160)], fill=C('1e1830'))
    d.line([cx - 48, 160, cx + 48, 160], fill=C('5a4a3a'))
    d.line([cx - 40, 150, cx - 34, 60], fill=C('2c2442'))
    for sx in (-60, 60):
        for y in range(26, 200, 2): d.point([(cx + sx + (y // 4) % 2, y)], fill=C('3a3050'))
    im.save(os.path.join(OUT, 'bg', 'lastbell_0.png'))
    im = Image.new('RGBA', (BW, BH), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    for k in range(3):
        cx, cy, r = 80 + k * 170, 60 + k * 30, 30 + k * 6
        d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=C('16122a'), width=4)
        for j in range(8):
            aa = j * math.pi / 4
            d.line([cx, cy, cx + math.cos(aa) * r, cy + math.sin(aa) * r], fill=C('16122a'), width=2)
    im.save(os.path.join(OUT, 'bg', 'lastbell_1.png'))
    im = Image.new('RGBA', (BW, BH), (0, 0, 0, 0))
    im.save(os.path.join(OUT, 'bg', 'lastbell_2.png'))

def build_bgs():
    bg_parish(); bg_orchard(); bg_reservoir(); bg_underchoir(); bg_lastbell()
    print('bgs ok')

# ================================================================== FOREGROUND STRIPS
FW = 768
def build_fg():
    """near-camera silhouettes: low shapes along the bottom edge and a few things hanging from the top.
    Kept to the outer bands of the screen so they frame the play without hiding it."""
    for region, pal in PAL.items():
        rnd = random.Random(900 + len(region))
        im = Image.new('RGBA', (FW, BH), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
        col = shade_ramp(C(pal['wall'][0]), 0.55)
        col2 = shade_ramp(C(pal['wall'][1]), 0.7)
        x = 0
        while x < FW:
            w = rnd.randint(30, 90)
            if region == 'orchard':
                for k in range(w // 3):   # tall dry grass and thistles
                    gx = x + k * 3 + rnd.randint(0, 2); h = rnd.randint(6, 20)
                    d.line([gx, BH, gx + rnd.randint(-3, 3), BH - h], fill=col)
                    if rnd.random() > 0.9: d.ellipse([gx - 2, BH - h - 3, gx + 2, BH - h + 1], fill=col)
            elif region == 'parish':
                if rnd.random() > 0.5:    # a toppled headstone / rubble heap
                    d.polygon([(x, BH), (x + 6, BH - 10), (x + 18, BH - 14), (x + 26, BH - 6), (x + 34, BH)], fill=col)
                else:                     # iron railing
                    for gx in range(x, x + w, 6):
                        d.line([gx, BH, gx, BH - 16], fill=col); d.point([(gx, BH - 17)], fill=col)
                    d.line([x, BH - 12, x + w, BH - 12], fill=col)
            elif region == 'reservoir':
                d.rectangle([x, BH - 8, x + w, BH], fill=col)
                if rnd.random() > 0.5:
                    d.ellipse([x + w // 2 - 8, BH - 22, x + w // 2 + 8, BH - 6], outline=col, width=3)
            elif region == 'underchoir':
                for k in range(rnd.randint(2, 5)):   # candle stubs and bones
                    cx = x + rnd.randint(0, w); h = rnd.randint(5, 14)
                    d.rectangle([cx, BH - h, cx + 3, BH], fill=col)
                d.polygon([(x, BH), (x + w // 2, BH - 7), (x + w, BH)], fill=col)
            else:
                d.rectangle([x, BH - 6, x + w, BH], fill=col)
                if rnd.random() > 0.5:
                    d.rectangle([x + 4, BH - 26, x + 9, BH], fill=col)
            x += w + rnd.randint(60, 180)
        # hanging from above: chains, roots, ropes, cloth (one or two per strip width)
        for k in range(3):
            hx = rnd.randint(40, FW - 40); L = rnd.randint(14, 34)
            if region == 'orchard':
                xx = hx
                for yy in range(L):
                    d.point([(xx, yy)], fill=col); d.point([(xx + 1, yy)], fill=col)
                    if rnd.random() > 0.7: xx += rnd.choice([-1, 1])
            elif region == 'underchoir':
                d.polygon([(hx - 8, 0), (hx + 8, 0), (hx + 6, L), (hx + 2, L - 4), (hx - 3, L + 2), (hx - 7, L - 3)], fill=col2)
            else:
                for yy in range(0, L, 3):
                    d.rectangle([hx - 1, yy, hx + 1, yy + 3], outline=col)
        save_img(im, 'v42/fg_%s.png' % region)
    print('fg ok')

# ================================================================== FINALE CLOSE-UPS & DAWN (4.2 redraws)
def eda_face42(frame):
    """Eda grown, inside the Bell, 160x120 (same frames as 4.1): 0 eyes closed singing · 1 opening · 2 tears ·
    3 a small smile · 4 singing the high part · 5 dissolving. Hair now falls and frames her face; only the
    ends lift in the Bell's current."""
    import gen_v41 as V
    SK, HR, SP = V.SKIN, V.EDA_HAIR, V.SPEC
    c = Canvas(160, 120)
    cx, cy = 80, 58
    # back hair: one mass behind the head, falling past the shoulders, the ends drifting up to the right
    back = [(52, 46), (56, 30), (70, 21), (90, 20), (106, 27), (115, 42), (118, 60), (121, 78), (128, 92), (140, 101),
            (152, 104), (147, 110), (134, 110), (124, 104), (120, 119), (44, 119), (42, 110), (33, 113), (29, 108),
            (39, 100), (45, 86), (48, 66)]
    c.poly(back, HR[1])
    rnd = random.Random(12)
    sc = Canvas(160, 120)
    for k in range(22):          # strands following the fall of the hair
        t = k / 21.0
        x0 = 58 + t * 50; y0 = 24 + abs(t - 0.5) * 8
        ex = 36 + t * 112 + (12 if t > 0.6 else 0); ey = 118 - (14 if t > 0.75 else 0) - (t - 0.75) * 40 * (t > 0.75)
        mx = (x0 + ex) / 2 + (6 if t > 0.5 else -6); my = (y0 + ey) / 2
        prev = (x0, y0)
        for j in range(1, 13):
            q = j / 12.0
            x = (1 - q) ** 2 * x0 + 2 * (1 - q) * q * mx + q * q * ex
            y = (1 - q) ** 2 * y0 + 2 * (1 - q) * q * my + q * q * ey
            sc.line(prev[0], prev[1], x, y, HR[0] if k % 2 else HR[2])
            prev = (x, y)
    for y in range(120):
        for x in range(160):
            q = sc.get(x, y)
            if q[3] and c.get(x, y) == HR[1]:
                c.px(x, y, q)
    # dress of light and the neck
    c.poly([(36, 120), (58, 100), (102, 100), (126, 120)], SP[1])
    c.poly([(56, 120), (68, 104), (94, 104), (106, 120)], SP[2])
    c.poly([(70, 82), (90, 82), (92, 104), (68, 104)], SK[1])
    c.poly([(70, 84), (84, 84), (82, 100), (70, 100)], SK[2])
    # face, three-quarter to the left: a long oval with a narrower chin
    c.ellipse(cx, cy - 2, 21, 26, SK[2])
    c.poly([(cx - 17, cy + 6), (cx + 18, cy + 4), (cx + 8, cy + 25), (cx - 3, cy + 29), (cx - 11, cy + 22)], SK[2])
    # shadow side (light comes from the Bell, up-left): a narrow soft core down the right cheek
    c.poly([(cx + 15, cy - 16), (cx + 21, cy - 6), (cx + 19, cy + 6), (cx + 9, cy + 24), (cx + 11, cy + 10), (cx + 14, cy - 2)], SK[1])
    for y in range(cy - 16, cy + 22):
        for x in range(cx + 10, cx + 15):
            if dither_ok(x, y, 0.45) and c.get(x, y) == SK[2]:
                c.px(x, y, SK[1])
    # forehead and cheekbone light
    for y in range(cy - 20, cy + 12):
        for x in range(cx - 16, cx + 2):
            dd = math.hypot((x - (cx - 7)) / 9.0, (y - (cy - 12)) / 6.0)
            dd2 = math.hypot((x - (cx - 12)) / 4.0, (y - (cy + 6)) / 3.0)
            if c.get(x, y) == SK[2] and (dither_ok(x, y, max(0.0, 0.7 - dd * 0.7)) or dither_ok(x, y, max(0.0, 0.6 - dd2 * 0.6))):
                c.px(x, y, SK[3])
    for y in range(cy + 9, cy + 15):
        for x in range(cx - 16, cx - 8):
            if c.get(x, y) == SK[2] and dither_ok(x, y, 0.4):
                c.px(x, y, H('d99080'))
    # nose, lips, chin
    c.line(cx - 4, cy - 2, cx - 7, cy + 9, SK[1])
    c.px(cx - 8, cy + 10, SK[0]); c.px(cx - 5, cy + 11, SK[1]); c.line(cx - 6, cy + 10, cx - 3, cy + 11, SK[1])
    c.line(cx - 7, cy + 15, cx + 1, cy + 15, SK[1])
    c.line(cx - 3, cy + 26, cx + 4, cy + 25, SK[1])
    # front hair: a parted fringe and a curtain down each side of the face
    c.poly([(56, 46), (60, 30), (74, 22), (92, 22), (104, 30), (106, 42), (99, 38), (94, 31), (86, 36), (80, 30), (72, 37),
            (66, 33), (61, 44), (58, 60), (57, 78), (60, 92), (52, 94), (49, 70)], HR[2])
    c.poly([(104, 30), (108, 44), (106, 62), (104, 80), (110, 94), (114, 80), (112, 56), (110, 36)], HR[2])
    for k in range(6):
        c.line(62 + k * 7, 26 + abs(k - 2.5), 60 + k * 7 - (k < 3) * 2, 38 + k % 2 * 2, HR[3])
    c.line(58, 48, 57, 80, HR[3]); c.line(60, 52, 59, 74, HR[1])
    c.line(108, 46, 107, 78, HR[1])
    # eyes and brows
    ex = [(cx - 11, cy - 2), (cx + 7, cy - 3)]
    for i, (x, y) in enumerate(ex):
        rx = 4 if i == 0 else 3      # far eye is a little narrower (three-quarter view)
        if frame in (0, 5):
            c.line(x - rx, y, x + rx, y - 1, HR[0], 2)
            c.line(x - rx + 1, y + 1, x + rx - 1, y + 1, SK[1])
        else:
            op = 2 if frame == 1 else 3
            c.ellipse(x, y, rx + 1, op, H('f2ece4'))
            c.ellipse(x - 1, y, 2, min(op, 2), H('4a6a3a'))
            c.px(x - 1, y, H('141414')); c.px(x - 2, y - 1, H('ffffff'))
            c.line(x - rx - 1, y - op - 1, x + rx, y - op - 2, HR[0])
            c.px(x - rx - 2, y - op, HR[0])
        # soft brows: arched, the inner ends lifted (sorrow, not anger); higher still when she weeps
        lift = 1 if frame in (2, 3) else 0
        inner = x + rx + 1 if i == 0 else x - rx - 1
        outer = x - rx - 1 if i == 0 else x + rx + 1
        c.line(outer, y - 6, x, y - 8 - lift, HR[0])
        c.line(x, y - 8 - lift, inner, y - 8 - lift * 2, HR[0])
    if frame in (0, 4):
        c.ellipse(cx - 3, cy + 19, 3, 2 + (1 if frame == 4 else 0), H('5a2224'))
        c.line(cx - 6, cy + 17, cx, cy + 17, H('b06a60'))
    elif frame == 3:
        c.line(cx - 7, cy + 19, cx + 2, cy + 19, H('8a3a3a')); c.px(cx - 8, cy + 18, H('8a3a3a')); c.px(cx + 3, cy + 18, H('8a3a3a'))
        c.line(cx - 6, cy + 20, cx + 1, cy + 20, H('c08070'))
    else:
        c.line(cx - 6, cy + 19, cx + 1, cy + 19, H('8a4a40')); c.line(cx - 5, cy + 20, cx, cy + 20, H('c08070'))
    o = Canvas(160, 120); o.paste(outline(c.img), 0, 0)
    if frame == 2:
        for (x, y) in ex:
            o.line(x - 1, y + 4, x - 2, y + 15, (170, 210, 255, 255), 1); o.px(x - 2, y + 16, (230, 244, 255, 255))
    # the Bell's light: a cool rim on the left edge of every form, and a few motes caught in the hair
    for y in range(120):
        for x in range(160):
            p = o.get(x, y)
            if p[3] and p != OUTLINE:
                o.px(x, y, (206, 216, 255, 255))
                if o.get(x + 1, y)[3]: o.px(x + 1, y, lerp_c(o.get(x + 1, y), (206, 216, 255, 255), 0.4))
                break
    for k in range(14):
        x, y = rnd.randint(40, 150), rnd.randint(18, 112)
        if o.get(x, y)[3]: o.px(x, y, (232, 238, 255, 255))
    if frame == 5:
        rnd2 = random.Random(9)
        for y in range(120):
            for x in range(160):
                p = o.get(x, y)
                if p[3] and rnd2.random() < 0.45 + 0.3 * (x / 160.0):
                    o.px(x, y, (232, 238, 255, 255) if rnd2.random() < 0.5 else (0, 0, 0, 0))
    return o

def _hand(c, wx, wy, d, cols, gap_curl, light=False):
    """a reaching hand, wrist at (wx, wy), pointing d (+1 right / -1 left). cols = [dark, mid, light, highlight]."""
    dk, md, lt, hl = cols
    # palm seen from the side/back: wider toward the knuckles
    palm = [(wx, wy - 5), (wx + d * 13, wy - 7), (wx + d * 15, wy + 3), (wx + d * 3, wy + 6), (wx, wy + 5)]
    c.poly(palm, md)
    c.line(wx + d * 2, wy - 5, wx + d * 13, wy - 7, lt)
    for kk in range(3):   # tendons on the back of the hand
        c.line(wx + d * 3, wy - 3 + kk * 2, wx + d * 12, wy - 5 + kk * 3, lt if kk == 0 else md)
    # four fingers, longest in the middle, a slight droop, knuckle shading
    lens = [12, 14, 13, 10]
    for f in range(4):
        by = wy - 6 + f * 3
        L = max(4, lens[f] - gap_curl)
        x0 = wx + d * 14; x1 = x0 + d * L * 0.55; x2 = x0 + d * L
        y1 = by + 0.5 + f * 0.2; y2 = by + 1.5 + f * 0.4
        c.line(x0, by, x1, y1, md, 3)
        c.line(x1, y1, x2, y2, md, 2)
        c.line(x0, by - 1, x2, y2 - 1, lt)
        c.px(x1, y1 + 1, dk)
        if not light:
            c.px(x2, y2 - 1, hl)
    # thumb tucked under, reaching forward
    c.line(wx + d * 5, wy + 5, wx + d * 13, wy + 8, md, 3)
    c.line(wx + d * 13, wy + 8, wx + d * 17, wy + 7, md, 2)
    c.line(wx + d * 6, wy + 4, wx + d * 16, wy + 6, lt)

def hands42(frame):
    """Two hands reaching across the dark, 200x100: his (left) wrapped, hers (right) made of light.
    0..3: apart -> nearer -> fingertips touch -> holding."""
    import gen_v41 as V
    c = Canvas(200, 100)
    gap = [44, 26, 9, 2][frame]
    curl = [0, 0, 1, 5][frame]
    hx = 72 - gap; ex = 128 + gap
    # his sleeve: heavy travelling cloth with folds, then the bandaged wrist
    cl = V.IL_CLOTH
    c.poly([(0, 72), (0, 40), (hx - 22, 44), (hx - 14, 47), (hx - 14, 60), (hx - 24, 62)], cl[1])
    for k in range(5):
        x = 14 + k * (hx - 30) / 5
        c.line(x, 42 + k * 0.6, x + 8, 64 - k * 0.4, cl[0])
        c.line(x + 2, 42 + k * 0.6, x + 10, 64 - k * 0.4, cl[2])
    c.line(0, 41, hx - 22, 44, cl[3])
    c.poly([(hx - 15, 47), (hx, 46), (hx, 58), (hx - 15, 59)], H('bfb293'))
    for k in range(4):
        c.line(hx - 14 + k * 4, 46, hx - 11 + k * 4, 59, H('8a7f68'))
    _hand(c, hx, 52, 1, [V.SKIN[0], V.SKIN[1], V.SKIN[2], V.SKIN[3]], curl)
    # her arm: light given a shape, dithered at the edges, brightest at the fingertips
    sp = V.SPEC
    c.poly([(200, 70), (200, 40), (ex + 18, 44), (ex + 2, 46), (ex + 2, 58), (ex + 18, 62)], sp[1])
    for y in range(40, 72):
        for x in range(ex, 200):
            p = c.get(x, y)
            if p[3] and p[:3] == sp[1][:3] and dither_ok(x, y, max(0.0, 0.55 - (x - ex) / 150.0)):
                c.px(x, y, sp[2])
    _hand(c, ex, 52, -1, [sp[0], sp[2], sp[3], sp[3]], curl, True)
    o = Canvas(200, 100); o.paste(outline(c.img), 0, 0)
    if frame >= 2:
        V.glow_disc(o, (hx + ex) // 2, 51, 24 + frame * 7, (255, 240, 200, 255), 0.9)
    rnd = random.Random(frame)
    for k in range(10 + frame * 6):   # motes shed by her hand
        x = rnd.randint(ex - 10, 200); y = rnd.randint(36, 76)
        o.px(x, y, (232, 238, 255, 255))
    return o

def dawn42():
    """Orvela at sunrise for the finale epilogues (560x240, three layers)."""
    import gen_v41 as V
    W2, H2 = 560, 240
    rnd = random.Random(42)
    far = Canvas(W2, H2); mid_c = Canvas(W2, H2); near = Canvas(W2, H2)
    V.sky(far, 0, 0, W2, H2, H('2c3866'), H('f2b07e'))
    # sun rays fanning from behind the far belfry, dithered
    sx, sy = 300, 178
    for y in range(0, H2):
        for x in range(0, W2):
            a = math.atan2(y - sy, x - sx)
            ray = 0.5 + 0.5 * math.sin(a * 22.0)
            dd = math.hypot(x - sx, y - sy)
            lvl = ray * max(0.0, 1 - dd / 300.0) * 0.45
            if y < sy and dither_ok(x, y, lvl):
                p = far.get(x, y)
                far.px(x, y, lerp_c(p, H('ffe2b0'), 0.35))
    V.glow_disc(far, sx, sy, 150, H('ffe0a0'), 0.9)
    far.ellipse(sx, sy + 6, 20, 20, H('fff4d8'))
    for k in range(5):   # long low clouds lit from beneath
        y = 70 + k * 18; x0 = rnd.randint(-40, W2)
        for j in range(3):
            far.ellipse(x0 + j * 50, y, 60, 4, H('d89a88') if k % 2 else H('b07a88'))
            far.rect(x0 + j * 50 - 50, y + 3, 100, 1, H('ffd0a0'))
    V.roofs(far, 192, W2, H('7a6a86'), rnd, 16, 50, 30, 60)
    # the cathedral and the far belfry, in haze
    far.rect(150, 120, 90, 75, H('6e5e80')); far.poly([(146, 120), (195, 96), (244, 120)], H('6e5e80'))
    far.rect(420, 58, 26, 135, H('6a5a7c')); far.poly([(414, 58), (433, 16), (452, 58)], H('6a5a7c'))
    far.ellipse(433, 80, 7, 8, H('c8924a'))
    for k in range(7):   # birds leaving the belfry
        bx, by = 360 + rnd.randint(-60, 80), 40 + rnd.randint(0, 50)
        far.line(bx - 2, by, bx, by + 1, H('4a3a52')); far.line(bx, by + 1, bx + 2, by, H('4a3a52'))
    # mid: the street's houses, timber-framed, chimneys smoking, windows lit
    x = -6
    while x < W2:
        bw = rnd.randint(36, 70); bh = rnd.randint(50, 96)
        base = 206
        col = rnd.choice([H('3e3450'), H('44384e'), H('3a3248'), H('483a50')]); edge = H('5a4a6a')
        mid_c.rect(x, base - bh, bw, bh + 40, col)
        mid_c.poly([(x - 3, base - bh), (x + bw // 2, base - bh - bw * 0.6), (x + bw + 3, base - bh)], col)
        mid_c.line(x - 3, base - bh, x + bw // 2, base - bh - bw * 0.6, edge)
        beam = H('2c2440')
        mid_c.rect(x, base - bh, 2, bh + 40, beam); mid_c.rect(x + bw - 2, base - bh, 2, bh + 40, beam)
        floor_i = 0
        for yy in range(base - bh + 10, base - 14, 22):
            mid_c.line(x, yy - 4, x + bw, yy - 4, beam)
            if floor_i % 2 == 0:     # timber cross-bracing on alternate storeys
                mid_c.line(x + 2, yy - 4, x + bw // 3, yy + 16, beam)
                mid_c.line(x + bw - 3, yy - 4, x + bw * 2 // 3, yy + 16, beam)
            nwin = rnd.choice([1, 1, 2, 2, 3])
            slots = sorted(rnd.sample(range(max(1, (bw - 12) // 12)), min(nwin, max(1, (bw - 12) // 12))))
            for si in slots:
                xx = x + 8 + si * 12
                lit = rnd.random() < 0.3
                mid_c.rect(xx - 1, yy - 1, 7, 10, H('231c30'))
                mid_c.rect(xx, yy, 5, 8, H('ffd890') if lit else H('2a2238'))
                mid_c.line(xx + 2, yy, xx + 2, yy + 7, H('231c30')); mid_c.line(xx, yy + 4, xx + 4, yy + 4, H('231c30'))
                if lit:
                    mid_c.line(xx, yy + 7, xx + 4, yy + 7, H('c89850'))
            floor_i += 1
        if rnd.random() > 0.4:
            chx = x + bw * 0.7
            mid_c.rect(chx, base - bh - bw * 0.42, 5, 14, col)
            for k in range(8):
                mid_c.ellipse(chx + 2 + k * 2, base - bh - bw * 0.42 - 4 - k * 5, 2 + k * 0.4, 2, H('9a8aa0'))
        x += bw + rnd.randint(0, 4)
    for i in range(5):     # the parish steps, worn in the middle
        y = 190 + i * 6
        mid_c.rect(150 - i * 10, y, 260 + i * 20, 6, (78 + i * 6, 68 + i * 5, 80 + i * 4, 255))
        mid_c.rect(150 - i * 10, y, 260 + i * 20, 1, (120 + i * 6, 104 + i * 5, 110, 255))
    mid_c.rect(0, 220, W2, 20, H('4a4250'))
    for x in range(0, W2, 9):
        mid_c.line(x, 221, x + 4, 239, H('3e3846'))
    # near: two street lamps still burning, a railing
    for lx in (62, 498):
        near.rect(lx, 70, 4, 170, H('1a1620')); near.rect(lx - 8, 64, 20, 5, H('1a1620'))
        near.rect(lx - 6, 69, 4, 9, H('ffcf7a')); near.rect(lx + 6, 69, 4, 9, H('ffcf7a'))
        V.glow_disc(near, lx + 2, 74, 22, H('ffd890'), 0.7)
    for x in range(0, 120, 6):
        near.line(x, 240, x, 214, H('15121c'))
    near.line(0, 220, 120, 220, H('15121c'))
    return far, mid_c, near

def build_finale():
    sh = Sheet('edaface', 160, 120, (80, 60))
    sh.add_anim('face', [eda_face42(i) for i in range(6)], 1, False)
    register('edaface', sh.save('v41'))
    sh = Sheet('hands2', 200, 100, (100, 50))
    sh.add_anim('meet', [hands42(i) for i in range(4)], 1, False)
    register('hands2', sh.save('v41'))
    f, m, n = dawn42()
    save_img(f, 'v41/dawn_0.png'); save_img(m, 'v41/dawn_1.png'); save_img(n, 'v41/dawn_2.png')
    write_meta()
    print('finale ok')

if __name__ == '__main__':
    what = sys.argv[1] if len(sys.argv) > 1 else 'all'
    only = sys.argv[2] if len(sys.argv) > 2 else None
    if what in ('tiles', 'all'): build_tiles()
    if what in ('rooms', 'all'): build_rooms(only)
    if what in ('bg', 'all'): build_bgs()
    if what in ('fg', 'all'): build_fg()
    if what in ('finale', 'all'): build_finale()
