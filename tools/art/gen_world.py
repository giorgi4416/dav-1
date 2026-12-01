"""Tilesets, parallax backgrounds, props, effects and UI chrome for Orvela's five regions."""
import math, random
from pix import *
from gen_font import G as GLYPHS

H = hexc
REG = {
    'parish':     dict(st=['1c1a20', '2c2830', '3e3840', '57505a', '7a7178'], acc='b38f3f', top='59614c', top2='7d8467'),
    'orchard':    dict(st=['141214', '221e21', '332d30', '4b4346', '6b6264'], acc='e6dccb', top='8a8080', top2='b5aca6'),
    'reservoir':  dict(st=['0b1a1f', '12282e', '1b3a40', '275158', '3c727a'], acc='8fe0d6', top='4f8f8f', top2='8fe0d6'),
    'underchoir': dict(st=['180c10', '28141a', '3a1e25', '522b33', '7a4048'], acc='ece4cc', top='b9b09a', top2='ece4cc'),
    'lastbell':   dict(st=['0e0c18', '1a1628', '282240', '3a3358', '554c7a'], acc='dcb46a', top='a6b8ff', top2='e8eeff'),
}

def tile_solid(c, ox, oy, pal, mask, rnd, variant=0):
    st = [H(x) for x in pal['st']]
    c.rect(ox, oy, 16, 16, st[2])
    # masonry blocks (offset rows)
    for row in range(4):
        y = oy + row * 4
        off = (row % 2) * 4 + variant * 2
        for bx in range(-8, 16, 8):
            x = ox + bx + off
            x0, x1 = max(ox, x), min(ox + 16, x + 8)
            if x1 - x0 <= 0: continue
            shade = st[2] if rnd.random() > 0.3 else st[1]
            c.rect(x0, y, x1 - x0, 4, shade)
            c.rect(x0, y, x1 - x0, 1, st[3])
            if x0 > ox: c.rect(x0, y, 1, 4, st[1])
            c.rect(x0, y + 3, x1 - x0, 1, st[0] if rnd.random() > 0.5 else st[1])
    # cracks / speckle
    for _ in range(3):
        c.px(ox + rnd.randint(1, 14), oy + rnd.randint(1, 14), st[1])
    if rnd.random() > 0.6:
        x, y = ox + rnd.randint(3, 12), oy + rnd.randint(3, 12)
        c.line(x, y, x + rnd.randint(-2, 2), y + 3, st[0])
    up, right, down, left = mask & 1, mask & 2, mask & 4, mask & 8
    if left: c.rect(ox, oy, 1, 16, st[1]); c.rect(ox + 1, oy, 1, 16, st[3])
    if right: c.rect(ox + 15, oy, 1, 16, st[0]); c.rect(ox + 14, oy, 1, 16, st[1])
    if down: c.rect(ox, oy + 15, 16, 1, st[0]); c.rect(ox, oy + 14, 16, 1, st[1])
    if up:
        top, top2 = H(pal['top']), H(pal['top2'])
        c.rect(ox, oy, 16, 3, st[3]); c.rect(ox, oy, 16, 1, st[4])
        for x in range(16):
            if rnd.random() > 0.55: c.px(ox + x, oy, top)
            if rnd.random() > 0.85: c.px(ox + x, oy - 0, top2)
            if rnd.random() > 0.8: c.px(ox + x, oy + 1, top)
        if left: c.px(ox, oy, (0, 0, 0, 0)); c.px(ox + 1, oy, st[3])
        if right: c.px(ox + 15, oy, (0, 0, 0, 0))

def build_tiles():
    for name, pal in REG.items():
        rnd = random.Random(hash(name) & 0xffff)
        c = Canvas(16 * 16, 16 * 3)
        st = [H(x) for x in pal['st']]
        for m in range(16):
            tile_solid(c, m * 16, 0, pal, m, rnd)
        for v in range(4):  # interior variants
            tile_solid(c, v * 16, 16, pal, 0, rnd, v)
        # one-way platform (wooden/stone beam): L, M, R  at cols 4,5,6
        acc = H(pal['acc'])
        for i in range(3):
            ox = (4 + i) * 16
            c.rect(ox, 16, 16, 5, st[3]); c.rect(ox, 16, 16, 1, st[4]); c.rect(ox, 20, 16, 1, st[0])
            for x in range(0, 16, 5): c.px(ox + x + 2, 18, st[1])
            if i == 0: c.rect(ox, 16, 2, 5, st[1]); c.line(ox + 2, 21, ox + 6, 25, st[1])
            if i == 2: c.rect(ox + 14, 16, 2, 5, st[1]); c.line(ox + 13, 21, ox + 9, 25, st[1])
        # spikes col 7 — rusted iron reliquary thorns
        ox = 7 * 16
        for k in range(4):
            x = ox + k * 4
            c.poly([(x, 31), (x + 2, 22 + (k % 2) * 2), (x + 3, 31)], H('8a8f96'))
            c.line(x + 2, 23 + (k % 2) * 2, x + 2, 30, H('c9ced3'))
        c.rect(ox, 30, 16, 2, st[1])
        # backwall cols 8-11
        for v in range(4):
            ox = (8 + v) * 16
            c.rect(ox, 16, 16, 16, st[1])
            for row in range(2):
                for bx in range(0, 16, 8):
                    x = ox + bx + (row % 2) * 4 - (4 if (row % 2 and bx == 8) else 0)
                    c.rect(ox + bx, 16 + row * 8, 8, 1, st[0]); c.rect(ox + bx + ((row + v) % 2) * 4, 16 + row * 8, 1, 8, st[0])
            if v == 1:  # arch niche
                c.rect(ox + 5, 20, 6, 12, st[0]); c.rect(ox + 6, 19, 4, 1, st[0])
            if v == 2:  # pillar
                c.rect(ox + 5, 16, 6, 16, st[2]); c.rect(ox + 6, 16, 1, 16, st[3])
            if v == 3:
                for _ in range(5): c.px(ox + rnd.randint(0, 15), 16 + rnd.randint(0, 15), st[2])
        # breakable block col 12 (cracked), veil col 13, resonance gate col 14, bell-seal col 15
        ox = 12 * 16
        tile_solid(c, ox, 16, pal, 15, rnd, 1)
        c.line(ox + 3, 18, ox + 8, 24, st[0]); c.line(ox + 8, 24, ox + 6, 30, st[0]); c.line(ox + 8, 24, ox + 13, 27, st[0])
        ox = 13 * 16
        for y in range(16):
            for x in range(16):
                if dither_ok(x + 3, y, 0.55 + 0.25 * math.sin((x + y) * 0.7)):
                    c.px(ox + x, 16 + y, (190, 200, 230, 200))
        ox = 14 * 16
        c.rect(ox + 1, 16, 14, 16, st[0])
        for x in (2, 6, 10, 13): c.rect(ox + x, 16, 2, 16, H('6f4a22')); c.px(ox + x, 16, H('dcb46a'))
        c.rect(ox, 23, 16, 2, H('a8773a'))
        ox = 15 * 16
        c.rect(ox, 16, 16, 16, st[0]); c.rect(ox + 2, 18, 12, 12, H('3a2614')); c.circle_outline(ox + 8, 24, 4, H('dcb46a'))
        # row 2: water surface (2 frames) cols 0-1, water body col 2, black water surface 3, black body 4
        for f in range(2):
            ox = f * 16
            for x in range(16):
                y = 32 + 2 + int(round(math.sin((x + f * 4) * 0.8)))
                c.rect(ox + x, y, 1, 16 - (y - 32), (39, 110, 120, 150))
                c.px(ox + x, y, (143, 224, 214, 230))
        c.rect(32, 32, 16, 16, (25, 80, 90, 150))
        for f in range(2):
            ox = (3 + f) * 16
            for x in range(16):
                y = 32 + 2 + int(round(math.sin((x + f * 4) * 0.6)))
                c.rect(ox + x, y, 1, 16 - (y - 32), (10, 6, 16, 235))
                c.px(ox + x, y, (90, 70, 120, 255))
        c.rect(5 * 16, 32, 16, 16, (10, 6, 16, 235))
        save_img(c, 'tiles/%s.png' % name)

