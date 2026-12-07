"""Shared characters for the drawn cinematics: heads in profile, drawn as a painter blocks them in
(the lit front planes, the side plane turned from the light, the eye socket, the jaw), so every film's
faces share one construction. Local coordinates: (0, 0) is the eye; the face looks LEFT (flip=True: right)."""
from paint import *


def T(pts, ox, oy, s=1.0, flip=False, ang=0.0):
    d = -1 if flip else 1
    out = []
    ca, sa = math.cos(ang), math.sin(ang)
    for x, y in pts:
        x, y = x * ca - y * sa, x * sa + y * ca
        out.append((ox + x * s * d, oy + y * s))
    return out


WOMAN = {
    'face': [(0, -40), (-9, -30), (-12, -14), (-9, -6), (-15, 6), (-21, 18), (-18, 21), (-13, 22), (-12, 26), (-15, 28), (-12, 31),
             (-14, 33), (-10, 38), (-11, 44), (-6, 50), (6, 52), (18, 46), (26, 38), (34, 26), (46, 22), (58, 4), (60, -20), (46, -42),
             (24, -50), (8, -46)],
    'side': [(8, -34), (20, -40), (36, -36), (40, 10), (30, 34), (16, 46), (12, 38), (16, 22), (15, 4), (8, -16)],
    'deep': [(24, -36), (40, -36), (42, 10), (32, 24), (26, 4)],
    'ear': [(22, 0), (28, -4), (33, 2), (33, 14), (29, 21), (24, 19), (25, 10)],
    'socket': [(-9, -8), (3, -11), (11, -6), (9, 5), (-1, 7), (-8, 2)],
    'lid': [(-6, -3), (4, -5), (9, -1), (4, 3), (-4, 3)],
    'lash': [(-7, 1), (0, 3.5), (6, 1.5)],
    'brow': [(-9, -11), (0, -14), (9, -12)],
    'cheek': [(-4, 12), (6, 10), (9, 17), (2, 22), (-5, 19)],
    'nose': [(-19, 17), (-13, 3), (-11, 4), (-15, 17)],
    'nostril': [(-15, 19), (-11, 18.5), (-10, 21.5), (-14, 21.5)],
    'ulip': [(-15, 27.5), (-9, 27), (-8, 30.5), (-14, 31)],
    'llip': [(-14, 32.5), (-8, 32.5), (-8, 36), (-12, 36.5)],
    'mline': [(-14.5, 31.5), (-8, 31.8)],
    'jaw': [(-8, 40), (2, 38), (4, 48), (-4, 50)],
    'neck': [(4, 46), (24, 38), (34, 30), (40, 140), (4, 140), (10, 90)],
    'underjaw': [(4, 48), (28, 38), (32, 60), (12, 66)],
    'eye': [(-7, -1), (1, -4), (7, -1), (1, 2)],
    'iris': [(-6, -2.5), (-1.5, -3.5), (-0.5, 1.2), (-5, 1)],
    'mouth_y': 31,
}

