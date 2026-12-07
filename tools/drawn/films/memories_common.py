"""The eight memories of Eda, each one drawn, animated shot (played in the world under the memory's dialogue)."""
import math
from paint import *
from cast import *
from films.revelation import (attic_bg, attic_rain, s6_fig, s3_bg, music_box, candle, BELL, BRONZE, CLOAK_BROWN)
from films.endings_common import roof_bg, kneeling, street_bg

RED = ['#1a0406', '#3a0a0e', '#6a1418', '#9a2424', '#c8443a']


# ----------------------------------------------------------------------------- the belfry roof
def rooftop_bg(c, t):
    roof_bg(c, t)
    # the belfry tower and its bell on the right, against the dawn
    tw = '#1e1220'
    c.poly([(286, 216), (286, 70), (300, 40), (330, 26), (360, 40), (374, 70), (374, 216)], tw, smooth=False)
    c.poly([(304, 74), (356, 74), (356, 120), (304, 120)], '#0e080e', smooth=False)
    c.poly([(318, 82), (330, 78), (342, 82), (346, 112), (314, 112)], '#2a1a18')
    c.rim(c.mask([(286, 216), (286, 70), (300, 40), (330, 26), (360, 40), (374, 70), (374, 216)], smooth=False), '#e0a070', -1, 0, 1.0)


def rooftop_kids(c, t):
    arms = keyv(t, [(0, 0.0), (1.0, 0.0), (3.0, 1.0)])
    sing = [0.2, 0.5, 0.35, 0.6][int(t * 2) % 4]
    rimc = '#ffcc90'
    dark = ['#0a0608', '#140c10', '#1e1418', '#2a1c20']
    L = (0.6, -0.6, 0.4)
    # Ilyan, small, sitting on the ridge, looking up at her
    ib = c.mask([(118, 188), (120, 166), (128, 156), (146, 156), (152, 170), (156, 188)], rough=0.6, seed=801)
    ih = c.ellipse_mask(138, 146, 9, 10, rough=0.4, seed=802)
    im = np.maximum(ib, ih)
    c.shade(im, dark, light=L, pillow=5)
    c.rim(im, rimc, 0.6, -0.6, 1.0)
    # Eda, standing on the ridge, singing at the bell, arms opening
    em = c.mask([(176, 188), (178, 150), (184, 120), (196, 112), (206, 122), (210, 150), (214, 188)], rough=0.6, seed=803)
    eh = c.ellipse_mask(196, 100, 9, 10, rough=0.4, seed=804)
    hair = c.mask([(186, 96), (192, 89), (202, 90), (206, 100), (204, 132), (194, 140), (186, 124)], rough=0.6, seed=805)
    m = np.maximum(np.maximum(em, eh), hair)
    for side in (-1, 1):
        a = lerp(1.3, 0.3, arms) * (1 if side > 0 else -1) + (0 if side > 0 else math.pi)
        sx, sy = 196 + side * 7, 124
        ex, ey = sx + math.cos(a) * 26, sy + math.sin(a) * 26 * (1 if side > 0 else 1)
        m = np.maximum(m, c.stroke_mask([(sx, sy), (ex, ey)], 4.5, 3.2))
    c.shade(m, dark, light=L, pillow=5)
    c.rim(m, rimc, 0.6, -0.6, 1.0)


def rooftop_song(c, t):
    # her voice going out toward the bell: a few drawn rings, again and again
    for j in range(2):
        u = ((t * 0.5) + j * 0.5) % 1.0
        r = 8 + u * 50
        arc = [(206 + math.cos(q) * r, 100 + math.sin(q) * r * 0.8) for q in np.linspace(-0.7, 0.7, 10)]
        c.stroke(arc, 1.0, '#fff0c8', alpha=max(0.0, 0.8 - u))


def motes(c, t, region, col, n=10, seed=1, period=4.0, rise=30):
    x0, y0, w, h = region
    rng = np.random.default_rng(seed)
    for i in range(n):
        px, py, ph = rng.uniform(0, w), rng.uniform(0, h), rng.uniform(0, 1)
        u = (t / period + ph) % 1.0
        x = x0 + px + math.sin((u + ph) * 2 * math.pi) * 3
        y = y0 + (py - u * rise) % h
        a = math.sin(u * math.pi)
        if a > 0.15:
            c.poly([(x - 1, y), (x, y - 1), (x + 1, y), (x, y + 1)], col, alpha=a, smooth=False)


