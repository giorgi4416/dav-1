"""THE LAST HYMN 4.1 — memories of Eda and the final cinematic.
- 'kidst': Eda and Ilyan as children, STANDING (walk, sing, speak, plant, jar, cry, look up, reach).
- 'memfolk': figures inside memories (the ferryman rowing, the man in red, Father at the Bell, mourners).
- eight memory settings, each three parallax layers (assets/v41/mem_<id>_{0,1,2}.png), warm and "remembered".
- the Heart of the Bell and Orvela at dawn (finale environments), Eda's close-ups, Ilyan unmasked,
  the dropped mask, two hands meeting, and Eda grown (human, for the Lullaby epilogue)."""
import math, random
from PIL import Image
from pix import *

H = hexc
SKIN = [H('6e4a3e'), H('a3735d'), H('c99a80'), H('e0b89c')]
EDA_HAIR = [H('3a1e10'), H('4a2614'), H('6b3b2a'), H('8a5236')]
EDA_DRESS = [H('6a604f'), H('8a7f6a'), H('c9bc9a'), H('ebe2c8')]
IL_HAIR = [H('0d0a12'), H('15111b'), H('2c2335'), H('3a3045')]
IL_CLOTH = [H('0e131e'), H('172033'), H('25344d'), H('3a5170')]
SPEC = [H('2b2a5a'), H('5a63b8'), H('a6b8ff'), H('e8eeff')]
GOLD = [H('3a2614'), H('6f4a22'), H('a8773a'), H('dcb46a'), H('fff0c0')]

def sky(c, x0, y0, w, h, top, bot):
    for y in range(h):
        t = y / max(1, h - 1)
        for x in range(w):
            tt = t + (0.03 if dither_ok(x0 + x, y0 + y, 0.5) else -0.03)
            c.px(x0 + x, y0 + y, lerp_c(top, bot, max(0.0, min(1.0, tt))))

def glow_disc(c, cx, cy, r, col, strength=0.8):
    """Dithered soft disc of light painted INTO the layer (pixel-honest, no blur)."""
    for y in range(int(cy - r), int(cy + r)):
        for x in range(int(cx - r), int(cx + r)):
            d = math.hypot(x - cx, y - cy) / r
            if d < 1 and dither_ok(x, y, (1 - d) ** 1.6 * strength):
                p = c.get(x, y)
                if p[3]:
                    c.px(x, y, lerp_c(p, col, 0.45 * (1 - d) + 0.2))
                else:
                    c.px(x, y, col[:3] + (int(200 * (1 - d)),))