CHILD = {
    'face': [(0, -36), (-9, -28), (-13, -14), (-10, -6), (-12, 0), (-15, 8), (-13, 11), (-10, 12), (-11, 15), (-9, 17), (-11, 19),
             (-8, 23), (-8, 28), (-2, 33), (8, 35), (18, 30), (24, 22), (32, 16), (46, 14), (56, -4), (55, -28), (42, -46), (20, -52), (4, -46)],
    'side': [(8, -30), (20, -38), (34, -34), (34, 8), (24, 22), (12, 30), (9, 22), (13, 10), (12, 0), (8, -14)],
    'deep': [(22, -34), (34, -34), (36, 6), (28, 16), (22, 2)],
    'ear': [(18, -2), (24, -6), (28, 0), (28, 10), (25, 15), (20, 13), (21, 5)],
    'socket': [(-9, -7), (2, -9), (9, -5), (7, 5), (-1, 6), (-8, 2)],
    'lid': [(-6, -3), (3, -4.5), (7, -1), (3, 2.5), (-4, 2.5)],
    'lash': [(-6, 1), (0, 3), (5, 1.2)],
    'brow': [(-8, -9), (0, -11), (7, -9.5)],
    'cheek': [(-5, 9), (4, 7), (8, 14), (0, 19), (-6, 15)],
    'nose': [(-14, 8), (-12, 0), (-11, 1), (-12.5, 8)],
    'nostril': [(-13, 10.5), (-10, 10), (-9.5, 12.5), (-12.5, 12.5)],
    'ulip': [(-11.5, 15.5), (-7, 15), (-6.5, 17.6), (-10.5, 18)],
    'llip': [(-10.5, 19), (-6.5, 19), (-6.5, 21.5), (-9.5, 22)],
    'mline': [(-11, 18.4), (-6.5, 18.6)],
    'jaw': [(-7, 25), (2, 24), (4, 32), (-3, 33)],
    'neck': [(6, 31), (22, 24), (30, 18), (30, 90), (6, 90), (9, 60)],
    'underjaw': [(6, 32), (24, 26), (28, 42), (12, 46)],
    'eye': [(-7, -1), (1, -4.5), (7, -1), (1, 2.5)],
    'iris': [(-6, -3), (-1, -4), (0, 1.8), (-5, 1.5)],
    'mouth_y': 18,
}

OLD = dict(WOMAN)
OLD.update({
    'face': [(0, -42), (-9, -32), (-12, -14), (-8, -6), (-16, 6), (-24, 21), (-19, 25), (-13, 25), (-12, 29), (-14, 31), (-11, 34),
             (-13, 36), (-9, 42), (-11, 48), (-5, 55), (8, 57), (20, 50), (28, 40), (36, 28), (48, 24), (60, 4), (62, -22), (48, -44),
             (24, -52), (8, -48)],
    'nose': [(-22, 20), (-14, 3), (-12, 4), (-17, 20)],
    'nostril': [(-16, 23), (-11, 22), (-10, 26), (-15, 26)],
    'ulip': [(-13, 30.5), (-8, 30), (-7, 33.5), (-12, 34)],
    'llip': [(-12, 35.5), (-7, 35.5), (-7, 38.5), (-10, 39)],
    'mline': [(-13, 34.6), (-7, 34.8)],
    'jaw': [(-8, 44), (3, 42), (6, 53), (-4, 55)],
    'mouth_y': 34,
})

KINDS = {'woman': WOMAN, 'child': CHILD, 'old': OLD}