# ----------------------------------------------------------------------------- the names
def names_bg(c, t):
    street_bg(c, t, 0.0)
    c.darken(c.rect_mask(0, 0, 384, 216), 0.35)
    c.poly([(160, 216), (160, 104), (190, 84), (222, 104), (222, 216)], '#0c0d14', smooth=False)
    c.poly([(186, 120), (194, 120), (194, 132), (186, 132)], '#2a2630', smooth=False)
    gm = c.mask([(250, 190), (262, 150), (290, 140), (318, 150), (330, 190)], rough=0.6, seed=811)
    c.shade(gm, ['#0a0a10', '#161822', '#242836', '#363c50'], light=(0.3, -1, 0.4), pillow=8)
    c.rim(gm, '#6a7aa0', 0.3, -1, 1.0)
    c.stroke([(290, 150), (290, 176)], 2, '#0a0a10')
    c.stroke([(282, 158), (298, 158)], 2, '#0a0a10')


def names_eda(c, t):
    speak = [0.0, 0.35, 0.15, 0.4, 0.0, 0.3][int(t * 3) % 6]
    L = (0.4, -0.9, 0.5)
    ex, ey, es = 128, 104, 1.4
    eda_hair_back(c, ex, ey, es, True, light=L)
    hood = c.form([(60, 216), (70, 170), (100, 150), (150, 146), (186, 164), (200, 216)], ['#06060a', '#0e0e16', '#181a26', '#262a3c'], rough=1.0,
                  seed=812, light=L, pillow=14, bias=-0.1)
    c.rim(hood, '#6a7aa0', 0.4, -1, 1.0)
    head(c, 'child', ex, ey, es, True, SKIN_COLD, lips=('#7c5058', '#946068'), eye=0.6, look=-0.3, mouth=speak, light=L, rim_col='#b8c8e8')
    eda_hair_front(c, ex, ey, es, True, light=L)
    rain(c, t, (0, 0, 384, 216), col='#4a5a80', n=60, seed=13, slant=-4, length=12, alpha=0.7)


# ----------------------------------------------------------------------------- flowers for the unnamed
def garden_bg(c, t):
    c.gradient('#0e1410', '#1a2018', 0, 216, 4)
    soil = c.mask([(0, 120), (384, 110), (384, 216), (0, 216)], smooth=False)
    c.shade(soil, ['#0a0806', '#16100c', '#221a12', '#2e2418'], light=(-0.3, -1, 0.5), pillow=30, noise=0.2, cell=4)
    for i, (x, h) in enumerate([(40, 40), (120, 30), (300, 46), (350, 34)]):
        m = c.mask([(x - 8, 120), (x - 8, 120 - h + 6), (x, 120 - h), (x + 8, 120 - h + 6), (x + 8, 120)], smooth=False)
        c.shade(m, ['#141614', '#242824', '#383c36'], light=(-0.6, -0.6, 0.4), pillow=3)
    for i in range(18):
        x, y = (i * 47) % 384, 128 + (i * 29) % 80
        c.poly([(x - 2, y), (x, y - 3), (x + 2, y), (x, y + 2)], '#c8ccc0' if i % 3 else '#e8ecdc')


