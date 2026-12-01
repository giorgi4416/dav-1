"""ILYAN — the pilgrim. Procedural pose-based pixel sprite generator.
Silhouette pillars: ceramic half-mask, layered indigo cloak with ragged hem,
long cream 'hymn-sheet' scarf trailing behind, tuning-fork Resonance Blade."""
import math
from pix import *

FW, FH = 64, 48
ORIGIN = (32, 46)

C = {
    'cloak0': hexc('172033'), 'cloak1': hexc('25344d'), 'cloak2': hexc('3a5170'), 'cloak3': hexc('5a7893'),
    'tunic0': hexc('3d1a20'), 'tunic1': hexc('63282b'), 'tunic2': hexc('86393a'),
    'scarf0': hexc('7d7260'), 'scarf1': hexc('bfb293'), 'scarf2': hexc('ebe2c8'), 'ink': hexc('4b4238'),
    'mask0': hexc('9b988f'), 'mask1': hexc('d8d3c6'), 'mask2': hexc('fbf7ec'), 'tear': hexc('4fa8cf'),
    'skin0': hexc('6e4a3e'), 'skin1': hexc('a3735d'),
    'hair0': hexc('15111b'), 'hair1': hexc('2c2335'),
    'pants': hexc('231d2b'), 'pants1': hexc('342b3f'),
    'boot0': hexc('22180f'), 'boot1': hexc('4a3426'),
    'steel0': hexc('56636f'), 'steel1': hexc('a9b9c4'), 'steel2': hexc('eef7fa'),
    'glow': hexc('86ece6'), 'gold0': hexc('6b5326'), 'gold1': hexc('b38f3f'), 'gold2': hexc('ecd07a'),
    'belt': hexc('2f2119'),
}

BASE = dict(hx=32, hy=36, neck=(33, 25), ff=(35, 46), bf=(29, 46), fk=None, bk=None,
            hand=(37, 33), sword=60, bhand=(30, 33), flut=2, lift=0, scarf=[(-3, 1), (-6, 2), (-9, 4)],
            head_tilt=0, glow=0, smear=None, sword_show=True, box=False, crouch=0)

def P(**kw):
    p = dict(BASE); p.update(kw); return p

def knee_of(hip, foot, forward=1, bend=3):
    mx, my = (hip[0] + foot[0]) / 2.0, (hip[1] + foot[1]) / 2.0
    dist = math.hypot(foot[0] - hip[0], foot[1] - hip[1])
    b = max(0, bend - max(0, dist - 9) * 0.8)
    return (mx + forward * b, my)

def draw_leg(c, hip, knee, foot, dark):
    pc = C['pants'] if dark else C['pants1']
    c.line(hip[0], hip[1], knee[0], knee[1], pc, 3)
    c.line(knee[0], knee[1], foot[0], foot[1] - 2, pc, 3)
    # boot: 4 wide, 3 tall, toe forward
    bx, by = int(foot[0]), int(foot[1])
    c.rect(bx - 1, by - 3, 4, 3, C['boot0'] if dark else C['boot1'])
    c.px(bx + 3, by - 1, C['boot0'] if dark else C['boot1'])
    if not dark: c.px(bx, by - 3, C['boot0'])

def draw_scarf(c, p, front=False):
    nx, ny = p['neck']
    pts = [(nx - 1, ny + 1)] + [(nx - 1 + dx, ny + 1 + dy) for dx, dy in p['scarf']]
    for i in range(len(pts) - 1):
        a, b = pts[i], pts[i + 1]
        col = C['scarf1'] if i % 2 == 0 else C['scarf2']
        c.line(a[0], a[1], b[0], b[1], col, 2)
    # little ink notation marks on the ribbon
    for i in range(1, len(pts)):
        x, y = pts[i]
        c.px(x, y, C['ink'])
    tx, ty = pts[-1]
    c.px(tx - 1, ty + 1, C['scarf0'])