def head(c, kind, ox, oy, s, flip, skin, lips=('#9a5c62', '#b67474'), eye=0.0, look=0.0, mouth=0.0, ang=0.0,
         rim_col=None, rim_dir=None, light=None, neck=True, nose_light=True, key=0.0):
    """A face in profile, low-key: mostly in shadow, shaped by the light along its edge (chiaroscuro).
    skin: 6 tones, darkest first. eye: 0 closed .. 1 open; mouth: 0 shut .. 1 open; key raises the lit share."""
    P = KINDS[kind]
    t = lambda k: T(P[k], ox, oy, s, flip, ang)
    tp = lambda pts: T(pts, ox, oy, s, flip, ang)
    d = 1 if flip else -1
    L = light or (0.8 * d, -0.5, 0.5)
    ln = math.hypot(L[0], L[1]) or 1.0
    rd = rim_dir or (L[0] / ln, L[1] / ln)
    if neck:
        nm = c.mask(t('neck'))
        c.shade(nm, skin[0:3], light=L, pillow=8 * s, noise=0.05, seed=8, bias=-0.1 + key)
        c.poly(t('underjaw'), skin[0], clip=nm, rough=0.8 * s, seed=6)
        c.rim(nm, skin[3], rd[0], rd[1], 1.0 * s, alpha=0.9)
    fpts = t('face')
    mo = mouth * 3.5
    if mouth > 0:
        fpts = tp([(x, y + mo if y > P['mouth_y'] and x < 20 else y) for x, y in P['face']])
    fm = c.mask(fpts)
    c.shade(fm, skin[0:5], light=L, pillow=11 * s, noise=0.015, seed=9, bias=-0.12 + key)
    em = c.mask(t('ear'))
    c.fill(em, skin[1])
    c.poly(tp([(p[0] + 2, p[1] + 1) for p in P['ear'][1:5]]), skin[0], clip=em)
    c.rim(em, skin[3], rd[0], rd[1], 0.7 * s, alpha=0.8)
    c.poly(t('socket'), skin[1], clip=fm, rough=0.4 * s, seed=13)
    if eye > 0.05:
        e = P['eye']
        cy = sum(p[1] for p in e) / len(e)
        e2 = [(x, cy + (y - cy) * eye) for x, y in e]
        c.poly(tp(e2), skin[4], rough=0, seed=14)
        ir = [(x - look * 2, cy + (y - cy) * min(1, eye * 1.2)) for x, y in P['iris']]
        c.poly(tp(ir), '#160e12', clip=c.mask(tp(e2)))
        c.stroke(tp([(x, y - 3.5 * eye + 2) for x, y in P['lash']]), 1.1 * s, skin[0])
    else:
        c.poly(t('lid'), skin[2], rough=0.3, seed=14)
        c.stroke(t('lash'), 1.1 * s, skin[0])
    c.stroke(t('brow'), 1.4 * s, skin[0], w1=0.8 * s)
    c.poly(t('cheek'), skin[3], clip=fm, rough=0.8 * s, seed=15)
    if nose_light:
        c.poly(t('nose'), skin[4], clip=fm, rough=0.2 * s, seed=16)
    c.poly(t('nostril'), skin[0], rough=0.2, seed=17)
    c.poly(t('ulip'), lips[0], rough=0.2, seed=18)
    if mouth > 0.1:
        ul, ll = P['ulip'], P['llip']
        inner = [(ul[3][0] + 1, ul[3][1]), (ul[2][0] - 0.5, ul[2][1]), (ll[1][0] - 0.5, ll[1][1] + mo), (ll[0][0] + 1, ll[0][1] + mo)]
        c.poly(tp(inner), '#1a0c10', smooth=False)
    c.poly(tp([(x, y + mo) for x, y in P['llip']]), lips[1], rough=0.2, seed=19)
    if mouth <= 0.1:
        c.stroke(t('mline'), 0.9 * s, skin[0])
    c.rim(fm, skin[4], rd[0], rd[1], 1.6 * s, alpha=0.95)
    c.rim(fm, rim_col or skin[5], rd[0], rd[1], 0.7 * s, alpha=1.0)
    return fm


def tear(c, ox, oy, s, flip, length=1.0, ang=0.0, col='#dfe8ff'):
    pts = T([(0, 5), (2, 16), (4, 28), (4, 38)], ox, oy, s, flip, ang)
    n = max(2, int(len(pts) * length + 0.5))
    pts = pts[:n] if length < 1 else pts
    c.stroke(pts, 1.3 * s, col, w1=0.8 * s)
    c.stroke(pts[:2], 0.6 * s, '#ffffff')


def flame(c, x, y, h, t, col=('#ffc95e', '#fff4cc'), lean=0.0, seed=0):
    """A small candle flame, drawn in four alternating shapes (hand-drawn flicker on 8s)."""
    k = (int(t * 8) + seed) % 4
    hh = h * [1.0, 1.12, 0.92, 1.06][k]
    ln = lean + [0, 0.8, -0.5, 0.4][k] * h / 10
    c.poly([(x, y - hh), (x + h * 0.24 + ln, y - hh * 0.42), (x + h * 0.12, y), (x - h * 0.12, y), (x - h * 0.24 + ln, y - hh * 0.42)], col[0])
    c.poly([(x + ln * 0.3, y - hh * 0.62), (x + h * 0.1, y - hh * 0.25), (x, y - h * 0.05), (x - h * 0.1, y - hh * 0.25)], col[1])


