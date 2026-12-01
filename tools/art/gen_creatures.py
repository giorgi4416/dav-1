"""Enemies, NPCs and bosses of Orvela. Each design is a small procedural painter
driven by a time/pose parameter so every animation has real motion."""
import math
from pix import *

H = hexc
WAX = [H('5c5143'), H('9d8f72'), H('d9cca5'), H('f6efd6')]
FLAME = [H('8a2c12'), H('e0661f'), H('ffc24a'), H('fff6c8')]
ASH = [H('1b1719'), H('342e31'), H('544b4c'), H('857a77')]
EMBER = H('ff7a2e')
GLASS = [H('12303a'), H('1f5560'), H('3e8f92'), H('8fe0d6'), H('e8fffb')]
ROBE = [H('1d1620'), H('302432'), H('4a3747')]
CRIM = [H('3a0f16'), H('6d1a22'), H('a8323a')]
IVORY = [H('6e6658'), H('b9b09a'), H('ece4cc')]
BRONZE = [H('3a2614'), H('6f4a22'), H('a8773a'), H('dcb46a')]
SPEC = [H('2b2a5a'), H('5a63b8'), H('a6b8ff'), H('e8eeff')]

def finish(c, extra=None):
    o = Canvas(c.w, c.h)
    o.paste(outline(c.img), 0, 0)
    if extra: extra(o)
    return o