def draw_sword(c, p):
    hx, hy = p['hand']
    a = math.radians(p['sword'])
    dx, dy = math.cos(a), math.sin(a)
    px_, py_ = -dy, dx
    # pommel + grip behind the hand
    c.px(hx - dx * 3, hy - dy * 3, C['gold1'])
    c.line(hx - dx * 2, hy - dy * 2, hx, hy, C['belt'])
    # crossguard
    c.line(hx + px_ * 2 + dx, hy + py_ * 2 + dy, hx - px_ * 2 + dx, hy - py_ * 2 + dy, C['gold1'])
    c.px(hx + dx, hy + dy, C['gold2'])
    L = 15
    for i in range(2, L):
        x, y = hx + dx * i, hy + dy * i
        if i < L - 4:
            c.px(x, y, C['steel1'])
            c.px(x + px_, y + py_, C['steel0'])
            if i % 3 == 0: c.px(x - px_ * 0.0, y, C['steel2'])
        else:
            # tuning-fork prongs
            c.px(x + px_ * 1.2, y + py_ * 1.2, C['steel1'])
            c.px(x - px_ * 1.2, y - py_ * 1.2, C['steel1'])
    fx, fy = hx + dx * (L - 4), hy + dy * (L - 4)
    c.px(fx, fy, C['glow'])