def rain(c, t, region, col='#5a6f9a', n=40, seed=1, slant=-3.0, length=9.0, fps=12, alpha=0.8, clip=None):
    """Rain streaks, drawn as a looping set of drawings (6 drawings at 12 a second)."""
    x0, y0, x1, y1 = region
    k = int(t * fps) % 6
    rs = np.random.RandomState(seed)
    for i in range(n):
        x = x0 + rs.rand() * (x1 - x0 + 30)
        y = y0 + ((rs.rand() * (y1 - y0) + k * (y1 - y0) / 6.0) % (y1 - y0))
        c.stroke([(x, y), (x + slant, y + length)], 0.7, col, clip=clip, alpha=alpha)


def hand(c, wx, wy, ang, s, skin, curl=0.0, spread=0.0, fingers=(12, 14, 13, 10), thumb=True, flip=False, w=3.3, nails=False, hl=None):
    """A hand seen from the back: wrist at (wx, wy), fingers pointing along `ang`. curl bends the
    fingers (0 straight .. 1 closed); `flip` mirrors it (left/right hand)."""
    d = -1 if flip else 1
    def P(pts):
        return T([(x, y * d) for x, y in pts], wx, wy, s, False, ang)
    palm = P([(0, -6), (8, -8), (17, -7.5), (19, -2), (18.5, 5), (12, 7.5), (0, 6)])
    pm = c.mask(palm)
    HL = hl or (-0.5, -0.8, 0.5)
    c.shade(pm, skin[0:4], light=HL, pillow=5 * s, noise=0.05, seed=31)
    out = pm
    ys = [-5.5, -1.8, 1.8, 5.2]
    for i, (y0, ln) in enumerate(zip(ys, fingers)):
        a = (spread * (i - 1.5) * 0.12)
        pts = [(17.5, y0)]
        x, y = 17.5, y0
        seg = ln / 3.0
        cu = curl[i] if isinstance(curl, (list, tuple)) else curl
        for j in range(3):
            a += cu * (0.55 + 0.15 * j)
            x += math.cos(a) * seg
            y += math.sin(a) * seg * 0.6 + spread * (i - 1.5) * 0.6
            pts.append((x, y))
        fp = P(pts)
        fmk = c.stroke_mask(fp, w * s, w * 0.8 * s, smooth=True)
        c.shade(fmk, skin[0:4], light=HL, pillow=2 * s, noise=0.04, seed=32 + i)
        c.outline(fmk, skin[0], 0.4, alpha=0.9)
        out = np.maximum(out, fmk)
        if nails:
            c.stroke(fp[-2:], w * 0.45 * s, skin[5])
    if thumb:
        c0 = curl[0] if isinstance(curl, (list, tuple)) else curl
        tp = P([(6, 6.5), (11, 10), (16, 11.5 - c0 * 3)])
        tm = c.stroke_mask(tp, w * 1.1 * s, w * 0.85 * s)
        c.shade(tm, skin[0:4], light=HL, pillow=2 * s, noise=0.04, seed=37)
        c.outline(tm, skin[0], 0.4, alpha=0.9)
        out = np.maximum(out, tm)
    ln = math.hypot(HL[0], HL[1]) or 1
    c.rim(out, skin[4], HL[0] / ln, HL[1] / ln, 0.9 * s, alpha=0.95)
    return out


def ramp_mix(a, b, k):
    return ['#%02x%02x%02x' % tuple(int(round(255 * v)) for v in mix(x, y, k)) for x, y in zip(a, b)]


SKIN_WARM = ['#1c1016', '#3a2026', '#663a36', '#9a5c48', '#c88a66', '#e6b486']
SKIN_COLD = ['#141018', '#2c2230', '#4c3c48', '#76606a', '#a48a8c', '#cdb6b0']
HAIR_EDA = ['#140c10', '#2c1914', '#4e2d1c', '#764628', '#a06a3a']
HAIR_DARK = ['#07060a', '#121018', '#1e1a28', '#2e2a3e']
DRESS_EDA = ['#2a2230', '#544654', '#8e7c72', '#c8b290', '#ecd8b0']