def garden_hand(c, t):
    press = keyv(t, [(0, 0.0), (0.5, 0.0), (3.0, 1.0), (4.0, 1.0), (5.6, 0.0)])
    L = (-0.5, -0.8, 0.5)
    fx, fy = 196, 150
    # the pale flower going into the earth
    fy2 = fy - 14 + press * 10
    c.stroke([(fx, fy2 + 30), (fx + 1, fy2 + 10), (fx, fy2)], 1.4, '#3a5a34')
    c.stroke([(fx, fy2 + 18), (fx + 8, fy2 + 12)], 1.2, '#4a6a40')
    for k in range(5):
        a = k * 2 * math.pi / 5 - math.pi / 2
        c.poly([(fx, fy2), (fx + math.cos(a - 0.4) * 5, fy2 + math.sin(a - 0.4) * 5), (fx + math.cos(a) * 9, fy2 + math.sin(a) * 9),
                (fx + math.cos(a + 0.4) * 5, fy2 + math.sin(a + 0.4) * 5)], '#e8ece0')
    c.poly([(fx - 2, fy2 - 2), (fx + 2, fy2 - 2), (fx + 2, fy2 + 2), (fx - 2, fy2 + 2)], '#e0c060')
    # mound of fresh earth around the stem
    c.form([(fx - 30, fy + 22), (fx - 14, fy + 12), (fx + 14, fy + 12), (fx + 30, fy + 22)], ['#0e0a08', '#1e1610', '#2e2218'], rough=1.0, seed=821, pillow=4,
           light=L)
    # her small hand pressing the soil beside it
    hx, hy = fx + 40, fy - 10 + press * 16
    sl = c.stroke_mask([(hx + 150, hy + 10), (hx + 70, hy - 10), (hx + 18, hy - 4)], 20, 13)
    c.shade(sl, ['#140c0a', '#24160f', '#382418', '#4e3422'], light=L, pillow=8, bias=-0.2)
    c.rim(sl, DRESS_EDA[3], -0.5, -1, 1.0)
    hand(c, hx + 14, hy - 4, math.pi - 0.5, 1.6, SKIN_WARM, curl=0.15 + press * 0.2, fingers=(10, 11, 10, 8), flip=True, w=3.0, hl=L)


# ----------------------------------------------------------------------------- the jar
def tears_bg(c, t):
    c.gradient('#0e0a10', '#1a1218', 0, 216, 4)
    c.glow(192, 120, [200, 130, 70], ['#1a1218', '#22161a', '#2e1c1c'], rough=0, sy=0.8)


def tears_fig(c, t):
    L = (-0.6, -0.5, 0.5)
    ix, iy, s = 236, 74, 1.5
    c.form([(166, 216), (180, 148), (214, 128), (266, 124), (304, 144), (320, 216)], ['#0a0c14', '#141a2a', '#222c44', '#34405e'], rough=1.0, seed=831,
           light=L, pillow=14, bias=-0.1)
    head(c, 'child', ix, iy, s, False, SKIN_WARM, lips=('#a0564c', '#b06458'), eye=0.35, look=-0.2, light=L, ang=0.1)
    ilyan_hair(c, ix, iy, s, False, light=L, ang=0.1)
    # Eda's hand from the left, holding the little jar up under his cheek
    jx, jy = 206, 128
    sl = c.stroke_mask([(30, 216), (110, 176), (jx - 14, jy + 18)], 22, 15)
    c.shade(sl, ['#140c0a', '#24160f', '#382418', '#4e3422'], light=L, pillow=8, bias=-0.2)
    c.rim(sl, '#c89070', -0.5, -1, 1.0)
    hand(c, jx - 12, jy + 16, -0.35, 1.4, SKIN_WARM, curl=0.8, fingers=(10, 11, 10, 8), flip=False, w=3.0, hl=L)
    # the jar, in front of her fingers: glass, a little water already in it
    jm = c.mask([(jx - 9, jy - 15), (jx + 9, jy - 15), (jx + 11, jy - 9), (jx + 12, jy + 14), (jx - 12, jy + 14), (jx - 11, jy - 9)])
    c.fill(jm, '#1c2436', 0.75)
    c.poly([(jx - 11, jy + 3), (jx + 11, jy + 3), (jx + 11, jy + 13), (jx - 11, jy + 13)], '#6a88c0', alpha=0.85, smooth=False)
    c.stroke([(jx - 11, jy + 3), (jx + 11, jy + 3)], 1.0, '#c8d8f8')
    c.stroke([(jx - 7, jy - 10), (jx - 7, jy + 10)], 1.0, '#e8f0ff', alpha=0.8)
    c.poly([(jx - 10, jy - 18), (jx + 10, jy - 18), (jx + 10, jy - 14), (jx - 10, jy - 14)], '#8a6a4a', smooth=False)
    c.outline(jm, '#c8d4e8', 0.5, alpha=0.8)
    # a tear, again and again, runs down his cheek and drops into the jar
    ph = (t % 2.4) / 2.4
    tx, ty = ix - 2, iy + 8
    c.stroke([(tx, ty), (tx - 1, ty + 12), (tx - 2, ty + 24)], 1.4, '#dfe8ff', w1=0.9)
    if ph > 0.45:
        u = (ph - 0.45) / 0.55
        x = lerp(tx - 2, jx + 2, u)
        y = lerp(ty + 26, jy + 2, u * u)
        if u < 0.92:
            c.poly([(x - 1.5, y), (x, y - 3), (x + 1.5, y), (x, y + 2)], '#e8f0ff')
        else:
            c.stroke([(jx - 4, jy + 3), (jx + 6, jy + 3)], 1.0, '#ffffff')