def draw_body(p):
    c = Canvas(FW, FH)
    hx, hy = p['hx'], p['hy']
    nx, ny = p['neck']
    cr = p['crouch']
    # back arm (mostly hidden, sleeve)
    c.line(nx - 1, ny + 3, p['bhand'][0], p['bhand'][1], C['cloak0'], 2)
    # scarf behind body
    draw_scarf(c, p)
    # cloak back panel with ragged hem
    fl, lift = p['flut'], p['lift']
    hem_y = hy + 8 - lift - cr
    back_x = hx - 5 - fl
    cloak = [(nx - 2, ny + 1), (nx + 2, ny + 1), (hx + 3, hy + 1), (hx + 2, hem_y - 1),
             (hx - 1, hem_y + 1), (back_x + 1, hem_y), (back_x - 1, hem_y - 2 - lift // 2), (back_x + 1, hy - 2)]
    c.poly(cloak, C['cloak1'])
    # ragged hem notches
    for i, x in enumerate(range(int(back_x), int(hx + 2), 2)):
        c.px(x, hem_y - (1 if i % 2 else 0), (0, 0, 0, 0))
        c.px(x, hem_y + (1 if i % 2 == 0 else 0) - 1, C['cloak0'])
    # cloak inner shadow stripe
    c.line(back_x + 2, hy - 1, nx - 2, ny + 4, C['cloak0'])
    # back leg
    bk = p['bk'] or knee_of((hx - 1, hy), p['bf'], 1, 3)
    draw_leg(c, (hx - 1, hy), bk, p['bf'], True)
    # torso tunic
    c.poly([(nx - 3, ny + 1), (nx + 3, ny + 1), (hx + 3, hy + 1), (hx - 3, hy + 1)], C['tunic1'])
    c.line(nx + 2, ny + 2, hx + 2, hy, C['tunic2'])
    c.line(nx - 3, ny + 2, hx - 3, hy, C['tunic0'])
    # belt with gold buckle
    c.line(hx - 3, hy - 1, hx + 3, hy - 1, C['belt'])
    c.px(hx + 1, hy - 1, C['gold2'])
    # front leg
    fk = p['fk'] or knee_of((hx + 1, hy), p['ff'], 1, 3)
    draw_leg(c, (hx + 1, hy), fk, p['ff'], False)
    # shoulder mantle (short cape layer)
    c.poly([(nx - 4, ny), (nx + 4, ny + 1), (nx + 4, ny + 5), (nx + 1, ny + 7), (nx - 5, ny + 6)], C['cloak2'])
    c.line(nx - 4, ny, nx + 3, ny + 1, C['cloak3'])
    c.px(nx + 3, ny + 5, C['gold1'])  # clasp
    # head
    tilt = p['head_tilt']
    hcx, hcy = nx + tilt, ny - 4
    c.rect(hcx - 3, hcy - 3, 7, 7, C['hair0'])             # skull / hair mass
    c.rect(hcx - 1, hcy - 1, 4, 5, C['skin1'])              # face
    c.px(hcx - 1, hcy + 3, C['skin0'])
    c.rect(hcx - 3, hcy - 4, 6, 2, C['hair1'])               # hair top
    c.px(hcx - 4, hcy - 1, C['hair1']); c.px(hcx - 4, hcy + 1, C['hair0'])  # hair tie tail
    c.px(hcx - 5, hcy + 2, C['hair0'])
    # ceramic half mask (upper face, front side)
    c.rect(hcx, hcy - 2, 4, 4, C['mask1'])
    c.px(hcx + 3, hcy - 2, C['mask2']); c.px(hcx + 1, hcy - 2, C['mask2'])
    c.px(hcx + 3, hcy + 2, C['mask0'])
    c.px(hcx + 2, hcy, C['hair0'])                          # eye slit
    c.px(hcx + 2, hcy + 1, C['tear']); c.px(hcx + 2, hcy + 2, C['tear'])  # painted tear
    # front arm
    hxx, hyy = p['hand']
    sx, sy = nx + 1, ny + 3
    c.line(sx, sy, hxx, hyy, C['cloak2'], 2)
    c.px(hxx, hyy, C['skin1'])
    if p['box']:
        c.rect(hxx - 1, hyy - 2, 4, 3, C['gold1']); c.px(hxx, hyy - 2, C['gold2']); c.px(hxx + 2, hyy, C['gold0'])
    if p['sword_show']:
        draw_sword(c, p)
    return c

def smear(c, cx, cy, r0, r1, a0, a1, col=(220, 248, 246), edge=(134, 236, 230), gold=False):
    steps = 60
    for i in range(steps + 1):
        t = i / steps
        a = math.radians(a0 + (a1 - a0) * t)
        alpha = int(70 + 160 * t)
        for r in range(r0, r1 + 1):
            k = (r - r0) / max(1, (r1 - r0))
            e = edge if (r >= r1 - 1) else col
            if gold and r >= r1 - 1: e = (236, 208, 122)
            a_ = alpha if k > 0.4 else int(alpha * k * 2)
            x, y = cx + math.cos(a) * r, cy + math.sin(a) * r
            old = c.get(int(round(x)), int(round(y)))
            if old[3] < a_:
                c.px(x, y, (e[0], e[1], e[2], a_))

def ring(c, cx, cy, r, col):
    for i in range(72):
        a = math.radians(i * 5)
        c.px(cx + math.cos(a) * r, cy + math.sin(a) * r, col)

def frame(p, fx=None):
    body = outline(draw_body(p).img)
    cv = Canvas(FW, FH)
    cv.paste(body, 0, 0)
    if fx: fx(cv)
    return cv

def roll_frame(i, n=6):
    """Dodge roll: a tight cloak ball rotating with the mask peeking out."""
    c = Canvas(FW, FH)
    ang = i / n * 2 * math.pi
    cx, cy = 32 + (i - n / 2) * 0.5, 39
    c.ellipse(cx, cy, 6, 6, C['cloak1'])
    c.ellipse(cx - 1, cy - 1, 4, 4, C['cloak2'])
    # mask peeks on rotating rim
    mx, my = cx + math.cos(ang) * 4, cy + math.sin(ang) * 4
    c.rect(mx - 1, my - 1, 3, 3, C['mask1']); c.px(mx, my, C['tear'])
    bx, by = cx + math.cos(ang + 2.6) * 5, cy + math.sin(ang + 2.6) * 5
    c.rect(bx - 1, by - 1, 3, 2, C['boot1'])
    # scarf whipping behind
    for k in range(5):
        a2 = ang + 3.6 + k * 0.25
        c.px(cx + math.cos(a2) * (6 + k), cy + math.sin(a2) * (6 + k) * 0.6, C['scarf2'] if k % 2 else C['scarf1'])
    img = outline(c.img)
    cv = Canvas(FW, FH); cv.paste(img, 0, 0)
    return cv

def run_cycle(n, stride=7, lean=2, speed=1.0):
    frames = []
    for i in range(n):
        t = i / n * 2 * math.pi
        fxo = math.cos(t) * stride
        bxo = -math.cos(t) * stride
        flift = max(0, math.sin(t)) * 3 * speed
        blift = max(0, -math.sin(t)) * 3 * speed
        bob = int(round(abs(math.sin(t)) * -1.2 * speed))
        hy = 36 + bob + (1 if speed > 1 else 0)
        p = P(hy=hy, neck=(33 + lean, 25 + bob + (1 if speed > 1 else 0)), ff=(32 + fxo, 46 - flift), bf=(31 + bxo, 46 - blift),
              hand=(30 + int(math.cos(t) * 1), 33 + bob), sword=150 + int(math.sin(t) * 5), bhand=(37, 31),
              flut=4 + int(speed * 3) + (i % 2), lift=1 + int(speed),
              scarf=[(-4, 0), (-8 - int(speed * 2), -1 + (i % 2)), (-13 - int(speed * 3), (i % 3) - 1)])
        frames.append(frame(p))
    return frames

def build():
    sh = Sheet('ilyan', FW, FH, ORIGIN)
    # IDLE — slow breath, scarf drifting
    idle = []
    for i in range(10):
        t = i / 10 * 2 * math.pi
        b = 1 if math.sin(t) > 0.2 else 0
        sw = int(round(math.sin(t + 0.8) * 1.4))
        idle.append(frame(P(hy=36 + b, neck=(33, 25 + b), hand=(37, 33 + b), bhand=(30, 33 + b),
                            flut=2 + int(round(1 + math.sin(t + 1.6))), lift=int(math.sin(t + 2.2) > 0.5),
                            sword=60 + int(round(math.sin(t) * 2)),
                            scarf=[(-3, 1 + b), (-5 + sw, 3 + b), (-7 + sw * 2, 6 + (1 if sw < 0 else 0))])))
    sh.add_anim('idle', idle, 7, True)
    sh.add_anim('walk', run_cycle(8, 5, 1, 0.6), 10, True)
    sh.add_anim('run', run_cycle(8, 7, 2, 1.4), 15, True)
    # JUMP rising / apex / FALL
    sh.add_anim('jump', [
        frame(P(hy=34, neck=(33, 23), ff=(35, 41), bf=(28, 44), hand=(38, 28), sword=-30, flut=1, lift=-2, scarf=[(-3, 3), (-5, 7), (-6, 11)])),
        frame(P(hy=34, neck=(33, 23), ff=(36, 40), bf=(29, 43), hand=(38, 29), sword=-20, flut=2, lift=-1, scarf=[(-3, 3), (-6, 6), (-8, 9)])),
    ], 10, False)
    sh.add_anim('fall', [
        frame(P(hy=35, neck=(33, 24), ff=(35, 45), bf=(29, 44), hand=(39, 30), sword=10, flut=3, lift=4, scarf=[(-3, -1), (-6, -4), (-8, -8)])),
        frame(P(hy=35, neck=(33, 24), ff=(36, 45), bf=(29, 45), hand=(39, 31), sword=15, flut=4, lift=5, scarf=[(-3, -2), (-5, -5), (-9, -8)])),
    ], 8, True)
    sh.add_anim('land', [
        frame(P(hy=40, neck=(34, 30), ff=(37, 46), bf=(27, 46), hand=(39, 37), sword=40, crouch=3, flut=3, scarf=[(-3, 2), (-6, 5), (-8, 8)])),
        frame(P(hy=38, neck=(33, 27), ff=(36, 46), bf=(28, 46), hand=(38, 35), sword=50, crouch=1)),
    ], 14, False)

    # ATTACK 1 — rising overhead to forward cut (anticipation, smear, impact, follow, recover)
    a1 = [
        frame(P(neck=(32, 25), hand=(30, 24), sword=-150, ff=(36, 46), bf=(28, 46), flut=3)),
        frame(P(neck=(34, 26), hand=(36, 26), sword=-70, ff=(38, 46), bf=(28, 46), flut=4),
              lambda c: smear(c, 33, 30, 9, 19, -150, -60)),
        frame(P(neck=(35, 26), hand=(42, 30), sword=15, ff=(39, 46), bf=(28, 46), flut=5, scarf=[(-4, 0), (-8, 1), (-12, 3)]),
              lambda c: smear(c, 33, 30, 10, 20, -110, 25)),
        frame(P(neck=(35, 26), hand=(42, 33), sword=55, ff=(39, 46), bf=(28, 46), flut=4)),
        frame(P(neck=(34, 25), hand=(39, 33), sword=60, ff=(37, 46), bf=(29, 46), flut=3)),
    ]
    sh.add_anim('attack1', a1, 18, False)
    # ATTACK 2 — low-to-high backhand rising cut
    a2 = [
        frame(P(neck=(33, 26), hand=(38, 36), sword=110, ff=(37, 46), bf=(28, 46))),
        frame(P(neck=(34, 26), hand=(41, 33), sword=40, ff=(38, 46), bf=(28, 46)), lambda c: smear(c, 34, 30, 9, 19, 110, 30)),
        frame(P(neck=(34, 25), hand=(40, 26), sword=-45, ff=(38, 46), bf=(28, 46), scarf=[(-4, 1), (-8, 3), (-11, 5)]),
              lambda c: smear(c, 34, 30, 10, 20, 90, -50)),
        frame(P(neck=(34, 25), hand=(38, 25), sword=-70, ff=(37, 46), bf=(29, 46))),
        frame(P(neck=(33, 25), hand=(37, 30), sword=-10)),
    ]
    sh.add_anim('attack2', a2, 18, False)
    # ATTACK 3 — leaping overhead slam (finisher)
    a3 = [
        frame(P(hy=37, neck=(31, 27), hand=(28, 22), sword=-120, ff=(36, 46), bf=(27, 46), crouch=1, flut=2)),
        frame(P(hy=34, neck=(33, 23), hand=(34, 17), sword=-90, ff=(36, 42), bf=(29, 44), flut=1, lift=-2)),
        frame(P(hy=38, neck=(36, 28), hand=(44, 34), sword=80, ff=(39, 46), bf=(27, 46), crouch=2, flut=5),
              lambda c: smear(c, 34, 28, 9, 21, -100, 85, gold=True)),
        frame(P(hy=38, neck=(36, 28), hand=(44, 36), sword=88, ff=(39, 46), bf=(27, 46), crouch=2, flut=4)),
        frame(P(hy=37, neck=(35, 27), hand=(41, 35), sword=75, ff=(38, 46), bf=(28, 46), crouch=1)),
        frame(P(neck=(34, 25), hand=(38, 33), sword=60)),
    ]
    sh.add_anim('attack3', a3, 16, False)
    # HEAVY — charge (loop) + release
    def glow_fx(level):
        def f(c):
            ring(c, 27, 26, 3 + level, (236, 208, 122, 120 + level * 30))
            c.px(27, 26, (255, 250, 220, 255))
        return f
    sh.add_anim('charge', [frame(P(hy=37, neck=(31, 27), hand=(26, 30), sword=200, ff=(37, 46), bf=(26, 46), crouch=1, flut=1 + i % 2), glow_fx(i)) for i in range(4)], 10, True)
    sh.add_anim('heavy', [
        frame(P(hy=37, neck=(36, 27), hand=(44, 31), sword=0, ff=(41, 46), bf=(26, 46), crouch=1, flut=6),
              lambda c: smear(c, 32, 31, 12, 26, 190, 360, gold=True)),
        frame(P(hy=37, neck=(36, 27), hand=(45, 32), sword=10, ff=(41, 46), bf=(26, 46), crouch=1, flut=6),
              lambda c: smear(c, 32, 31, 14, 27, 250, 370, gold=True)),
        frame(P(hy=37, neck=(35, 27), hand=(43, 34), sword=40, ff=(40, 46), bf=(27, 46), crouch=1, flut=4)),
        frame(P(neck=(34, 25), hand=(39, 33), sword=55, ff=(37, 46), bf=(29, 46))),
    ], 14, False)
    # AIR attack — full spin crescent
    sh.add_anim('air_attack', [
        frame(P(hy=34, neck=(32, 23), ff=(35, 41), bf=(28, 43), hand=(28, 22), sword=-140, lift=-2)),
        frame(P(hy=34, neck=(34, 23), ff=(35, 41), bf=(28, 43), hand=(41, 28), sword=5, lift=-1),
              lambda c: smear(c, 33, 30, 9, 19, -160, 20)),
        frame(P(hy=34, neck=(34, 24), ff=(35, 41), bf=(28, 43), hand=(40, 35), sword=70),
              lambda c: smear(c, 33, 30, 10, 20, -90, 110)),
        frame(P(hy=34, neck=(33, 24), ff=(35, 42), bf=(29, 44), hand=(38, 33), sword=60)),
    ], 18, False)
    # UP attack
    sh.add_anim('up_attack', [
        frame(P(neck=(33, 26), hand=(38, 32), sword=30, crouch=1)),
        frame(P(neck=(33, 24), hand=(36, 21), sword=-85), lambda c: smear(c, 33, 24, 9, 19, -10, -170)),
        frame(P(neck=(33, 24), hand=(34, 20), sword=-100), lambda c: smear(c, 33, 24, 10, 20, -30, -200)),
        frame(P(neck=(33, 25), hand=(37, 27), sword=-60)),
    ], 18, False)
    # DOWN plunge (air)
    sh.add_anim('down_attack', [
        frame(P(hy=33, neck=(33, 22), ff=(35, 39), bf=(29, 40), hand=(34, 34), sword=90, lift=-3, flut=1,
                scarf=[(-2, -3), (-3, -7), (-4, -11)]), lambda c: [c.line(32 + k, 20, 32 + k, 8, (134, 236, 230, 90)) for k in (-3, 3)]),
    ], 10, True)
    # DODGE roll
    sh.add_anim('dodge', [roll_frame(i) for i in range(6)], 20, False)
    # AIR DASH (Echo Step)
    sh.add_anim('dash', [
        frame(P(hy=36, neck=(37, 28), ff=(30, 42), bf=(25, 41), hand=(30, 33), sword=170, flut=9, lift=6,
                scarf=[(-6, 2), (-12, 2), (-18, 3)])),
        frame(P(hy=36, neck=(37, 28), ff=(31, 42), bf=(25, 42), hand=(30, 34), sword=172, flut=10, lift=7,
                scarf=[(-6, 3), (-12, 3), (-19, 2)])),
    ], 16, True)
    # PARRY — vertical guard + flash
    sh.add_anim('parry', [
        frame(P(neck=(33, 26), hand=(38, 31), sword=-75, ff=(36, 46), bf=(28, 46), crouch=1)),
        frame(P(neck=(33, 26), hand=(39, 31), sword=-82, ff=(36, 46), bf=(28, 46), crouch=1),
              lambda c: [ring(c, 40, 24, 6, (236, 208, 122, 230)), ring(c, 40, 24, 8, (255, 255, 230, 120))]),
        frame(P(neck=(33, 26), hand=(39, 31), sword=-82, ff=(36, 46), bf=(28, 46), crouch=1),
              lambda c: ring(c, 40, 24, 4, (236, 208, 122, 200))),
        frame(P(neck=(33, 25), hand=(38, 32), sword=-60)),
    ], 14, False)
    # RIPOSTE (counter after a parry)
    sh.add_anim('riposte', [
        frame(P(neck=(36, 27), hand=(45, 30), sword=-5, ff=(41, 46), bf=(26, 46), flut=6),
              lambda c: [c.line(20, 30, 58, 29, (236, 208, 122, 200)), c.line(24, 31, 56, 30, (255, 250, 230, 140))]),
        frame(P(neck=(36, 27), hand=(45, 31), sword=0, ff=(41, 46), bf=(26, 46), flut=5)),
        frame(P(neck=(34, 25), hand=(39, 33), sword=50, ff=(37, 46), bf=(29, 46))),
    ], 14, False)
    # HURT
    sh.add_anim('hurt', [
        frame(P(neck=(30, 26), hand=(36, 36), sword=70, ff=(36, 46), bf=(28, 46), head_tilt=-1, flut=0, scarf=[(-1, -2), (-2, -5), (-4, -7)])),
        frame(P(neck=(31, 26), hand=(37, 35), sword=65, ff=(35, 46), bf=(28, 46))),
    ], 10, False)
    # DEATH — kneel, then fall still. The blade is laid down.
    death = [
        frame(P(neck=(31, 26), hand=(36, 35), sword=70)),
        frame(P(hy=39, neck=(33, 29), ff=(38, 46), bf=(28, 46), fk=(37, 40), bk=(29, 45), hand=(40, 39), sword=85, crouch=2)),
        frame(P(hy=41, neck=(35, 31), ff=(38, 46), bf=(27, 46), fk=(38, 41), bk=(31, 46), hand=(41, 42), sword=95, crouch=3, head_tilt=1)),
        frame(P(hy=42, neck=(37, 34), ff=(38, 46), bf=(27, 46), fk=(38, 42), bk=(31, 46), hand=(42, 44), sword=170, crouch=4, head_tilt=1, flut=1)),
    ]
    lie = Canvas(FW, FH)  # lying body silhouette, cloak spread over
    lie.poly([(16, 46), (22, 41), (34, 40), (44, 42), (48, 46)], C['cloak1'])
    lie.poly([(20, 46), (24, 43), (33, 42), (40, 44), (42, 46)], C['cloak2'])
    lie.rect(43, 41, 5, 4, C['hair0']); lie.rect(46, 41, 3, 3, C['mask1']); lie.px(47, 43, C['tear'])
    for k in range(10): lie.px(13 - k, 45 + (k % 2), C['scarf1'] if k % 3 else C['scarf2'])
    lie.line(26, 45, 12, 45, C['steel1']); lie.px(27, 45, C['gold2'])
    lie_o = Canvas(FW, FH); lie_o.paste(outline(lie.img), 0, 0)
    death += [lie_o, lie_o]
    sh.add_anim('death', death, 7, False)
    # INTERACT / PRAY — kneel, head bowed (checkpoints, NPC reverence)
    kneel = P(hy=40, neck=(34, 30), ff=(38, 46), bf=(28, 46), fk=(38, 40), bk=(30, 46), hand=(40, 36), sword=88, crouch=3, head_tilt=1)
    sh.add_anim('kneel', [frame(P(hy=38, neck=(34, 28), ff=(37, 46), bf=(28, 46), hand=(39, 35), sword=80, crouch=1)), frame(kneel)], 8, False)
    sh.add_anim('interact', [frame(P(neck=(34, 25), hand=(41, 29), sword_show=False)), frame(P(neck=(34, 25), hand=(42, 28), sword_show=False))], 6, False)
    # CAST — Toll Strike: blade levelled, resonance ring blooms at tip
    def toll(k):
        def f(c):
            ring(c, 54, 29, 2 + k * 2, (134, 236, 230, 240 - k * 40))
            if k > 0: ring(c, 54, 29, k * 3, (236, 208, 122, 140))
        return f
    sh.add_anim('cast', [
        frame(P(neck=(32, 26), hand=(30, 30), sword=190, crouch=1)),
        frame(P(neck=(35, 26), hand=(42, 30), sword=0, ff=(39, 46), bf=(28, 46)), toll(0)),
        frame(P(neck=(35, 26), hand=(42, 30), sword=0, ff=(39, 46), bf=(28, 46)), toll(1)),
        frame(P(neck=(35, 26), hand=(42, 30), sword=0, ff=(39, 46), bf=(28, 46)), toll(2)),
        frame(P(neck=(34, 25), hand=(39, 33), sword=50)),
    ], 16, False)
    # HEAL — the music box held to the chest, a faint warm glow
    def boxglow(k):
        def f(c):
            for i in range(6):
                a = i * 1.05 + k * 0.5
                c.px(36 + math.cos(a) * (4 + k), 28 + math.sin(a) * (4 + k) - k, (236, 208, 122, 200 - k * 30))
        return f
    sh.add_anim('heal', [frame(P(neck=(33, 26), hand=(36, 31), sword_show=False, box=True, head_tilt=1), boxglow(i % 4)) for i in range(6)], 9, False)
    # REST at a Vigil — kneeling, head bowed, slow breath; candle-glow motes rise around him
    def motes(k):
        def f(c):
            for j in range(4):
                y = 40 - ((k * 3 + j * 9) % 30)
                c.px(30 + (j * 7) % 14, y, (255, 200, 110, 120 + j * 30))
        return f
    rest = []
    for i in range(6):
        b = 1 if i in (2, 3) else 0
        rest.append(frame(P(hy=40 + b, neck=(34, 30 + b), ff=(38, 46), bf=(28, 46), fk=(38, 40), bk=(30, 46), hand=(40, 36 + b),
                            sword=88, crouch=3, head_tilt=1, flut=1 + (i % 2), scarf=[(-3, 2), (-5, 5 + b), (-6, 8)]), motes(i)))
    sh.add_anim('rest', rest, 5, True)
    # WAKE — from lying in the rain to standing: the first thing the player sees him do
    sh.add_anim('wake', [lie_o, lie_o,
        frame(P(hy=42, neck=(37, 34), ff=(38, 46), bf=(27, 46), fk=(38, 42), bk=(31, 46), hand=(42, 44), sword=170, crouch=4, head_tilt=1, flut=1)),
        frame(P(hy=41, neck=(35, 31), ff=(38, 46), bf=(27, 46), fk=(38, 41), bk=(31, 46), hand=(41, 42), sword=95, crouch=3, head_tilt=1)),
        frame(P(hy=39, neck=(33, 29), ff=(38, 46), bf=(28, 46), fk=(37, 40), bk=(29, 45), hand=(40, 39), sword=85, crouch=2)),
        frame(P(hy=37, neck=(33, 26), ff=(36, 46), bf=(28, 46), hand=(38, 35), sword=70, crouch=1)),
        frame(P(hy=36, neck=(33, 25), hand=(37, 33), sword=60)),
    ], 4, False)
    meta = sh.save()
    register('ilyan', meta)

    # child sprites for memory visions (Ilyan as a boy, Eda humming)
    kid = Sheet('children', 32, 32, (16, 31))
    def child(hair, dress, mask=False, hum=0, bob=0):
        c = Canvas(32, 32)
        c.rect(13, 22 + bob, 6, 8, dress)          # body
        c.rect(14, 29, 2, 2, C['boot1']); c.rect(17, 29, 2, 2, C['boot1'])
        c.rect(12, 14 + bob, 8, 8, hair)            # head
        c.rect(14, 16 + bob, 5, 5, C['skin1'])
        c.px(17, 18 + bob, C['hair0'])
        if hum:
            c.px(22, 12 - hum, C['gold2']); c.px(23, 11 - hum, C['gold2']); c.px(23, 13 - hum, C['gold2'])
        return outline(c.img)
    kid.add_anim('eda', [child(hexc('6b3b2a'), hexc('c9bc9a'), hum=h, bob=b) for h, b in ((0, 0), (1, 0), (2, 1), (1, 1))], 4, True)
    kid.add_anim('ilyan_child', [child(C['hair0'], C['cloak2'], bob=b) for b in (0, 0, 1, 1)], 4, True)
    register('children', kid.save())

if __name__ == '__main__':
    build()
    write_meta()
    print('player done')