def eda_hair_back(c, ox, oy, s, flip, ramp=HAIR_EDA, light=None, ang=0.0):
    """The long hair falling behind her shoulders (drawn before the head)."""
    d = 1 if flip else -1
    L = light or (0.8 * d, -0.4, 0.5)
    m = c.form(T([(30, 0), (58, -6), (64, 20), (68, 60), (72, 110), (76, 156), (40, 160), (36, 110), (34, 60), (30, 30)], ox, oy, s, flip, ang),
               ramp[:4], rough=1.0 * s, seed=101, light=L, pillow=8 * s, streak=1.4, cell=3, bias=-0.15)
    for k in range(6):
        c.stroke(T([(36 + k * 6, 0), (40 + k * 6, 60), (42 + k * 6, 156)], ox, oy, s, flip, ang), 0.8 * s, ramp[0], clip=m, alpha=0.7)
    return m


def eda_hair_front(c, ox, oy, s, flip, ramp=HAIR_EDA, light=None, ang=0.0):
    """Her hair over the head: fringe, crown, the lock over the ear (drawn after the head)."""
    d = 1 if flip else -1
    L = light or (0.8 * d, -0.4, 0.5)
    pts = [(-2, -38), (-10, -32), (-14, -22), (-7, -25), (-1, -20), (5, -27), (10, -21), (14, -26), (18, -14), (20, 4), (16, 30), (14, 52),
           (24, 60), (34, 40), (40, 10), (56, -4), (62, -22), (52, -46), (30, -58), (10, -52)]
    m = c.form(T(pts, ox, oy, s, flip, ang), ramp, rough=0.7 * s, seed=102, light=L, pillow=7 * s, streak=1.4, cell=2, bias=-0.05)
    for k in range(6):
        c.stroke(T([(2 + k * 8, -50 + k * 2), (8 + k * 7, -30), (12 + k * 6, -6 + k * 4), (16 + k * 5, 30)], ox, oy, s, flip, ang), 0.8 * s,
                 ramp[1 if k % 2 else 0], clip=m, alpha=0.75)
    ln = math.hypot(L[0], L[1]) or 1
    c.rim(m, ramp[4], L[0] / ln, L[1] / ln, 0.9 * s)
    return m


def ilyan_hair(c, ox, oy, s, flip, ramp=HAIR_DARK, light=None, ang=0.0):
    d = 1 if flip else -1
    L = light or (0.8 * d, -0.4, 0.5)
    m = c.form(T([(-6, -36), (-14, -26), (-6, -28), (0, -22), (6, -29), (12, -22), (16, -28), (18, -12), (22, -6), (32, -10), (40, -2), (46, 12), (54, 8),
                  (58, -12), (56, -34), (42, -52), (20, -58), (4, -50)], ox, oy, s, flip, ang), ramp, rough=1.0 * s, seed=103, light=L, pillow=6 * s,
               streak=1.2, cell=2, bias=-0.05)
    for k in range(5):
        c.stroke(T([(-4 + k * 10, -50), (2 + k * 9, -34), (k * 8, -20 + k * 2)], ox, oy, s, flip, ang), 0.8 * s, ramp[0], clip=m, alpha=0.7)
    ln = math.hypot(L[0], L[1]) or 1
    c.rim(m, ramp[3], L[0] / ln, L[1] / ln, 0.9 * s)
    return m


PORCELAIN = ['#1e1e28', '#44465a', '#787b8e', '#aeb0be', '#dcdde4', '#ffffff']
CLOAK_NAVY = ['#06070c', '#0e1220', '#182036', '#26304e', '#3a4670']
TEAR_BLUE = '#3f74e0'