# ----------------------------------------------------------------------------- the fare
def river_bg(c, t):
    c.gradient('#04060c', '#0c1222', 0, 120, 4)
    c.poly([(0, 120), (384, 116), (384, 216), (0, 216)], '#060a14', smooth=False)
    c.poly([(0, 110), (60, 90), (120, 100), (180, 84), (240, 98), (300, 86), (384, 100), (384, 120), (0, 124)], '#0a0e1a', smooth=False)
    for i in range(10):
        y = 130 + i * 9
        c.stroke([((i * 67) % 300, y), ((i * 67) % 300 + 60, y)], 1.0, '#141c30')


def river_boat(c, t):
    row = (t % 3.0) / 3.0
    bob = math.sin(t * 2 * math.pi / 3.0) * 1.2
    L = (0.8, -0.4, 0.4)
    lx, ly = 268, 108 + bob
    # lantern light on the water
    for i in range(5):
        y = 150 + i * 8
        w = 18 - i * 2
        c.stroke([(lx - w + math.sin(t * 3 + i) * 2, y), (lx + w + math.sin(t * 3 + i) * 2, y)], 1.2, '#c88a3a', alpha=0.6)
    hull = [(120, 140 + bob), (310, 140 + bob), (296, 158 + bob), (140, 160 + bob)]
    hm = c.mask(hull, smooth=False)
    c.shade(hm, ['#06040a', '#120c10', '#20161a'], light=L, pillow=4)
    c.rim(hm, '#c88a3a', 0.8, -0.6, 1.0)
    # Osk, hooded, standing at the stern with the oar
    om = c.mask([(150, 140 + bob), (152, 100 + bob), (160, 78 + bob), (172, 74 + bob), (182, 84 + bob), (184, 140 + bob)], rough=0.6, seed=841)
    c.shade(om, ['#04060a', '#0a1018', '#141c28', '#1e2a3a'], light=L, pillow=5)
    c.rim(om, '#c88a3a', 1, -0.3, 1.0)
    oa = lerp(-0.5, 0.5, 0.5 + 0.5 * math.sin(row * 2 * math.pi))
    ox, oy = 178, 104 + bob
    ex, ey = ox - 40 * math.cos(1.2 + oa * 0.3), oy + 70
    c.stroke([(ox + 6, oy - 10), (ex + oa * 20, ey)], 2.2, '#2a1e18')
    c.stroke([(ox, oy), (ox + 6, oy - 6)], 4, '#141c28')
    # the two children in the bow, the girl singing
    for (x, h, sing) in ((228, 26, True), (248, 20, False)):
        km = c.mask([(x - 8, 140 + bob), (x - 7, 140 - h + 8 + bob), (x, 140 - h + bob), (x + 7, 140 - h + 8 + bob), (x + 8, 140 + bob)], rough=0.4, seed=842 + x)
        km = np.maximum(km, c.ellipse_mask(x, 140 - h - 6 + bob, 6, 7, rough=0.3, seed=843 + x))
        c.shade(km, ['#06040a', '#120c10', '#20161a', '#2e2024'], light=L, pillow=4)
        c.rim(km, '#e8a858', 1, -0.3, 1.0)
    # the lantern on its pole
    c.stroke([(lx - 8, 140 + bob), (lx, ly - 4)], 1.4, '#1a1214')
    c.poly([(lx - 4, ly - 4), (lx + 4, ly - 4), (lx + 4, ly + 6), (lx - 4, ly + 6)], '#f6c260', smooth=False)
    flame(c, lx, ly + 4, 4, t, seed=5)


# ----------------------------------------------------------------------------- the audition
def choir_bg(c, t):
    c.gradient('#0a0608', '#160c0e', 0, 216, 4)
    for x in (60, 140, 250, 330):
        c.poly([(x - 14, 0), (x + 14, 0), (x + 14, 216), (x - 14, 216)], '#0e080a', smooth=False)
    c.poly([(170, 0), (230, 0), (290, 216), (130, 216)], '#2a1c1a', alpha=0.6, smooth=False)


