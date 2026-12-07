"""Drawings shared by the three endings (The Keeper's Silence, The Unsung Dawn, Lullaby)."""
import math
from paint import *
from cast import *
from films.revelation import (s4_bg, s4_bell, music_box, cupped_hands, candle, BELL, BRONZE, two_bone, CLOAK_BROWN)

GOLD = ['#1a0e08', '#3e2410', '#7a4a1a', '#c08a34', '#f0c868', '#fff2c0']


# ----------------------------------------------------------------------------- the Heart of the Bell
FLOOR = [(0, 150), (384, 146), (384, 216), (0, 216)]


def heart_bg(c, t):
    c.gradient('#07060a', '#120c0c', 0, 150, 4)
    fm = c.mask(FLOOR, smooth=False)
    c.shade(fm, ['#0a0808', '#141010', '#1e1816'], light=(0.6, -0.8, 0.4), pillow=8, noise=0.18, cell=6)
    for x in range(-200, 600, 46):
        c.stroke([(192 + (x - 192) * 0.45, 148), (x, 216)], 1.0, '#060506', clip=fm)
    for y in (162, 182):
        c.stroke([(0, y), (384, y - 3)], 1.0, '#060506', clip=fm)
    # the curved bronze wall of the Bell around us
    wall = c.mask([(0, 0), (384, 0), (384, 148), (0, 152)], smooth=False)
    for i in range(7):
        x = 20 + i * 58
        c.stroke([(x, 0), (x + 6, 70), (x + 4, 148)], 1.2, '#1a100a', clip=wall)
    c.stroke([(0, 40), (192, 52), (384, 40)], 1.6, '#241408', clip=wall)
    c.stroke([(0, 120), (192, 128), (384, 120)], 1.6, '#241408', clip=wall)


def heart_light(c, t, level_keys=((0, 0.5),), cool=0.0):
    k = keyv(t, list(level_keys))
    k = round(k * 4) / 4.0
    warm = ['#3a200c', '#6a3a12', '#a0601c', '#e0a040']
    grey = ['#14141c', '#22222e', '#34343e', '#4a4a56']
    cols = ramp_mix(warm, grey, cool)
    fm = c.mask(FLOOR, smooth=False)
    wall = c.mask([(0, 0), (384, 0), (384, 148), (0, 152)], smooth=False)
    if k <= 0:
        return
    c.glow(440, 190, [330 * k, 240 * k, 160 * k, 90 * k], cols, alphas=[0.4, 0.5, 0.6, 0.7], rough=0, clip=fm, sy=0.4)
    c.glow(440, 90, [300 * k, 200 * k, 110 * k], cols[:3], alphas=[0.3, 0.4, 0.5], rough=0, clip=wall, sy=0.9)


def k1_hands(c, t):
    low = keyv(t, [(0, 0.0), (0.3, 0.0), (3.2, 1.0)])
    let = keyv(t, [(0, 0.0), (3.6, 0.0), (5.6, 1.0)])
    mx, my = 190, lerp(118, 180, ease(low))
    if low > 0.6:
        c.glow(mx + 4, 186, [20], ['#050405'], alphas=[0.6 * (low - 0.6) / 0.4], rough=0, sy=0.3)
    mask_front(c, mx, my, 1.7, light=(0.7, -0.6, 0.5), tilt=0.12 * low)
    L = (0.8, -0.4, 0.5)
    for side in (-1, 1):
        ox = side * (44 + let * 60)
        oy = -let * 70
        wx, wy = mx + ox, my + 2 + oy
        sl = c.stroke_mask([(wx + side * 70, wy - 120), (wx + side * 30, wy - 30), (wx + side * 6, wy)], 22, 14)
        c.shade(sl, CLOAK_NAVY, light=L, pillow=8, streak=1.0, bias=-0.1)
        c.rim(sl, CLOAK_NAVY[4], 1, -0.3, 1.0)
        ang = 0.15 if side < 0 else math.pi - 0.15
        gloved_hand(c, wx, wy, ang, 1.7, curl=0.35 * (1 - let), flip=(side > 0), light=L)