def masked_head(c, ox, oy, s, flip, light, ang=0.0, hood=True, key=0.0, rim_col=None):
    """Ilyan, grown, in the white mask his mother painted the blue tear on."""
    fm = head(c, 'woman', ox, oy, s, flip, PORCELAIN, lips=(PORCELAIN[2], PORCELAIN[2]), eye=0.0, light=light, ang=ang, key=0.2 + key,
              rim_col=rim_col, neck=False)
    c.poly(T([(-8, -3), (0, -6), (8, -2), (1, 3), (-6, 2)], ox, oy, s, flip, ang), '#07070b')
    c.stroke(T([(0, 5), (1, 14), (2, 24), (3, 30)], ox, oy, s, flip, ang), 1.8 * s, TEAR_BLUE, w1=1.0 * s)
    c.stroke(T([(-14, 31.5), (-8, 31.8)], ox, oy, s, flip, ang), 0.8 * s, PORCELAIN[1])
    # the dark hair and the hood
    ilyan_hair(c, ox, oy, s, flip, light=light, ang=ang)
    if hood:
        L = light
        hm = c.form(T([(10, -58), (40, -64), (70, -44), (80, 0), (84, 60), (90, 140), (30, 140), (34, 60), (40, 30), (56, 4), (60, -24), (44, -48), (20, -56)],
                      ox, oy, s, flip, ang), CLOAK_NAVY, rough=1.0 * s, seed=301, light=L, pillow=12 * s, streak=1.0, bias=-0.1)
        ln = math.hypot(L[0], L[1]) or 1
        c.rim(hm, CLOAK_NAVY[4], L[0] / ln, L[1] / ln, 1.0 * s)
    return fm


def mask_front(c, x, y, s, light=(-0.6, -0.6, 0.5), tilt=0.0):
    """The mask lying face-up, seen from above and a little to the side."""
    pts = [(x + px * s, y + py * s) for px, py in [(-14, -4), (-12, -14), (-4, -20), (6, -20), (13, -13), (15, -2), (12, 10), (5, 18), (-4, 19), (-11, 11)]]
    pts = rot(pts, tilt, x, y)
    m = c.mask(pts)
    c.shade(m, PORCELAIN[1:], light=light, pillow=6 * s, noise=0.02, seed=311)
    P = lambda q: rot([(x + px * s, y + py * s) for px, py in q], tilt, x, y)
    c.poly(P([(-9, -6), (-4, -8), (-1, -5), (-4, -3), (-8, -3)]), '#07070b')
    c.poly(P([(3, -5), (6, -8), (11, -6), (8, -3), (4, -3)]), '#07070b')
    c.stroke(P([(-5, -2), (-5.5, 5), (-6, 12)]), 1.6 * s, TEAR_BLUE, w1=0.9 * s)
    c.stroke(P([(-1, 0), (0.5, 4), (0, 7)]), 0.7 * s, PORCELAIN[2])
    c.stroke(P([(-3, 11), (3, 11)]), 0.7 * s, PORCELAIN[2])
    c.outline(m, '#0a0a10', 0.4)
    return m


def gloved_hand(c, wx, wy, ang, s, curl=0.3, flip=False, light=(-0.6, -0.6, 0.5)):
    G = ['#08070a', '#161216', '#262024', '#3a3034', '#5a4a48', '#7a6660']
    return hand(c, wx, wy, ang, s, G, curl=curl, fingers=(12, 13, 12, 10), flip=flip, w=3.8, hl=light)


def kneeling(c, x, y, s, flip=False, bow=1.0, ramp=('#050508', '#0c0c14', '#161826', '#22263a'), light=(0.3, -1, 0.4), rim='#5a6a90', seed=0, stand=0.0):
    """A hooded mourner kneeling (stand=1: standing), seen from the side."""
    d = -1 if flip else 1
    hgt = 1 + stand * 0.7
    body = [(-14, 0), (-16, -16 * hgt), (-12, -34 * hgt), (-2, -42 * hgt), (8, -38 * hgt), (14, -22 * hgt), (18, -6), (22, 0)]
    pts = [(x + px * s * d, y + py * s) for px, py in body]
    m = c.mask(pts, rough=0.8 * s, seed=320 + seed)
    hx, hy = x + (6 + bow * 6) * s * d, y - (44 * hgt - bow * 6 + (1 - bow) * 2) * s
    hd = [(hx + px * s * d, hy + py * s) for px, py in [(-8, -2), (-5, -10), (3, -11), (9, -4), (8, 5), (0, 8), (-7, 6)]]
    m = np.maximum(m, c.mask(hd, rough=0.5 * s, seed=330 + seed))
    c.shade(m, list(ramp), light=light, pillow=5 * s, noise=0.05, seed=340 + seed)
    ln = math.hypot(light[0], light[1]) or 1
    c.rim(m, rim, light[0] / ln, light[1] / ln, 0.9 * s)
    return m
