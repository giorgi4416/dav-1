"""THE LAST HYMN 4.0 — presentation art: cathedral main menu, the giant Mourning Bell, the pilgrim's arm,
the opening film (ruined hall, receding arches, close-ups, memory fragments), the Vigil shrine,
combat VFX, light rays and the title lettering (English + Georgian)."""
import math, random
from PIL import Image, ImageDraw, ImageFont
from pix import *

H = hexc
STONE = [H('0b0a0f'), H('15131b'), H('201d28'), H('2d2936'), H('3d3848'), H('544d5f'), H('6f6779')]
GOLD = [H('3a2614'), H('6f4a22'), H('a8773a'), H('dcb46a'), H('fff0c0')]
BRONZE = [H('1c120a'), H('34220f'), H('523717'), H('7a5426'), H('a8773a'), H('d7a95a'), H('f3d58e')]
GLASS = [H('6d1a22'), H('a8323a'), H('2f4a7a'), H('4f7ab0'), H('b38f3f'), H('ecd07a'), H('3e7a5a'), H('7a4f9a')]
RND = random.Random(40)

def grad_v(c, x0, y0, w, h, top, bot, dither=True):
    for y in range(h):
        t = y / max(1, h - 1)
        for x in range(w):
            tt = t + ((0.035 if dither_ok(x0 + x, y0 + y, 0.5) else -0.035) if dither else 0)
            c.px(x0 + x, y0 + y, lerp_c(top, bot, max(0.0, min(1.0, tt))))