def k5_mask(c, t):
    c.glow(194, 188, [22], ['#050405'], alphas=[0.6], rough=0, sy=0.3)
    mask_front(c, 190, 180, 1.7, light=(0.7, -0.6, 0.5), tilt=0.12)


# ----------------------------------------------------------------------------- dawn steps of the Sunken Parish
def steps_bg(c, t):
    c.gradient('#2a2030', '#5a3a44', 0, 80, 4)
    c.fill(c.mask([(0, 60), (384, 52), (384, 70), (0, 78)], smooth=False), '#20161c')
    top = c.mask([(0, 78), (384, 70), (384, 216), (0, 216)], smooth=False)
    c.shade(top, ['#2a1e22', '#3e2c2e', '#5a4040', '#7a5852'], light=(-0.9, -0.3, 0.5), pillow=40, noise=0.14, cell=6)
    c.glow(0, 150, [260, 170, 90], ['#4a3434', '#6a4842', '#8a5e50'], alphas=[0.4, 0.4, 0.4], rough=0, clip=top, sy=0.6)
    c.stroke([(0, 78), (384, 70)], 1.4, '#c89a7c')
    for x in (60, 170, 300):
        c.stroke([(x, 78), (x + 30, 216)], 1.0, '#1a1214', clip=top)


def k2_girl(c, t):
    """Eda, a child again, sitting up on the step at dawn; her eyes open on a city she does not know."""
    eye = keyv(t, [(0, 0.0), (3.0, 0.0), (4.2, 0.6), (6.0, 0.6), (6.25, 0.1), (6.5, 0.6)])
    look = keyv(t, [(0, 0.0), (4.4, 0.0), (5.6, 0.6)])
    L = (-0.85, -0.4, 0.5)
    ex, ey, es = 206, 104, 1.45
    eda_hair_back(c, ex, ey, es, False, light=L)
    dm = c.form([(130, 216), (140, 178), (170, 160), (214, 156), (246, 166), (266, 196), (272, 216)], DRESS_EDA[:4], rough=1.0, seed=401, light=L,
                pillow=14, bias=-0.1, streak=1.0)
    c.rim(dm, DRESS_EDA[4], -1, -0.3, 1.0)
    head(c, 'child', ex, ey, es, False, SKIN_WARM, lips=('#a0564c', '#b86a5c'), eye=eye, look=look, light=L, key=0.1, rim_col='#ffd0a8')
    eda_hair_front(c, ex, ey, es, False, light=L)


# ----------------------------------------------------------------------------- a candle passed from hand to hand
def k3_bg(c, t):
    c.gradient('#16101a', '#2a1a1e', 0, 216, 4)
    c.glow(200, 130, [180, 110, 60], ['#22161a', '#2e1c1a', '#3e2418'], rough=0, sy=0.8)


def held_candle(c, x, y, t, s=1.0):
    c.form([(x - 4 * s, y), (x + 4 * s, y), (x + 4 * s, y + 30 * s), (x - 4 * s, y + 30 * s)], ['#4a3a34', '#8a7660', '#d4c0a0', '#f0e0c0'],
           rough=0.2, seed=411, pillow=2, light=(-0.4, -1, 0.4))
    flame(c, x, y - 0.5, 9 * s, t, seed=3)


def _unused():
    pass


