"""THE GREAT SILENCE — the revelation at the Threshold of the Last Bell, drawn and animated by hand.
The story and the words are the game's own: Orvela before the Silence; the Silence; the Bell; the
forgetting; the attic, Eda's song and the music box; only the song remained."""
import math
from paint import *
from build import Shot, Layer
from cast import *

MUSIC = "res://assets/audio/music/prologue.ogg"
TAIL = 2.5

BRONZE = ['#1a0f0a', '#3e2414', '#6a3e1e', '#9e6630', '#d09a50', '#f6d68c']
CLOAK_BROWN = ['#0c090c', '#1c1418', '#2e2226', '#463436', '#5e4a46']
VEIL = ['#07060c', '#121220', '#20213a', '#363a5c', '#5a6188']


# =========================================================================== I. Orvela at dusk
WALL = [(0, 0), (64, 0), (70, 216), (0, 216)]


def s1_bg(c, t):
    c.gradient('#171427', '#4a2c48', 0, 96, 6)
    c.gradient('#5a3049', '#c97455', 96, 176, 6)
    # the city below: far roofs, the cathedral and its bell tower, the first lit windows
    far = '#2c2034'
    c.poly([(60, 216), (60, 160), (84, 146), (100, 160), (100, 150), (126, 136), (152, 150), (180, 140), (214, 158), (240, 150),
            (262, 164), (300, 152), (340, 166), (384, 158), (384, 216)], far, smooth=False)
    c.poly([(104, 160), (104, 92), (112, 80), (120, 92), (120, 160)], far, smooth=False)
    c.poly([(110, 82), (112, 66), (114, 82)], far, smooth=False)
    c.poly([(107, 98), (117, 98), (117, 112), (107, 112)], '#1c1420', smooth=False)
    c.poly([(109, 104), (112, 100), (115, 104), (115.5, 110), (108.5, 110)], '#4a3440')
    near = '#1d1520'
    c.poly([(60, 216), (60, 178), (96, 164), (130, 180), (170, 170), (204, 184), (250, 176), (300, 188), (384, 180), (384, 216)], near, smooth=False)
    for i, (x, y) in enumerate([(78, 168), (90, 172), (140, 158), (186, 150), (226, 164), (276, 170), (318, 176), (150, 184), (240, 190), (350, 186)]):
        c.poly([(x, y), (x + 2.5, y), (x + 2.5, y + 3.5), (x, y + 3.5)], '#f0b25c' if i % 3 else '#c47a40', smooth=False)
    # the stone wall the lantern hangs from
    wm = c.mask(WALL, smooth=False)
    c.shade(wm, ['#0b080c', '#151016', '#1f1820'], light=(0.9, -0.2, 0.3), pillow=10, noise=0.25, cell=5, streak=0.4)
    for y in range(8, 216, 17):
        c.stroke([(0, y), (66, y + 1)], 1.0, '#08060a', clip=wm)
        off = 18 if (y // 17) % 2 else 40
        c.stroke([(off, y), (off + 1, y + 17)], 1.0, '#08060a', clip=wm)
    c.stroke([(60, 40), (126, 40)], 2.4, '#0c0a0e')
    c.stroke([(64, 52), (80, 41)], 1.6, '#0c0a0e')
    c.stroke([(124, 40), (124, 50)], 1.2, '#0c0a0e')


def s1_fig(c, t):
    lift = keyv(t, [(0.0, 0.0), (0.5, 0.0), (2.6, 1.0), (4.6, 1.0), (6.6, 0.0)])
    lit = keyv(t, [(0, 0), (2.7, 0), (3.5, 1.0)])
    k = round(lit * 4) / 4.0
    # lantern
    LX, LY = 124, 50
    frame = '#0c0a0e'
    c.poly([(LX - 9, LY), (LX + 9, LY), (LX + 7, LY + 4), (LX - 7, LY + 4)], frame, smooth=False)
    gl = c.mask([(LX - 7, LY + 4), (LX + 7, LY + 4), (LX + 6, LY + 20), (LX - 6, LY + 20)], smooth=False)
    if k > 0:
        wm = c.mask(WALL, smooth=False)
        c.glow(LX, LY + 12, [64, 44, 26], ['#3a2224', '#5a3226', '#8a4e2c'], alphas=[0.5 * k, 0.6 * k, 0.7 * k], rough=0, clip=wm, sy=1.2)
        c.fill(gl, '#f6c260', min(1, k * 1.3))
        c.poly([(LX, LY + 8), (LX + 2.5, LY + 13), (LX, LY + 18), (LX - 2.5, LY + 13)], '#fff6d0', alpha=min(1, k * 1.3))
    else:
        c.fill(gl, '#2c2430')
    c.stroke([(LX, LY + 4), (LX, LY + 20)], 1.0, frame)
    c.outline(gl, frame, 1.0)
    c.poly([(LX - 7, LY + 20), (LX + 7, LY + 20), (LX + 4, LY + 24), (LX - 4, LY + 24)], frame, smooth=False)
    skin = ramp_mix(SKIN_COLD, SKIN_WARM, 0.25 + 0.75 * k)
    cloak = ramp_mix(['#08060a', '#120e14', '#1e181e', '#2c2228', '#3a2e30'], CLOAK_BROWN, 0.3 + 0.7 * k)
    L = (-0.85, -0.35, 0.45)
    # hood behind the head and the shoulders
    c.form([(246, 44), (280, 24), (330, 30), (366, 70), (384, 120), (384, 216), (226, 216), (238, 180), (276, 158), (300, 120), (306, 70), (284, 50)],
           cloak, rough=1.2, seed=111, light=(-0.8, -0.5, 0.35), pillow=20, streak=1.4, cell=5)
    for pts in [[(300, 40), (340, 100), (352, 214)], [(312, 120), (318, 214)], [(286, 170), (300, 214)]]:
        c.stroke(pts, 1.6, cloak[0], w1=0.8, alpha=0.9)
    fm = head(c, 'old', 262, 100, 1.15, False, skin, lips=(skin[2], skin[3]), eye=0.55, look=0.6, light=L, key=0.25 * k, rim_col='#ffd9a0' if k > 0 else None)
    # hood brim over the brow and framing the face
    c.form([(244, 50), (262, 34), (292, 34), (306, 60), (304, 110), (296, 160), (284, 120), (284, 70), (268, 58), (252, 60)],
           cloak, rough=0.9, seed=112, light=(-0.8, -0.6, 0.35), pillow=6, streak=1.0)
    c.stroke([(252, 66), (258, 63), (266, 64)], 1.0, skin[3])     # grey hair escaping the hood
    c.stroke([(254, 70), (260, 68)], 0.8, skin[4])
    if k > 0:
        c.rim(fm, skin[5], -1, -0.4, 1.0, alpha=k)
    # the raised arm and the taper
    hx, hy = lerp(222, 170, ease_out(lift)), lerp(178, 110, ease_out(lift))
    ang = -2.36
    tx, ty = hx + math.cos(ang) * 50, hy + math.sin(ang) * 50
    c.stroke([(hx + 8, hy + 8), (tx, ty)], 1.6, '#4a3424')
    c.stroke([(hx + 8, hy + 8), (tx, ty)], 0.6, '#7a5a3c')
    if t > 2.9 or k > 0:
        flame(c, tx, ty, 6, t, seed=1)
    sleeve = [(250, 216), (236, 176), (hx + 14, hy + 10), (hx + 2, hy - 4), (hx - 4, hy + 6), (224, 196), (230, 216)]
    sm = c.form(sleeve, cloak, rough=0.8, seed=113, light=(-0.8, -0.6, 0.35), pillow=6, streak=1.0)
    hm = c.form([(hx - 6, hy - 2), (hx + 2, hy - 8), (hx + 9, hy - 4), (hx + 9, hy + 5), (hx + 1, hy + 8), (hx - 6, hy + 4)],
                ['#140c0c', '#2a1a16', '#4a2e24', '#6a4430'], rough=0.3, seed=114, light=L, pillow=3)
    if k > 0:
        c.rim(np.maximum(sm, hm), '#d48a54', -1, -0.6, 1.0, alpha=k)


# =========================================================================== II. the Silence
SHROUD = ['#121624', '#283048', '#465474', '#76849f', '#aeb8cb', '#d8dde6']
BODY = [(70, 150), (84, 140), (98, 128), (110, 124), (116, 118), (124, 108), (130, 116), (138, 124), (146, 122), (156, 132),
        (176, 128), (214, 118), (260, 116), (320, 120), (384, 124), (384, 176), (70, 176)]


def s2_bg(c, t):
    c.gradient('#07070d', '#0e0e18', 0, 216, 4)
    c.poly([(250, 0), (330, 0), (384, 90), (384, 150), (300, 150), (220, 0)], '#0e1220', smooth=False, rough=2.0, seed=3)
    # the bier and the shroud's hanging edge
    c.poly([(60, 176), (384, 176), (384, 216), (60, 216)], '#0a080c', smooth=False)
    hang = c.mask([(66, 170), (384, 170), (384, 206), (300, 210), (220, 204), (140, 210), (70, 202)], rough=1.0, seed=4)
    c.shade(hang, SHROUD[:4], light=(0.4, -0.8, 0.5), pillow=8, streak=1.2, cell=4)
    for x in range(84, 384, 22):
        c.stroke([(x, 176), (x + 3, 192), (x + 1, 208)], 1.4, SHROUD[0], clip=hang)
    # the body under the shroud: a face turned up to the dark
    bm = c.mask(BODY, rough=0.6, seed=5)
    c.shade(bm, SHROUD, light=(0.5, -0.9, 0.45), pillow=7, streak=1.2, cell=4, noise=0.12)
    for pts in [[(150, 134), (180, 150), (230, 156)], [(200, 126), (240, 146), (300, 152)], [(114, 128), (122, 148), (128, 170)], [(92, 140), (100, 160)]]:
        c.stroke(pts, 1.2, SHROUD[1], clip=bm)
    c.rim(bm, SHROUD[5], 0.2, -1, 1.0)
    # the candle stand
    c.stroke([(44, 216), (44, 120)], 3.0, '#0c0a0e')
    c.poly([(36, 118), (52, 118), (50, 122), (38, 122)], '#0c0a0e', smooth=False)


def s2_candle(c, t):
    out = 6.2
    x, y = 44, 96
    c.form([(x - 3.5, y), (x + 3.5, y), (x + 3.5, y + 22), (x - 3.5, y + 22)], ['#3a3440', '#7a7080', '#b8afb4'], rough=0.2, seed=91, pillow=2)
    if t < out:
        g = 1.0 - 0.7 * max(0.0, (t - 4.6) / (out - 4.6))
        bm = c.mask(BODY, rough=0.6, seed=5)
        c.glow(x + 10, y + 50, [90 * g, 56 * g], ['#2a2232', '#43302e'], alphas=[0.45, 0.5], rough=0, clip=bm, sy=0.7)
        flame(c, x, y - 1, 9 * g, t, seed=2)
    else:
        u = min(1.0, (t - out) / 3.0)
        pts = [(x, y - 1)]
        for j in range(1, 8):
            pts.append((x + math.sin(j * 1.1 + t * 1.6) * (0.6 + j * 0.9), y - 1 - j * 5.5 * (0.35 + u)))
        c.stroke(pts, 1.6, '#3c3a4c', w1=0.4, alpha=max(0.0, 0.85 - u * 0.7))
        if u < 0.3:
            c.poly([(x - 0.8, y - 1.6), (x + 0.8, y - 1.6), (x + 0.8, y), (x - 0.8, y)], '#ff8a3a')


def s2_hand(c, t):
    grip = keyv(t, [(0, 0.05), (1.4, 0.05), (3.6, 0.6), (7.0, 0.6), (8.6, 0.35)])
    lit = 1.0 if t < 6.2 else 0.0
    skin = ramp_mix(SKIN_COLD, SKIN_WARM, 0.15 + 0.35 * lit)
    # the sleeve from above
    sl = c.form([(276, 0), (340, 0), (318, 50), (292, 76), (266, 66), (262, 40)], ['#06050a', '#0e0c16', '#1a1828', '#2a2a40'], rough=1.0, seed=121,
                light=(-0.8, -0.3, 0.4), pillow=8, streak=1.2)
    c.rim(sl, '#5a6188', -1, 0, 1.0)
    # cloth gathered by the fingers
    if grip > 0.3:
        a = (grip - 0.3) / 0.65
        for i, pts in enumerate([[(200, 118), (226, 128), (240, 122)], [(212, 132), (232, 136), (244, 128)], [(250, 120), (262, 134), (290, 140)]]):
            c.stroke(pts, 1.4, SHROUD[1], alpha=min(1.0, a * 1.3))
            c.stroke(move(pts, 0, -1.4), 0.8, SHROUD[4], alpha=min(1.0, a * 1.3))
    hand(c, 282, 70, 2.25, 2.0, skin, curl=[grip, grip * 0.95, grip * 0.9, grip * 0.85], spread=0.7, fingers=(13, 15, 14, 11), flip=True,
         hl=(-0.9, -0.2, 0.5), w=3.2)


# =========================================================================== III. the Bell is made
BELL = [(-52, 86), (-48, 78), (-40, 66), (-34, 46), (-31, 20), (-29, -6), (-27, -24), (-20, -33), (-8, -37), (0, -37.5), (8, -37), (20, -33),
        (27, -24), (29, -6), (31, 20), (34, 46), (40, 66), (48, 78), (52, 86)]


def bell_pts(cx, cy, s, ang=0.0):
    pts = [(cx + x * s, cy + y * s) for x, y in BELL]
    return rot(pts, ang, cx, cy - 40 * s) if ang else pts


def draw_bell(c, cx, cy, s, ramp=BRONZE, light=(-0.9, 0.1, 0.45), ang=0.0, bands=True, rim=None):
    m = c.mask(bell_pts(cx, cy, s, ang), smooth=True)
    c.shade(m, ramp, light=light, pillow=16 * s, noise=0.12, cell=4, streak=0.6)
    if bands:
        for yy, w in ((-22, 1.2), (-18, 0.6), (62, 1.4), (70, 0.8)):
            p = rot([(cx - 50 * s, cy + yy * s), (cx, cy + (yy + 3) * s), (cx + 50 * s, cy + yy * s)], ang, cx, cy - 40 * s) if ang else \
                [(cx - 50 * s, cy + yy * s), (cx, cy + (yy + 3) * s), (cx + 50 * s, cy + yy * s)]
            c.stroke(p, w * s, ramp[1], clip=m)
        # the inscription: a row of small hand-cut marks
        for i in range(12):
            x = -26 + i * 4.6
            p = [(cx + x * s, cy - 13 * s), (cx + (x + 1.6) * s, cy - 9.6 * s)]
            if ang:
                p = rot(p, ang, cx, cy - 40 * s)
            c.stroke(p, 0.8 * s, ramp[2 if i % 3 else 1], clip=m)
    if rim:
        c.rim(m, rim, *(rim_dir for rim_dir in (-1, -0.3)), width=1.0)
    return m


def s3_bg(c, t):
    c.gradient('#0a0608', '#1a0e0c', 0, 216, 5)
    c.glow(40, 230, [200, 140, 90], ['#1e100c', '#2c1610', '#3e1e12'], rough=0, sy=0.8)
    c.poly([(0, 196), (384, 192), (384, 216), (0, 216)], '#0e0808', smooth=False)
    c.poly([(226, 192), (356, 192), (352, 200), (230, 200)], '#1a100c', smooth=False)
    draw_bell(c, 290, 110, 1.25)
    # the crown and the beam above
    c.form([(272, 52), (276, 40), (304, 40), (308, 52)], BRONZE[:4], rough=0.3, seed=131, pillow=3)
    c.stroke([(200, 26), (384, 22)], 9, '#0c0808')
    c.stroke([(290, 26), (290, 42)], 3, '#0c0808')


def two_bone(sx, sy, hx, hy, l1, l2, bend=1):
    dx, dy = hx - sx, hy - sy
    d = max(1e-3, min(l1 + l2 - 0.01, math.hypot(dx, dy)))
    a = math.atan2(dy, dx)
    cb = (l1 * l1 + d * d - l2 * l2) / (2 * l1 * d)
    b = math.acos(max(-1, min(1, cb)))
    ea = a - b * bend
    return sx + math.cos(ea) * l1, sy + math.sin(ea) * l1


def s3_fig(c, t):
    # hammer: raised (head up and back) -> struck (head on the bell)
    def pose(u):
        return (lerp(150, 206, u), lerp(70, 122, u), lerp(-2.4, -0.05, u))
    strikes = [1.3, 4.7]
    u = 0.0
    for st in strikes:
        if st - 1.0 <= t < st:
            u = ease_in((t - (st - 1.0)) / 1.0) * 0.15 if t < st - 0.25 else lerp(0.15, 1.0, (t - (st - 0.25)) / 0.25)
        elif st <= t < st + 0.4:
            u = 1.0
        elif st + 0.4 <= t < st + 1.4:
            u = lerp(1.0, 0.3, ease((t - st - 0.4) / 1.0))
    if t < 0.3:
        u = 0.3 * (1 - t / 0.3)
    if 2.7 <= t < 3.7:
        u = 0.3
    hx, hy, ha = pose(u)
    skin = SKIN_WARM
    L = (0.9, 0.3, 0.45)
    # body and apron
    c.form([(30, 216), (40, 160), (70, 140), (120, 136), (150, 150), (170, 216)], ['#0a0708', '#1a1210', '#2e2018', '#4a3222', '#6a4a30'],
           rough=1.0, seed=141, light=L, pillow=16, streak=1.0)
    c.stroke([(100, 150), (110, 216)], 2.0, '#0a0708')
    head(c, 'old', 100, 86, 1.15, True, skin, lips=(skin[2], skin[3]), eye=0.6, look=-0.3, light=L, key=0.15)
    # beard and hair
    c.form(T([(-6, 36), (4, 30), (20, 34), (34, 42), (30, 62), (16, 84), (-2, 80), (-10, 66), (-12, 50)], 100, 86, 1.15, True),
           ['#1a1210', '#3a2a24', '#64504a', '#8e7a70'], rough=1.2, seed=142, light=L, pillow=6, streak=1.4, cell=2)
    c.form(T([(0, -46), (24, -52), (44, -40), (50, -10), (44, 20), (36, 4), (30, -22), (12, -34), (-4, -38)], 100, 86, 1.15, True),
           ['#1a1210', '#3a2a24', '#64504a', '#8e7a70'], rough=1.2, seed=143, light=L, pillow=6, streak=1.4, cell=2)
    # arm and hammer
    sx, sy = 112, 150
    ex, ey = two_bone(sx, sy, hx, hy, 46, 44, bend=-1)
    c.stroke([(sx, sy), (ex, ey)], 15, '#2a1c16', w1=12)
    am = c.stroke_mask([(ex, ey), (hx, hy)], 11, 8)
    c.shade(am, skin[1:5], light=L, pillow=4, noise=0.05)
    hl = 44
    tx, ty = hx + math.cos(ha) * hl, hy + math.sin(ha) * hl
    c.stroke([(hx - math.cos(ha) * 6, hy - math.sin(ha) * 6), (tx, ty)], 3.0, '#3a2414')
    c.stroke([(hx, hy), (tx, ty)], 1.0, '#6a4426')
    hd = rot([(tx - 7, ty - 5), (tx + 7, ty - 5), (tx + 7, ty + 5), (tx - 7, ty + 5)], ha + math.pi / 2, tx, ty)
    c.form(hd, ['#0e0e12', '#2a2a32', '#55555e', '#8a8a92'], rough=0.2, seed=144, light=L, pillow=3)
    c.form([(hx - 6, hy - 6), (hx + 6, hy - 7), (hx + 8, hy + 4), (hx - 4, hy + 7)], skin[1:5], rough=0.3, seed=145, light=L, pillow=3)
    # the strike: sparks and the ring of the bronze
    for st in strikes:
        dt = t - st
        if 0 <= dt < 0.34:
            px, py = 247, 120
            for i in range(9):
                a = -2.6 + i * 0.55 + math.sin(i * 7.1) * 0.2
                r0, r1 = 3 + dt * 40, 8 + dt * 90 * (0.6 + 0.4 * math.sin(i * 3.7) ** 2)
                c.stroke([(px + math.cos(a) * r0, py + math.sin(a) * r0), (px + math.cos(a) * r1, py + math.sin(a) * r1)], 1.2, '#ffe08a', w1=0.4)
            c.poly([(px - 5, py), (px, py - 5), (px + 5, py), (px, py + 5)], '#fff6d0')
        if 0 <= dt < 1.2:
            for j in range(2):
                r = 8 + (dt + j * 0.3) * 50
                al = max(0.0, 0.8 - dt * 0.7)
                c.stroke([(290 - 60 - r * 0.3, 216 - 10 - r * 0.1), (290, 212 + r * 0.05), (290 + 60 + r * 0.3, 216 - 10 - r * 0.1)], 1.0, '#d09a50', alpha=al)


# =========================================================================== IV. the first dawn
def s4_bg(c, t):
    c.gradient('#3a2a4c', '#d48c5c', 0, 140, 7)
    c.gradient('#e8a868', '#f6d08a', 140, 170, 3)
    c.glow(192, 168, [60, 36, 20], ['#f0b878', '#f8d494', '#fff0c0'], rough=0, sy=0.5)
    far = '#6a4456'
    c.poly([(0, 216), (0, 176), (30, 168), (50, 176), (80, 160), (110, 174), (150, 166), (200, 178), (240, 164), (280, 176), (320, 166), (384, 174), (384, 216)], far, smooth=False)
    c.poly([(0, 216), (0, 192), (60, 184), (120, 194), (190, 186), (260, 196), (330, 186), (384, 192), (384, 216)], '#4a2e40', smooth=False)
    # the belfry: dark stone framing the dawn
    stone = ['#0a070c', '#140e16', '#1e1620']
    arch = c.mask([(0, 0), (384, 0), (384, 216), (322, 216), (322, 70), (300, 30), (250, 8), (192, 2), (134, 8), (84, 30), (62, 70), (62, 216), (0, 216)], smooth=False)
    c.shade(arch, stone, light=(0.0, 1.0, 0.4), pillow=8, noise=0.25, cell=5)
    for y in range(20, 216, 22):
        c.stroke([(0, y), (62, y)], 1.0, '#060408', clip=arch)
        c.stroke([(322, y), (384, y)], 1.0, '#060408', clip=arch)
    c.rim(arch, '#c07650', 0, 1, 1.0)
    c.poly([(62, 200), (322, 200), (330, 216), (54, 216)], '#0c080e', smooth=False)
    c.stroke([(70, 16), (314, 16)], 7, '#0a070c')


def s4_bell(c, t):
    a = 0.36 * math.sin(2 * math.pi * (t - 0.0) / 4.0)
    cx, cy = 192, 70
    piv = (192, 18)
    # the bell hangs from its headstock; the clapper lags behind the swing
    pts = [(cx + x * 1.0, cy + y * 1.0) for x, y in BELL]
    pts = rot(pts, a, piv[0], piv[1])
    m = c.mask(pts)
    c.shade(m, ['#0c0808', '#1e1210', '#3a2216', '#5e3a20'], light=(0.0, 0.6, 0.5), pillow=14, noise=0.1, cell=4)
    c.rim(m, '#f2b478', 0, 1, 1.4)
    c.rim(m, '#e09060', 1, 0, 1.0)
    ca = a * 0.4
    cl = rot([(cx - 1.5, cy - 30), (cx + 1.5, cy - 30), (cx + 2, cy + 60), (cx - 2, cy + 60)], ca, piv[0], piv[1])
    c.poly(cl, '#0a0606', smooth=False)
    ball = rot([(cx, cy + 64)], ca, piv[0], piv[1])[0]
    c.ellipse_mask(ball[0], ball[1], 5, 5)
    c.poly([(ball[0] - 5, ball[1] - 4), (ball[0] + 5, ball[1] - 4), (ball[0] + 5, ball[1] + 4), (ball[0] - 5, ball[1] + 4)], '#0a0606')
    hs = rot([(cx - 22, 18), (cx + 22, 18), (cx + 18, 32), (cx - 18, 32)], a, piv[0], piv[1])
    c.poly(hs, '#0e0a0c', smooth=False)
    c.poly([(piv[0] - 4, 14), (piv[0] + 4, 14), (piv[0] + 4, 22), (piv[0] - 4, 22)], '#2a2020', smooth=False)
    # the sound going out over the city at each stroke (drawn rings)
    for st in (1.0, 3.0, 5.0, 7.0):
        dt = t - st
        if 0 <= dt < 1.6:
            for j in range(3):
                r = 30 + (dt + j * 0.22) * 95
                al = max(0.0, 0.7 - dt * 0.45)
                arc = [(192 + math.cos(q) * r * 1.3, 120 + math.sin(q) * r * 0.55) for q in np.linspace(0.15, math.pi - 0.15, 18)]
                c.stroke(arc, 1.0, '#fff0c8', alpha=al)


# =========================================================================== V. Then, whom.
def s5_bg(c, t):
    c.gradient('#050409', '#0a0912', 0, 216, 3)
    c.poly([(40, 0), (110, 0), (170, 216), (70, 216)], '#0b0c18', smooth=False, rough=2, seed=2)


def s5_fig(c, t):
    eye = keyv(t, [(0, 0.0), (1.4, 0.0), (2.4, 0.75), (5.6, 0.75), (6.2, 0.5)])
    touch = keyv(t, [(0, 0), (2.8, 0), (4.4, 1.0), (5.8, 1.0), (7.0, 0.2)])
    VE = VEIL
    vm = c.form([(214, 4), (262, 0), (320, 20), (352, 70), (366, 140), (372, 216), (232, 216), (236, 170), (248, 120), (250, 70), (232, 26)],
                VE, rough=1.2, seed=3, light=(-0.9, -0.3, 0.3), pillow=22, streak=1.5, cell=6, bias=-0.1)
    for pts in [[(260, 10), (300, 60), (318, 130), (322, 214)], [(256, 40), (276, 100), (284, 160), (290, 214)], [(330, 60), (346, 130), (352, 214)]]:
        c.stroke(pts, 2.2, VE[0], w1=1.0, clip=vm, alpha=0.9)
    fm = head(c, 'woman', 205, 74, 1.0, False, SKIN_COLD, lips=('#7c5058', '#946068'), eye=eye, look=0.2 + 0.6 * touch,
              light=(-0.8, -0.5, 0.5))
    c.rim(fm, SKIN_COLD[5], -1, -0.3, 1.0, alpha=0.9)
    c.form(T([(9, -48), (31, -56), (45, -40), (43, -10), (33, -26), (21, -38)], 205, 74, 1.0, False), ['#0e0a0e', '#241a1e', '#3e2c2c'],
           rough=0.8, seed=21, light=(-0.9, -0.3, 0.3), pillow=4, streak=1.0)
    c.form([(200, 22), (222, 6), (254, 8), (246, 22), (228, 28), (212, 34), (200, 40)], VE, rough=0.8, seed=22, light=(-0.9, -0.5, 0.3), pillow=4)
    tear(c, 205, 74, 1.0, False, length=1.0)
    # her hand rises to the cheek; a fingertip finds the tear
    if touch > 0.02:
        wx, wy = lerp(150, 176, touch), lerp(250, 150, touch)
        hand(c, wx, wy, -1.1, 1.25, SKIN_COLD, curl=[0.05, 0.9, 1.0, 1.0], fingers=(20, 15, 14, 11), flip=False, w=3.4)
        c.form([(wx - 30, 240), (wx - 10, wy + 10), (wx + 10, wy + 12), (wx + 16, 240)], VE, rough=1.0, seed=151, light=(-0.9, -0.3, 0.3), pillow=6)


# =========================================================================== VI-VIII. the attic, the song, the music box
WOOD = ['#0c0708', '#180e0e', '#261614', '#38221c']


def attic_bg(c, t, window_rain=True):
    c.gradient('#0f0a0c', '#1a100e', 0, 216, 4)
    # roof slope and beams
    c.poly([(0, 0), (384, 0), (384, 30), (0, 110)], '#0a0607', smooth=False)
    c.stroke([(0, 112), (384, 30)], 8, '#140c0c')
    c.stroke([(0, 108), (384, 26)], 1.4, '#2a1a16')
    for x in (60, 150, 240, 330):
        c.stroke([(x, 112 - x * 0.21), (x, 216)], 1.0, '#120a0a')
    # the round window, rain beyond
    wm = c.ellipse_mask(196, 70, 24, 24)
    c.gradient('#2a3a60', '#141c34', 46, 94, 4, m=wm)
    c.stroke([(172, 70), (220, 70)], 2.0, '#0a0607')
    c.stroke([(196, 46), (196, 94)], 2.0, '#0a0607')
    c.outline(wm, '#0a0607', 2.0)
    # floorboards and the candle's light on them
    c.poly([(0, 186), (384, 182), (384, 216), (0, 216)], '#130c0b', smooth=False)
    for y in (192, 200, 210):
        c.stroke([(0, y), (384, y - 2)], 0.8, '#0a0607')
    fl = c.mask([(0, 184), (384, 180), (384, 216), (0, 216)], smooth=False)
    c.glow(196, 196, [130, 80, 44], ['#24140e', '#382012', '#563216'], rough=0, clip=fl, sy=0.25)
    wall = c.mask([(0, 110), (384, 30), (384, 184), (0, 188)], smooth=False)
    c.glow(196, 190, [150, 96, 56], ['#1c100e', '#261410', '#341a12'], rough=0, clip=wall, sy=0.75)


def attic_rain(c, t):
    wm = c.ellipse_mask(196, 70, 22, 22)
    rain(c, t, (170, 44, 222, 96), col='#6c86b8', n=18, seed=5, slant=-2, length=6, clip=wm)


def candle(c, t, x=196, y=176, h=8, seed=0):
    c.form([(x - 4, y), (x + 4, y), (x + 4, y + 14), (x - 4, y + 14)], ['#4a3a34', '#8a7660', '#d4c0a0', '#f0e0c0'], rough=0.2, seed=161, pillow=2,
           light=(0, -1, 0.4))
    c.poly([(x - 8, y + 13), (x + 8, y + 13), (x + 7, y + 16), (x - 7, y + 16)], '#2a1c16', smooth=False)
    flame(c, x, y - 0.5, h, t, seed=seed)


def s6_fig(c, t):
    hum = [0.0, 0.25, 0.15, 0.3][int(t * 2.4) % 4] if t < 10.2 else 0.0
    e_eye = keyv(t, [(0, 0.0), (6.6, 0.0), (7.4, 0.6)])
    lift = keyv(t, [(0, 0.0), (4.4, 0.0), (6.4, 1.0)])
    i_eye = keyv(t, [(0, 0.0), (5.8, 0.0), (6.6, 0.7)])
    Le = (0.7, 0.5, 0.5)
    Li = (-0.7, 0.5, 0.5)
    # Eda: hair, dress, face (she sings with her eyes closed; then looks at him)
    ex, ey, es = 122, 104, 1.15
    eda_hair_back(c, ex, ey, es, True, light=Le)
    dm = c.form([(40, 216), (52, 176), (84, 160), (120, 156), (150, 164), (168, 192), (176, 216)], DRESS_EDA[:4], rough=1.0, seed=171, light=Le, pillow=14,
                streak=1.0, bias=-0.15)
    c.rim(dm, DRESS_EDA[4], 1, 0, 1.0)
    head(c, 'child', ex, ey, es, True, SKIN_WARM, lips=('#a0564c', '#b86a5c'), eye=e_eye, look=-0.4, mouth=hum, light=Le)
    eda_hair_front(c, ex, ey, es, True, light=Le)
    # Ilyan: small, knees drawn up, head bowed; he lifts it to listen
    ix, iy, isz = 292, 132, 1.0
    ang = lerp(0.42, 0.0, ease(lift))
    c.form([(250, 216), (256, 176), (280, 160), (316, 158), (340, 176), (350, 216)], ['#0a0c14', '#141a2a', '#222c44', '#34405e'], rough=1.0, seed=172,
           light=Li, pillow=12, streak=1.0)
    head(c, 'child', ix, iy + lift * -4, isz, False, SKIN_WARM, lips=('#a0564c', '#b06458'), eye=i_eye, look=0.3, light=Li, ang=ang)
    ilyan_hair(c, ix, iy + lift * -4, isz, False, light=Li, ang=ang)
    # his knees drawn up in front, his arms around them
    km = c.form([(234, 216), (232, 190), (240, 174), (258, 168), (276, 176), (284, 216)], ['#0a0c14', '#141a2a', '#222c44', '#34405e'],
                rough=0.8, seed=173, light=Li, pillow=10, bias=-0.1)
    c.rim(km, '#c88a66', -1, -0.3, 1.0)
    am = c.stroke_mask([(286, 186), (262, 190), (240, 186)], 7, 6)
    c.shade(am, ['#0a0c14', '#141a2a', '#222c44', '#34405e'], light=Li, pillow=3)
    c.rim(am, '#c88a66', -1, -0.3, 1.0)
    candle(c, t, 196, 176, 8)


def box_pts(x, y, s=1.0):
    return [(x - 22 * s, y - 10 * s), (x + 22 * s, y - 10 * s), (x + 22 * s, y + 12 * s), (x - 22 * s, y + 12 * s)]


def music_box(c, x, y, lid=0.0, s=1.0, t=0.0):
    WD = ['#1a0c08', '#3a1c10', '#5e3018', '#8a4a22', '#b26a32']
    c.form(box_pts(x, y, s), WD, rough=0.2, seed=181, light=(-0.6, -0.4, 0.5), pillow=6, smooth=False)
    c.stroke([(x - 22 * s, y + 2 * s), (x + 22 * s, y + 2 * s)], 0.8, WD[1])
    for cx_, cy_ in ((x - 22 * s, y - 10 * s), (x + 22 * s, y - 10 * s), (x - 22 * s, y + 12 * s), (x + 22 * s, y + 12 * s)):
        c.poly([(cx_ - 2.5 * s, cy_ - 2.5 * s), (cx_ + 2.5 * s, cy_ - 2.5 * s), (cx_ + 2.5 * s, cy_ + 2.5 * s), (cx_ - 2.5 * s, cy_ + 2.5 * s)], '#c8964a', smooth=False)
    c.stroke([(x + 22 * s, y + 2 * s), (x + 27 * s, y + 2 * s), (x + 27 * s, y - 3 * s)], 1.2, '#c8964a', smooth=False)
    # the lid, hinged at the back edge: as it opens we see more of its inside, standing up behind
    h = 5 + lid * 15
    lid_pts = [(x - 23 * s, y - 10 * s), (x + 23 * s, y - 10 * s), (x + 22 * s, y - (10 + h) * s), (x - 22 * s, y - (10 + h) * s)]
    if lid > 0.05:
        c.poly(lid_pts, '#2a1408', smooth=False)
        c.poly([(x - 19 * s, y - 11 * s), (x + 19 * s, y - 11 * s), (x + 18 * s, y - (8 + h) * s), (x - 18 * s, y - (8 + h) * s)], '#4a2614', smooth=False)
        inner = [(x - 20 * s, y - 10 * s), (x + 20 * s, y - 10 * s), (x + 18 * s, y - 7 * s), (x - 18 * s, y - 7 * s)]
        c.poly(inner, '#0a0606', smooth=False)
        c.stroke([(x - 14 * s, y - 8.6 * s), (x + 10 * s, y - 8.6 * s)], 1.2, '#f0c870', alpha=min(1.0, lid * 2))
        for i in range(7):
            c.stroke([(x - 12 * s + i * 3 * s, y - 9.5 * s), (x - 12 * s + i * 3 * s, y - 7.5 * s)], 0.6, '#fff0b0', alpha=min(1.0, lid * 2))
    if lid <= 0.05:
        c.form(lid_pts, WD, rough=0.2, seed=182, light=(-0.6, -0.6, 0.5), pillow=3, smooth=False)
        c.poly([(x - 3 * s, y - 14 * s), (x + 3 * s, y - 14 * s), (x + 3 * s, y - 11 * s), (x - 3 * s, y - 11 * s)], '#c8964a', smooth=False)


def s7_bg(c, t):
    c.gradient('#0c0708', '#1a0e0c', 0, 216, 4)
    c.glow(140, 216, [190, 120, 70], ['#1e100c', '#2a160e', '#3a1e10'], rough=0, sy=0.7)


def cupped_hands(c, x, y, s, skin, L=(-0.7, -0.5, 0.5)):
    """A child's two hands cupped together, palms up, seen from the front."""
    P = lambda pts: [(x + px * s, y + py * s) for px, py in pts]
    bowl = P([(-30, -4), (-26, -10), (-18, -12), (-8, -9), (0, -7), (8, -9), (18, -12), (26, -10), (30, -4), (28, 8), (18, 18), (0, 21), (-18, 18), (-28, 8)])
    m = c.mask(bowl)
    c.shade(m, skin[0:4], light=L, pillow=6 * s, noise=0.02, seed=211, bias=-0.05)
    for fx in (-22, -15, 15, 22):
        c.stroke(P([(fx, -10), (fx + (2 if fx < 0 else -2), 2)]), 0.8 * s, skin[0], clip=m)
    c.stroke(P([(0, -7), (0, 14)]), 0.9 * s, skin[0], clip=m)
    c.stroke(P([(-12, -6), (-4, -3), (4, -3), (12, -6)]), 1.0 * s, skin[0], clip=m)
    c.outline(m, skin[0], 0.5)
    c.rim(m, skin[4], L[0], L[1], 0.9 * s)
    # wrists and sleeves going down out of the picture
    for sx in (-14, 14):
        c.form(P([(sx - 9, 14), (sx + 9, 14), (sx + 12, 60), (sx - 12, 60)]), ['#080a12', '#121828', '#1e2840', '#2e3a58'], rough=0.8, seed=212 + sx,
               light=L, pillow=5, bias=-0.1)
    return m


def s7_fig(c, t):
    give = keyv(t, [(0, 0.0), (0.4, 0.0), (2.6, 1.0)])
    away = keyv(t, [(0, 0.0), (3.2, 0.0), (4.8, 1.0)])
    lid = keyv(t, [(0, 0.0), (4.6, 0.0), (5.8, 1.0)])
    L = (-0.7, -0.5, 0.5)
    fx, fy = 222, 128
    bx, by = lerp(fx - 70, fx, ease(give)), lerp(fy - 16, fy, ease(give))
    cupped_hands(c, fx, fy + 30, 2.0, SKIN_WARM, L)
    music_box(c, bx, by, lid, 1.8, t)
    # Eda's hands hold it by the sides, set it down, and draw back
    off = away * 90
    sl = c.form([(-10, 216), (-10, 120), (bx - 92 - off, by - 4), (bx - 70 - off, by + 14), (bx - 74 - off, by + 40), (40 - off, 216)],
                DRESS_EDA[:4], rough=1.0, seed=192, light=(0.6, -0.5, 0.5), pillow=12, streak=1.0, bias=-0.25)
    c.rim(sl, DRESS_EDA[3], 1, -0.4, 1.0)
    cl = 0.45 if away < 0.2 else 0.15
    hand(c, bx - 76 - off, by - 2, 0.05, 2.0, SKIN_WARM, curl=[cl, cl + 0.05, cl + 0.1, cl + 0.15], fingers=(12, 13, 12, 10), flip=False, w=3.4,
         hl=(-0.7, -0.6, 0.5))
    hand(c, bx - 70 - off, by + 26, -0.1, 1.9, SKIN_WARM, curl=cl, fingers=(11, 12, 11, 9), flip=True, w=3.3, hl=(-0.7, -0.6, 0.5))


def s8_fig(c, t):
    bow = keyv(t, [(0, 0.0), (3.0, 0.0), (6.5, 1.0)])
    eye = keyv(t, [(0, 0.55), (5.0, 0.55), (6.8, 0.0)])
    L = (-0.7, 0.5, 0.5)
    ix, iy, s = 262, 100, 1.35
    ang = 0.16 + bow * 0.14
    c.form([(190, 216), (200, 170), (236, 146), (290, 140), (330, 160), (350, 216)], ['#0a0c14', '#141a2a', '#222c44', '#34405e'], rough=1.0, seed=201,
           light=L, pillow=16, streak=1.0)
    head(c, 'child', ix, iy + bow * 4, s, False, SKIN_WARM, lips=('#a0564c', '#b06458'), eye=eye, look=0.8, light=L, ang=ang)
    ilyan_hair(c, ix, iy + bow * 4, s, False, light=L, ang=ang)
    cupped_hands(c, 168, 206, 1.4, SKIN_WARM, L)
    music_box(c, 168, 180, 1.0, 1.3, t)
    candle(c, t, 92, 176, 8, seed=1)


SHOTS = [
    Shot('s1_city', 9.0, [
        Layer('bg', s1_bg),
        Layer('fig', s1_fig, anim=True, fps=12, dur=7.0, z=2),
    ], captions=[(2.0, 8.2, "Orvela, before the Silence.")], cut='fade', in_t=2.2, keep=('#fff6d0', '#f6c260', '#ffc95e', '#fff4cc')),
    Shot('s2_silence', 10.5, [
        Layer('bg', s2_bg),
        Layer('candle', s2_candle, anim=True, fps=12, dur=9.5, z=1),
        Layer('hand', s2_hand, region=(150, 0, 234, 170), anim=True, fps=12, dur=9.0, z=2),
    ], captions=[(1.4, 9.8, "Then the Great Silence came. Every house lost someone.")], in_t=1.6, keep=('#ffc95e', '#fff4cc')),
    Shot('s3_bell', 10.0, [
        Layer('bg', s3_bg),
        Layer('fig', s3_fig, region=(0, 0, 300, 216), anim=True, fps=12, dur=6.5, z=2),
    ], captions=[(1.6, 9.2, "So we built a bell, to carry our grief away.")], sfx=[(1.3, 'toll'), (4.7, 'toll')], in_t=1.4,
        keep=('#ffe08a', '#fff6d0')),
    Shot('s4_dawn', 8.5, [
        Layer('bg', s4_bg),
        Layer('bell', s4_bell, anim=True, fps=12, dur=4.0, loop=True, z=2),
    ], captions=[(1.4, 7.8, "It worked. We forgot what we had lost.")], sfx=[(1.0, 'great_bell'), (5.0, 'great_bell')], in_t=1.4,
        keep=('#fff0c8', '#f2b478')),
    Shot('s5_whom', 7.5, [
        Layer('bg', s5_bg),
        Layer('fig', s5_fig, anim=True, fps=12, dur=7.0, z=2),
    ], captions=[(1.8, 7.0, "Then, whom.")], cut='fade', in_t=1.4, keep=('#dfe8ff', '#ffffff')),
    Shot('s6_attic', 11.5, [
        Layer('bg', attic_bg),
        Layer('rain', attic_rain, region=(170, 44, 52, 52), anim=True, fps=12, dur=0.5, loop=True, z=1),
        Layer('fig', s6_fig, anim=True, fps=12, dur=11.0, z=2),
    ], captions=[(0.9, 5.4, "Eda:  \"It's the song for when the rain is too loud.\""), (5.8, 11.0, "\"I hum it, and you hum it back.\"")],
        in_t=1.8, keep=('#ffc95e', '#fff4cc')),
    Shot('s7_box', 7.5, [
        Layer('bg', s7_bg),
        Layer('fig', s7_fig, anim=True, fps=12, dur=6.5, z=2),
    ], captions=[(0.5, 7.0, "\"Keep it. Then you'll always have the song.\"")], cut='dissolve', in_t=0.8, keep=('#f0c870', '#fff0b0', '#c8964a')),
    Shot('s8_alone', 10.5, [
        Layer('bg', lambda c, t: attic_bg(c, t)),
        Layer('rain', attic_rain, region=(170, 44, 52, 52), anim=True, fps=12, dur=0.5, loop=True, z=1),
        Layer('fig', s8_fig, anim=True, fps=12, dur=7.5, z=2),
    ], captions=[(2.2, 9.0, "Only the song remained.")], cut='fade', in_t=2.2, out_t=1.8, keep=('#ffc95e', '#fff4cc', '#f0c870')),
]