def roofs(c, base, w, col, rnd, hmin=20, hmax=60, wmin=26, wmax=60, spires=True):
    x = -10
    while x < w + 10:
        bw = rnd.randint(wmin, wmax); bh = rnd.randint(hmin, hmax)
        c.rect(x, base - bh, bw, bh + 60, col)
        if rnd.random() < 0.6:     # pitched roof
            c.poly([(x - 2, base - bh), (x + bw // 2, base - bh - bw // 3), (x + bw + 2, base - bh)], col)
        if spires and rnd.random() < 0.15:
            c.rect(x + bw // 2 - 3, base - bh - bw // 3 - 30, 6, 30, col)
            c.poly([(x + bw // 2 - 5, base - bh - bw // 3 - 30), (x + bw // 2, base - bh - bw // 3 - 46), (x + bw // 2 + 5, base - bh - bw // 3 - 30)], col)
        x += bw + rnd.randint(-4, 6)

def lit_windows(c, base, w, col, rnd, n=40, hmax=50):
    for _ in range(n):
        x = rnd.randint(0, w); y = base - rnd.randint(6, hmax)
        p = c.get(x, y)
        if p[3] and p[:3] != col[:3]:
            c.rect(x, y, 2, 3, col)

# ----------------------------------------------------------------------------------- children, standing
def kidst(who, pose, t):
    """32x48, origin bottom-centre. Children standing / moving. Faces small and soft, never detailed."""
    c = Canvas(32, 48)
    eda = who == 'eda'
    hair = EDA_HAIR if eda else IL_HAIR
    cl = EDA_DRESS if eda else IL_CLOTH
    cx = 16
    ph = t * math.tau
    bob = 1 if math.sin(ph) > 0.4 else 0
    lean = 0
    if pose == 'walk':
        bob = int(abs(math.sin(ph)) * 1.5)
    if pose == 'lookup': lean = -1
    top = 22 + bob
    kneel = pose == 'plant'
    if kneel:
        top = 30
    # legs
    if pose == 'walk':
        s = math.sin(ph) * 4
        c.line(cx - 2, 38, cx - 2 + s, 46, cl[0], 2); c.line(cx + 2, 38, cx + 2 - s, 46, cl[0], 2)
    elif kneel:
        c.poly([(cx - 8, 46), (cx + 8, 46), (cx + 6, 40), (cx - 6, 40)], cl[0])
    else:
        c.line(cx - 2, 38, cx - 2, 46, cl[0], 2); c.line(cx + 2, 38, cx + 2, 46, cl[0], 2)
    # body: Eda a dress, Ilyan a tunic + scarf
    if eda:
        c.poly([(cx - 4, top + 4), (cx + 4, top + 4), (cx + 8, top + 20 - (6 if kneel else 0)), (cx - 8, top + 20 - (6 if kneel else 0))], cl[2])
        c.poly([(cx - 1, top + 5), (cx + 3, top + 5), (cx + 5, top + 18 - (6 if kneel else 0)), (cx + 1, top + 18 - (6 if kneel else 0))], cl[3])
        c.line(cx - 8, top + 20 - (6 if kneel else 0), cx + 8, top + 20 - (6 if kneel else 0), cl[1])
    else:
        c.rect(cx - 4, top + 4, 8, 14, cl[2]); c.rect(cx - 4, top + 4, 3, 14, cl[3])
        c.rect(cx - 4, top + 4, 8, 2, H('ebe2c8'))
        if pose == 'walk':
            c.line(cx - 4, top + 5, cx - 8, top + 7 + int(math.sin(ph) * 1), H('ebe2c8'))
    # head (turned slightly right)
    hx, hy = cx + lean, top - 2
    if pose == 'lookup': hy -= 1
    if pose == 'cry': hy += 1 + (1 if math.sin(ph * 2) > 0 else 0)
    c.ellipse(hx, hy, 5, 5, hair[2])
    c.ellipse(hx + 1, hy + 1, 4, 4, SKIN[2])
    c.rect(hx - 4, hy - 5, 9, 3, hair[2]); c.rect(hx - 3, hy - 6, 7, 1, hair[3])
    if eda:   # long auburn hair down the back, moving
        for i in range(4):
            sw = int(math.sin(ph + i) * (1.5 if pose in ('walk', 'sing') else 0.5))
            c.line(hx - 4 + i, hy - 2, hx - 5 + i + sw, hy + 9 + (i % 2), hair[1 + (i % 2)])
    eyes_closed = pose in ('sing', 'cry') or (pose == 'stand' and int(t * 8) == 5)
    if eyes_closed:
        c.line(hx + 1, hy + 1, hx + 2, hy + 1, hair[0]); c.line(hx + 3, hy + 1, hx + 4, hy + 1, hair[0])
    else:
        ey = hy if pose != 'lookup' else hy - 1
        c.px(hx + 2, ey + 1, hair[0]); c.px(hx + 4, ey + 1, hair[0])
    if pose in ('sing', 'speak'):
        mo = 1 + int(abs(math.sin(ph * (2 if pose == 'sing' else 3))) * 1.6)
        c.rect(hx + 3, hy + 3, 1, mo, H('5a2a2a'))
    c.px(hx, hy + 2, H('d98a80'))
    # arms
    sh = (cx - 4, top + 6); sh2 = (cx + 4, top + 6)
    arm = cl[1] if eda else cl[1]
    if pose == 'sing':
        o = math.sin(ph) * 1
        c.line(*sh, cx - 8, top + 4 + o, arm, 2); c.line(*sh2, cx + 9, top + 3 - o, arm, 2)
    elif pose == 'speak':
        c.line(*sh, cx - 5, top + 14, arm, 2); c.line(*sh2, cx + 1, top + 10, arm, 2)   # hand on heart
    elif pose == 'plant':
        d = int(math.sin(ph) * 3)
        c.line(*sh2, cx + 9, top + 14 + d, arm, 2); c.line(*sh, cx - 3, top + 14, arm, 2)
        c.rect(cx + 9, 45, 2, 1, H('5a3a22'))
        if math.sin(ph) > 0.6: c.px(cx + 11, 43, H('8a6a44'))
    elif pose == 'jar':
        c.line(*sh, cx + 3, top + 8, arm, 2); c.line(*sh2, cx + 8, top + 6, arm, 2)
        jx, jy = cx + 9, top + 3
        c.rect(jx - 2, jy - 4, 5, 6, (170, 200, 220, 160)); c.rect(jx - 2, jy - 5, 5, 1, H('8a7f6a'))
        if int(t * 4) % 2 == 0: c.px(jx + 1, jy - 3, (255, 255, 255, 255))
        c.px(jx, jy, (120, 170, 220, 255))
    elif pose == 'cry':
        c.line(*sh, hx - 1, hy + 4, arm, 2); c.line(*sh2, hx + 4, hy + 4, arm, 2)
    elif pose == 'reach':
        c.line(*sh2, cx + 13, top + 4, arm, 2); c.line(*sh, cx - 5, top + 15, arm, 2)
    elif pose == 'lookup':
        c.line(*sh, cx - 5, top + 15, arm, 2); c.line(*sh2, cx + 5, top + 15, arm, 2)
    elif pose == 'walk':
        s = math.sin(ph) * 3
        c.line(*sh, cx - 4 - s, top + 14, arm, 2); c.line(*sh2, cx + 4 + s, top + 14, arm, 2)
    else:
        c.line(*sh, cx - 5, top + 15, arm, 2); c.line(*sh2, cx + 5, top + 15, arm, 2)
    o = Canvas(32, 48); o.paste(outline(c.img), 0, 0)
    if pose == 'sing':
        for k in range(3):
            q = (t + k / 3.0) % 1.0
            nx, ny = hx + 7 + int(q * 7), hy - 3 - int(q * 14)
            a = int(255 * (1 - q))
            for dx, dy in ((0, 0), (1, 0), (1, -1), (1, -2)):
                o.px(nx + dx, ny + dy, (255, 222, 140, a))
    if pose == 'cry' and int(t * 4) % 2 == 0:
        o.px(hx + 2, hy + 3, (150, 200, 255, 255))
    return o

# ----------------------------------------------------------------------------------- figures in memories
def memfolk(kind, t):
    c = Canvas(48, 64)
    ph = t * math.tau
    if kind == 'ferryman':      # hooded, rowing with a long oar
        c.poly([(18, 30), (30, 30), (34, 60), (14, 60)], H('2a2430'))
        c.ellipse(24, 26, 6, 7, H('1c1822')); c.ellipse(26, 28, 3, 3, H('3a3040'))
        a = math.sin(ph) * 0.5
        x1, y1 = 24 + math.cos(1.2 + a) * 22, 38 - math.sin(1.2 + a) * 22
        x2, y2 = 24 - math.cos(1.2 + a) * 26, 38 + math.sin(1.2 + a) * 26
        c.line(x1, y1, x2, y2, H('6b4426'), 2)
        c.line(22, 36, 24 + math.cos(1.2 + a) * 8, 38 - math.sin(1.2 + a) * 8, H('2a2430'), 3)
    elif kind == 'redman':      # tall man in red, eyes closed, listening (never named here)
        c.poly([(18, 18), (30, 18), (36, 63), (12, 63)], H('6d1a22'))
        c.poly([(22, 18), (27, 18), (30, 63), (24, 63)], H('a8323a'))
        c.ellipse(24, 12, 5, 6, H('b38f7a')); c.rect(19, 5, 10, 4, H('2a1a1a'))
        c.line(22, 12, 23, 12, H('3a2020')); c.line(26, 12, 27, 12, H('3a2020'))
        sw = int(math.sin(ph) * 1)
        c.line(18, 24, 14, 38 + sw, H('6d1a22'), 3); c.line(30, 24, 34, 38 - sw, H('6d1a22'), 3)
    elif kind == 'father':      # Father at the Bell: apron, hammer, bowed
        c.poly([(16, 26), (30, 24), (34, 63), (14, 63)], H('3a2a1e'))
        c.poly([(19, 30), (28, 29), (30, 56), (20, 56)], H('6b5a44'))
        c.ellipse(23, 20, 6, 6, H('a3735d')); c.rect(17, 13, 12, 4, H('9a9a9a'))
        c.line(23, 26, 23, 30, H('d8d8d8'), 2)       # grey beard
        a = math.sin(ph) * 0.2
        c.line(30, 30, 38, 42 + a * 10, H('3a2a1e'), 3); c.rect(36, 42 + int(a * 10), 6, 4, H('5a5a66'))
    elif kind == 'mourner':     # hooded mourner, swaying
        sw = int(math.sin(ph) * 1)
        c.poly([(16 + sw, 30), (30 + sw, 30), (34, 63), (12, 63)], H('2e2a34'))
        c.ellipse(23 + sw, 26, 6, 7, H('26222c'))
    elif kind == 'mother_grave':
        c.rect(14, 40, 20, 24, H('5a5650')); c.ellipse(24, 40, 10, 6, H('5a5650'))
        c.rect(22, 32, 4, 16, H('77736c')); c.rect(18, 36, 12, 3, H('77736c'))
    return outline(c.img)

# ----------------------------------------------------------------------------------- memory settings
W, HH = 560, 240
WARM = {'lullaby': (H('1c1428'), H('4a3346'), H('f3c27a')), 'rooftop': (H('f0b878'), H('7a5a6a'), H('fff0c0')),
        'names': (H('6a6670'), H('9a9490'), H('e8dcc0')), 'garden': (H('c8a070'), H('7a6a5a'), H('fff0c0')),
        'tears': (H('3a2a22'), H('6a4a32'), H('ffd890')), 'river': (H('d88a5a'), H('6a5a7a'), H('ffe0a0')),
        'choir': (H('2a1418'), H('5a2a2a'), H('ffcf80')), 'bell': (H('f6dca8'), H('b07a52'), H('ffffff'))}

def mem_layers(mid):
    rnd = random.Random(hash(mid) % 1000)
    top, bot, light = WARM[mid]
    far = Canvas(W, HH); mid_c = Canvas(W, HH); near = Canvas(W, HH)
    sky(far, 0, 0, W, HH, top, bot)
    ground = 190
    if mid == 'lullaby':        # an attic room at night: rain on a round window, a candle, the bed
        far.rect(0, 0, W, HH, H('2a1e1c')); sky(far, 0, 0, W, HH, H('2a1e1c'), H('3a2a24'))
        for x in range(0, W, 14): far.rect(x, 0, 1, ground, H('241a18'))       # boards
        far.ellipse(300, 86, 46, 46, H('1a1626')); sky(far, 256, 42, 88, 88, H('1c2438'), H('2c3450'))
        far.circle_outline(300, 86, 46, H('4a3426')); far.rect(298, 40, 4, 92, H('4a3426')); far.rect(254, 84, 92, 4, H('4a3426'))
        for i in range(60):                       # rain streaks on the glass
            x = rnd.randint(258, 342); y = rnd.randint(46, 126)
            if math.hypot(x - 300, y - 86) < 44: far.line(x, y, x - 1, y + 4, (140, 160, 200, 255))
        far.rect(0, ground, W, HH - ground, H('3a2a22'))
        mid_c.rect(120, 150, 180, 40, H('6a4a3a')); mid_c.rect(120, 146, 180, 6, H('ebe2c8')); mid_c.rect(116, 136, 8, 54, H('4a3022'))   # bed
        mid_c.rect(128, 140, 30, 10, H('d8ccb0'))                        # pillow
        mid_c.rect(392, 160, 24, 30, H('4a3022')); mid_c.rect(400, 148, 4, 12, H('ebe2c8'))   # stool + candle
        glow_disc(mid_c, 402, 146, 40, light, 0.7)
        mid_c.px(402, 145, (255, 240, 200, 255)); mid_c.px(402, 144, (255, 200, 90, 255))
        for x in range(0, W, 3):
            if dither_ok(x, 0, 0.5): near.rect(x, HH - 10, 3, 10, H('140e0c'))
        near.poly([(0, 0), (60, 0), (30, 40), (0, 60)], H('140e0c')); near.poly([(W, 0), (W - 80, 0), (W - 20, 50), (W, 70)], H('140e0c'))
    elif mid == 'rooftop':      # the Belfry roof at dawn: the whole city below, the sun coming up
        glow_disc(far, 380, 150, 120, light, 0.9)
        far.ellipse(380, 150, 18, 18, H('fff4d8'))
        roofs(far, 200, W, H('9a6a6a'), rnd, 20, 70, 30, 60)
        roofs(mid_c, 220, W, H('6a4450'), rnd, 30, 80, 40, 80)
        lit_windows(mid_c, 220, W, H('ffd890'), rnd, 30, 70)
        mid_c.rect(0, ground, W, 60, H('5a3a3a'))
        for x in range(0, W, 10): mid_c.line(x, ground, x + 5, ground + 50, H('4a2e30'))        # roof tiles
        near.rect(40, 30, 50, 170, H('3a2228')); near.poly([(32, 30), (65, -10), (98, 30)], H('3a2228'))   # belfry
        near.ellipse(65, 70, 14, 16, H('6f4a22')); near.rect(51, 84, 28, 4, H('6f4a22'))
        for i in range(8): far.line(200 + i * 30, 40 + (i % 3) * 8, 210 + i * 30, 38 + (i % 3) * 8, H('5a4448'))  # birds
    elif mid == 'names':        # a burial in grey rain; half the mourners cannot speak
        roofs(far, 150, W, H('7a7680'), rnd, 10, 50, 40, 90)
        far.rect(0, 150, W, 90, H('7a7480'))
        for i in range(14):
            x = 40 + i * 38 + rnd.randint(-6, 6); h = rnd.randint(14, 24)
            mid_c.rect(x, ground - h, 10, h, H('5a5660')); mid_c.ellipse(x + 5, ground - h, 5, 3, H('5a5660'))
        mid_c.rect(0, ground, W, 60, H('4a4650'))
        mid_c.rect(250, ground - 2, 60, 6, H('2a2620'))     # the open grave
        for i in range(140):
            x = rnd.randint(0, W); y = rnd.randint(0, HH)
            near.line(x, y, x - 2, y + 7, (200, 205, 220, 150))
    elif mid == 'garden':       # the hollow: ash trees, graves without names, pale flowers
        glow_disc(far, 280, 40, 140, light, 0.6)
        for i in range(7):
            x = 30 + i * 85
            far.line(x, ground, x + rnd.randint(-10, 10), 40, H('8a7a6a'), 5)
            for k in range(5):
                a = -math.pi / 2 + rnd.uniform(-1.2, 1.2)
                far.line(x, 80 + k * 14, x + math.cos(a) * 40, 80 + k * 14 + math.sin(a) * 30, H('8a7a6a'), 2)
        mid_c.rect(0, ground, W, 60, H('5a4a3e'))
        for i in range(10):
            x = 30 + i * 54 + rnd.randint(-8, 8)
            mid_c.rect(x, ground - 16, 3, 16, H('6a5a4a')); mid_c.rect(x - 5, ground - 12, 13, 3, H('6a5a4a'))
            for k in range(3):
                fx = x + rnd.randint(-10, 12); fy = ground - rnd.randint(1, 4)
                mid_c.line(fx, fy, fx, fy + 4, H('6a8a5a')); mid_c.px(fx, fy - 1, H('f4f0e8')); mid_c.px(fx + 1, fy - 1, H('e8e0f0'))
        for i in range(30):
            x = rnd.randint(0, W)
            near.px(x, HH - rnd.randint(2, 10), H('f4f0e8')); near.line(x, HH, x, HH - 6, H('3a4a32'))
    elif mid == 'tears':        # a small kitchen after the funeral: one window of late sun, a table, a black ribbon
        far.rect(0, 0, W, HH, H('3a2a22'))
        sky(far, 330, 40, 80, 100, H('ffd890'), H('f0a860'))
        far.rect(328, 38, 84, 4, H('5a3a28')); far.rect(328, 138, 84, 4, H('5a3a28')); far.rect(368, 40, 4, 100, H('5a3a28'))
        for i in range(10):     # the light falling across the room
            far.line(330 + i * 8, 140, 220 + i * 14, ground, (255, 216, 144, 60))
        far.rect(0, ground, W, 60, H('4a3426'))
        mid_c.rect(130, 150, 120, 8, H('6b4426')); mid_c.rect(136, 158, 6, 32, H('4a2e1a')); mid_c.rect(238, 158, 6, 32, H('4a2e1a'))
        mid_c.rect(170, 140, 10, 10, H('2a2a2a')); mid_c.line(172, 140, 168, 132, H('1a1a1a'), 2)   # black ribbon on a frame
        mid_c.rect(196, 136, 18, 14, H('8a6a44')); mid_c.rect(198, 138, 14, 10, H('c9bc9a'))
        glow_disc(mid_c, 370, 90, 70, light, 0.5)
    elif mid == 'river':        # the ferry at dusk; lanterns on the water
        glow_disc(far, 300, 120, 140, light, 0.8)
        far.ellipse(300, 130, 22, 22, H('ffe8c0'))
        roofs(far, 140, W, H('8a6a7a'), rnd, 10, 40, 30, 70)
        for y in range(140, HH):
            for x in range(W):
                k = (y - 140) / 100
                if dither_ok(x, y, 0.5): far.px(x, y, lerp_c(H('c07a5a'), H('3a3a5a'), k))
                else: far.px(x, y, lerp_c(H('d08a6a'), H('2a2a4a'), k))
        for i in range(40):        # sun glitter on the water
            x = 300 + rnd.randint(-60, 60); y = rnd.randint(150, 230)
            far.rect(x, y, rnd.randint(2, 6), 1, H('ffe0a0'))
        for i in range(6):
            x = 40 + i * 95
            mid_c.line(x, 150, x, 128, H('3a3040'), 2); mid_c.rect(x - 2, 124, 5, 5, H('ffd890'))
            glow_disc(mid_c, x, 126, 12, light, 0.6)
        for x in range(0, W, 2):
            y = HH - 10 + int(math.sin(x * 0.08) * 2)
            near.rect(x, y, 2, HH - y, H('2a2a40'))
    elif mid == 'choir':        # the Underchoir in its bright years: candles, red and ivory, a high window
        far.rect(0, 0, W, HH, H('2a1418'))
        sky(far, 250, 0, 60, 150, H('ffe0b0'), H('a85a3a'))
        for x in (210, 350):
            far.rect(x - 10, 0, 20, ground, H('3a1c20')); far.rect(x - 10, 0, 4, ground, H('5a2a2a'))
        for y in range(0, ground):      # one soft wedge of light from the high window
            hw = 30 + y * 0.5
            for x in range(int(280 - hw), int(280 + hw)):
                if dither_ok(x, y, 0.28 * (1 - abs(x - 280) / hw)):
                    far.px(x, y, lerp_c(far.get(x, y), H('ffd8a0'), 0.35))
        far.rect(0, ground, W, 60, H('3a2220'))
        for row in range(3):
            y = ground - 6 - row * 14
            for x in range(20 + row * 10, W - 20, 28):
                mid_c.rect(x, y, 22, 3, H('4a2a20'))
        for i in range(16):
            x = 20 + i * 34; y = 120 + (i % 3) * 10
            mid_c.rect(x, y, 2, 6, H('ebe2c8')); mid_c.px(x, y - 1, H('ffcf60'))
            glow_disc(mid_c, x + 1, y - 2, 10, light, 0.5)
        near.rect(0, 0, 50, HH, H('160a0c')); near.rect(W - 50, 0, 50, HH, H('160a0c'))
    elif mid == 'bell':         # the first dawn: the foundry tower, the new Bell, white light
        glow_disc(far, 280, 60, 200, light, 1.0)
        roofs(far, 210, W, H('c89a78'), rnd, 10, 40, 40, 80, spires=False)
        far.rect(0, 210, W, 30, H('b08a6a'))
        mid_c.rect(140, 20, 16, 180, H('6a4a3a')); mid_c.rect(404, 20, 16, 180, H('6a4a3a'))
        mid_c.rect(130, 16, 300, 10, H('6a4a3a'))
        mid_c.poly([(240, 40), (320, 40), (340, 150), (220, 150)], H('a8773a'))          # the Bell, new
        mid_c.poly([(246, 44), (262, 44), (240, 146), (228, 146)], H('dcb46a'))
        mid_c.rect(216, 148, 128, 6, H('6f4a22')); mid_c.line(280, 26, 280, 40, H('3a3a44'), 3)
        mid_c.rect(0, ground, W, 60, H('7a5a44'))
        for i in range(60):
            x = rnd.randint(0, W); y = rnd.randint(0, HH)
            near.px(x, y, (255, 250, 230, 200))
    # a soft vignette on the near layer for every memory
    for y in range(HH):
        for x in (list(range(0, 24)) + list(range(W - 24, W))):
            k = (24 - min(x, W - 1 - x)) / 24
            if dither_ok(x, y, k * 0.8) and not near.get(x, y)[3]:
                near.px(x, y, (10, 6, 4, 200))
    return far, mid_c, near

# ----------------------------------------------------------------------------------- finale environments
def heart_layers():
    rnd = random.Random(77)
    far = Canvas(W, HH); mid_c = Canvas(W, HH); near = Canvas(W, HH)
    sky(far, 0, 0, W, HH, H('0a0818'), H('2a1e4a'))
    for k in range(9):                      # spectral rings of the Bell's song
        r = 40 + k * 26
        for i in range(360):
            a = math.radians(i)
            if (i + k * 7) % 3: far.px(280 + math.cos(a) * r, 110 + math.sin(a) * r * 0.45, (120, 130, 220, 255) if k % 2 else (80, 80, 160, 255))
    for _ in range(120):
        far.px(rnd.randint(0, W), rnd.randint(0, HH), (200, 210, 255, 255))
    glow_disc(far, 280, 110, 90, H('a6b8ff'), 0.7)
    # the inside of the Bell: huge bronze ribs curving overhead, an inscription glowing along them
    for side in (-1, 1):
        for k in range(3):
            x0 = 280 + side * (150 + k * 50)
            for y in range(0, HH):
                x = x0 - side * int(((HH - y) / HH) ** 2 * (90 + k * 30))
                mid_c.rect(x - 5, y, 10, 1, (90 - k * 20, 62 - k * 14, 34 - k * 8, 255))
                if y % 9 == 0 and k == 0: mid_c.px(x, y, (255, 220, 140, 255))
    mid_c.rect(0, 200, W, 40, H('1a1428'))
    mid_c.ellipse(280, 202, 120, 8, H('3a2e5a')); mid_c.ellipse(280, 202, 90, 5, H('5a63b8'))
    for _ in range(40):                     # floating bronze shards
        x = rnd.randint(0, W); y = rnd.randint(10, 190); s = rnd.randint(2, 6)
        near.poly([(x, y), (x + s, y + s // 2), (x + s // 2, y + s + 2)], H('6f4a22'))
        near.px(x, y, H('dcb46a'))
    return far, mid_c, near

def dawn_layers():
    rnd = random.Random(5)
    far = Canvas(W, HH); mid_c = Canvas(W, HH); near = Canvas(W, HH)
    sky(far, 0, 0, W, HH, H('3a4a7a'), H('f0a878'))
    glow_disc(far, 300, 170, 150, H('ffe0a0'), 0.9)
    far.ellipse(300, 176, 20, 20, H('fff4d8'))
    roofs(far, 190, W, H('6a5a78'), rnd, 20, 60, 30, 60)
    far.rect(420, 60, 24, 130, H('6a5a78')); far.poly([(414, 60), (432, 20), (450, 60)], H('6a5a78'))   # the far belfry
    far.ellipse(432, 80, 7, 8, H('a8773a'))
    roofs(mid_c, 205, W, H('3a3048'), rnd, 30, 90, 40, 90)
    lit_windows(mid_c, 205, W, H('ffd890'), rnd, 40, 80)
    # the parish steps
    for i in range(5):
        mid_c.rect(150 - i * 10, 190 + i * 6, 260 + i * 20, 6, (70 + i * 6, 62 + i * 5, 72 + i * 4, 255))
    mid_c.rect(0, 220, W, 20, H('4a4250'))
    near.rect(60, 60, 6, 180, H('1a1620')); near.rect(50, 56, 26, 8, H('1a1620'))   # lamp posts
    near.rect(500, 70, 6, 170, H('1a1620')); near.rect(490, 66, 26, 8, H('1a1620'))
    return far, mid_c, near

# ----------------------------------------------------------------------------------- close-ups
def eda_face(frame):
    """Eda grown, inside the Bell: 160x120. 0 eyes closed singing · 1 eyes opening · 2 open, tears ·
    3 a small smile · 4 singing, eyes open (the high part) · 5 dissolving into light."""
    c = Canvas(160, 120)
    cx, cy = 78, 62
    HAIR = EDA_HAIR
    sk = SKIN
    # long hair lifting in the Bell's current: one soft mass, strands flowing together (shared wave phase)
    for i in range(18):
        off = (i - 9) * 2.4
        pts = []
        for k in range(16):
            q = k / 15.0
            x = cx - 6 - q * 72
            y = cy - 14 + off * (1 + q * 0.9) + math.sin(q * 4.0 + 0.6) * 9 * q + q * 10
            pts.append((x, y))
        col = HAIR[1] if i % 3 == 0 else (HAIR[2] if i % 3 == 1 else HAIR[1])
        w = 5
        for k in range(15):
            q = k / 15.0
            ww = max(1, int(w * (1 - q * 0.7)))
            c.line(pts[k][0], pts[k][1], pts[k + 1][0], pts[k + 1][1], col, ww)
    for i in range(5):              # highlights catching the light
        off = (i - 2) * 6
        for k in range(10):
            q = k / 15.0
            x = cx - 10 - q * 72; y = cy - 14 + off * (1 + q * 0.9) + math.sin(q * 4.0 + 0.6) * 9 * q + q * 10
            c.px(x, y, HAIR[3])
    # neck + dress of light
    c.poly([(40, 120), (62, 98), (98, 98), (122, 120)], SPEC[1])
    c.poly([(58, 120), (70, 102), (92, 102), (102, 120)], SPEC[2])
    c.rect(70, 86, 18, 16, sk[1])
    # face (three-quarter, looking left)
    c.ellipse(cx, cy, 26, 32, sk[2])
    c.poly([(cx - 20, cy + 8), (cx + 20, cy + 6), (cx + 10, cy + 30), (cx - 6, cy + 32)], sk[2])
    c.poly([(cx + 14, cy - 10), (cx + 26, cy - 6), (cx + 22, cy + 20), (cx + 12, cy + 26)], sk[1])   # shadow side
    c.ellipse(cx - 12, cy + 12, 5, 3, H('d98a80'))       # cheek
    # hair framing the face
    c.poly([(cx - 30, cy - 4), (cx - 18, cy - 36), (cx + 12, cy - 40), (cx + 30, cy - 24), (cx + 28, cy + 6), (cx + 20, cy - 18),
            (cx - 2, cy - 26), (cx - 22, cy - 10), (cx - 24, cy + 30), (cx - 34, cy + 20)], HAIR[2])
    for k in range(5):
        c.line(cx - 22 + k * 8, cy - 34 + abs(k - 2), cx - 26 + k * 8, cy - 18 + k * 2, HAIR[3])
    # eyes
    ex = [(cx - 12, cy - 2), (cx + 8, cy - 3)]
    for i, (x, y) in enumerate(ex):
        if frame in (0, 5):
            c.line(x - 4, y + 1, x + 4, y, HAIR[0], 2)
        else:
            op = 2 if frame == 1 else 3
            c.ellipse(x, y, 5, op, H('f0e8e0'))
            c.ellipse(x - 1, y, 2, min(op, 2), H('4a6a3a')); c.px(x - 1, y, H('1a1a1a')); c.px(x, y - 1, H('ffffff'))
            c.line(x - 5, y - op - 1, x + 4, y - op - 2, HAIR[0])
        c.line(x - 5, y - 7, x + 4, y - 8 - (1 if frame in (2, 3) else 0), HAIR[1], 2)
    # mouth
    if frame in (0, 4):
        c.ellipse(cx - 1, cy + 18, 3, 2 + (1 if frame == 4 else 0), H('6a2a2a'))
    elif frame == 3:
        c.line(cx - 5, cy + 17, cx + 4, cy + 17, H('8a3a3a')); c.px(cx - 6, cy + 16, H('8a3a3a')); c.px(cx + 5, cy + 16, H('8a3a3a'))
    else:
        c.line(cx - 3, cy + 18, cx + 3, cy + 18, H('8a4a40'))
    o = Canvas(160, 120); o.paste(outline(c.img), 0, 0)
    if frame == 2:
        for (x, y) in ex:
            o.line(x - 1, y + 4, x - 2, y + 14, (170, 210, 255, 255), 1); o.px(x - 2, y + 15, (220, 240, 255, 255))
    # cool rim light from the Bell's song
    for y in range(120):
        for x in range(159, 0, -1):
            p = o.get(x, y)
            if p[3] and p != OUTLINE:
                o.px(x, y, (200, 210, 255, 255)); break
    if frame == 5:
        rnd = random.Random(9)
        for y in range(120):
            for x in range(160):
                p = o.get(x, y)
                if p[3] and rnd.random() < 0.45:
                    o.px(x, y, (232, 238, 255, 255) if rnd.random() < 0.5 else (0, 0, 0, 0))
    return o

def hands_meet(frame):
    """Two hands reaching across the dark, 200x100 — his bandaged (left), hers made of light (right).
    frames 0..3: apart → nearer → fingertips touch → holding."""
    c = Canvas(200, 100)
    gap = [44, 26, 8, 0][frame]
    # his arm from the left
    c.poly([(0, 70), (0, 52), (70 - gap, 46), (74 - gap, 58)], IL_CLOTH[1])
    hx = 78 - gap
    c.ellipse(hx, 52, 10, 7, SKIN[1])
    for k in range(4):
        c.line(hx + 4, 48 + k * 3, hx + 16 - (6 if frame == 3 else 0), 46 + k * 3, SKIN[2], 3)
    c.line(hx - 8, 50, hx + 2, 56, H('bfb293'), 2)
    # her arm from the right (light)
    c.poly([(200, 66), (200, 48), (130 + gap, 44), (126 + gap, 56)], SPEC[1])
    ex = 122 + gap
    c.ellipse(ex, 50, 9, 6, SPEC[2])
    for k in range(4):
        c.line(ex - 4, 46 + k * 3, ex - 16 + (6 if frame == 3 else 0), 45 + k * 3, SPEC[3], 2)
    o = Canvas(200, 100); o.paste(outline(c.img), 0, 0)
    if frame >= 2:
        cxm = (hx + 16 + ex - 16) // 2
        glow_disc(o, cxm, 48, 26 + frame * 6, (255, 240, 200, 255), 0.9)
    return o

def ilyan_unmasked(frame):
    """Ilyan without his mask (Keeper's ending). 160x120. 0 eyes closed · 1 open, a tear · 2 calm, small smile."""
    c = Canvas(160, 120)
    cx, cy = 82, 64
    c.poly([(40, 120), (60, 96), (104, 96), (128, 120)], IL_CLOTH[1])
    c.poly([(60, 120), (70, 100), (96, 100), (108, 120)], H('ebe2c8'))
    c.rect(72, 86, 22, 14, SKIN[1])
    c.ellipse(cx, cy, 30, 36, SKIN[2])
    c.poly([(cx - 22, cy + 10), (cx + 24, cy + 6), (cx + 14, cy + 32), (cx - 6, cy + 36)], SKIN[2])
    c.poly([(cx + 14, cy - 12), (cx + 30, cy - 8), (cx + 26, cy + 20), (cx + 14, cy + 28)], SKIN[1])
    c.line(cx + 8, cy - 6, cx + 16, cy + 18, SKIN[0])          # the faint line where the mask sat for years
    for i, (x, y) in enumerate([(cx - 14, cy - 4), (cx + 10, cy - 5)]):
        if frame == 0:
            c.line(x - 5, y + 1, x + 5, y, IL_HAIR[0], 2)
        else:
            c.ellipse(x, y, 6, 3, H('e8e0d4')); c.ellipse(x + 1, y, 3, 3, H('3a5170')); c.px(x + 1, y, H('0d0a12')); c.px(x + 2, y - 1, H('ffffff'))
        c.line(x - 7, y - 9, x + 6, y - 10, IL_HAIR[1], 2)
    if frame == 2:
        c.line(cx - 4, cy + 22, cx + 8, cy + 21, SKIN[0]); c.px(cx - 5, cy + 21, SKIN[0]); c.px(cx + 9, cy + 20, SKIN[0])
    else:
        c.line(cx - 2, cy + 22, cx + 8, cy + 22, SKIN[0])
    c.poly([(cx - 34, cy - 10), (cx - 20, cy - 44), (cx + 10, cy - 48), (cx + 34, cy - 34), (cx + 36, cy - 16),
            (cx + 20, cy - 30), (cx - 4, cy - 34), (cx - 20, cy - 20), (cx - 28, cy + 30), (cx - 40, cy + 20)], IL_HAIR[1])
    for k in range(5):
        c.line(cx - 30 + k * 5, cy - 38 + abs(k - 2) * 2, cx - 36 + k * 5, cy - 14 + k * 3, IL_HAIR[2 if k % 2 else 3])
    o = Canvas(160, 120); o.paste(outline(c.img), 0, 0)
    if frame == 1:
        o.line(cx - 16, cy, cx - 17, cy + 12, (170, 210, 255, 255)); o.px(cx - 17, cy + 13, (220, 240, 255, 255))
    for y in range(120):
        for x in range(159, 0, -1):
            p = o.get(x, y)
            if p[3] and p != OUTLINE:
                o.px(x, y, (255, 226, 170, 255)); break
    return o

def mask_prop():
    c = Canvas(40, 32)
    c.poly([(6, 6), (30, 4), (36, 16), (32, 26), (14, 28), (4, 18)], H('d8d3c6'))
    c.poly([(8, 8), (26, 6), (30, 14), (14, 16)], H('fbf7ec'))
    c.ellipse(20, 14, 5, 3, H('0d0a12'))
    c.line(20, 18, 21, 26, H('4fa8cf'), 2)
    return outline(c.img)

def eda_grown(pose, t):
    """Eda as a young woman, human again (Lullaby epilogue). 32x48."""
    c = Canvas(32, 48)
    ph = t * math.tau
    cx = 16
    c.poly([(cx - 5, 18), (cx + 5, 18), (cx + 9, 46), (cx - 9, 46)], EDA_DRESS[2])
    c.poly([(cx - 1, 19), (cx + 4, 19), (cx + 6, 44), (cx + 1, 44)], EDA_DRESS[3])
    c.ellipse(cx, 11, 5, 6, SKIN[2])
    c.rect(cx - 5, 4, 10, 4, EDA_HAIR[2])
    for i in range(5):
        sw = int(math.sin(ph + i) * 1.5)
        c.line(cx - 5 + i, 6, cx - 7 + i + sw, 24 + (i % 2) * 2, EDA_HAIR[1 + (i % 2)], 2)
    if pose == 'sing':
        c.line(cx + 1, 10, cx + 2, 10, EDA_HAIR[0]); c.line(cx + 4, 10, cx + 5, 10, EDA_HAIR[0])
        c.rect(cx + 3, 13, 1, 1 + int(abs(math.sin(ph * 2)) * 1.6), H('5a2a2a'))
        c.line(cx - 4, 20, cx - 10, 17 + math.sin(ph), EDA_DRESS[1], 2); c.line(cx + 4, 20, cx + 10, 16 - math.sin(ph), EDA_DRESS[1], 2)
    else:
        c.px(cx + 2, 10, EDA_HAIR[0]); c.px(cx + 5, 10, EDA_HAIR[0])
        c.line(cx - 4, 20, cx - 6, 32, EDA_DRESS[1], 2); c.line(cx + 4, 20, cx + 6, 32, EDA_DRESS[1], 2)
    o = Canvas(32, 48); o.paste(outline(c.img), 0, 0)
    if pose == 'sing':
        for k in range(3):
            q = (t + k / 3.0) % 1.0
            nx, ny = cx + 8 + int(q * 7), 4 - int(q * 10) + 6
            a = int(255 * (1 - q))
            for dx, dy in ((0, 0), (1, 0), (1, -1), (1, -2)):
                o.px(nx + dx, ny + dy, (255, 222, 140, a))
    return o

def boat():
    c = Canvas(120, 26)
    c.poly([(0, 6), (120, 6), (108, 22), (12, 22)], H('5a3a22'))
    c.poly([(2, 6), (118, 6), (114, 10), (6, 10)], H('8a5a32'))
    for x in range(14, 106, 12): c.line(x, 10, x + 2, 21, H('4a2e1a'))
    c.rect(100, 0, 3, 8, H('3a2614')); c.rect(97, 0, 9, 4, H('ffd890'))     # bow lantern
    return outline(c.img)

def build():
    save_img(boat(), 'v41/boat.png')
    for mid in WARM.keys():
        f, m, n = mem_layers(mid)
        save_img(f, 'v41/mem_%s_0.png' % mid); save_img(m, 'v41/mem_%s_1.png' % mid); save_img(n, 'v41/mem_%s_2.png' % mid)
    f, m, n = heart_layers()
    save_img(f, 'v41/heart_0.png'); save_img(m, 'v41/heart_1.png'); save_img(n, 'v41/heart_2.png')
    f, m, n = dawn_layers()
    save_img(f, 'v41/dawn_0.png'); save_img(m, 'v41/dawn_1.png'); save_img(n, 'v41/dawn_2.png')
    save_img(mask_prop(), 'v41/mask.png')
    sh = Sheet('kidst', 32, 48, (16, 47))
    for who in ('eda', 'ilyan'):
        sh.add_anim(who + '_stand', [kidst(who, 'stand', i / 8) for i in range(8)], 4)
        sh.add_anim(who + '_walk', [kidst(who, 'walk', i / 6) for i in range(6)], 8)
        sh.add_anim(who + '_lookup', [kidst(who, 'lookup', i / 4) for i in range(4)], 3)
        sh.add_anim(who + '_reach', [kidst(who, 'reach', i / 4) for i in range(4)], 3)
    sh.add_anim('eda_sing', [kidst('eda', 'sing', i / 8) for i in range(8)], 6)
    sh.add_anim('eda_speak', [kidst('eda', 'speak', i / 6) for i in range(6)], 6)
    sh.add_anim('eda_plant', [kidst('eda', 'plant', i / 6) for i in range(6)], 5)
    sh.add_anim('eda_jar', [kidst('eda', 'jar', i / 4) for i in range(4)], 3)
    sh.add_anim('ilyan_cry', [kidst('ilyan', 'cry', i / 4) for i in range(4)], 4)
    sh.add_anim('ilyan_speak', [kidst('ilyan', 'speak', i / 6) for i in range(6)], 6)
    register('kidst', sh.save('sprites'))
    sh = Sheet('memfolk', 48, 64, (24, 63))
    for k in ('ferryman', 'redman', 'father', 'mourner'):
        sh.add_anim(k, [memfolk(k, i / 6) for i in range(6)], 4)
    sh.add_anim('grave', [memfolk('mother_grave', 0)], 1)
    register('memfolk', sh.save('sprites'))
    sh = Sheet('edaface', 160, 120, (80, 60))
    sh.add_anim('face', [eda_face(i) for i in range(6)], 1, False)
    register('edaface', sh.save('v41'))
    sh = Sheet('ilyanbare', 160, 120, (80, 60))
    sh.add_anim('face', [ilyan_unmasked(i) for i in range(3)], 1, False)
    register('ilyanbare', sh.save('v41'))
    sh = Sheet('hands2', 200, 100, (100, 50))
    sh.add_anim('meet', [hands_meet(i) for i in range(4)], 1, False)
    register('hands2', sh.save('v41'))
    sh = Sheet('edagrown', 32, 48, (16, 47))
    sh.add_anim('stand', [eda_grown('stand', i / 6) for i in range(6)], 4)
    sh.add_anim('sing', [eda_grown('sing', i / 8) for i in range(8)], 6)
    register('edagrown', sh.save('sprites'))

if __name__ == '__main__':
    build(); write_meta(); print('v41 art done')