def k3_hands(c, t):
    reach = keyv(t, [(0, 0.0), (0.4, 0.0), (2.4, 1.0)])
    away = keyv(t, [(0, 0.0), (3.8, 0.0), (5.8, 1.0)])
    pull = keyv(t, [(0, 0.0), (6.0, 0.0), (8.0, 1.0)])
    cx, cy = 200 - pull * 24, 104 + pull * 6
    L = (0.0, -1.0, 0.5)
    # the lamplighter's old hand, from the right
    ox = away * 120
    sl = c.stroke_mask([(330 + ox, 236), (290 + ox, 180), (cx + 26 + ox, cy + 34)], 30, 20)
    c.shade(sl, CLOAK_BROWN, light=L, pillow=8, streak=1.0, bias=-0.1)
    c.rim(sl, '#c08a5a', 0, -1, 1.0)
    held_candle(c, cx, cy, t, 1.0)
    hand(c, cx + 22 + ox, cy + 30, math.pi + 0.2, 1.6, SKIN_COLD, curl=0.75 if away < 0.2 else 0.2, fingers=(12, 13, 12, 10), flip=True, w=3.4, hl=L)
    # the girl's two small hands, from the left
    gx = lerp(60, cx - 20, ease(reach))
    gy = lerp(220, cy + 26, ease(reach))
    sl2 = c.stroke_mask([(gx - 90, 240), (gx - 44, gy + 40), (gx - 14, gy + 8)], 28, 18)
    c.shade(sl2, DRESS_EDA[:4], light=L, pillow=8, bias=-0.2)
    c.rim(sl2, DRESS_EDA[3], 0, -1, 1.0)
    hand(c, gx - 10, gy, -0.25, 1.3, SKIN_WARM, curl=0.6 * reach, fingers=(10, 11, 10, 8), flip=False, w=3.0, hl=L)
    hand(c, gx - 4, gy + 14, -0.1, 1.25, SKIN_WARM, curl=0.65 * reach, fingers=(10, 11, 10, 8), flip=True, w=3.0, hl=L)


# ----------------------------------------------------------------------------- the blade strikes the Bell's heart
def heartwall_bg(c, t):
    c.gradient('#0c0604', '#1a0e08', 0, 216, 4)
    c.glow(230, 108, [300, 220, 150, 90], ['#1a0e06', '#2a160a', '#40220e', '#5a3214'], rough=0, sy=0.75)
    for i in range(9):
        x = -40 + i * 54
        c.stroke([(x, 0), (x + (230 - x) * 0.12, 108), (x, 216)], 1.2, '#0e0804')
    for yy in (40, 46, 170, 176):
        c.stroke([(0, yy + 6), (192, yy), (384, yy + 6)], 1.4, '#140a04')
    for i in range(22):
        x = 14 + i * 17
        c.stroke([(x, 54), (x + 4, 62)], 1.4, '#6a3e1c')
        c.stroke([(x + 6, 160), (x + 10, 152)], 1.4, '#6a3e1c')


def _cracks(seed=7):
    rs = np.random.RandomState(seed)
    out = []
    for i in range(9):
        a = i * (2 * math.pi / 9) + rs.rand() * 0.5
        pts = [(230, 108)]
        x, y = 230, 108
        for j in range(9):
            a += (rs.rand() - 0.5) * 0.8
            st = 8 + rs.rand() * 12
            x += math.cos(a) * st
            y += math.sin(a) * st * 0.8
            pts.append((x, y))
        out.append(pts)
    return out


CRACKS = _cracks()