def choir_fig(c, t):
    sing = [0.2, 0.55, 0.35, 0.65][int(t * 2.2) % 4]
    L = (-0.5, -0.9, 0.5)
    # the Cantor: tall, in red, his eyes closed, listening
    cx, cy, cs = 282, 74, 1.3
    rm = c.form([(220, 216), (230, 150), (252, 120), (300, 112), (340, 130), (360, 216)], RED, rough=1.0, seed=851, light=L, pillow=16, streak=1.0, bias=-0.1)
    c.rim(rm, '#e86a50', -0.5, -1, 1.0)
    head(c, 'old', cx, cy, cs, False, SKIN_COLD, lips=('#7c5058', '#946068'), eye=0.0, light=L, key=0.1)
    hm = c.form(T([(-16, -40), (-6, -56), (4, -62), (30, -60), (58, -46), (72, -10), (76, 40), (80, 110), (40, 120), (40, 40), (36, 10), (52, -10), (50, -30), (30, -44), (10, -46)],
                  cx, cy, cs, False), RED, rough=1.0, seed=852, light=L, pillow=10, bias=-0.1)
    c.rim(hm, '#e86a50', -0.5, -1, 1.0)
    # Eda, small, in the shaft of light, singing up at him
    ex, ey, es = 140, 132, 1.0
    eda_hair_back(c, ex, ey, es, True, light=L)
    dm = c.form([(96, 216), (104, 186), (124, 172), (156, 172), (172, 190), (178, 216)], DRESS_EDA[:4], rough=1.0, seed=853, light=L, pillow=10, bias=-0.1)
    c.rim(dm, DRESS_EDA[4], -0.5, -1, 1.0)
    head(c, 'child', ex, ey, es, True, SKIN_WARM, lips=('#a0564c', '#b86a5c'), eye=0.0, mouth=sing, light=L, ang=-0.25, rim_col='#ffd8b0')
    eda_hair_front(c, ex, ey, es, True, light=L, ang=-0.25)


# ----------------------------------------------------------------------------- the first dawn
def firstbell_fig(c, t):
    reach = keyv(t, [(0, 0.0), (1.0, 0.0), (3.6, 1.0)])
    L = (0.9, 0.3, 0.45)
    # Aurel behind, in shadow, looking down at his children
    head(c, 'old', 96, 70, 1.05, True, SKIN_WARM, lips=(SKIN_WARM[2], SKIN_WARM[3]), eye=0.4, look=0.6, light=L, ang=0.3, key=-0.1)
    c.form(T([(-6, 36), (4, 30), (20, 34), (34, 42), (30, 62), (16, 84), (-2, 80), (-10, 66), (-12, 50)], 96, 70, 1.05, True, 0.3),
           ['#1a1210', '#3a2a24', '#64504a', '#8e7a70'], rough=1.2, seed=861, light=L, pillow=6, streak=1.4, cell=2)
    c.form([(20, 216), (30, 150), (60, 124), (110, 120), (140, 140), (150, 216)], ['#0a0708', '#1a1210', '#2e2018', '#4a3222'], rough=1.0, seed=862, light=L,
           pillow=16, bias=-0.15)
    # Eda, facing the Bell, her hand going out to touch it
    ex, ey, es = 176, 120, 1.1
    eda_hair_back(c, ex, ey, es, True, light=L)
    dm = c.form([(130, 216), (140, 182), (160, 168), (194, 168), (212, 186), (220, 216)], DRESS_EDA[:4], rough=1.0, seed=863, light=L, pillow=10, bias=-0.1)
    c.rim(dm, DRESS_EDA[4], 1, 0, 1.0)
    head(c, 'child', ex, ey, es, True, SKIN_WARM, lips=('#a0564c', '#b86a5c'), eye=0.55, look=-0.6, light=L, key=0.1)
    eda_hair_front(c, ex, ey, es, True, light=L)
    hx, hy = lerp(204, 236, ease(reach)), lerp(190, 150, ease(reach))
    c.stroke([(198, 176), (hx - 6, hy + 4)], 5, DRESS_EDA[2], w1=4)
    hand(c, hx - 8, hy + 3, -0.5, 1.2, SKIN_WARM, curl=0.1, fingers=(10, 11, 10, 8), flip=False, w=3.0, hl=L)