def shade_rect(c, x, y, w, h, base, light_left=True):
    """Pillar with a lit edge and a shadowed edge (gives depth)."""
    c.rect(x, y, w, h, base)
    edge = shade_ramp(base, 1.35); dark = shade_ramp(base, 0.65)
    if light_left:
        c.rect(x, y, max(1, w // 6), h, edge); c.rect(x + w - max(1, w // 5), y, max(1, w // 5), h, dark)
    else:
        c.rect(x + w - max(1, w // 6), y, max(1, w // 6), h, edge); c.rect(x, y, max(1, w // 5), h, dark)

def gothic_arch(c, cx, base, w, h, col, thick=6):
    """Pointed arch outline (two arcs meeting at a point)."""
    r = w
    for t in range(thick):
        for i in range(200):
            a = math.pi * i / 400.0
            # left arc centered at right foot, right arc centered at left foot
            xl = cx + w / 2 - (r - t) * math.cos(a) ; yl = base - h + (h) - (r - t) * math.sin(a) * (h / r)
            xr = cx - w / 2 + (r - t) * math.cos(a) ; yr = yl
            if xl <= cx + 0.5: c.px(xl, yl, col)
            if xr >= cx - 0.5: c.px(xr, yr, col)

def stained_window(c, cx, cy, rw, rh, t=0.0, glow=1.0):
    """Tall pointed stained-glass window with lead lines and a rose at the top."""
    rnd = random.Random(7)
    for y in range(-rh, rh):
        for x in range(-rw, rw):
            # pointed top: inside if below the two arcs
            yy = y + rh
            inside = abs(x) < rw - 1
            if y < -rh + rw * 1.6:
                d = math.hypot(abs(x) + rw * 0.55, (y + rh - rw * 1.6))
                inside = inside and d < rw * 1.55
            if not inside: continue
            cell = ((x + 40) // 8) * 7 + ((y + 80) // 11) * 13
            col = GLASS[(cell + rnd.randint(0, 0)) % len(GLASS)]
            k = (0.55 + 0.45 * math.sin(cell * 0.7 + t)) * glow
            col = tuple(int(v * k) for v in col[:3]) + (255,)
            if (x + 40) % 8 == 0 or (y + 80) % 11 == 0:
                col = STONE[1]
            c.px(cx + x, cy + y, col)
    # mullions and frame
    c.rect(cx - 1, cy - rh + 4, 2, rh * 2 - 4, STONE[1])
    c.rect(cx - rw, cy + rh // 4, rw * 2, 2, STONE[1])
    # rose
    rr = int(rw * 0.55)
    ry = cy - rh + int(rw * 1.3)
    for a in range(0, 360, 30):
        c.line(cx, ry, cx + math.cos(math.radians(a)) * rr, ry + math.sin(math.radians(a)) * rr, STONE[1])
    c.circle_outline(cx, ry, rr, STONE[1])

# =====================================================================  MENU: the cathedral of the Bell
MW, MH = 640, 280

def menu_far():
    c = Canvas(MW, MH)
    grad_v(c, 0, 0, MW, MH, H('07060b'), H('1b1722'))
    # vault ribs radiating from the top centre
    for k in range(-6, 7):
        c.line(MW // 2, -40, MW // 2 + k * 70, MH, (24, 21, 30, 255), 3)
    # the great window behind the bell
    stained_window(c, MW // 2, 128, 46, 104, 0.0, 0.85)
    for x0, s in ((140, 0.6), (500, 0.6)):
        stained_window(c, x0, 140, 20, 60, 1.3, s)
    # distant columns
    for x in (40, 96, 544, 600):
        shade_rect(c, x - 9, 30, 18, MH - 30, H('17141d'), x < MW // 2)
        c.rect(x - 13, 30, 26, 6, H('1f1b26'))
    c.rect(0, MH - 34, MW, 34, H('100e14'))
    return c

def menu_mid():
    c = Canvas(MW, MH)
    # two huge pillars framing the bell, with capitals and cracks
    for x, left in ((168, True), (472, False)):
        shade_rect(c, x - 22, 0, 44, MH, STONE[3], left)
        for y in range(10, MH, 22):
            c.rect(x - 22, y, 44, 1, STONE[2])
        for y in (60, 150):
            c.rect(x - 28, y, 56, 8, STONE[4]); c.rect(x - 28, y + 7, 56, 2, STONE[1])
        cr = RND.randint(40, 200)
        c.line(x - 10, cr, x + 2, cr + 18, STONE[1]); c.line(x + 2, cr + 18, x - 4, cr + 34, STONE[1])
    # broken arch spans between pillars (only fragments remain)
    for i in range(40):
        a = math.pi * (0.08 + i / 40 * 0.32)
        x = MW // 2 - math.cos(a) * 150; y = 64 - math.sin(a) * 48
        c.rect(x - 4, y, 9, 9, STONE[3]); c.px(x - 4, y, STONE[5])
    for i in range(14):
        a = math.pi * (0.62 + i / 40 * 0.32)
        x = MW // 2 - math.cos(a) * 150; y = 64 - math.sin(a) * 48
        c.rect(x - 4, y, 9, 9, STONE[3])
    # torn banners on the pillars
    for x in (168, 472):
        for y in range(70, 140):
            sway = int(math.sin(y * 0.15) * 1.5)
            w = 16 - (y > 128) * ((y * 7) % 6)
            c.rect(x - 8 + sway, y, w, 1, H('5a141c') if y % 9 else H('8a2a30'))
        c.rect(x - 4, 92, 8, 1, GOLD[3]); c.rect(x - 1, 86, 2, 14, GOLD[3])
    # floor: cracked flagstones with perspective lines
    for y in range(MH - 44, MH):
        for x in range(MW):
            c.px(x, y, STONE[2] if (y - MH) % 6 else STONE[1])
    for k in range(-10, 11):
        c.line(MW // 2 + k * 8, MH - 44, MW // 2 + k * 60, MH, STONE[1])
    # rubble piles and a fallen statue
    for cx in (90, 250, 410, 560):
        for i in range(10):
            x = cx + RND.randint(-24, 24); y = MH - 44 + RND.randint(-6, 4)
            c.rect(x, y, RND.randint(4, 9), RND.randint(3, 6), STONE[RND.randint(2, 4)])
    c.poly([(268, MH - 46), (300, MH - 60), (318, MH - 54), (286, MH - 40)], STONE[4])
    c.ellipse(320, MH - 58, 7, 6, STONE[5])
    return c

def menu_near():
    c = Canvas(MW, MH)
    # foreground pillar silhouettes at the frame edges + a candle stand
    c.poly([(0, 0), (64, 0), (52, MH), (0, MH)], H('050408'))
    c.poly([(MW, 0), (MW - 58, 0), (MW - 46, MH), (MW, MH)], H('050408'))
    c.rect(52, 0, 2, MH, H('16131c'))
    for x in (78, 560):
        c.rect(x, MH - 70, 3, 70, H('120f15'))
        c.line(x - 10, MH - 70, x + 12, MH - 70, H('120f15'), 2)
    for y in range(MH - 18, MH):
        for x in range(MW):
            if dither_ok(x, y, (y - (MH - 18)) / 18): c.px(x, y, H('050408'))
    return c

def bell_big(swing=0.0, glow=0.0):
    """The Mourning Bell — 176 x 196 frame, pivot at the top centre (yoke)."""
    W, Hh = 176, 196
    c = Canvas(W, Hh)
    cx = W // 2
    # yoke / headstock (wood with iron straps)
    c.rect(cx - 46, 0, 92, 14, H('2a1d14')); c.rect(cx - 46, 0, 92, 2, H('4a3524')); c.rect(cx - 46, 12, 92, 2, H('170f0a'))
    for x in (cx - 38, cx - 12, cx + 12, cx + 36):
        c.rect(x, 0, 4, 14, H('3a3a44')); c.px(x + 1, 6, H('8a8a96'))
    # crown (canons)
    for dx in (-14, 0, 14):
        c.ellipse(cx + dx, 18, 5, 5, BRONZE[2]); c.ellipse(cx + dx, 18, 2, 2, BRONZE[0])
    # body
    body = [(cx - 72, 184), (cx - 64, 120), (cx - 54, 62), (cx - 40, 34), (cx - 18, 24), (cx + 18, 24), (cx + 40, 34),
            (cx + 54, 62), (cx + 64, 120), (cx + 72, 184), (cx + 80, 190), (cx - 80, 190)]
    c.poly(body, BRONZE[3])
    # form shading: lit band on the left, deep shadow on the right
    c.poly([(cx - 62, 182), (cx - 55, 120), (cx - 46, 64), (cx - 33, 38), (cx - 14, 28), (cx - 4, 28), (cx - 10, 182)], BRONZE[4])
    c.poly([(cx - 50, 180), (cx - 45, 122), (cx - 38, 70), (cx - 28, 44), (cx - 18, 34), (cx - 20, 180)], BRONZE[5])
    c.poly([(cx - 38, 176), (cx - 34, 124), (cx - 30, 80), (cx - 26, 56), (cx - 28, 176)], BRONZE[6])
    c.poly([(cx + 30, 40), (cx + 52, 66), (cx + 62, 124), (cx + 70, 182), (cx + 46, 182), (cx + 40, 120), (cx + 34, 66)], BRONZE[2])
    c.poly([(cx + 50, 70), (cx + 60, 126), (cx + 68, 182), (cx + 58, 182), (cx + 52, 128)], BRONZE[1])
    # mouldings
    for y, hl in ((52, BRONZE[6]), (56, BRONZE[1]), (150, BRONZE[6]), (154, BRONZE[1]), (172, BRONZE[5]), (176, BRONZE[1])):
        x0 = cx - 70 + (184 - y) * 0.11 if y > 100 else cx - 48 - (y - 34) * 0.4
        c.line(cx - (cx - x0), y, cx + (cx - x0), y, hl)
    # engraved band: faceless mourners holding candles (original motif)
    for i in range(11):
        x = cx - 60 + i * 12
        if abs(x - cx) > 62: continue
        c.ellipse(x, 104, 3, 3, BRONZE[1]); c.rect(x - 3, 108, 7, 14, BRONZE[1])
        c.px(x + 4, 104, BRONZE[6]); c.line(x + 4, 105, x + 4, 110, BRONZE[1])
    c.line(cx - 64, 98, cx + 64, 98, BRONZE[1]); c.line(cx - 66, 126, cx + 66, 126, BRONZE[1])
    # inscription band (invented glyphs)
    for i in range(18):
        x = cx - 54 + i * 6
        g = RND.randint(0, 3)
        if g == 0: c.line(x, 160, x + 3, 165, BRONZE[1])
        elif g == 1: c.rect(x, 160, 3, 1, BRONZE[1]); c.rect(x + 1, 161, 1, 4, BRONZE[1])
        elif g == 2: c.circle_outline(x + 1, 162, 2, BRONZE[1])
        else: c.line(x, 165, x + 2, 159, BRONZE[1]); c.line(x + 2, 159, x + 4, 165, BRONZE[1])
    # the crack
    pts = [(cx + 12, 28), (cx + 8, 48), (cx + 16, 66), (cx + 10, 90), (cx + 14, 104)]
    for i in range(len(pts) - 1): c.line(*pts[i], *pts[i + 1], BRONZE[0])
    # lip / mouth with darkness inside and the clapper
    c.ellipse(cx, 188, 80, 6, BRONZE[2]); c.ellipse(cx, 189, 74, 4, BRONZE[0])
    c.line(cx, 150, cx + int(swing * 40), 188, H('2a2a30'), 3); c.ellipse(cx + int(swing * 40), 188, 6, 5, H('3a3a44'))
    o = Canvas(W, Hh); o.paste(outline(c.img), 0, 0)
    if glow > 0:
        for y in range(24, 190):
            for x in range(cx - 80, cx + 80):
                p = o.get(x, y)
                if p[3] and p != OUTLINE and dither_ok(x, y, glow * 0.35) and x < cx + 10:
                    o.px(x, y, GOLD[4])
    return o

def arm_frames():
    """The pilgrim's right arm rising from the lower foreground: ragged indigo sleeve, bandaged hand.
    176 x 140, origin bottom-centre. 0 reaching (open), 1 closing, 2 gripping, 3 pulling (lower)."""
    out = []
    SLV = [H('0e131e'), H('172033'), H('25344d'), H('3a5170')]
    SK = [H('6e4a3e'), H('a3735d'), H('c99a80')]
    BAND = [H('8a7f6a'), H('bfb293'), H('ebe2c8')]
    for f in range(4):
        c = Canvas(176, 140)
        lift = [0, 0, 0, 22][f]
        hx, hy = 112, 34 + lift          # wrist
        # sleeve: a long tapering shape from the bottom-left to the wrist, with folds
        sleeve = [(20, 140), (70, 140), (hx + 10, hy + 18), (hx - 4, hy + 4), (hx - 18, hy + 10)]
        c.poly(sleeve, SLV[1])
        c.poly([(34, 140), (58, 140), (hx + 2, hy + 18), (hx - 10, hy + 12)], SLV[2])
        c.line(44, 140, hx - 6, hy + 16, SLV[3])
        for k in range(4):          # folds
            t = 0.25 + k * 0.18
            x = 40 + (hx - 40) * t; y = 140 - (140 - hy) * t
            c.line(x - 10, y + 6, x + 8, y - 4, SLV[0], 2)
        # ragged cuff
        for k in range(6):
            c.poly([(hx - 18 + k * 5, hy + 10 - k), (hx - 14 + k * 5, hy + 18 - k), (hx - 11 + k * 5, hy + 9 - k)], SLV[1])
        # hand: palm + fingers; bandage wraps across the knuckles
        if f == 0:      # open, reaching up
            c.ellipse(hx + 4, hy - 4, 9, 8, SK[1])
            for i, (dx, L) in enumerate(((-6, 14), (-1, 17), (4, 17), (9, 14))):
                c.line(hx + dx + 2, hy - 8, hx + dx + 4, hy - 8 - L, SK[1], 3); c.px(hx + dx + 4, hy - 8 - L, SK[2])
            c.line(hx - 6, hy, hx - 14, hy - 8, SK[1], 3)        # thumb
        elif f == 1:    # closing
            c.ellipse(hx + 4, hy - 4, 9, 8, SK[1])
            for i, dx in enumerate((-6, -1, 4, 9)):
                c.line(hx + dx + 2, hy - 8, hx + dx + 6, hy - 20, SK[1], 3); c.line(hx + dx + 6, hy - 20, hx + dx + 2, hy - 24, SK[0], 2)
            c.line(hx - 6, hy, hx - 10, hy - 12, SK[1], 3)
        else:           # gripping the rope (fist)
            c.ellipse(hx + 4, hy - 8, 11, 9, SK[1]); c.ellipse(hx + 2, hy - 10, 8, 6, SK[2])
            for i in range(4): c.line(hx - 4 + i * 4, hy - 16, hx - 4 + i * 4, hy - 4, SK[0])
            c.line(hx - 8, hy - 6, hx - 2, hy - 14, SK[1], 3)
        # bandage
        c.line(hx - 6, hy - 2, hx + 14, hy - 10, BAND[1], 2); c.line(hx - 4, hy + 2, hx + 14, hy - 4, BAND[0])
        c.px(hx + 10, hy - 9, BAND[2])
        o = Canvas(176, 140); o.paste(outline(c.img), 0, 0)
        out.append(o)
    return out

# =====================================================================  OPENING FILM
def hall_far():
    c = Canvas(MW, MH)
    grad_v(c, 0, 0, MW, MH, H('05070c'), H('141820'))
    # a collapsed vault: a ragged hole of cold moon-sky
    hole = Canvas(MW, MH)
    pts = [(250, 0), (390, 0), (420, 30), (396, 60), (360, 74), (300, 70), (262, 52), (240, 22)]
    hole.poly(pts, (0, 0, 0, 255))
    for y in range(0, 80):
        for x in range(230, 430):
            if hole.get(x, y)[3]:
                c.px(x, y, lerp_c(H('2a3346'), H('5a6680'), y / 80))
    for _ in range(40): c.px(RND.randint(250, 410), RND.randint(2, 60), (210, 220, 235, 255))
    # receding colonnade
    for i, x in enumerate(range(20, MW, 52)):
        h = 200 - abs(x - MW // 2) * 0.1
        shade_rect(c, x, int(MH - h), 14, int(h), H('12141b'), x < MW // 2)
    c.rect(0, MH - 40, MW, 40, H('0c0d12'))
    return c

def hall_mid():
    c = Canvas(MW, MH)
    # broken arches and a headless saint
    for x in (100, 540):
        shade_rect(c, x - 18, 30, 36, MH - 30, STONE[2], x < MW // 2)
    for i in range(30):
        a = math.pi * i / 30
        x = 320 - math.cos(a) * 220; y = 60 - math.sin(a) * 40
        if 0.2 < i / 30 < 0.75 and i % 7 == 3: continue  # gaps
        c.rect(x - 5, y, 10, 10, STONE[3])
    # statue
    c.rect(452, MH - 110, 30, 70, STONE[3]); c.poly([(446, MH - 40), (488, MH - 40), (492, MH - 30), (442, MH - 30)], STONE[4])
    c.line(452, MH - 96, 438, MH - 112, STONE[3], 4); c.rect(458, MH - 116, 18, 6, STONE[2])
    # debris and an overturned candelabrum
    for i in range(40):
        x = RND.randint(40, 600); y = MH - 40 + RND.randint(-4, 8)
        c.rect(x, y, RND.randint(3, 10), RND.randint(2, 5), STONE[RND.randint(1, 4)])
    c.line(180, MH - 34, 236, MH - 44, GOLD[1], 2); c.line(236, MH - 44, 242, MH - 52, GOLD[1])
    for y in range(MH - 40, MH):
        for x in range(MW):
            if (x * 7 + y * 3) % 23 == 0: c.px(x, y, STONE[1])
    return c

def hall_near():
    c = Canvas(MW, MH)
    c.poly([(0, MH), (0, 120), (30, 110), (56, 160), (90, MH)], H('050508'))
    c.poly([(MW, MH), (MW, 90), (MW - 40, 96), (MW - 70, 170), (MW - 110, MH)], H('050508'))
    for x in range(0, MW, 3):
        y = MH - 6 - int(abs(math.sin(x * 0.05)) * 6)
        c.rect(x, y, 3, MH - y, H('050508'))
    return c

def arch_frame():
    """A gothic arch silhouette for the receding-nave shot (scaled by depth in code)."""
    c = Canvas(256, 256)
    col = (14, 12, 18, 255)
    c.rect(0, 0, 40, 256, col); c.rect(216, 0, 40, 256, col)
    for y in range(0, 130):
        t = y / 130
        half = int(88 * math.sqrt(max(0.0, 1 - (1 - t) ** 2)))
        c.rect(0, y, 128 - half, 1, col); c.rect(128 + half, y, 128 - half, 1, col)
    c.rect(40, 0, 2, 256, (40, 36, 48, 255)); c.rect(214, 0, 2, 256, (30, 26, 36, 255))
    return c

def ilyan_back():
    """Ilyan seen from behind, walking away toward the light (rim-lit). 48x64, 4 frames."""
    frames = []
    for f in range(4):
        c = Canvas(48, 64)
        sw = math.sin(f / 4 * math.tau)
        cl = [H('0e131e'), H('172033'), H('25344d')]
        c.poly([(24, 14), (34, 20), (38 + sw * 2, 56), (24, 60), (10 - sw * 2, 56), (14, 20)], cl[1])
        c.poly([(24, 16), (30, 22), (31, 54), (24, 56)], cl[2])
        for i in range(6): c.px(11 + i * 5, 56 + (i + f) % 2, cl[0])
        c.ellipse(24, 11, 6, 7, H('15111b')); c.rect(19, 4, 10, 4, H('2c2335'))
        # scarf trailing, sword on the back
        for k in range(6): c.px(18 - k, 20 + k * 2 + int(sw), H('bfb293') if k % 2 else H('ebe2c8'))
        c.line(30, 18, 16, 50, H('a9b9c4')); c.px(30, 18, H('b38f3f'))
        leg = int(sw * 3)
        c.rect(19 + leg, 56, 4, 7, H('22180f')); c.rect(26 - leg, 56, 4, 7, H('22180f'))
        o = Canvas(48, 64); o.paste(outline(c.img), 0, 0)
        # rim light from the distant opening
        for y in range(64):
            for x in range(47, 0, -1):
                if o.get(x, y)[3] and o.get(x, y) != (0, 0, 0, 0):
                    if o.get(x - 1, y)[3]:
                        o.px(x - 1, y, (236, 220, 180, 255))
                    break
        frames.append(o)
    return frames

def face_closeup(frame):
    """Close-up of Ilyan: three-quarter view, ceramic half-mask with the painted tear. 160x120.
    frames: 0 head down/eyes closed, 1 raising (eye half), 2 eye open looking down, 3 eye open looking up,
    4 blink, 5 eye wide (the melody)."""
    W_, H_ = 160, 120
    c = Canvas(W_, H_)
    tilt = [10, 5, 3, -2, 3, 0][frame]
    cx, cy = 82, 62 + tilt
    HAIR = [H('0d0a12'), H('15111b'), H('2c2335'), H('41354d')]
    SK = [H('5a3c33'), H('8a5e4c'), H('a3735d'), H('c08a70')]
    MK = [H('6f6b63'), H('9b988f'), H('d8d3c6'), H('fbf7ec')]
    # neck + collar + cloak shoulder
    c.poly([(40, 120), (60, 96), (104, 96), (128, 120)], H('172033'))
    c.poly([(60, 120), (70, 100), (96, 100), (108, 120)], H('ebe2c8'))
    c.rect(72, 86 + tilt // 2, 22, 14, SK[1])
    # head shape (skin) + jaw
    c.ellipse(cx, cy, 30, 36, SK[2])
    c.poly([(cx - 22, cy + 10), (cx + 24, cy + 6), (cx + 14, cy + 32), (cx - 6, cy + 36)], SK[2])
    c.poly([(cx - 30, cy - 4), (cx - 18, cy - 4), (cx - 14, cy + 30), (cx - 26, cy + 20)], SK[1])   # shadow side
    # mouth / lips (closed, a little sad)
    c.line(cx + 2, cy + 24, cx + 14, cy + 22, SK[0]); c.px(cx + 1, cy + 25, SK[0])
    c.poly([(cx - 34, cy - 10), (cx - 20, cy - 44), (cx + 10, cy - 48), (cx + 34, cy - 34), (cx + 36, cy - 16),
            (cx + 20, cy - 30), (cx - 4, cy - 34), (cx - 20, cy - 20), (cx - 28, cy + 30), (cx - 40, cy + 20)], HAIR[1])
    # ceramic half-mask over the upper face (right side of image)
    mask = [(cx - 10, cy - 30), (cx + 24, cy - 32), (cx + 32, cy - 8), (cx + 30, cy + 12), (cx + 10, cy + 16), (cx - 6, cy + 4)]
    c.poly(mask, MK[2])
    c.poly([(cx - 6, cy - 26), (cx + 20, cy - 28), (cx + 26, cy - 10), (cx + 6, cy - 4)], MK[3])
    c.poly([(cx + 26, cy - 6), (cx + 31, cy - 6), (cx + 29, cy + 12), (cx + 12, cy + 15)], MK[1])
    # painted tear (blue) running from the eye hole
    c.line(cx + 12, cy + 2, cx + 13, cy + 14, H('4fa8cf'), 2); c.ellipse(cx + 13, cy + 15, 2, 2, H('4fa8cf'))
    # mask eye hole
    eh = [2, 3, 4, 4, 1, 5][frame]
    c.ellipse(cx + 12, cy - 6, 7, eh, H('0d0a12'))
    # the visible human eye on the unmasked side
    ex, ey = cx - 14, cy - 6
    if frame in (0, 4):
        c.line(ex - 6, ey, ex + 5, ey + 1, SK[0], 2)
    else:
        open_ = {1: 2, 2: 3, 3: 4, 5: 5}[frame]
        c.ellipse(ex, ey, 6, open_, H('e8e0d4'))
        look = {1: 2, 2: 3, 3: -2, 5: 0}[frame]
        c.ellipse(ex + 1, ey + look * 0.4, 3, min(open_, 3), H('3a5170')); c.px(ex + 1, ey + look * 0.4, H('0d0a12'))
        c.px(ex + 2, ey - 1 + look * 0.4, H('ffffff'))
        c.line(ex - 7, ey - open_ - 1, ex + 6, ey - open_ - 2, SK[0])
    c.line(ex - 9, ey - 10, ex + 6, ey - 12, HAIR[1], 2)   # brow
    # hair: heavy dark locks falling over the brow and down the back
    c.poly([(cx - 34, cy - 10), (cx - 20, cy - 44), (cx + 10, cy - 48), (cx + 34, cy - 34), (cx + 36, cy - 16),
            (cx + 20, cy - 30), (cx - 4, cy - 34), (cx - 20, cy - 20), (cx - 28, cy + 30), (cx - 40, cy + 20)], HAIR[1])
    for k in range(5):      # a few lit strands, only across the hair mass (never over the mask)
        x0 = cx - 30 + k * 5
        c.line(x0, cy - 38 + abs(k - 2) * 2, x0 - 6, cy - 14 + k * 3, HAIR[2 if k % 2 else 3])
    c.poly([(cx - 36, cy - 2), (cx - 28, cy - 2), (cx - 30, cy + 40), (cx - 42, cy + 34)], HAIR[0])
    o = Canvas(W_, H_); o.paste(outline(c.img), 0, 0)
    # cold rim light on the mask edge
    for y in range(H_):
        for x in range(W_ - 1, 0, -1):
            p = o.get(x, y)
            if p[3] and p != OUTLINE:
                o.px(x, y, (200, 215, 240, 255)); break
    return o

def hands_box(frame):
    """Close-up: two bandaged hands holding the broken music box. 200x120.
    frames: 0 still, 1 tremble, 2 lid lifts / comb glints, 3 notes rising (warm glow)."""
    c = Canvas(200, 120)
    SK = [H('5a3c33'), H('8a5e4c'), H('a3735d'), H('c08a70')]
    BAND = [H('8a7f6a'), H('bfb293'), H('ebe2c8')]
    WOOD = [H('2a1a10'), H('4a2e1a'), H('6b4426'), H('8f5d34')]
    dy = 1 if frame == 1 else 0
    # sleeves at the edges
    c.poly([(0, 120), (0, 70), (40, 64), (56, 96), (40, 120)], H('172033'))
    c.poly([(200, 120), (200, 66), (160, 62), (144, 96), (160, 120)], H('172033'))
    # box (cracked lid, brass comb + cylinder visible)
    bx, by = 62, 58 + dy
    c.rect(bx, by, 76, 40, WOOD[2]); c.rect(bx, by, 76, 4, WOOD[3]); c.rect(bx, by + 36, 76, 4, WOOD[0])
    c.rect(bx + 4, by + 8, 68, 26, WOOD[1])
    c.rect(bx + 8, by + 12, 40, 14, H('6f4a22')); c.rect(bx + 8, by + 12, 40, 2, H('dcb46a'))   # cylinder
    for i in range(10): c.px(bx + 10 + i * 4, by + 16 + (i % 3), H('ecd07a'))
    for i in range(12): c.rect(bx + 52 + (i % 4) * 4, by + 12, 2, 18 - (i % 4) * 2, H('a9b9c4'))      # comb
    c.ellipse(bx + 70, by + 20, 3, 3, H('b38f3f'))    # crank pin
    lid_open = [0, 0, 6, 10][frame]
    c.poly([(bx - 2, by - lid_open), (bx + 78, by - lid_open * 2), (bx + 78, by - lid_open * 2 - 6), (bx - 2, by - lid_open - 6)], WOOD[3])
    c.line(bx + 30, by - lid_open - 6, bx + 40, by - lid_open * 2 + 2, WOOD[0])    # crack through the lid
    c.line(bx + 40, by - lid_open * 2 + 2, bx + 36, by - lid_open * 2 - 4, WOOD[0])
    c.line(bx + 2, by + 22, bx + 18, by + 36, WOOD[0])                              # split side
    # hands cupping the box from below / sides
    for side in (-1, 1):
        hx = 100 + side * 46
        c.ellipse(hx, 92 + dy, 20, 13, SK[2])
        for k in range(4):
            fx = hx - side * (8 + k * 6)
            c.line(fx, 86 + dy, fx - side * 2, 70 + dy + k, SK[2], 4)
            c.px(fx - side * 2, 69 + dy + k, SK[3])
        c.line(hx - 14, 96 + dy, hx + 14, 88 + dy, BAND[1], 3); c.line(hx - 12, 100 + dy, hx + 12, 93 + dy, BAND[0], 2)
        c.ellipse(hx + side * 6, 98 + dy, 8, 4, SK[1])
    o = Canvas(200, 120); o.paste(outline(c.img), 0, 0)
    if frame == 3:
        for k in range(5):
            x = bx + 20 + k * 12; y = by - 14 - (k % 3) * 9
            o.px(x, y, (236, 208, 122, 255)); o.px(x + 1, y, (236, 208, 122, 255)); o.line(x + 1, y, x + 1, y - 5, (236, 208, 122, 255))
    return o

def memory_girl(frame):
    """Warm, faceless backlit silhouette of a young girl singing (never her face). 120x160."""
    c = Canvas(120, 160)
    warm = (60, 34, 22, 255)
    sway = math.sin(frame / 3 * math.tau) * 2
    c.poly([(60, 64), (78, 74), (92, 156), (28, 156), (42, 74)], warm)                 # dress
    c.ellipse(60, 46, 14, 16, warm)                                                     # head
    c.poly([(48, 36), (58, 30), (72, 36), (70, 56), (60, 80), (44, 104 + sway), (34, 96 + sway), (46, 70)], warm)  # long hair in the wind
    for k in range(4):
        c.line(46 - k * 3, 76 + k * 6, 30 - k * 3 + sway * 2, 100 + k * 6, warm, 2)
    c.line(44, 80, 28, 104 + sway, warm, 3); c.line(76, 80, 90, 98 - sway, warm, 3)    # arms
    o = Canvas(120, 160)
    # rim of light
    src = c.img.load()
    for y in range(1, 159):
        for x in range(1, 119):
            if src[x, y][3] == 0 and (src[x + 1, y][3] or src[x - 1, y][3] or src[x, y + 1][3] or src[x, y - 1][3]):
                o.px(x, y, (255, 214, 150, 230))
    o.paste(c, 0, 0)
    # the faint mouth of a song — a single warm note
    o.px(74, 30 - frame, (255, 230, 170, 255)); o.px(75, 29 - frame, (255, 230, 170, 255))
    return o

def memory_hand():
    c = Canvas(160, 100)
    warm = (70, 40, 26, 255)
    c.poly([(0, 70), (60, 52), (96, 50), (98, 62), (62, 66), (0, 92)], warm)
    for i, (dy, L) in enumerate(((-8, 26), (-3, 30), (2, 28), (7, 22))):
        c.line(92, 56 + dy, 92 + L, 52 + dy + i * 2, warm, 4)
    c.line(84, 50, 100, 36, warm, 4)
    o = Canvas(160, 100)
    src = c.img.load()
    for y in range(1, 99):
        for x in range(1, 159):
            if src[x, y][3] == 0 and (src[x + 1, y][3] or src[x - 1, y][3] or src[x, y + 1][3] or src[x, y - 1][3]):
                o.px(x, y, (255, 214, 150, 230))
    o.paste(c, 0, 0)
    return o

def light_ray():
    c = Canvas(64, 256)
    for y in range(256):
        for x in range(64):
            k = (1 - abs(x - 31.5) / 32) * (1 - y / 256) ** 0.8
            if k > 0 and dither_ok(x, y, k * 0.9):
                c.px(x, y, (255, 240, 210, int(110 * k)))
    return c

# =====================================================================  VIGIL SHRINE (checkpoint)
def shrine(state, t):
    """Gothic reliquary shrine, 48x64. state: dormant / lit / kindle(k 0..1)."""
    c = Canvas(48, 64)
    st = [H('1d1b22'), H('2c2833'), H('423d4b'), H('5d5668'), H('7a7286')]
    lit = state != "dormant"
    k = t if state == "kindle" else (1.0 if lit else 0.0)
    # plinth
    c.rect(8, 54, 32, 10, st[2]); c.rect(6, 52, 36, 3, st[3]); c.rect(8, 63, 32, 1, st[0])
    for x in (12, 20, 28, 36): c.rect(x, 56, 1, 6, st[1])
    # twin columns + pointed canopy
    for x in (10, 34):
        c.rect(x, 18, 5, 34, st[2]); c.rect(x, 18, 1, 34, st[4]); c.rect(x + 4, 18, 1, 34, st[1])
    c.poly([(7, 20), (24, 0), (41, 20), (36, 20), (24, 7), (12, 20)], st[3])
    c.poly([(24, 0), (26, 2), (24, 4)], st[4])
    c.line(24, -2, 24, 3, GOLD[2])
    # inner niche
    c.poly([(15, 52), (15, 22), (24, 12), (33, 22), (33, 52)], st[0] if not lit else lerp_c(st[0], H('3a2614'), 0.5 + 0.3 * k))
    # small bell hanging in the niche
    c.line(24, 13, 24, 18, st[2])
    c.poly([(19, 27), (20, 20), (24, 17), (28, 20), (29, 27)], GOLD[1] if not lit else GOLD[2])
    c.rect(18, 27, 13, 2, GOLD[0]); c.px(24, 29, GOLD[0])
    # candle on the altar slab
    c.rect(22, 40, 4, 12, (217, 204, 165, 255) if lit else (120, 115, 108, 255)); c.rect(16, 51, 16, 2, st[3])
    # rune ring on the plinth front
    for i in range(5):
        col = (120, 140, 180, 200) if not lit else lerp_c(GOLD[2], GOLD[4], 0.5 + 0.5 * math.sin(t * math.tau + i))
        c.px(14 + i * 5, 58, col); c.px(14 + i * 5, 59, col)
    o = Canvas(48, 64); o.paste(outline(c.img), 0, 0)
    if lit:
        # flame
        fh = int(4 + 2 * math.sin(t * 12) + 2 * k)
        for i in range(fh):
            w = max(1, (fh - i) // 2)
            col = (255, 246, 200, 255) if i < fh * 0.35 else ((255, 194, 74, 255) if i < fh * 0.7 else (224, 102, 31, 255))
            o.rect(24 - w // 2 + int(math.sin(t * 9 + i) * (i / fh)), 39 - i, w, 1, col)
        # orbiting motes around the canopy
        for m in range(4):
            a = t * math.tau + m * math.pi / 2
            o.px(24 + math.cos(a) * 14, 30 + math.sin(a) * 6, (255, 214, 140, 220))
    else:
        # cold ember
        o.px(24, 39, (120, 150, 200, 220))
    if state == "kindle":
        # a column of light rising and blooming at the top
        for y in range(0, 52):
            if dither_ok(24, y, k * (1 - y / 52) * 0.8):
                for dx in range(-int(2 + 4 * k), int(3 + 4 * k)):
                    if dither_ok(24 + dx, y, 0.6): o.px(24 + dx, y, (255, 226, 160, int(160 * k)))
    return o

# =====================================================================  COMBAT VFX
def slash(f, col=(230, 248, 246)):
    c = Canvas(48, 32)
    for i in range(70):
        t = i / 69
        a = math.radians(-70 + 140 * t)
        r = 18 - f * 1.5
        thick = max(0, int((1 - abs(t - 0.5) * 2) * (4 - f)))
        for k in range(thick + 1):
            x = 14 + math.cos(a) * (r - k); y = 16 + math.sin(a) * (r - k)
            c.px(x, y, (col[0], col[1], col[2], max(0, 255 - f * 60 - k * 30)))
    return c

def impact(f):
    c = Canvas(32, 32)
    r = 3 + f * 3
    for i in range(32):
        a = i * math.tau / 32
        if i % 2 == 0: c.px(16 + math.cos(a) * r, 16 + math.sin(a) * r, (255, 240, 200, max(0, 230 - f * 50)))
    for k in range(6):
        a = k * math.tau / 6 + f * 0.2
        L = 4 + f * 3
        c.line(16 + math.cos(a) * (L - 3), 16 + math.sin(a) * (L - 3), 16 + math.cos(a) * L, 16 + math.sin(a) * L, (255, 255, 255, max(0, 255 - f * 55)))
    if f < 2: c.ellipse(16, 16, 3 - f, 3 - f, (255, 255, 255, 255))
    return c

# =====================================================================  TITLE LETTERING
def title_art(lang, compact=False):
    """Large ornamented title with a bell emblem. English from the Vigil glyphs, Georgian from DejaVu Bold."""
    from gen_font import G as GLYPHS
    def glyph_text(s, scale, col):
        w = sum((max(len(r) for r in GLYPHS[ch]) + 1) if ch != ' ' else 4 for ch in s) * scale + 2
        img = Canvas(w, 10 * scale + 2)
        x = 1
        for ch in s:
            if ch == ' ': x += 4 * scale; continue
            rows = GLYPHS[ch]
            for yy, r in enumerate(rows):
                for xx, v in enumerate(r):
                    if v == '#': img.rect(x + xx * scale, 1 + yy * scale, scale, scale, col)
            x += (max(len(r) for r in rows) + 1) * scale
        return img
    def ttf_text(s, size, scale, col):
        f = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', size)
        w = int(f.getlength(s)) + 4
        im = Image.new('L', (w, size + 6), 0)
        d = ImageDraw.Draw(im); d.fontmode = "1"; d.text((2, 0), s, font=f, fill=255)
        im = im.resize((im.size[0] * scale, im.size[1] * scale), Image.NEAREST)
        rgba = Image.new('RGBA', im.size, (0, 0, 0, 0)); rgba.paste(Image.new('RGBA', im.size, col), (0, 0), im)
        cv = Canvas(*im.size); cv.paste(rgba, 0, 0); return cv
    if compact and lang == 'en':
        t1 = glyph_text('THE LAST', 1, (220, 200, 150, 255)); t2 = glyph_text('HYMN', 3, (236, 208, 122, 255))
    elif compact:
        t1 = ttf_text('უკანასკნელი', 11, 1, (220, 200, 150, 255)); t2 = ttf_text('ჰიმნი', 24, 1, (236, 208, 122, 255))
    elif lang == 'en':
        t1 = glyph_text('THE LAST', 2, (220, 200, 150, 255)); t2 = glyph_text('HYMN', 6, (236, 208, 122, 255))
    else:
        t1 = ttf_text('უკანასკნელი', 12, 1, (220, 200, 150, 255)); t2 = ttf_text('ჰიმნი', 20, 2, (236, 208, 122, 255))
    W_ = max(t1.w, t2.w) + (24 if compact else 60)
    Hh = t1.h + t2.h + (14 if compact else 30)
    c = Canvas(W_, Hh)
    c.paste(t1, (W_ - t1.w) // 2, 2)
    top = t1.h + 4
    c.paste(t2, (W_ - t2.w) // 2, top)
    for y in range(top, top + t2.h):
        k = (y - top) / max(1, t2.h)
        for x in range(W_):
            p = c.get(x, y)
            if p[3]: c.px(x, y, lerp_c(H('fff4d0'), H('9a6a2e'), k))
    # ornament: a line with a small bell emblem in the middle and fading ends
    y = Hh - (7 if compact else 12)
    for x in range(10, W_ - 10):
        a = 1 - abs(x - W_ / 2) / (W_ / 2 - 10)
        if dither_ok(x, y, a + 0.2): c.px(x, y, GOLD[3]); c.px(x, y + 3, GOLD[1])
    bxm = W_ // 2
    c.poly([(bxm - 6, y + 4), (bxm - 5, y - 4), (bxm, y - 7), (bxm + 5, y - 4), (bxm + 6, y + 4)], GOLD[3])
    c.rect(bxm - 7, y + 4, 15, 2, GOLD[2]); c.px(bxm, y + 6, GOLD[4])
    return outline(c.img, OUTLINE, diag=True)

def build():
    save_img(menu_far(), 'v4/menu_far.png')
    save_img(menu_mid(), 'v4/menu_mid.png')
    save_img(menu_near(), 'v4/menu_near.png')
    save_img(hall_far(), 'v4/hall_far.png')
    save_img(hall_mid(), 'v4/hall_mid.png')
    save_img(hall_near(), 'v4/hall_near.png')
    save_img(arch_frame(), 'v4/arch.png')
    save_img(light_ray(), 'v4/light_ray.png')
    save_img(memory_hand(), 'v4/memory_hand.png')
    save_img(title_art('en'), 'v4/title_en.png')
    save_img(title_art('ka'), 'v4/title_ka.png')
    save_img(title_art('en', True), 'v4/title_small_en.png')
    save_img(title_art('ka', True), 'v4/title_small_ka.png')
    sh = Sheet('v4bell', 176, 196, (88, 0))
    sh.add_anim('still', [bell_big(0.0)], 1)
    sh.add_anim('glow', [bell_big(0.0, g) for g in (0.4, 0.8, 0.5, 0.2)], 8, False)
    register('v4bell', sh.save('v4'))
    sh = Sheet('v4arm', 176, 140, (88, 140))
    sh.add_anim('arm', arm_frames(), 1, False)
    register('v4arm', sh.save('v4'))
    sh = Sheet('v4film', 160, 120, (80, 60))
    sh.add_anim('face', [face_closeup(i) for i in range(6)], 1, False)
    register('v4film', sh.save('v4'))
    sh = Sheet('v4hands', 200, 120, (100, 60))
    sh.add_anim('hands', [hands_box(i) for i in range(4)], 1, False)
    register('v4hands', sh.save('v4'))
    sh = Sheet('v4girl', 120, 160, (60, 160))
    sh.add_anim('girl', [memory_girl(i) for i in range(3)], 3)
    register('v4girl', sh.save('v4'))
    sh = Sheet('v4back', 48, 64, (24, 63))
    sh.add_anim('walk', ilyan_back(), 6)
    register('v4back', sh.save('v4'))
    sh = Sheet('shrine', 48, 64, (24, 63))
    sh.add_anim('dormant', [shrine('dormant', i / 4) for i in range(4)], 3)
    sh.add_anim('kindle', [shrine('kindle', i / 9) for i in range(10)], 14, False)
    sh.add_anim('lit', [shrine('lit', i / 8) for i in range(8)], 8)
    register('shrine', sh.save('props'))
    sh = Sheet('vfx4', 48, 32, (14, 16))
    sh.add_anim('slash', [slash(f) for f in range(4)], 24, False)
    sh.add_anim('slash_gold', [slash(f, (255, 226, 150)) for f in range(4)], 24, False)
    register('vfx4', sh.save('fx'))
    sh = Sheet('impact', 32, 32, (16, 16))
    sh.add_anim('impact', [impact(f) for f in range(5)], 22, False)
    register('impact', sh.save('fx'))

if __name__ == '__main__':
    build(); write_meta(); print('v4 art done')