def u1_strike(c, t):
    hit = 1.2
    thrust = keyv(t, [(0, 0.0), (0.5, 0.0), (hit, 1.0)])
    if t < hit:
        thrust = ease_in((t - 0.5) / (hit - 0.5)) if t > 0.5 else 0.0
    grow = keyv(t, [(0, 0.0), (hit, 0.0), (hit + 2.8, 1.0)])
    light = keyv(t, [(0, 0.0), (hit, 0.2), (hit + 4, 1.0), (8.0, 1.0)])
    # light bleeding through the cracks
    for pts in CRACKS:
        n = max(2, int(len(pts) * grow))
        seg = pts[:n]
        if grow > 0:
            c.stroke(seg, 2.4 + light * 2.0, '#140804', w1=0.8)
            c.stroke(seg, 0.6 + light * 1.4, '#f6c060', w1=0.3, alpha=min(1.0, light + 0.3))
            if light > 0.5:
                c.stroke(seg[:max(2, n // 2)], 0.6, '#fff4c8', w1=0.2)
    if grow > 0:
        c.glow(230, 108, [8 + light * 16, 3 + light * 6], ['#c08a34', '#fff2c0'], alphas=[0.6 * light, 0.9], rough=0)
    # the Resonance Blade, from the left
    bx = lerp(-160, 0, thrust) if t < hit + 1.4 else lerp(0, -40, ease((t - hit - 1.4) / 1.2))
    tipx, tipy = 226 + bx, 110
    blade = [(tipx, tipy), (tipx - 14, tipy - 6), (tipx - 160, tipy - 8), (tipx - 160, tipy + 6), (tipx - 14, tipy + 6)]
    bm = c.mask(blade, smooth=False)
    c.shade(bm, ['#1a1e26', '#4a5266', '#9aa6be', '#dde6f4'], light=(0, -1, 0.4), pillow=3, noise=0.0)
    c.stroke([(tipx - 8, tipy - 1), (tipx - 168, tipy - 4)], 0.7, '#ffffff', alpha=0.9)
    c.form([(tipx - 168, tipy - 24), (tipx - 158, tipy - 24), (tipx - 158, tipy + 22), (tipx - 168, tipy + 22)], ['#120e10', '#3a2c26', '#7a5a3a', '#c09a5a'],
           rough=0.2, seed=421, pillow=2, light=(0, -1, 0.4), smooth=False)
    c.form([(tipx - 230, tipy - 4), (tipx - 168, tipy - 4), (tipx - 168, tipy + 4), (tipx - 230, tipy + 4)], ['#0a0606', '#1e1210', '#3a2418'],
           rough=0.2, seed=422, pillow=2, light=(0, -1, 0.4), smooth=False)
    if hit <= t < hit + 0.25:
        c.poly([(230, 94), (233, 105), (246, 108), (233, 111), (230, 122), (227, 111), (214, 108), (227, 105)], '#fff6d8')


# ----------------------------------------------------------------------------- Orvela in the street
def street_bg(c, t, dawn=0.0):
    sky_top = mix('#080a14', '#4a3a58', dawn)
    sky_bot = mix('#141a2c', '#d89a74', dawn)
    c.gradient(sky_top, sky_bot, 0, 120, 5)
    house = mix('#090a10', '#2a1e2a', dawn)
    c.poly([(0, 216), (0, 40), (40, 14), (80, 40), (80, 70), (130, 50), (170, 74), (170, 216)], house, smooth=False)
    c.poly([(214, 216), (214, 70), (250, 44), (290, 70), (290, 56), (330, 30), (384, 60), (384, 216)], house, smooth=False)
    for (x, y) in [(20, 70), (50, 74), (100, 90), (240, 90), (310, 80), (350, 96)]:
        c.poly([(x, y), (x + 8, y), (x + 8, y + 12), (x, y + 12)], mix('#1e1a20', '#e0a060', dawn * 0.8 + 0.1), smooth=False)
    road = c.mask([(0, 216), (0, 150), (384, 146), (384, 216)], smooth=False)
    c.fill(road, mix('#0c0e16', '#3a2c34', dawn))
    for i in range(16):
        x = (i * 53) % 384
        y = 160 + (i * 17) % 50
        c.stroke([(x, y), (x + 14, y)], 1.0, mix('#2a3044', '#8a6a6a', dawn), alpha=0.6)
    rim = mix('#5a6a90', '#f0b080', dawn)
    for i, (x, y, s, fl) in enumerate([(40, 196, 1.0, False), (118, 176, 0.7, True), (170, 168, 0.55, False), (250, 172, 0.62, True), (330, 200, 1.05, True)]):
        kneeling(c, x, y, s * 1.6, flip=fl, bow=1.0 - dawn, stand=dawn, light=(0.3, -1, 0.4) if dawn < 0.5 else (-1, -0.3, 0.4), rim=rim, seed=i)


def u2_near(c, t):
    bow = keyv(t, [(0, 0.7), (3.0, 0.7), (6.0, 1.0)])
    kneeling(c, 220, 214, 2.6, flip=False, bow=bow, light=(0.3, -1, 0.4), rim='#6a7aa0', seed=9)
    rain(c, t, (0, 0, 384, 216), col='#4a5a80', n=70, seed=11, slant=-4, length=12, alpha=0.7)


def u5_near(c, t):
    lift = keyv(t, [(0, 0.0), (2.0, 0.0), (6.0, 1.0)])
    kneeling(c, 220, 214, 2.6, flip=False, bow=1.0 - lift, stand=0.0, light=(-1, -0.3, 0.4), rim='#f0b080', seed=9)


# ----------------------------------------------------------------------------- Tobiah's slate
def slate_bg(c, t):
    c.gradient('#0c0a0c', '#16120e', 0, 216, 3)
    fr = c.mask([(40, 14), (344, 6), (352, 206), (34, 212)], smooth=False)
    c.shade(fr, ['#1a0e08', '#3a2010', '#5a3418', '#7a4a24'], light=(-0.5, -0.8, 0.5), pillow=6, noise=0.1)
    sm = c.mask([(54, 26), (330, 20), (336, 194), (48, 198)], smooth=False)
    c.shade(sm, ['#101614', '#18201e', '#222c2a', '#2c3836'], light=(-0.3, -0.6, 0.6), pillow=30, noise=0.12, cell=6)
    for i in range(14):
        x, y = 70 + (i * 71) % 250, 40 + (i * 37) % 140
        c.stroke([(x, y), (x + 26, y - 2)], 4, '#2a3634', alpha=0.4)


def _word(x, y, n, seed, h=6.0):
    rs = np.random.RandomState(seed)
    pts = [(x, y)]
    for k in range(n * 3):
        x += 1.4 + rs.rand() * 1.2
        y_ = y - (h if k % 3 == 1 else 0) * (0.5 + rs.rand() * 0.5) + (rs.rand() - 0.5)
        pts.append((x, y_))
    return pts


def _names():
    out = []
    rs = np.random.RandomState(5)
    for row in range(8):
        x = 66
        y = 42 + row * 20
        while x < 300:
            n = 3 + rs.randint(0, 4)
            w = _word(x, y, n, row * 31 + int(x))
            out.append(w)
            x = w[-1][0] + 8 + rs.rand() * 4
    return out


NAMES = _names()


def u3_slate(c, t):
    k = keyv(t, [(0, 0.08), (8.0, 1.0)])
    n = int(len(NAMES) * k)
    for w in NAMES[:n]:
        c.stroke(w, 1.0, '#d6dcd6', smooth=False)
    cur = NAMES[min(n, len(NAMES) - 1)]
    frac = (len(NAMES) * k) - n
    part = cur[:max(2, int(len(cur) * frac))]
    c.stroke(part, 1.0, '#d6dcd6', smooth=False)
    hx, hy = part[-1]
    c.stroke([(hx, hy), (hx + 8, hy + 6)], 3.0, '#eeeeea')
    L = (-0.5, -0.8, 0.5)
    sl = c.stroke_mask([(hx + 60, hy + 130), (hx + 40, hy + 60), (hx + 18, hy + 20)], 20, 14)
    c.shade(sl, ['#0c100c', '#182018', '#243024', '#34443a'], light=L, pillow=6, bias=-0.1)
    c.rim(sl, '#5a7a64', -0.5, -1, 1.0)
    hand(c, hx + 22, hy + 22, -2.3, 1.3, SKIN_WARM, curl=0.7, fingers=(10, 11, 10, 8), flip=True, w=3.0, hl=L)


def eda_letters():
    E = [[(0, 0), (0, 16)], [(0, 0), (9, 0)], [(0, 8), (7, 8)], [(0, 16), (9, 16)]]
    D = [[(0, 0), (0, 16)], [(0, 0), (6, 1), (10, 6), (10, 10), (6, 15), (0, 16)]]
    A = [[(0, 16), (5, 0), (10, 16)], [(2, 10), (8, 10)]]
    out = []
    for dx, L in ((150, E), (172, D), (196, A)):
        for st in L:
            out.append([(dx + x * 1.4, 96 + y * 1.4) for x, y in st])
    return out


EDA_STROKES = eda_letters()


def y4_slate(c, t):
    k = keyv(t, [(0, 0.0), (0.8, 0.0), (5.5, 1.0)])
    total = len(EDA_STROKES)
    done = k * total
    n = int(done)
    for st in EDA_STROKES[:n]:
        c.stroke(st, 1.6, '#e6ece6', smooth=False)
    hx, hy = EDA_STROKES[0][0]
    if n < total:
        st = EDA_STROKES[n]
        frac = done - n
        a, b = st[0], st[-1]
        if len(st) > 2:
            m = max(1, int(len(st) * frac))
            seg = st[:m + 1]
        else:
            seg = [a, (a[0] + (b[0] - a[0]) * frac, a[1] + (b[1] - a[1]) * frac)]
        c.stroke(seg, 1.6, '#e6ece6', smooth=False)
        hx, hy = seg[-1]
    else:
        hx, hy = EDA_STROKES[-1][-1]
        hx, hy = hx + lerp(0, 60, ease((t - 5.5) / 1.5)), hy + lerp(0, 40, ease((t - 5.5) / 1.5))
    c.stroke([(hx, hy), (hx + 8, hy + 6)], 3.0, '#eeeeea')
    L = (-0.5, -0.8, 0.5)
    sl = c.stroke_mask([(hx + 60, hy + 130), (hx + 40, hy + 60), (hx + 18, hy + 20)], 20, 14)
    c.shade(sl, ['#0c100c', '#182018', '#243024', '#34443a'], light=L, pillow=6, bias=-0.1)
    c.rim(sl, '#5a7a64', -0.5, -1, 1.0)
    hand(c, hx + 22, hy + 22, -2.3, 1.3, SKIN_WARM, curl=0.7, fingers=(10, 11, 10, 8), flip=True, w=3.0, hl=L)


# ----------------------------------------------------------------------------- a candle in the morning
def morning_bg(c, t):
    c.gradient('#2a3040', '#141822', 0, 216, 4)
    w = c.mask([(250, 20), (330, 20), (330, 130), (250, 130)], smooth=False)
    c.gradient('#c8ccd4', '#8a94a8', 20, 130, 4, m=w)
    c.stroke([(290, 20), (290, 130)], 3, '#141822')
    c.stroke([(250, 75), (330, 75)], 3, '#141822')
    c.poly([(250, 130), (330, 130), (384, 216), (180, 216)], '#262c3c', smooth=False, alpha=0.8)
    c.poly([(0, 170), (384, 166), (384, 216), (0, 216)], '#161214', smooth=False)
    c.stroke([(0, 170), (384, 166)], 1.2, '#4a4a58')


def u4_candle(c, t):
    out = 4.2
    x, y = 150, 110
    c.form([(x - 10, y), (x + 10, y), (x + 10, y + 58), (x - 10, y + 58)], ['#3a3440', '#7a7080', '#b8afb4', '#dcd6d8'], rough=0.3, seed=91, pillow=4,
           light=(1, -0.4, 0.4))
    c.stroke([(x - 8, y + 2), (x - 6, y + 14)], 2.0, '#dcd6d8')
    c.poly([(x - 24, y + 56), (x + 24, y + 56), (x + 20, y + 62), (x - 20, y + 62)], '#2a2228', smooth=False)
    c.stroke([(x, y), (x, y - 4)], 1.0, '#1a1418')
    if t < out:
        g = 1.0 - 0.75 * max(0.0, (t - 2.6) / (out - 2.6))
        flame(c, x, y - 3, 20 * g, t, seed=4)
    else:
        u = min(1.0, (t - out) / 3.5)
        pts = [(x, y - 4)]
        for j in range(1, 9):
            pts.append((x + math.sin(j * 1.1 + t * 1.4) * (0.8 + j * 1.2), y - 4 - j * 8 * (0.35 + u)))
        c.stroke(pts, 2.4, '#6a6e80', w1=0.5, alpha=max(0.0, 0.85 - u * 0.7))
        if u < 0.3:
            c.poly([(x - 1.2, y - 6), (x + 1.2, y - 6), (x + 1.2, y - 3), (x - 1.2, y - 3)], '#ff8a3a')


# ----------------------------------------------------------------------------- Ilyan and the music box
def box_bg(c, t, gold=0.0):
    c.gradient('#08070a', '#120c0a', 0, 216, 4)
    c.glow(200, 150, [190, 120, 70], ramp_mix(['#120c0e', '#1a1210', '#241812'], ['#2a1a0c', '#4a2c10', '#7a4a1a'], gold), rough=0, sy=0.8)


def y1_box(c, t):
    lid = keyv(t, [(0, 0.0), (2.6, 0.0), (4.6, 1.0)])
    L = (0.0, -1.0, 0.5)
    bx, by = 196, 124
    if lid > 0.3:
        c.glow(bx, by - 20, [90 * lid, 50 * lid, 24 * lid], ['#2a1a0c', '#5a3612', '#a06a24'], alphas=[0.5, 0.6, 0.7], rough=0, sy=0.8)
    music_box(c, bx, by, lid, 2.2, t)
    for side in (-1, 1):
        wx, wy = bx + side * 66, by + 16
        sl = c.stroke_mask([(wx + side * 100, 236), (wx + side * 40, wy + 40), (wx + side * 6, wy + 2)], 24, 16)
        c.shade(sl, CLOAK_NAVY, light=L, pillow=8, bias=-0.1)
        c.rim(sl, CLOAK_NAVY[4], 0, -1, 1.0)
        gloved_hand(c, wx, wy, 0.0 if side < 0 else math.pi, 1.9, curl=0.55, flip=(side > 0), light=L)


def u6_ilyan(c, t):
    lid = keyv(t, [(0, 1.0), (3.6, 1.0), (5.8, 0.0)])
    L = (-0.7, 0.4, 0.5)
    c.form([(190, 216), (204, 170), (240, 150), (300, 146), (344, 170), (360, 216)], CLOAK_NAVY, rough=1.0, seed=501, light=L, pillow=16, streak=1.0, bias=-0.1)
    masked_head(c, 262, 96, 1.3, False, L, ang=0.22, hood=True)
    bx, by = 150, 176
    music_box(c, bx, by, lid, 1.5, t)
    gloved_hand(c, bx - 52, by + 10, 0.0, 1.5, curl=0.5, flip=False, light=L)
    gloved_hand(c, bx + 52, by + 10, math.pi, 1.5, curl=0.5, flip=True, light=L)


# ----------------------------------------------------------------------------- Eda, grown, in the light of the Heart
def y2_bg(c, t):
    c.gradient('#120a06', '#2a1608', 0, 216, 4)
    c.glow(192, 60, [240, 160, 100, 50], ['#2a180a', '#4a2a0e', '#7a4a16', '#b07a2a'], alphas=[0.6, 0.6, 0.6, 0.5], rough=0, sy=0.9)


def y2_pair(c, t):
    sing = [0.0, 0.5, 0.35, 0.6][int(t * 2.2) % 4] if 1.8 < t < 9.5 else 0.0
    eye = keyv(t, [(0, 0.0), (1.0, 0.0), (1.8, 0.6)])
    Le = (0.6, -0.8, 0.5)
    ex, ey, es = 128, 100, 1.25
    eda_hair_back(c, ex, ey, es, True, light=Le)
    g = c.form([(30, 216), (50, 170), (90, 156), (140, 152), (170, 162), (190, 216)], ['#4a3a30', '#8a7460', '#c8b090', '#ecdcbc', '#fff4dc'],
               rough=1.0, seed=601, light=Le, pillow=14, bias=-0.1)
    head(c, 'woman', ex, ey, es, True, SKIN_WARM, lips=('#a0564c', '#b86a5c'), eye=eye, look=-0.4, mouth=sing, light=Le, key=0.2,
         rim_col='#fff0c0')
    eda_hair_front(c, ex, ey, es, True, light=Le)
    Li = (-0.6, -0.8, 0.5)
    c.form([(250, 216), (262, 170), (296, 152), (340, 150), (370, 170), (384, 216)], CLOAK_NAVY, rough=1.0, seed=602, light=Li, pillow=16, bias=-0.1)
    hum = [0.0, 0.25, 0.15][int(t * 2.2) % 3] if 5.0 < t < 9.5 else 0.0
    masked_head(c, 300, 104, 1.2, False, Li, hood=True, rim_col='#fff0c0')


# ----------------------------------------------------------------------------- the roof at dawn
def roof_bg(c, t):
    c.gradient('#2c2444', '#e09468', 0, 150, 7)
    c.gradient('#eca870', '#f8d494', 150, 176, 3)
    c.glow(250, 170, [80, 46, 22], ['#f2b878', '#f8d494', '#fff0c0'], rough=0, sy=0.6)
    c.poly([(0, 216), (0, 172), (60, 164), (110, 176), (170, 166), (230, 178), (300, 168), (384, 176), (384, 216)], '#6a4456', smooth=False)
    c.poly([(0, 216), (0, 190), (384, 180), (384, 216)], '#1a1018', smooth=False)
    c.stroke([(0, 190), (384, 180)], 1.4, '#e0a070')


def y5_pair(c, t):
    lean = keyv(t, [(0, 0.0), (2.4, 0.0), (5.0, 1.0)])
    rimc = '#ffcc90'
    dark = ['#0a0608', '#140c10', '#1e1418', '#2a1c20']
    L = (0.6, -0.6, 0.4)
    # Ilyan, seen from behind, hood down, sitting on the ridge
    ib = c.mask([(206, 188), (210, 150), (222, 132), (250, 128), (268, 140), (272, 186)], rough=0.8, seed=701)
    ih = c.ellipse_mask(240, 116, 14, 16, rough=0.6, seed=702)
    im = np.maximum(ib, ih)
    c.shade(im, dark, light=L, pillow=6)
    c.rim(im, rimc, 0.6, -0.6, 1.0)
    # Eda beside him, her head coming to rest on his shoulder
    hx = lerp(186, 204, ease(lean))
    hy = lerp(118, 126, ease(lean))
    eb = c.mask([(156, 188), (160, 156), (172, 138), (196, 134), (210, 150), (214, 188)], rough=0.8, seed=703)
    eh = c.ellipse_mask(hx, hy, 12, 14, rough=0.6, seed=704, ang=lean * 0.4)
    hair = c.mask([(hx - 12, hy - 6), (hx - 4, hy - 15), (hx + 8, hy - 13), (hx + 12, hy), (hx + 8, hy + 40), (hx - 2, hy + 56), (hx - 14, hy + 50), (hx - 13, hy + 10)],
                  rough=0.8, seed=705)
    em = np.maximum(np.maximum(eb, eh), hair)
    c.shade(em, ['#0e0806', '#1c100a', '#2c1a10', '#3e2616'], light=L, pillow=6)
    c.rim(em, rimc, 0.6, -0.6, 1.0)