def flame(c, x, y, t, s=1.0):
    h = int((4 + math.sin(t * 7) * 1.2) * s)
    for i in range(h):
        w = max(0, int((h - i) * 0.45 * s))
        col = FLAME[3] if i < h * 0.3 else (FLAME[2] if i < h * 0.6 else FLAME[1])
        sway = int(round(math.sin(t * 5 + i * 0.6) * (i / max(1, h)) * 1.5))
        c.rect(x - w // 2 + sway, y - i, max(1, w), 1, col)

def glow(c, x, y, r, col, a=90):
    for yy in range(-r, r + 1):
        for xx in range(-r, r + 1):
            d = math.hypot(xx, yy) / r
            if d <= 1 and dither_ok(x + xx, y + yy, (1 - d) * 0.8):
                old = c.get(x + xx, y + yy)
                if old[3] == 0: c.px(x + xx, y + yy, (col[0], col[1], col[2], a))

def dissolve(img_c, k, seed=3):
    """Death dissolve: remove pixels progressively, drift some upward as motes."""
    rnd = random.Random(seed)
    c = Canvas(img_c.w, img_c.h)
    src = img_c.img.load()
    for y in range(img_c.h):
        for x in range(img_c.w):
            p = src[x, y]
            if p[3] == 0: continue
            r = rnd.random()
            if r > k: c.px(x, y, p)
            elif r > k - 0.08: c.px(x + rnd.randint(-1, 1), y - int(k * 10), (236, 208, 122, 200))
    return c

# ---------------------------------------------------------------- PARISHIONER
def parishioner(t, mode='walk', k=0.0):
    c = Canvas(32, 32)
    bob = int(math.sin(t * math.pi * 2) * 1)
    lean = {'walk': 0, 'wind': -2, 'attack': 3}.get(mode, 0)
    # hunched robe
    c.poly([(10 + lean, 12 + bob), (19 + lean, 11 + bob), (22, 30), (8, 30)], ROBE[1])
    c.poly([(12 + lean, 13 + bob), (17 + lean, 13 + bob), (19, 30), (13, 30)], ROBE[2])
    for x in range(8, 23, 2): c.px(x, 30, ROBE[0])
    # shuffling feet
    f = int(math.sin(t * math.pi * 2) * 2)
    c.rect(11 + f, 30, 3, 2, ROBE[0]); c.rect(17 - f, 30, 3, 2, ROBE[0])
    # blank porcelain face, tilted forward
    hx, hy = 18 + lean, 9 + bob
    c.ellipse(hx, hy, 3, 4, IVORY[2]); c.px(hx + 2, hy + 2, IVORY[1]); c.px(hx - 2, hy - 2, IVORY[1])
    c.px(hx + 1, hy, IVORY[1])
    # hood
    c.poly([(hx - 5, hy - 4), (hx + 1, hy - 6), (hx + 2, hy - 4), (hx - 2, hy + 4), (hx - 5, hy + 3)], ROBE[0])
    # arm + hanging censer-lantern
    if mode == 'attack':
        ax, ay = 27, 14 + bob
    elif mode == 'wind':
        ax, ay = 10, 8 + bob
    else:
        ax, ay = 21 + lean, 20 + bob
    c.line(16 + lean, 15 + bob, ax, ay, ROBE[2], 2)
    c.line(ax, ay, ax, ay + 3, BRONZE[1])
    c.rect(ax - 1, ay + 3, 3, 4, BRONZE[2]); c.px(ax, ay + 4, FLAME[2])
    def fx(o):
        if mode == 'attack':
            for i in range(8): o.px(ax - 8 + i, ay + 5 - (i // 3), (255, 194, 74, 80 + i * 18))
        glow(o, ax, ay + 5, 4, FLAME[2], 70)
    return finish(dissolve(c, k) if k else c, fx if not k else None)

# ---------------------------------------------------------------- CANDLE WRAITH
def wraith(t, mode='fly', k=0.0):
    c = Canvas(32, 32)
    y0 = 10 + int(math.sin(t * math.pi * 2) * 2)
    sway = math.sin(t * math.pi * 2)
    tilt = 4 if mode == 'swoop' else 0
    # shroud: wax drape with trailing wisps
    pts = [(12, y0 + 2), (20, y0 + 2), (22 + tilt, y0 + 12)]
    for i in range(5):
        pts.append((21 - i * 3 + tilt - sway * i * 0.4, y0 + 16 + (i % 2) * 3 + i))
    pts.append((10, y0 + 12))
    c.poly(pts, WAX[1])
    c.poly([(14, y0 + 3), (18, y0 + 3), (19 + tilt, y0 + 11), (13, y0 + 12)], WAX[2])
    # dripping wax rivulets
    for x in (13, 16, 19): c.line(x, y0 + 4, x, y0 + 8 + (x % 3), WAX[3])
    # candle stump head
    c.rect(13, y0 - 4, 6, 6, WAX[2]); c.rect(14, y0 - 5, 4, 1, WAX[3]); c.px(17, y0 - 1, WAX[0])
    # hollow eyes
    c.px(14, y0 - 1, ROBE[0]); c.px(17, y0, ROBE[0])
    def fx(o):
        flame(o, 16, y0 - 6, t * 6, 1.3 if mode == 'swoop' else 1.0)
        glow(o, 16, y0 - 9, 7, FLAME[2], 60)
    return finish(dissolve(c, k) if k else c, fx if not k else None)

# ---------------------------------------------------------------- ASH HOUND
def hound(t, mode='run', k=0.0):
    c = Canvas(48, 32)
    ph = t * math.pi * 2
    crouch = 3 if mode == 'crouch' else 0
    leap = mode == 'leap'
    by = 18 + crouch + (int(math.sin(ph * 2)) if mode == 'run' else 0) - (3 if leap else 0)
    # body — elongated ash mass with ridged spine
    c.ellipse(22, by, 11, 5, ASH[1])
    c.ellipse(22, by - 1, 9, 3, ASH[2])
    for i in range(6): c.px(14 + i * 3, by - 5 - (i % 2), ASH[3])
    # head low and forward
    hx, hy = 35, by - 1 + crouch
    c.poly([(hx - 3, hy - 4), (hx + 6, hy - 1), (hx + 7, hy + 2), (hx - 2, hy + 3)], ASH[1])
    c.line(hx - 1, hy - 3, hx + 5, hy - 1, ASH[3])
    # legs
    for i, lx in enumerate((14, 18, 27, 31)):
        if leap:
            ang = 0.9 if i < 2 else -0.9
            c.line(lx, by + 3, lx + math.sin(ang) * 6, by + 3 + math.cos(ang) * 4, ASH[1], 2)
        else:
            s = math.sin(ph + (i % 2) * math.pi + (i // 2) * 0.6) * 3
            c.line(lx, by + 3, lx + s, 29, ASH[1] if i % 2 else ASH[0], 2)
    # tail of smoke
    for i in range(6): c.px(11 - i, by - 2 - int(math.sin(ph + i) * 2), ASH[2] if i % 2 else ASH[1])
    def fx(o):
        o.px(hx + 3, hy - 1, EMBER); o.px(hx + 4, hy - 1, FLAME[3])
        glow(o, hx + 3, hy - 1, 3, (255, 122, 46), 80)
        for i in range(3): o.px(18 + i * 4, by + 1, (255, 122, 46, 150))  # ember cracks
    return finish(dissolve(c, k) if k else c, fx if not k else None)

# ---------------------------------------------------------------- ASH SEEDER (rooted mourner)
def seeder(t, mode='idle', k=0.0):
    c = Canvas(32, 48)
    sw = math.sin(t * math.pi * 2)
    # roots
    for i, x in enumerate((9, 13, 19, 23)):
        c.line(16, 40, x, 47, ASH[1], 2)
    # trunk-body: kneeling robed figure fused with a dead tree
    c.poly([(12, 22), (20, 22), (22, 42), (10, 42)], ASH[1])
    c.poly([(14, 23), (18, 23), (19, 40), (14, 40)], ASH[2])
    # head bowed, covered by a pod of pale petals
    pulse = 1 if mode == 'shoot' else 0
    hx, hy = 16 + int(sw), 16 - pulse
    c.ellipse(hx, hy, 5 + pulse, 5, IVORY[1])
    c.ellipse(hx, hy - 1, 3 + pulse, 3, IVORY[2])
    c.px(hx, hy + 3, ASH[0])
    # branch-arms raised
    c.line(12, 26, 5, 14 + int(sw * 2), ASH[1], 2); c.line(5, 14 + int(sw * 2), 3, 9, ASH[2])
    c.line(20, 26, 27, 14 - int(sw * 2), ASH[1], 2); c.line(27, 14 - int(sw * 2), 29, 9, ASH[2])
    for x, y in ((3, 9), (29, 9), (6, 12)): c.px(x, y - 1, IVORY[2])
    def fx(o):
        if mode == 'shoot':
            glow(o, hx, hy - 6, 5, (255, 236, 200), 120)
    return finish(dissolve(c, k) if k else c, fx if not k else None)

# ---------------------------------------------------------------- GLASS LURKER (rises from water)
def lurker(t, mode='rise', k=0.0, rise=1.0):
    c = Canvas(32, 48)
    top = int(46 - 34 * rise)
    sw = math.sin(t * math.pi * 2) * 2
    for y in range(top + 6, 47):
        w = 4 + (y - top) // 10
        x = 16 + int(sw * (y - top) / 30)
        c.rect(x - w // 2, y, w, 1, GLASS[1] if y % 3 else GLASS[2])
    # crystalline head with fins
    hx, hy = 16 + int(sw * 0.2), top + 4
    c.poly([(hx - 5, hy + 3), (hx, hy - 5), (hx + 6, hy + 2), (hx + 2, hy + 6)], GLASS[2])
    c.poly([(hx - 2, hy + 1), (hx, hy - 3), (hx + 3, hy + 1)], GLASS[3])
    c.line(hx - 6, hy + 4, hx - 9, hy, GLASS[3]); c.line(hx + 6, hy + 3, hx + 9, hy - 1, GLASS[3])
    open_ = mode == 'spit'
    if open_: c.rect(hx + 1, hy + 2, 4, 2, GLASS[0])
    def fx(o):
        o.px(hx + 2, hy, GLASS[4]); glow(o, hx + 2, hy, 4, (143, 224, 214), 90)
        if open_: glow(o, hx + 5, hy + 3, 4, (232, 255, 251), 140)
    return finish(dissolve(c, k) if k else c, fx if not k else None)

# ---------------------------------------------------------------- DROWNED BELLRINGER (shield)
def bellringer(t, mode='walk', k=0.0):
    c = Canvas(48, 48)
    ph = t * math.pi * 2
    bob = int(abs(math.sin(ph)) * 1)
    raise_ = {'raise': -12, 'slam': 6}.get(mode, 0)
    # heavy waterlogged body
    c.poly([(16, 16 + bob), (28, 15 + bob), (32, 44), (12, 44)], GLASS[0])
    c.poly([(18, 17 + bob), (26, 17 + bob), (28, 42), (17, 42)], GLASS[1])
    for i in range(4): c.line(14 + i * 5, 44, 13 + i * 5, 46 + (i % 2), GLASS[1])  # dripping hem
    # head: barnacled bucket helm
    c.rect(18, 7 + bob, 9, 9, BRONZE[1]); c.rect(19, 8 + bob, 7, 2, BRONZE[2]); c.rect(22, 11 + bob, 5, 1, ROBE[0])
    c.px(19, 13 + bob, GLASS[2]); c.px(25, 14 + bob, GLASS[3])
    # legs
    f = int(math.sin(ph) * 2)
    c.rect(16 + f, 44, 5, 3, ROBE[0]); c.rect(25 - f, 44, 5, 3, ROBE[0])
    # the bell, carried in front as a shield
    bx, by = 34, 26 + raise_ + bob
    c.poly([(bx - 6, by + 8), (bx - 4, by - 4), (bx, by - 7), (bx + 4, by - 4), (bx + 6, by + 8)], BRONZE[2])
    c.poly([(bx - 3, by + 6), (bx - 2, by - 3), (bx + 1, by - 5), (bx + 2, by + 6)], BRONZE[3])
    c.rect(bx - 7, by + 8, 15, 2, BRONZE[1])
    c.px(bx, by + 10, BRONZE[0])
    c.line(26, 20 + bob, bx - 3, by - 2, GLASS[1], 2)
    def fx(o):
        if mode == 'slam':
            for i in range(10): o.px(bx - 10 + i * 2, 46, (232, 255, 251, 200))
    return finish(dissolve(c, k) if k else c, fx if not k else None)

# ---------------------------------------------------------------- CHOIR SHADE
def shade(t, mode='float', k=0.0, fade=0.0):
    c = Canvas(32, 48)
    y0 = 8 + int(math.sin(t * math.pi * 2) * 2)
    # tall ivory figure in crimson ribbons, mouth an open dark oval
    c.poly([(13, y0 + 8), (19, y0 + 8), (23, y0 + 36), (16, y0 + 39), (9, y0 + 36)], IVORY[1])
    c.poly([(14, y0 + 9), (18, y0 + 9), (20, y0 + 34), (15, y0 + 36)], IVORY[2])
    for i in range(3):
        sx = 10 + i * 5
        c.line(sx, y0 + 12 + i * 6, sx + 10, y0 + 16 + i * 6, CRIM[1], 1)
    for i in range(4):
        c.line(10 + i * 4, y0 + 36, 8 + i * 4 + int(math.sin(t * 6 + i) * 2), y0 + 40 + i % 2, CRIM[2])
    c.ellipse(16, y0 + 3, 4, 5, IVORY[2])
    mo = 2 if mode == 'sing' else 1
    c.ellipse(16, y0 + 5, 1, mo, ROBE[0])
    c.px(14, y0 + 1, ROBE[0]); c.px(18, y0 + 1, ROBE[0])
    # arms spread when singing
    ar = 8 if mode == 'sing' else 3
    c.line(13, y0 + 11, 13 - ar, y0 + 18 - ar // 2, IVORY[1]); c.line(19, y0 + 11, 19 + ar, y0 + 18 - ar // 2, IVORY[1])
    def fx(o):
        if mode == 'sing':
            for r in (5, 8):
                for i in range(16):
                    a = i * math.pi / 8
                    o.px(16 + math.cos(a) * r, y0 + 5 + math.sin(a) * r, (168, 50, 58, 160))
    out = finish(dissolve(c, k) if k else c, fx if not k else None)
    if fade > 0:
        out = dissolve(out, fade, 9)
    return out

# ---------------------------------------------------------------- BELL CARRIER (heavy)
def carrier(t, mode='walk', k=0.0):
    c = Canvas(64, 64)
    ph = t * math.pi * 2
    bob = int(abs(math.sin(ph)) * 2)
    lift = {'raise': -10, 'slam': 4}.get(mode, 0)
    # huge bell carried on the back
    bx, by = 24, 22 + bob + lift
    c.poly([(bx - 13, by + 16), (bx - 10, by - 6), (bx, by - 12), (bx + 10, by - 6), (bx + 13, by + 16)], BRONZE[1])
    c.poly([(bx - 8, by + 14), (bx - 6, by - 4), (bx - 1, by - 9), (bx + 2, by + 14)], BRONZE[2])
    c.rect(bx - 14, by + 15, 29, 3, BRONZE[0])
    for i in range(3): c.px(bx - 6 + i * 6, by + 2, BRONZE[3])
    # stooped body under the weight
    c.poly([(26, 30 + bob), (44, 26 + bob), (48, 56), (24, 56)], ROBE[1])
    c.poly([(30, 30 + bob), (42, 28 + bob), (44, 54), (31, 54)], ROBE[2])
    # straps
    c.line(28, 30 + bob, bx + 8, by + 6, BRONZE[0], 2)
    # head bowed, veiled
    c.ellipse(46, 30 + bob, 5, 5, CRIM[1]); c.px(48, 32 + bob, IVORY[2]); c.px(49, 33 + bob, IVORY[2])
    # arms dragging
    c.line(42, 34 + bob, 50, 50 + lift // 2, ROBE[2], 3)
    c.rect(49, 49 + lift // 2, 4, 4, IVORY[1])
    f = int(math.sin(ph) * 3)
    c.rect(28 + f, 56, 7, 4, ROBE[0]); c.rect(38 - f, 56, 7, 4, ROBE[0])
    def fx(o):
        if mode == 'slam':
            for i in range(24): o.px(20 + i * 1.5, 61 - (i % 3), (236, 208, 122, 180))
    return finish(dissolve(c, k) if k else c, fx if not k else None)

# ---------------------------------------------------------------- NPCS
def npc(kind, t):
    c = Canvas(32, 48)
    b = int(math.sin(t * math.pi * 2) > 0.3)
    if kind == 'maud':      # old lamplighter, shawl, tall lantern pole
        c.poly([(11, 22 + b), (20, 22 + b), (22, 46), (9, 46)], H('3b2f3a'))
        c.poly([(10, 20 + b), (21, 20 + b), (20, 30), (11, 30)], H('6a4a5a'))  # shawl
        c.ellipse(16, 16 + b, 4, 4, H('a3735d')); c.rect(12, 11 + b, 9, 4, H('8f8a90'))  # grey hair bun
        c.px(17, 16 + b, ROBE[0])
        c.line(23, 4, 23, 46, BRONZE[0]); c.rect(21, 4, 5, 5, BRONZE[2]); c.px(23, 6, FLAME[2])
        c.line(19, 26 + b, 23, 24, H('6a4a5a'), 2)
        ex = lambda o: glow(o, 23, 6, 6, FLAME[2], 90)
    elif kind == 'tobiah':  # boy with slate, chalk names
        c.poly([(12, 28 + b), (20, 28 + b), (21, 44), (11, 44)], H('4a5a3a'))
        c.rect(12, 44, 3, 3, BRONZE[0]); c.rect(18, 44, 3, 3, BRONZE[0])
        c.ellipse(16, 23 + b, 4, 4, H('a3735d')); c.rect(12, 18 + b, 9, 4, H('5b3a22'))
        c.px(18, 23 + b, ROBE[0])
        c.rect(17, 31 + b, 9, 7, H('2b2f33')); c.rect(18, 32 + b, 7, 5, H('3c4448'))
        for i in range(3): c.line(19, 33 + b + i * 1, 19 + 2 + (i * 2) % 5, 33 + b + i, IVORY[2])
        ex = None
    elif kind == 'osk':     # ferryman: tall hat, long oar, lantern eyes
        c.poly([(12, 16), (21, 16), (23, 46), (10, 46)], H('1f2b2e'))
        c.poly([(14, 17), (19, 17), (20, 44), (14, 44)], H('2f4246'))
        c.rect(11, 2 + b, 11, 3, ROBE[0]); c.rect(13, 0 + b, 7, 3, ROBE[0]); c.rect(10, 5 + b, 13, 2, ROBE[1])
        c.rect(13, 7 + b, 7, 8, H('2f4246'))
        c.line(6, 2, 8, 47, BRONZE[1]); c.rect(4, 42, 6, 5, BRONZE[2])
        ex = lambda o: [o.px(15, 10 + b, GLASS[4]), o.px(18, 10 + b, GLASS[4]), glow(o, 16, 10 + b, 4, (143, 224, 214), 70)]
    elif kind == 'wren':    # veiled choir sister, hand at silent throat
        c.poly([(11, 18), (21, 18), (23, 46), (9, 46)], CRIM[0])
        c.poly([(13, 19), (19, 19), (20, 44), (13, 44)], CRIM[1])
        c.poly([(10, 9 + b), (22, 9 + b), (23, 22), (9, 22)], IVORY[2])  # veil
        c.rect(13, 12 + b, 6, 6, IVORY[1]); c.px(14, 14 + b, ROBE[0]); c.px(17, 14 + b, ROBE[0])
        c.line(15, 20, 17, 18 + b, IVORY[2], 2)
        ex = None
    elif kind == 'aurel':   # old bellwright: leather apron, hammer, bent back
        c.poly([(10, 20 + b), (20, 18 + b), (22, 46), (9, 46)], H('3e2a22'))
        c.poly([(13, 24), (20, 23), (20, 42), (13, 42)], H('6b4a32'))
        c.ellipse(20, 15 + b, 4, 4, H('a3735d')); c.rect(16, 16 + b, 8, 5, H('cfcac2'))  # long white beard
        c.rect(17, 10 + b, 6, 3, H('8f8a90'))
        c.line(23, 26, 27, 38, BRONZE[0], 2); c.rect(25, 36, 5, 4, ASH[2])
        ex = None
    else:  # 'stranger' — the masked figure from the opening; a hooded silhouette with an unlit lantern
        c.poly([(11, 12 + b), (21, 12 + b), (24, 46), (8, 46)], ROBE[0])
        c.poly([(13, 14 + b), (19, 14 + b), (21, 44), (13, 44)], ROBE[1])
        c.rect(14, 15 + b, 4, 4, IVORY[2]); c.px(16, 17 + b, ROBE[0])
        ex = None
    return finish(c, ex)

# ---------------------------------------------------------------- BOSSES
def abbess(t, mode='idle', k=0.0):
    """SISTER VESSANE, THE CANDLE ABBESS — a towering nun of poured wax, a halo of a hundred candles."""
    c = Canvas(96, 96)
    bob = int(math.sin(t * math.pi * 2) * 2)
    lean = {'dash': 6, 'slam': 3, 'cast': -2}.get(mode, 0)
    # wax robe pooling on the floor
    c.poly([(36 + lean, 34 + bob), (58 + lean, 34 + bob), (70, 92), (24, 92)], WAX[1])
    c.poly([(40 + lean, 36 + bob), (54 + lean, 36 + bob), (60, 90), (36, 90)], WAX[2])
    for x in range(26, 70, 4): c.line(x, 86, x + 1, 93, WAX[0 if x % 8 else 1])
    for x in (41, 47, 53): c.line(x + lean, 40 + bob, x, 60 + (x % 5) * 3, WAX[3])  # drips
    # black wimple + face of smooth wax
    hx, hy = 47 + lean, 26 + bob
    c.ellipse(hx, hy, 9, 10, ROBE[0]); c.ellipse(hx + 1, hy + 1, 5, 6, WAX[3])
    c.px(hx - 1, hy, WAX[0]); c.px(hx + 3, hy, WAX[0]); c.line(hx, hy + 4, hx + 2, hy + 4, WAX[1])
    # arms
    if mode == 'cast':
        c.line(40, 44 + bob, 26, 24, WAX[2], 3); c.line(56, 44 + bob, 70, 24, WAX[2], 3)
    elif mode == 'slam':
        c.line(56 + lean, 42 + bob, 74, 70, WAX[2], 4)
        c.rect(72, 68, 6, 6, WAX[3])
    elif mode == 'dash':
        c.line(56 + lean, 42 + bob, 78, 46, WAX[2], 3)
    else:
        c.line(42, 44 + bob, 47, 56, WAX[2], 3); c.line(54, 44 + bob, 49, 56, WAX[2], 3)
    def fx(o):
        n = 9
        for i in range(n):  # candle halo
            a = math.pi + i * math.pi / (n - 1)
            x, y = hx + math.cos(a) * 17, hy - 2 + math.sin(a) * 15
            o.rect(x - 1, y, 3, 5, WAX[3]); o.px(x + 1, y + 4, WAX[1])
            flame(o, int(x), int(y) - 1, t * 6 + i, 0.9 if mode != 'cast' else 1.5)
        glow(o, hx, hy - 12, 16, FLAME[2], 50)
        if mode == 'dash':
            for i in range(12): o.line(10 + i, 50 + i % 4 * 6, 30, 50 + i % 4 * 6, (255, 194, 74, 70))
    return finish(dissolve(c, k) if k else c, fx if not k else None)

def warden(t, mode='idle', k=0.0):
    """MAELOR, THE GRAFTED WARDEN — gardener who grafted himself into the orchard to keep the buried remembered."""
    c = Canvas(96, 96)
    bob = int(math.sin(t * math.pi * 2) * 1.5)
    crouch = {'leap_prep': 8, 'roots': 4}.get(mode, 0)
    air = mode == 'leap'
    by = 40 + bob + crouch - (10 if air else 0)
    # branches from the back
    for i, (ex, ey) in enumerate(((20, 8), (30, 2), (12, 22), (40, 6))):
        c.line(38, by + 4, ex, ey + crouch, ASH[1], 3); c.line(ex, ey + crouch, ex - 4, ey - 4 + crouch, ASH[2])
        c.px(ex - 4, ey - 5 + crouch, IVORY[2]); c.px(ex + 1, ey - 2 + crouch, IVORY[2])
    # huge stooped bark body
    c.poly([(30, by), (58, by - 4), (66, by + 30), (60, 92 - (10 if air else 0)), (32, 92 - (10 if air else 0))], ASH[1])
    c.poly([(36, by + 2), (54, by - 1), (58, by + 28), (40, by + 44)], ASH[2])
    for i in range(5): c.line(36 + i * 4, by + 6, 34 + i * 5, by + 40, ASH[0])  # bark grain
    # gardener's hat & face hollow
    hx, hy = 60, by - 2
    c.ellipse(hx, hy, 7, 6, ASH[2]); c.rect(hx - 11, hy - 6, 22, 3, H('5b4a32')); c.rect(hx - 5, hy - 11, 10, 5, H('4a3a28'))
    c.px(hx + 2, hy, EMBER); c.px(hx + 4, hy + 1, EMBER)
    # shear-arm
    if mode == 'swipe':
        c.line(58, by + 10, 86, by + 4, ASH[2], 3)
        c.line(86, by + 4, 94, by - 6, IVORY[2], 2); c.line(86, by + 4, 94, by + 10, IVORY[1], 2)
    elif mode == 'roots':
        c.line(58, by + 10, 70, 90, ASH[2], 3)
    else:
        c.line(58, by + 10, 72, by + 26, ASH[2], 3)
        c.line(72, by + 26, 76, by + 40, IVORY[2], 2); c.line(72, by + 26, 70, by + 42, IVORY[1], 2)
    f = int(math.sin(t * math.pi * 2) * 2)
    if not air:
        c.rect(36 + f, 88, 8, 6, ASH[0]); c.rect(50 - f, 88, 8, 6, ASH[0])
    def fx(o):
        glow(o, hx + 3, hy, 5, (255, 122, 46), 90)
        if mode == 'swipe':
            for i in range(30):
                a = math.radians(-60 + i * 4); o.px(70 + math.cos(a) * 24, by + 4 + math.sin(a) * 24, (233, 228, 204, 160))
    return finish(dissolve(c, k) if k else c, fx if not k else None)

def ondrel(t, mode='idle', k=0.0):
    """ONDREL, SAINT OF THE GLASS — kept every tear the Bell displaced, until she became the reservoir's lens."""
    c = Canvas(96, 96)
    y0 = 20 + int(math.sin(t * math.pi * 2) * 3)
    # glass bell-skirt, hollow, with water inside
    c.poly([(48, y0 + 14), (66, y0 + 54), (30, y0 + 54)], GLASS[1])
    c.poly([(48, y0 + 18), (60, y0 + 50), (36, y0 + 50)], GLASS[0])
    lvl = y0 + 38 + int(math.sin(t * 6) * 1)
    c.poly([(39, lvl), (57, lvl), (60, y0 + 50), (36, y0 + 50)], GLASS[2])
    c.line(31, y0 + 54, 65, y0 + 54, GLASS[3])
    c.line(48, y0 + 14, 31, y0 + 53, GLASS[3])
    # torso and head
    c.rect(44, y0 + 2, 8, 14, IVORY[1]); c.rect(45, y0 + 3, 5, 12, IVORY[2])
    c.ellipse(48, y0 - 4, 5, 6, IVORY[2]); c.rect(43, y0 - 10, 10, 4, GLASS[3])  # crystal crown
    for i in range(4): c.line(44 + i * 3, y0 - 10, 44 + i * 3, y0 - 15 - (i % 2) * 3, GLASS[4])
    c.px(46, y0 - 4, GLASS[1]); c.px(50, y0 - 4, GLASS[1])
    c.line(46, y0 - 3, 46, y0 + 1, GLASS[3])  # glass tear-tracks
    # arms holding the prism
    if mode == 'beam':
        c.line(44, y0 + 4, 30, y0 + 6, IVORY[1], 2); c.line(52, y0 + 4, 30, y0 + 8, IVORY[1], 2)
        px_, py_ = 26, y0 + 6
    elif mode == 'rain':
        c.line(44, y0 + 4, 36, y0 - 12, IVORY[1], 2); c.line(52, y0 + 4, 60, y0 - 12, IVORY[1], 2)
        px_, py_ = 48, y0 - 20
    else:
        c.line(44, y0 + 4, 42, y0 + 14, IVORY[1], 2); c.line(52, y0 + 4, 50, y0 + 14, IVORY[1], 2)
        px_, py_ = 46, y0 + 16
    c.poly([(px_ - 4, py_ + 3), (px_, py_ - 4), (px_ + 4, py_ + 3)], GLASS[4])
    def fx(o):
        glow(o, px_, py_, 9, (232, 255, 251), 110)
        for i in range(6):
            o.px(30 + i * 7, y0 + 58 + (i % 2) * 3 + int(math.sin(t * 8 + i) * 2), (143, 224, 214, 160))
    return finish(dissolve(c, k) if k else c, fx if not k else None)

def cantor(t, mode='idle', k=0.0):
    """THE THOUSAND-VOICED CANTOR — the choirmaster who taught Eda to sing; his mantle is a forest of organ pipes."""
    c = Canvas(96, 96)
    y0 = 18 + int(math.sin(t * math.pi * 2) * 2)
    # organ-pipe mantle (behind)
    for i in range(9):
        x = 22 + i * 6
        h = 26 + abs(4 - i) * -3 + 12
        c.rect(x, y0 + 2 - h // 3, 4, h, BRONZE[1] if i % 2 else BRONZE[2])
        c.rect(x + 1, y0 + 2 - h // 3, 1, h, BRONZE[3])
        c.rect(x, y0 + 2 - h // 3 + 6, 4, 2, ROBE[0])
    # body — crimson and ivory vestments, very tall
    c.poly([(38, y0 + 10), (58, y0 + 10), (68, y0 + 72), (28, y0 + 72)], CRIM[1])
    c.poly([(44, y0 + 12), (52, y0 + 12), (56, y0 + 70), (40, y0 + 70)], IVORY[2])
    for i in range(6): c.line(46, y0 + 20 + i * 8, 50, y0 + 20 + i * 8, CRIM[0])
    for x in range(28, 68, 3): c.px(x, y0 + 72, CRIM[0])
    # head: long face, closed eyes, open singing mouth
    c.ellipse(48, y0 + 2, 6, 8, IVORY[2]); c.rect(42, y0 - 7, 12, 4, CRIM[0])
    c.line(45, y0 + 1, 47, y0 + 1, IVORY[0]); c.line(50, y0 + 1, 52, y0 + 1, IVORY[0])
    mo = {'sing': 3, 'conduct': 2}.get(mode, 1)
    c.ellipse(48, y0 + 6, 1, mo, ROBE[0])
    # arms + baton
    if mode == 'conduct':
        c.line(40, y0 + 16, 22, y0 + 2, CRIM[1], 3); c.line(22, y0 + 2, 14, y0 - 10, IVORY[2])
        c.line(56, y0 + 16, 70, y0 + 26, CRIM[1], 3)
    elif mode == 'slam':
        c.line(40, y0 + 16, 24, y0 + 40, CRIM[1], 3); c.line(56, y0 + 16, 72, y0 + 40, CRIM[1], 3)
    else:
        c.line(40, y0 + 16, 30, y0 + 30, CRIM[1], 3); c.line(56, y0 + 16, 66, y0 + 30, CRIM[1], 3)
    def fx(o):
        if mode in ('sing', 'conduct'):
            for r in (10, 14, 18):
                for i in range(24):
                    a = i * math.pi / 12 + t
                    if i % 3 != 0: o.px(48 + math.cos(a) * r, y0 + 6 + math.sin(a) * r, (168, 50, 58, 200 - r * 6))
        glow(o, 48, y0 - 20, 12, (236, 208, 122), 40)
    return finish(dissolve(c, k) if k else c, fx if not k else None)

def hymn(t, mode='idle', k=0.0):
    """THE LAST HYMN — Eda, grown older inside the Bell, her hair and dress become its light."""
    c = Canvas(96, 96)
    y0 = 30 + int(math.sin(t * math.pi * 2) * 3)
    # bell-shaped dress of light
    c.poly([(48, y0 + 6), (70, y0 + 52), (26, y0 + 52)], SPEC[1])
    c.poly([(48, y0 + 10), (62, y0 + 48), (34, y0 + 48)], SPEC[2])
    c.poly([(48, y0 + 16), (54, y0 + 44), (42, y0 + 44)], SPEC[3])
    for i in range(7):
        c.line(28 + i * 6, y0 + 52, 27 + i * 6 + int(math.sin(t * 5 + i) * 2), y0 + 58 + (i % 2) * 3, SPEC[2])
    # floating hair
    for i in range(8):
        a = math.pi * 1.1 + i * 0.12
        L = 18 + (i % 3) * 4
        wv = math.sin(t * 4 + i) * 3
        c.line(46, y0 - 6, 46 + math.cos(a) * L + wv, y0 - 6 + math.sin(a) * L * 0.4 + i * 2, H('6b3b2a'), 2)
    c.ellipse(48, y0 - 4, 5, 6, H('c99a80')); c.rect(43, y0 - 11, 10, 4, H('6b3b2a'))
    closed = mode != 'sing'
    if closed:
        c.line(45, y0 - 4, 46, y0 - 4, H('6b3b2a')); c.line(50, y0 - 4, 51, y0 - 4, H('6b3b2a'))
    else:
        c.px(46, y0 - 4, SPEC[0]); c.px(50, y0 - 4, SPEC[0]); c.ellipse(48, y0 - 1, 1, 1, H('5a2a2a'))
    # arms
    if mode == 'sing':
        c.line(44, y0 + 8, 30, y0 - 6, H('c99a80'), 2); c.line(52, y0 + 8, 66, y0 - 6, H('c99a80'), 2)
    elif mode == 'reach':
        c.line(44, y0 + 8, 34, y0 + 14, H('c99a80'), 2); c.line(52, y0 + 8, 72, y0 + 6, H('c99a80'), 2)
    else:
        c.line(44, y0 + 8, 46, y0 + 18, H('c99a80'), 2); c.line(52, y0 + 8, 50, y0 + 18, H('c99a80'), 2)
    def fx(o):
        glow(o, 48, y0 + 20, 26, (166, 184, 255), 50)
        for i in range(12):
            a = i * math.pi / 6 + t * 2
            o.px(48 + math.cos(a) * 30, y0 + 20 + math.sin(a) * 30, (232, 238, 255, 180))
    return finish(dissolve(c, k) if k else c, fx if not k else None)

def build():
    def seq(fn, n, **kw):
        return [fn(i / n, **kw) for i in range(n)]
    def death(fn, size_mode, n=6, **kw):
        return [fn(0.0, size_mode, k=(i + 1) / (n + 1), **kw) for i in range(n)]

    s = Sheet('parishioner', 32, 32, (16, 31))
    s.add_anim('walk', seq(parishioner, 6), 7); s.add_anim('wind', [parishioner(0, 'wind'), parishioner(0.2, 'wind')], 6, False)
    s.add_anim('attack', [parishioner(0, 'attack'), parishioner(0.5, 'attack')], 8, False)
    s.add_anim('hurt', [parishioner(0.25, 'wind')], 1, False); s.add_anim('death', death(parishioner, 'walk'), 10, False)
    register('parishioner', s.save('sprites/enemies'))

    s = Sheet('wraith', 32, 32, (16, 24))
    s.add_anim('fly', seq(wraith, 6), 8); s.add_anim('swoop', seq(wraith, 4, mode='swoop'), 10)
    s.add_anim('hurt', [wraith(0.1)], 1, False); s.add_anim('death', death(wraith, 'fly'), 10, False)
    register('wraith', s.save('sprites/enemies'))

    s = Sheet('hound', 48, 32, (24, 31))
    s.add_anim('run', seq(hound, 6), 12); s.add_anim('idle', [hound(0, 'idle'), hound(0.25, 'idle')], 3)
    s.add_anim('crouch', [hound(0, 'crouch')], 1, False); s.add_anim('leap', [hound(0, 'leap')], 1, False)
    s.add_anim('hurt', [hound(0.3, 'crouch')], 1, False); s.add_anim('death', death(hound, 'run'), 10, False)
    register('hound', s.save('sprites/enemies'))

    s = Sheet('seeder', 32, 48, (16, 47))
    s.add_anim('idle', seq(seeder, 6), 5); s.add_anim('shoot', [seeder(0, 'shoot'), seeder(0.1, 'shoot'), seeder(0.2)], 8, False)
    s.add_anim('hurt', [seeder(0.5)], 1, False); s.add_anim('death', death(seeder, 'idle'), 10, False)
    register('seeder', s.save('sprites/enemies'))

    s = Sheet('lurker', 32, 48, (16, 47))
    s.add_anim('hidden', [lurker(0, rise=0.08), lurker(0.5, rise=0.1)], 3)
    s.add_anim('rise', [lurker(0, rise=r) for r in (0.25, 0.5, 0.75, 1.0)], 10, False)
    s.add_anim('idle', seq(lurker, 4), 6); s.add_anim('spit', [lurker(0, 'spit'), lurker(0.1, 'spit')], 8, False)
    s.add_anim('sink', [lurker(0, rise=r) for r in (0.75, 0.5, 0.25, 0.08)], 10, False)
    s.add_anim('hurt', [lurker(0.3)], 1, False); s.add_anim('death', death(lurker, 'rise'), 10, False)
    register('lurker', s.save('sprites/enemies'))

    s = Sheet('bellringer', 48, 48, (24, 47))
    s.add_anim('walk', seq(bellringer, 6), 6); s.add_anim('raise', [bellringer(0, 'raise')], 1, False)
    s.add_anim('slam', [bellringer(0, 'slam'), bellringer(0.1, 'slam')], 8, False)
    s.add_anim('hurt', [bellringer(0.2)], 1, False); s.add_anim('death', death(bellringer, 'walk'), 9, False)
    register('bellringer', s.save('sprites/enemies'))

    s = Sheet('shade', 32, 48, (16, 47))
    s.add_anim('float', seq(shade, 6), 6); s.add_anim('sing', seq(shade, 4, mode='sing'), 8)
    s.add_anim('vanish', [shade(0, fade=f) for f in (0.25, 0.5, 0.75, 0.95)], 12, False)
    s.add_anim('appear', [shade(0, fade=f) for f in (0.95, 0.75, 0.5, 0.25)], 12, False)
    s.add_anim('hurt', [shade(0.3)], 1, False); s.add_anim('death', death(shade, 'float'), 10, False)
    register('shade', s.save('sprites/enemies'))

    s = Sheet('carrier', 64, 64, (32, 63))
    s.add_anim('walk', seq(carrier, 6), 5); s.add_anim('raise', [carrier(0, 'raise')], 1, False)
    s.add_anim('slam', [carrier(0, 'slam'), carrier(0.1, 'slam')], 8, False)
    s.add_anim('hurt', [carrier(0.25)], 1, False); s.add_anim('death', death(carrier, 'walk'), 9, False)
    register('carrier', s.save('sprites/enemies'))

    s = Sheet('npcs', 32, 48, (16, 47))
    for kind in ('maud', 'tobiah', 'osk', 'wren', 'aurel', 'stranger'):
        s.add_anim(kind, [npc(kind, i / 4) for i in range(4)], 3)
    register('npcs', s.save('sprites'))

    for name, fn, modes in (
        ('abbess', abbess, ['idle', 'cast', 'dash', 'slam']),
        ('warden', warden, ['idle', 'swipe', 'leap_prep', 'leap', 'roots']),
        ('ondrel', ondrel, ['idle', 'beam', 'rain']),
        ('cantor', cantor, ['idle', 'conduct', 'sing', 'slam']),
        ('hymn', hymn, ['idle', 'sing', 'reach']),
    ):
        s = Sheet(name, 96, 96, (48, 92))
        for m in modes:
            s.add_anim(m, seq(fn, 6, mode=m), 8)
        s.add_anim('hurt', [fn(0.2, 'idle')], 1, False)
        s.add_anim('death', death(fn, 'idle', 8), 8, False)
        register(name, s.save('sprites/bosses'))

if __name__ == '__main__':
    build()
    write_meta()
    print('creatures done')