# ------------------------------------------------------------ BACKGROUNDS
BW, BH = 512, 216

def grad(c, top, bot, y0=0, y1=BH):
    for y in range(y0, y1):
        t = (y - y0) / max(1, (y1 - y0 - 1))
        col = lerp_c(top, bot, t)
        for x in range(c.w):
            # dithered banding for that hand-pixeled sky
            tt = t + (0.03 if dither_ok(x, y, 0.5) else -0.03)
            c.px(x, y, lerp_c(top, bot, max(0, min(1, tt))))

def gothic_spire(c, x, base, w, h, col, win=None, rnd=None):
    c.rect(x, base - h, w, h, col)
    c.poly([(x - 1, base - h), (x + w // 2, base - h - w * 2), (x + w, base - h)], col)
    c.line(x + w // 2, base - h - w * 2, x + w // 2, base - h - w * 2 - 5, col)
    c.line(x + w // 2 - 2, base - h - w * 2 - 3, x + w // 2 + 2, base - h - w * 2 - 3, col)
    if win:
        for wy in range(base - h + 6, base - 6, 14):
            c.rect(x + w // 2 - 1, wy, 3, 6, win if rnd.random() > 0.6 else lerp_c(col, win, 0.15))

def build_bgs():
    rnd = random.Random(7)
    # PARISH -----------------------------------------------------------
    c = Canvas(BW, BH); grad(c, H('15161f'), H('3c3c48'))
    for _ in range(30): c.px(rnd.randint(0, BW - 1), rnd.randint(0, 80), (90, 90, 110, 255))
    far = H('23222c')
    for x in range(0, BW, 6): c.rect(x, 150 + int(math.sin(x * 0.05) * 6), 6, 70, far)
    gothic_spire(c, 200, 160, 26, 70, far, H('6b5a3a'), rnd); gothic_spire(c, 160, 160, 14, 40, far, H('6b5a3a'), rnd)
    gothic_spire(c, 250, 160, 14, 46, far, H('6b5a3a'), rnd); gothic_spire(c, 420, 165, 10, 30, far, None, rnd)
    c.rect(150, 120, 130, 45, far); c.ellipse(213, 128, 10, 10, H('4a4036'))  # rose window
    save_img(c, 'bg/parish_0.png')
    c = Canvas(BW, BH)
    mid = H('17161d')
    x = 0
    while x < BW:
        w = rnd.randint(30, 60); h = rnd.randint(40, 80)
        c.rect(x, BH - h, w, h, mid)
        c.poly([(x - 2, BH - h), (x + w // 2, BH - h - rnd.randint(12, 26)), (x + w + 2, BH - h)], mid)
        for wy in range(BH - h + 10, BH - 10, 12):
            for wx in range(x + 6, x + w - 6, 10):
                if rnd.random() > 0.8: c.rect(wx, wy, 3, 4, (224, 170, 80, 255))
        x += w + rnd.randint(0, 6)
    save_img(c, 'bg/parish_1.png')
    c = Canvas(BW, BH)
    for x0 in (40, 300):
        c.rect(x0, 0, 18, BH, H('0d0c12')); c.rect(x0 + 18, 0, 3, BH, H('1d1b24'))
        c.poly([(x0 + 18, 0), (x0 + 90, 0), (x0 + 18, 60)], H('0d0c12'))
    for y in range(160, BH):
        for x in range(BW):
            if dither_ok(x, y, (y - 160) / 80): c.px(x, y, (60, 60, 75, 120))
    save_img(c, 'bg/parish_2.png')
    # ORCHARD ----------------------------------------------------------
    c = Canvas(BW, BH); grad(c, H('8d8590'), H('cbbcb3'))
    c.ellipse(340, 70, 34, 34, H('e8dccd')); c.ellipse(340, 70, 30, 30, H('f2e8db'))
    def tree(cv, x, base, h, col, rr, flowers=None):
        cv.line(x, base, x, base - h, col, 3)
        def br(px_, py_, a, L, d):
            if d == 0 or L < 3:
                if flowers and rr.random() > 0.5: cv.px(px_, py_, flowers)
                return
            ex, ey = px_ + math.cos(a) * L, py_ + math.sin(a) * L
            cv.line(px_, py_, ex, ey, col, 2 if d > 2 else 1)
            br(ex, ey, a - 0.45 - rr.random() * 0.3, L * 0.72, d - 1)
            br(ex, ey, a + 0.45 + rr.random() * 0.3, L * 0.72, d - 1)
        br(x, base - h, -math.pi / 2, h * 0.5, 5)
    for i in range(14): tree(c, 18 + i * 37 + rnd.randint(-6, 6), 200, rnd.randint(30, 50), H('a69aa0'), rnd)
    c.rect(0, 196, BW, 20, H('a69aa0'))
    save_img(c, 'bg/orchard_0.png')
    c = Canvas(BW, BH)
    for i in range(8): tree(c, 30 + i * 64 + rnd.randint(-8, 8), 216, rnd.randint(60, 90), H('3a3336'), rnd, H('e6dccb'))
    c.rect(0, 206, BW, 10, H('3a3336'))
    save_img(c, 'bg/orchard_1.png')
    c = Canvas(BW, BH)
    for i in range(3):
        x = 60 + i * 180
        c.line(x, -5, x + 30, 70, H('141214'), 4); c.line(x + 30, 70, x + 70, 90, H('141214'), 2); c.line(x + 30, 70, x + 20, 110, H('141214'), 2)
        for k in range(6): c.px(x + 30 + rnd.randint(-20, 40), 70 + rnd.randint(-5, 40), H('e6dccb'))
    save_img(c, 'bg/orchard_2.png')
    # RESERVOIR --------------------------------------------------------
    c = Canvas(BW, BH); grad(c, H('050d12'), H('0f2d33'))
    for i in range(5):  # distant aqueduct arches
        x = i * 110
        c.rect(x, 40, 100, 14, H('0c2228'))
        for k in range(3): c.rect(x + 8 + k * 32, 54, 8, 162, H('0c2228'))
        for k in range(3): c.ellipse(x + 28 + k * 32, 60, 12, 8, H('0f2d33'))
    for _ in range(50):
        x, y = rnd.randint(0, BW - 1), rnd.randint(60, 210)
        c.px(x, y, (143, 224, 214, 255) if rnd.random() > 0.6 else (60, 140, 140, 255))
    save_img(c, 'bg/reservoir_0.png')
    c = Canvas(BW, BH)
    for i in range(4):
        x = 20 + i * 130
        c.rect(x, 0, 10, BH, H('081a1f')); c.rect(x + 2, 0, 2, BH, H('12303a'))
        for y in range(20, BH, 30): c.rect(x - 4, y, 18, 4, H('081a1f'))
        c.rect(x + 30, 0, 6, BH, (60, 140, 150, 90))  # waterfall
        for y in range(0, BH, 3): c.px(x + 31 + (y * 7) % 4, y, (180, 240, 235, 140))
    save_img(c, 'bg/reservoir_1.png')
    c = Canvas(BW, BH)
    for i in range(6):
        x = 40 + i * 90
        for y in range(0, 50 + (i % 3) * 20, 4): c.rect(x, y, 2, 3, H('0a1418'))
    for y in range(180, BH):
        for x in range(BW):
            if dither_ok(x, y, (y - 180) / 50): c.px(x, y, (40, 110, 110, 90))
    save_img(c, 'bg/reservoir_2.png')
    # UNDERCHOIR -------------------------------------------------------
    c = Canvas(BW, BH); grad(c, H('0a0507'), H('2a0d13'))
    c.ellipse(256, 70, 40, 40, H('3a1018')); c.ellipse(256, 70, 34, 34, H('5a1a22'))
    for k in range(12):
        a = k * math.pi / 6
        c.line(256, 70, 256 + math.cos(a) * 34, 70 + math.sin(a) * 34, H('2a0d13'))
    c.ellipse(256, 70, 8, 8, H('ece4cc'))
    for i in range(6):
        x = i * 90 + 10
        c.rect(x, 0, 22, BH, H('150709')); c.rect(x + 4, 0, 2, BH, H('2a1014'))
    save_img(c, 'bg/underchoir_0.png')
    c = Canvas(BW, BH)
    for i in range(7):
        x = 30 + i * 74; L = 30 + (i * 37) % 60
        c.line(x, 0, x, L, H('1a0a0e'))
        c.poly([(x - 8, L + 16), (x - 6, L + 4), (x, L), (x + 6, L + 4), (x + 8, L + 16)], H('1a0a0e'))
    save_img(c, 'bg/underchoir_1.png')
    c = Canvas(BW, BH)
    for x0 in (100, 380):
        c.rect(x0, 0, 26, BH, H('8a8270')); c.rect(x0 + 2, 0, 6, BH, H('b9b09a')); c.rect(x0 + 20, 0, 6, BH, H('5c5446'))
        c.rect(x0 - 4, 30, 34, 6, H('6e6658'))
    save_img(c, 'bg/underchoir_2.png')
    # LAST BELL --------------------------------------------------------
    c = Canvas(BW, BH); grad(c, H('05040a'), H('1d1834'))
    for r in (90, 70, 50):
        for i in range(180):
            a = i * math.pi / 90
            c.px(256 + math.cos(a) * r, 120 + math.sin(a) * r * 0.4, (166, 184, 255, 255))
    c.poly([(196, 200), (206, 90), (256, 60), (306, 90), (316, 200)], H('120f20'))
    c.rect(190, 196, 132, 8, H('120f20'))
    for _ in range(60): c.px(rnd.randint(0, BW - 1), rnd.randint(0, BH - 1), (232, 238, 255, 255))
    save_img(c, 'bg/lastbell_0.png')
    c = Canvas(BW, BH)
    for i in range(10):
        x, y = rnd.randint(0, BW - 20), rnd.randint(20, 190)
        c.poly([(x, y), (x + rnd.randint(8, 18), y + 3), (x + 6, y + rnd.randint(6, 12))], H('241e3a'))
    for i in range(4):
        x = 60 + i * 128
        for y in range(0, 120, 5): c.rect(x + int(math.sin(y * 0.05) * 6), y, 3, 4, H('2a2340'))
    save_img(c, 'bg/lastbell_1.png')
    c = Canvas(BW, BH)
    for y in range(170, BH):
        for x in range(BW):
            if dither_ok(x, y, (y - 170) / 60): c.px(x, y, (120, 130, 200, 90))
    save_img(c, 'bg/lastbell_2.png')

# ------------------------------------------------------------ PROPS & FX
def build_props():
    rnd = random.Random(11)
    FL = [H('8a2c12'), H('e0661f'), H('ffc24a'), H('fff6c8')]
    def flame(c, x, y, t, s=1.0):
        h = int((4 + math.sin(t * 7) * 1.2) * s)
        for i in range(h):
            w = max(0, int((h - i) * 0.45 * s))
            col = FL[3] if i < h * 0.3 else (FL[2] if i < h * 0.6 else FL[1])
            sway = int(round(math.sin(t * 5 + i * 0.6) * (i / max(1, h)) * 1.5))
            c.rect(x - w // 2 + sway, y - i, max(1, w), 1, col)
    wax = [H('5c5143'), H('9d8f72'), H('d9cca5'), H('f6efd6')]
    sh = Sheet('props16', 16, 16, (8, 15))
    def candles(t):
        c = Canvas(16, 16)
        for x, h in ((3, 6), (7, 9), (11, 5)):
            c.rect(x, 16 - h, 3, h, wax[2]); c.px(x + 2, 16 - h, wax[3]); c.px(x, 15, wax[1])
        c.rect(1, 15, 14, 1, wax[1])
        o = Canvas(16, 16); o.paste(outline(c.img), 0, 0)
        for i, (x, h) in enumerate(((3, 6), (7, 9), (11, 5))): flame(o, x + 1, 15 - h, t * 6 + i, 0.8)
        return o
    sh.add_anim('candles', [candles(i / 4) for i in range(4)], 8)
    def orb(t, col, col2):
        c = Canvas(16, 16)
        r = 3 + (1 if t in (1, 2) else 0)
        for yy in range(-6, 7):
            for xx in range(-6, 7):
                d = math.hypot(xx, yy)
                if d < r: c.px(8 + xx, 8 + yy, col2 if d < r - 1.5 else col)
                elif d < 6 and dither_ok(xx + 8, yy + 8, (6 - d) / 6 * 0.6): c.px(8 + xx, 8 + yy, (col[0], col[1], col[2], 120))
        for k in range(2):
            a = t * 1.3 + k * math.pi
            c.px(8 + math.cos(a) * 6, 8 + math.sin(a) * 6, col2)
        return c
    sh.add_anim('memory', [orb(i, H('ecd07a'), H('fff6d8')) for i in range(6)], 8)
    sh.add_anim('relic', [orb(i, H('8fe0d6'), H('e8fffb')) for i in range(6)], 8)
    def heart(t):
        c = Canvas(16, 16)
        c.line(8, 2, 8, 14, H('a8323a')); c.line(5, 4, 5, 12, H('a8323a')); c.line(11, 4, 11, 12, H('a8323a'))
        c.rect(4, 2, 9, 1, H('dcb46a')); c.rect(4, 14, 9, 1, H('dcb46a'))
        if t % 2: c.px(8, 6 + t, H('fff6d8'))
        o = Canvas(16, 16); o.paste(outline(c.img), 0, 0); return o
    sh.add_anim('heartstring', [heart(i) for i in range(4)], 6)
    def pin(t):
        c = Canvas(16, 16)
        c.line(8, 3, 8, 13, H('a9b9c4')); c.rect(6, 2, 5, 3, H('dcb46a')); c.px(8 + (t % 2), 8, H('86ece6'))
        o = Canvas(16, 16); o.paste(outline(c.img), 0, 0); return o
    sh.add_anim('tuningpin', [pin(i) for i in range(4)], 6)
    def veil(t):
        c = Canvas(16, 16)
        for y in range(16):
            for x in range(16):
                if dither_ok(x + t, y + t * 2, 0.45 + 0.3 * math.sin((x * 0.6 + y * 0.4) + t)):
                    c.px(x, y, (190, 200, 235, 170))
        return c
    sh.add_anim('veil', [veil(i) for i in range(4)], 6)
    def grave(v):
        c = Canvas(16, 16)
        st = H('4a4448')
        if v == 0: c.rect(5, 6, 6, 10, st); c.rect(6, 5, 4, 1, st); c.line(7, 8, 9, 8, H('2a2630')); c.line(8, 7, 8, 11, H('2a2630'))
        if v == 1: c.rect(7, 4, 2, 12, st); c.rect(4, 7, 8, 2, st)
        if v == 2: c.rect(3, 10, 10, 6, st); c.px(5, 12, H('2a2630')); c.px(9, 12, H('2a2630'))
        o = Canvas(16, 16); o.paste(outline(c.img), 0, 0); return o
    sh.add_anim('grave', [grave(i) for i in range(3)], 1)
    def algae(t):
        c = Canvas(16, 16)
        for i in range(5):
            x = 2 + i * 3; h = 4 + (i * 5) % 7
            for y in range(h):
                c.px(x + int(math.sin(y * 0.8 + t) * 1), 15 - y, (143, 224, 214, 160 + (y * 10) % 90))
        return c
    sh.add_anim('algae', [algae(i * 0.8) for i in range(4)], 5)
    def flower(t):
        c = Canvas(16, 16)
        for i, x in enumerate((4, 9, 12)):
            c.line(x, 15, x + (t % 2) * (1 if i % 2 else -1), 9 + i, H('3a3336'))
            c.px(x + (t % 2) * (1 if i % 2 else -1), 8 + i, H('e6dccb')); c.px(x + 1, 9 + i, H('cfc5b4'))
        return c
    sh.add_anim('flowers', [flower(i) for i in range(2)], 2)
    def drip(t):
        c = Canvas(16, 16)
        y = (t * 4) % 16
        c.px(8, y, (143, 224, 214, 220)); c.px(8, y - 1, (143, 224, 214, 120))
        return c
    sh.add_anim('drip', [drip(i) for i in range(4)], 8)
    register('props16', sh.save('props'))

    # 32x48 props
    sh = Sheet('props32', 32, 48, (16, 47))
    def statue(v):
        c = Canvas(32, 48)
        st = [H('2c2830'), H('4a4450'), H('6e6672'), H('948c98')]
        c.rect(8, 40, 16, 8, st[1]); c.rect(7, 40, 18, 2, st[2])
        c.poly([(11, 40), (12, 16), (20, 16), (22, 40)], st[2]); c.poly([(13, 18), (16, 18), (17, 38), (13, 38)], st[3])
        if v == 0:
            c.ellipse(16, 12, 4, 5, st[3]); c.rect(12, 7, 8, 2, st[2])
            c.line(12, 20, 6, 14, st[2], 2); c.line(20, 20, 24, 22, st[2], 2)
            c.line(15, 12, 16, 16, st[0])  # weeping crack
        else:  # beheaded saint holding a bell
            c.rect(14, 14, 4, 2, st[1]); c.poly([(19, 26), (21, 20), (24, 26)], H('6f4a22'))
            c.line(12, 20, 19, 25, st[2], 2)
        o = Canvas(32, 48); o.paste(outline(c.img), 0, 0); return o
    sh.add_anim('statue', [statue(0)], 1); sh.add_anim('statue2', [statue(1)], 1)
    def banner(t):
        c = Canvas(32, 48)
        c.rect(6, 2, 20, 2, H('6f4a22'))
        for y in range(4, 40):
            sway = int(math.sin(t + y * 0.15) * (y - 4) / 18)
            w = 14 - (y > 34) * ((y * 7) % 5)
            c.rect(9 + sway, y, w, 1, H('6d1a22') if y % 9 else H('a8323a'))
            if 14 < y < 26: c.px(15 + sway, y, H('dcb46a'))
        c.rect(12, 18, 8, 1, H('dcb46a'))
        o = Canvas(32, 48); o.paste(outline(c.img), 0, 0); return o
    sh.add_anim('banner', [banner(i * 1.5) for i in range(4)], 4)
    def candelabra(t):
        c = Canvas(32, 48)
        g = [H('3a2614'), H('6f4a22'), H('a8773a')]
        c.rect(15, 20, 2, 26, g[1]); c.rect(11, 45, 10, 2, g[1])
        c.line(8, 22, 24, 22, g[1]); c.line(8, 22, 8, 17, g[1]); c.line(24, 22, 24, 17, g[1])
        for x in (8, 16, 24): c.rect(x - 1, 12, 3, 6, wax[2])
        o = Canvas(32, 48); o.paste(outline(c.img), 0, 0)
        for i, x in enumerate((8, 16, 24)): flame(o, x, 11, t * 6 + i)
        return o
    sh.add_anim('candelabra', [candelabra(i / 4) for i in range(4)], 8)
    def lantern(t):
        c = Canvas(32, 48)
        c.line(16, 0, 16, 26, H('3a2614'))
        sw = int(math.sin(t * math.pi * 2) * 1)
        c.rect(12 + sw, 26, 9, 11, H('3a2614')); c.rect(13 + sw, 28, 7, 7, H('ffc24a')); c.rect(15 + sw, 29, 3, 5, H('fff6c8'))
        c.poly([(11 + sw, 26), (16 + sw, 22), (22 + sw, 26)], H('6f4a22'))
        o = Canvas(32, 48); o.paste(outline(c.img), 0, 0); return o
    sh.add_anim('lantern', [lantern(i / 4) for i in range(4)], 4)
    def vigil(lit, t):
        """Checkpoint: the Vigil — a stone reliquary with a single tall candle and a hanging handbell."""
        c = Canvas(32, 48)
        st = [H('2c2830'), H('4a4450'), H('6e6672'), H('948c98')]
        c.rect(6, 34, 20, 14, st[1]); c.rect(5, 33, 22, 2, st[2]); c.rect(8, 37, 16, 8, st[0])
        c.rect(14, 38, 4, 6, H('dcb46a') if lit else H('6f4a22'))
        c.rect(15, 20, 3, 13, wax[2]); c.px(17, 20, wax[3])
        c.line(9, 33, 9, 24, st[2]); c.line(9, 24, 12, 24, st[2]); c.poly([(10, 30), (11, 26), (13, 30)], H('a8773a'))
        o = Canvas(32, 48); o.paste(outline(c.img), 0, 0)
        if lit:
            flame(o, 16, 19, t * 6, 1.4)
            for k in range(8):
                a = k * math.pi / 4 + t
                o.px(16 + math.cos(a) * 9, 16 + math.sin(a) * 6, (255, 194, 74, 120))
        return o
    sh.add_anim('vigil_off', [vigil(False, 0)], 1)
    sh.add_anim('vigil_on', [vigil(True, i / 4) for i in range(4)], 8)
    def silent_bell(t, ringing):
        """Mechanism struck by Toll Strike to open resonance gates."""
        c = Canvas(32, 48)
        c.rect(4, 6, 24, 3, H('3a2614')); c.rect(6, 9, 2, 39, H('3a2614')); c.rect(24, 9, 2, 39, H('3a2614'))
        a = math.sin(t * math.pi * 2) * (0.5 if ringing else 0.05)
        cx, cy = 16 + math.sin(a) * 8, 10 + math.cos(a) * 2
        c.line(16, 9, cx, cy + 4, H('6f4a22'))
        bx, by = int(cx), int(cy) + 4
        c.poly([(bx - 7, by + 16), (bx - 5, by + 4), (bx, by), (bx + 5, by + 4), (bx + 7, by + 16)], H('6f4a22') if not ringing else H('a8773a'))
        c.rect(bx - 8, by + 16, 17, 2, H('3a2614'))
        o = Canvas(32, 48); o.paste(outline(c.img), 0, 0)
        if ringing:
            for r in (12, 16):
                for k in range(24):
                    aa = k * math.pi / 12
                    o.px(bx + math.cos(aa) * r, by + 10 + math.sin(aa) * r, (134, 236, 230, 180 - r * 5))
        return o
    sh.add_anim('bell_idle', [silent_bell(i / 4, False) for i in range(4)], 3)
    sh.add_anim('bell_ring', [silent_bell(i / 6, True) for i in range(6)], 12)
    def deadtree(v):
        c = Canvas(32, 48)
        col = H('1d1a1e') if v == 0 else H('2a2528')
        c.line(16, 47, 15, 20, col, 3)
        rr = random.Random(v + 3)
        def br(x, y, a, L, d):
            if d == 0:
                if v == 1 and rr.random() > 0.4: c.px(x, y, H('e6dccb'))
                return
            ex, ey = x + math.cos(a) * L, y + math.sin(a) * L
            c.line(x, y, ex, ey, col, 2 if d > 2 else 1)
            br(ex, ey, a - 0.5, L * 0.7, d - 1); br(ex, ey, a + 0.5, L * 0.7, d - 1)
        br(15, 22, -math.pi / 2, 10, 4)
        o = Canvas(32, 48); o.paste(outline(c.img), 0, 0); return o
    sh.add_anim('deadtree', [deadtree(0)], 1); sh.add_anim('ashtree', [deadtree(1)], 1)
    def hangbell(t):
        c = Canvas(32, 48)
        a = math.sin(t * math.pi * 2) * 0.25
        ex, ey = 16 + math.sin(a) * 24, math.cos(a) * 24
        c.line(16, 0, ex, ey, H('2a2228'))
        bx, by = int(ex), int(ey)
        c.poly([(bx - 7, by + 16), (bx - 5, by + 3), (bx, by), (bx + 5, by + 3), (bx + 7, by + 16)], H('7a4048'))
        c.poly([(bx - 3, by + 14), (bx - 2, by + 4), (bx, by + 2), (bx + 1, by + 14)], H('a8323a'))
        c.rect(bx - 8, by + 16, 17, 2, H('3a1e25'))
        o = Canvas(32, 48); o.paste(outline(c.img), 0, 0); return o
    sh.add_anim('hangbell', [hangbell(i / 6) for i in range(6)], 5)
    def pipe(v):
        c = Canvas(32, 48)
        c.rect(12, 0, 8, 48, H('12303a')); c.rect(13, 0, 2, 48, H('3e8f92'))
        for y in (8, 30): c.rect(10, y, 12, 4, H('1f5560'))
        c.circle_outline(16, 20, 5, H('3e8f92'))
        o = Canvas(32, 48); o.paste(outline(c.img), 0, 0); return o
    sh.add_anim('pipe', [pipe(0)], 1)
    register('props32', sh.save('props'))

    # Seal door to the Last Bell — 64x96, 5 states (0..4 verses placed)
    sh = Sheet('seal', 64, 96, (32, 95))
    def seal(n, open_=0.0):
        c = Canvas(64, 96)
        st = [H('0e0c18'), H('282240'), H('3a3358'), H('554c7a')]
        c.rect(4, 8, 56, 88, st[1]); c.rect(8, 12, 48, 84, st[0])
        c.poly([(4, 8), (32, -4), (60, 8)], st[1])
        gap = int(open_ * 24)
        c.rect(8, 12, 24 - gap, 84, st[2]); c.rect(32 + gap, 12, 24 - gap, 84, st[2])
        c.line(32 - gap, 12, 32 - gap, 95, st[3]); c.line(32 + gap, 12, 32 + gap, 95, st[0])
        for i, (x, y) in enumerate(((20, 30), (44, 30), (20, 60), (44, 60))):
            if open_ > 0: break
            c.circle_outline(x, y, 5, H('dcb46a') if i < n else st[3])
            if i < n: c.ellipse(x, y, 3, 3, H('a6b8ff'))
        c.ellipse(32, 46, 6, 6, st[3]) if open_ == 0 else None
        return c
    sh.add_anim('state', [seal(i) for i in range(5)], 1, False)
    sh.add_anim('open', [seal(4, k / 5) for k in range(6)], 6, False)
    register('seal', sh.save('props'))

def build_props48():
    """The great bell of St. Ulme on its timber frame (48x64)."""
    sh = Sheet('props48', 48, 64, (24, 63))
    BR = [H('2c1d10'), H('5a3c1c'), H('8a6230'), H('c29550'), H('f0d08a')]
    WOOD = [H('1e140e'), H('3b2819'), H('5a3e27')]
    def bell(swing, glow=0.0, ring=0):
        c = Canvas(48, 64)
        # frame: two posts, a beam, braces
        c.rect(3, 6, 4, 58, WOOD[1]); c.rect(41, 6, 4, 58, WOOD[1])
        c.rect(4, 6, 1, 58, WOOD[2]); c.rect(42, 6, 1, 58, WOOD[2])
        c.rect(1, 4, 46, 5, WOOD[1]); c.rect(1, 4, 46, 1, WOOD[2]); c.rect(1, 8, 46, 1, WOOD[0])
        c.line(7, 14, 13, 9, WOOD[1], 2); c.line(41, 14, 35, 9, WOOD[1], 2)
        c.rect(1, 60, 8, 4, WOOD[0]); c.rect(39, 60, 8, 4, WOOD[0])
        a = swing
        px, py = 24, 9
        def rot(x, y):
            return (px + (x - px) * math.cos(a) - (y - py) * math.sin(a), py + (x - px) * math.sin(a) + (y - py) * math.cos(a))
        body = [rot(*p) for p in [(14, 50), (16, 22), (19, 15), (24, 13), (29, 15), (32, 22), (34, 50), (36, 54), (12, 54)]]
        c.poly(body, BR[2])
        c.poly([rot(*p) for p in [(17, 50), (18, 23), (21, 17), (24, 16), (24, 50)]], BR[3])
        c.poly([rot(*p) for p in [(29, 18), (31, 24), (32, 50), (29, 50)]], BR[1])
        for yy, col in ((27, BR[4]), (29, BR[1]), (47, BR[4]), (49, BR[1])):
            p1, p2 = rot(15, yy), rot(33, yy)
            c.line(p1[0], p1[1], p2[0], p2[1], col)
        c.poly([rot(*p) for p in [(12, 54), (36, 54), (36, 56), (12, 56)]], BR[0])
        # the crack through the shoulder of the bell
        cr = [rot(*p) for p in [(26, 16), (25, 22), (27, 27), (25, 34)]]
        for i in range(len(cr) - 1): c.line(cr[i][0], cr[i][1], cr[i + 1][0], cr[i + 1][1], BR[0])
        h1 = rot(24, 13); c.line(24, 9, h1[0], h1[1], WOOD[0], 2)
        o = Canvas(48, 64); o.paste(outline(c.img), 0, 0)
        if glow > 0:
            for yy in range(14, 56):
                for xx in range(12, 37):
                    if o.get(xx, yy)[3] > 0 and o.get(xx, yy) != OUTLINE and dither_ok(xx, yy, glow * 0.22) and xx < 26:
                        o.px(xx, yy, BR[4])
        if ring:
            cx, cy = rot(24, 40)
            for r in (10 + ring * 4, 14 + ring * 5):
                for k in range(36):
                    aa = k * math.pi / 18
                    if k % 2: o.px(cx + math.cos(aa) * r, cy + math.sin(aa) * r * 0.7, (236, 208, 122, max(40, 220 - r * 6)))
        return o
    sh.add_anim('great_bell_idle', [bell(math.sin(i / 6 * math.tau) * 0.02) for i in range(6)], 3)
    sh.add_anim('great_bell_ring', [bell(math.sin(i / 10 * math.tau * 1.5) * 0.28 * (1 - i / 12), 0.5, (i % 4) + 1) for i in range(12)], 12, False)
    sh.add_anim('great_bell_awake', [bell(math.sin(i / 6 * math.tau) * 0.03, 0.25 + 0.15 * math.sin(i)) for i in range(6)], 4)
    register('props48', sh.save('props'))

def build_fx():
    sh = Sheet('fx', 32, 32, (16, 16))
    def spark(t, col=(255, 250, 230)):
        c = Canvas(32, 32)
        r = 3 + t * 4
        for k in range(8):
            a = k * math.pi / 4 + (0.4 if k % 2 else 0)
            L = r * (1.0 if k % 2 == 0 else 0.6)
            c.line(16 + math.cos(a) * (r - L * 0.6), 16 + math.sin(a) * (r - L * 0.6), 16 + math.cos(a) * L * 1.4, 16 + math.sin(a) * L * 1.4,
                   (col[0], col[1], col[2], max(0, 255 - t * 60)))
        if t < 2: c.ellipse(16, 16, 3 - t, 3 - t, (255, 255, 255, 255))
        return c
    sh.add_anim('hit', [spark(i) for i in range(4)], 20, False)
    sh.add_anim('hit_gold', [spark(i, (236, 208, 122)) for i in range(4)], 20, False)
    def dust(t):
        c = Canvas(32, 32)
        for k in range(5):
            x = 16 + (k - 2) * (3 + t * 2); y = 26 - t - abs(k - 2)
            r = max(0, 3 - t * 0.6)
            if r > 0: c.ellipse(x, y, r, r, (160, 150, 150, 200 - t * 40))
        return c
    sh.add_anim('dust', [dust(i) for i in range(5)], 14, False)
    def ring_fx(t, col):
        c = Canvas(32, 32)
        r = 4 + t * 3
        for k in range(48):
            a = k * math.pi / 24
            c.px(16 + math.cos(a) * r, 16 + math.sin(a) * r, (col[0], col[1], col[2], max(0, 255 - t * 50)))
        return c
    sh.add_anim('parry_ring', [ring_fx(i, (236, 208, 122)) for i in range(5)], 18, False)
    sh.add_anim('note_ring', [ring_fx(i, (168, 50, 58)) for i in range(5)], 14, False)
    def wave(t):
        """Toll Strike projectile — concentric resonance crescents."""
        c = Canvas(32, 32)
        for j, r in enumerate((6, 10, 13)):
            for k in range(30):
                a = -1.1 + k * 2.2 / 29
                c.px(10 + math.cos(a) * (r + (t % 2)), 16 + math.sin(a) * (r + (t % 2)), (134, 236, 230, 255 - j * 60) if k % 2 == 0 or j == 0 else (236, 208, 122, 200))
        return c
    sh.add_anim('wave', [wave(i) for i in range(4)], 16, True)
    def orbshot(t, col, col2):
        c = Canvas(32, 32)
        c.ellipse(16, 16, 3, 3, col); c.ellipse(16, 16, 1, 1, col2)
        for k in range(3): c.px(16 - 4 - k * 2, 16 + ((t + k) % 3) - 1, (col[0], col[1], col[2], 160 - k * 40))
        return c
    sh.add_anim('wax', [orbshot(i, (255, 194, 74, 255), (255, 246, 200, 255)) for i in range(3)], 12)
    sh.add_anim('seed', [orbshot(i, (230, 220, 203, 255), (120, 110, 100, 255)) for i in range(3)], 12)
    sh.add_anim('glass', [orbshot(i, (143, 224, 214, 255), (232, 255, 251, 255)) for i in range(3)], 12)
    sh.add_anim('note', [orbshot(i, (168, 50, 58, 255), (236, 228, 204, 255)) for i in range(3)], 12)
    sh.add_anim('light', [orbshot(i, (166, 184, 255, 255), (255, 255, 255, 255)) for i in range(3)], 12)
    def pillar(t, col):
        c = Canvas(32, 32)
        h = [10, 30, 32, 24][t]
        for y in range(32 - h, 32):
            w = 3 + int(math.sin(y * 0.6 + t) * 1.5)
            c.rect(16 - w, y, w * 2, 1, col if (y + t) % 3 else (255, 250, 230, 230))
        return c
    sh.add_anim('flame_pillar', [pillar(i, (224, 102, 31, 230)) for i in range(4)], 10, False)
    def root(t):
        c = Canvas(32, 32)
        h = [8, 28, 30, 20][t]
        c.poly([(12, 32), (16, 32 - h), (20, 32)], H('342e31')); c.line(16, 32 - h, 16, 31, H('857a77'))
        c.poly([(6, 32), (8, 32 - h // 2), (11, 32)], H('221e21'))
        return Canvas(32, 32) if False else c
    sh.add_anim('root', [root(i) for i in range(4)], 10, False)
    def shock(t):
        c = Canvas(32, 32)
        for x in range(32):
            h = int(max(0, 6 - abs(x - 16) / 3) * (1 - t * 0.2))
            for y in range(h): c.px(x, 31 - y, (236, 208, 122, 200 - y * 25))
        return c
    sh.add_anim('shock', [shock(i) for i in range(4)], 12)
    def mote(t):
        c = Canvas(32, 32)
        c.px(16, 16, (236, 208, 122, 255));
        if t % 2: c.px(15, 16, (236, 208, 122, 120)); c.px(17, 16, (236, 208, 122, 120)); c.px(16, 15, (236, 208, 122, 120)); c.px(16, 17, (236, 208, 122, 120))
        return c
    sh.add_anim('mote', [mote(i) for i in range(4)], 6)
    def warn(t):
        c = Canvas(32, 32)
        for x in range(4, 28):
            if (x + t) % 4 < 2: c.px(x, 30, (255, 80, 60, 220)); c.px(x, 31, (255, 80, 60, 140))
        return c
    sh.add_anim('warn', [warn(i) for i in range(4)], 12)
    register('fx', sh.save('fx'))
    # soft light blobs (additive "fake lights")
    for name, col in (('light_warm', (255, 190, 90)), ('light_cool', (120, 220, 220)), ('light_pale', (200, 210, 255)), ('light_red', (220, 70, 80))):
        c = Canvas(64, 64)
        for y in range(64):
            for x in range(64):
                d = math.hypot(x - 31.5, y - 31.5) / 32
                if d < 1:
                    a = (1 - d) ** 2
                    # quantised falloff keeps it pixel-art friendly
                    a = round(a * 6) / 6
                    c.px(x, y, (col[0], col[1], col[2], int(a * 255)))
        save_img(c, 'fx/%s.png' % name)

# ------------------------------------------------------------ UI
def text_img(s, scale=1, col=(255, 255, 255, 255)):
    w = sum(max(len(r) for r in GLYPHS.get(ch, ['...'])) + 1 if ch != ' ' else 4 for ch in s)
    c = Canvas(w * scale + 2, 10 * scale + 2)
    x = 1
    for ch in s:
        if ch == ' ': x += 4 * scale; continue
        rows = GLYPHS[ch]
        for yy, r in enumerate(rows):
            for xx, v in enumerate(r):
                if v == '#': c.rect(x + xx * scale, 1 + yy * scale, scale, scale, col)
        x += (max(len(r) for r in rows) + 1) * scale
    return c

def build_ui():
    gold = [H('3a2614'), H('6f4a22'), H('a8773a'), H('dcb46a'), H('fff0c0')]
    # touch button base (64x64): bronze ring with four ornament ticks
    for state in ('up', 'down'):
        c = Canvas(64, 64)
        for y in range(64):
            for x in range(64):
                d = math.hypot(x - 31.5, y - 31.5)
                if d < 29:
                    c.px(x, y, (18, 14, 22, 150) if state == 'up' else (60, 50, 40, 190))
                if 27 <= d < 30:
                    c.px(x, y, gold[3] if (y < 30 and state == 'up') else gold[2])
                if 25 <= d < 26:
                    c.px(x, y, (gold[1][0], gold[1][1], gold[1][2], 200))
        for k in range(4):
            a = k * math.pi / 2 + math.pi / 4
            c.rect(31 + math.cos(a) * 28 - 1, 31 + math.sin(a) * 28 - 1, 3, 3, gold[4])
        save_img(c, 'ui/btn_%s.png' % state)
    # icons 32x32
    ic = lambda: Canvas(32, 32)
    W = (236, 228, 204, 255); A = (134, 236, 230, 255); Gd = (236, 208, 122, 255)
    c = ic(); c.line(8, 24, 23, 9, W, 2); c.line(22, 8, 25, 7, A); c.line(24, 10, 25, 7, A); c.line(7, 21, 11, 25, Gd, 2); save_img(c, 'ui/icon_attack.png')
    c = ic(); c.poly([(16, 6), (25, 16), (19, 16), (19, 25), (13, 25), (13, 16), (7, 16)], W); save_img(c, 'ui/icon_jump.png')
    c = ic()
    for k in range(40):
        a = k * 0.15; r = 3 + k * 0.25
        c.px(16 + math.cos(a) * r, 16 + math.sin(a) * r, W if k % 3 else A)
        c.px(16 + math.cos(a) * r + 1, 16 + math.sin(a) * r, W)
    save_img(c, 'ui/icon_dodge.png')
    c = ic(); c.line(16, 6, 16, 26, W, 2); c.line(12, 22, 20, 22, Gd, 2)
    for k in range(20):
        a = -2.4 + k * 0.08; c.px(16 + math.cos(a) * 11, 16 + math.sin(a) * 11, Gd); c.px(16 - math.cos(a) * 11, 16 + math.sin(a) * 11, Gd)
    save_img(c, 'ui/icon_parry.png')
    c = ic()
    c.poly([(9, 22), (11, 11), (16, 7), (21, 11), (23, 22)], W); c.rect(8, 22, 17, 2, Gd)
    for r in (13, 15):
        for k in range(10): a = -0.6 + k * 0.13; c.px(16 + math.cos(a) * r, 16 + math.sin(a) * r, A); c.px(16 - math.cos(a) * r, 16 + math.sin(a) * r, A)
    save_img(c, 'ui/icon_special.png')
    c = ic(); c.rect(8, 13, 16, 11, Gd); c.rect(8, 10, 16, 3, W); c.rect(14, 16, 4, 4, (106, 70, 30, 255)); c.px(24, 18, W); c.px(25, 17, W)
    for k in range(3): c.px(12 + k * 4, 6 - (k % 2), A)
    save_img(c, 'ui/icon_heal.png')
    c = ic(); c.ellipse(16, 16, 9, 6, W); c.ellipse(16, 16, 4, 4, (30, 24, 36, 255)); c.ellipse(16, 16, 2, 2, A); save_img(c, 'ui/icon_interact.png')
    c = ic(); c.rect(10, 8, 4, 16, W); c.rect(18, 8, 4, 16, W); save_img(c, 'ui/icon_pause.png')
    c = ic(); c.poly([(10, 6), (24, 16), (10, 26)], W); save_img(c, 'ui/icon_play.png')
    # joystick
    c = Canvas(96, 96)
    for y in range(96):
        for x in range(96):
            d = math.hypot(x - 47.5, y - 47.5)
            if d < 46: c.px(x, y, (18, 14, 22, 110))
            if 44 <= d < 46: c.px(x, y, gold[2])
            if 30 <= d < 31 and (int(math.degrees(math.atan2(y - 47.5, x - 47.5))) // 12) % 2 == 0: c.px(x, y, (gold[3][0], gold[3][1], gold[3][2], 120))
    for k in range(4):
        a = k * math.pi / 2
        x, y = 47.5 + math.cos(a) * 38, 47.5 + math.sin(a) * 38
        c.poly([(x + math.cos(a) * 4, y + math.sin(a) * 4), (x + math.cos(a + 2.2) * 3, y + math.sin(a + 2.2) * 3), (x + math.cos(a - 2.2) * 3, y + math.sin(a - 2.2) * 3)], gold[3])
    save_img(c, 'ui/stick_base.png')
    c = Canvas(40, 40)
    for y in range(40):
        for x in range(40):
            d = math.hypot(x - 19.5, y - 19.5)
            if d < 18: c.px(x, y, gold[2] if d > 15 else ((60, 52, 70, 230) if y > 18 else (90, 80, 100, 230)))
    c.ellipse(19.5, 19.5, 4, 4, H('86ece6'))
    save_img(c, 'ui/stick_knob.png')
    # HUD: health frame — a bar shaped like a reliquary ribbon
    c = Canvas(108, 14)
    c.rect(4, 3, 100, 8, (12, 8, 14, 230))
    c.rect(4, 2, 100, 1, gold[2]); c.rect(4, 11, 100, 1, gold[1]); c.rect(3, 3, 1, 8, gold[2]); c.rect(104, 3, 1, 8, gold[1])
    c.poly([(0, 7), (4, 2), (4, 12)], gold[3]); c.poly([(107, 7), (104, 2), (104, 12)], gold[2])
    for x in range(14, 104, 12): c.px(x, 2, gold[4])
    save_img(c, 'ui/bar_frame.png')
    c = Canvas(4, 6); c.rect(0, 0, 4, 6, H('a8323a')); c.rect(0, 0, 4, 1, H('e06a6a')); c.rect(0, 5, 4, 1, H('6d1a22')); save_img(c, 'ui/bar_health.png')
    c = Canvas(4, 6); c.rect(0, 0, 4, 6, H('2f9d9a')); c.rect(0, 0, 4, 1, H('86ece6')); c.rect(0, 5, 4, 1, H('1f5560')); save_img(c, 'ui/bar_res.png')
    c = Canvas(4, 6); c.rect(0, 0, 4, 6, H('ecd07a')); save_img(c, 'ui/bar_trail.png')
    c = Canvas(12, 12); c.rect(1, 4, 10, 7, gold[3]); c.rect(1, 2, 10, 2, gold[4]); c.rect(5, 6, 2, 2, gold[0]); save_img(outline(c.img), 'ui/flask_full.png')
    c = Canvas(12, 12); c.rect(1, 4, 10, 7, (70, 60, 70, 255)); c.rect(1, 2, 10, 2, (100, 90, 100, 255)); save_img(outline(c.img), 'ui/flask_empty.png')
    # boss bar frame
    c = Canvas(260, 12)
    c.rect(6, 3, 248, 6, (12, 8, 14, 230)); c.rect(6, 2, 248, 1, gold[2]); c.rect(6, 9, 248, 1, gold[1])
    c.poly([(0, 6), (6, 0), (6, 11)], gold[3]); c.poly([(259, 6), (253, 0), (253, 11)], gold[3])
    save_img(c, 'ui/boss_frame.png')
    # 9-slice panels (24x24, margin 8)
    for name, bg, edge, corner in (('panel', (14, 10, 18, 235), gold[2], gold[3]), ('dialog', (10, 8, 14, 225), gold[1], gold[3]),
                                   ('button', (30, 24, 36, 230), gold[1], gold[2]), ('button_hi', (58, 44, 40, 240), gold[3], gold[4])):
        c = Canvas(24, 24)
        c.rect(1, 1, 22, 22, bg)
        c.rect(2, 1, 20, 1, edge); c.rect(2, 22, 20, 1, edge); c.rect(1, 2, 1, 20, edge); c.rect(22, 2, 1, 20, edge)
        for (x, y) in ((1, 1), (21, 1), (1, 21), (21, 21)):
            c.rect(x, y, 2, 2, corner)
        if name in ('panel', 'dialog'):
            for (x, y) in ((3, 3), (20, 3), (3, 20), (20, 20)): c.px(x, y, corner)
        save_img(c, 'ui/%s.png' % name)
    # map cells / markers
    c = Canvas(8, 8); c.ellipse(3.5, 3.5, 3, 3, H('ffc24a')); save_img(c, 'ui/map_vigil.png')
    c = Canvas(8, 8); c.poly([(4, 0), (7, 7), (0, 7)], H('86ece6')); save_img(c, 'ui/map_player.png')
    c = Canvas(8, 8); c.rect(1, 1, 6, 6, H('a8323a')); save_img(c, 'ui/map_boss.png')
    # TITLE LOGO
    t1 = text_img('THE LAST', 2, (220, 200, 150, 255)); t2 = text_img('HYMN', 5, (236, 208, 122, 255))
    W_ = max(t1.w, t2.w) + 40
    c = Canvas(W_, t1.h + t2.h + 22)
    c.paste(t1, (W_ - t1.w) // 2, 0)
    c.paste(t2, (W_ - t2.w) // 2, t1.h + 6)
    # gradient on the big word
    for y in range(c.h):
        for x in range(c.w):
            p = c.get(x, y)
            if p[3] and y > t1.h:
                k = (y - t1.h) / t2.h
                c.px(x, y, lerp_c(H('fff0c0'), H('a8773a'), k))
    # bell glyph replacing nothing: a thin staff line through the title
    y = c.h - 8
    c.line(4, y, W_ - 5, y, gold[2]); c.line(4, y + 3, W_ - 5, y + 3, gold[1])
    for k, x in enumerate(range(12, W_ - 10, 22)):
        c.ellipse(x, y + 1 - (k % 3), 2, 1, gold[3]); c.line(x + 2, y - 5 - (k % 3), x + 2, y + 1 - (k % 3), gold[3])
    logo = outline(c.img, OUTLINE, diag=True)
    save_img(logo, 'ui/logo.png')
    # cutscene vignette (dark radial)
    c = Canvas(160, 90)
    for y in range(90):
        for x in range(160):
            d = math.hypot((x - 79.5) / 80, (y - 44.5) / 45)
            if d > 0.6:
                a = min(1, (d - 0.6) / 0.6)
                if dither_ok(x, y, a): c.px(x, y, (0, 0, 0, 255))
    save_img(c, 'ui/vignette.png')

if __name__ == '__main__':
    build_tiles(); build_bgs(); build_props(); build_props48(); build_fx(); build_ui()
    write_meta()
    print('world done')
