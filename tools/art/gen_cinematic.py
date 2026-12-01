"""Art for the opening cinematic: townsfolk of Orvela, Eda and Ilyan as children (large, expressive),
the Mourning Bell, the family home, plus atmospheric fog and the Parish's stained glass."""
import math, random
from pix import *

H = hexc
SKIN = [H('6e4a3e'), H('a3735d'), H('c99a80')]
CLOTH = {
    'man':   [H('2c2533'), H('3f3548'), H('574a63')],
    'woman': [H('3d1a20'), H('63282b'), H('86393a')],
    'elder': [H('3a3a30'), H('55544a'), H('77766a')],
    'child': [H('2e3f57'), H('3a5170'), H('5a7893')],
    'worker': [H('3b2819'), H('5a3e27'), H('7a5a3a')],
}
HAIR = {'man': H('2a1e18'), 'woman': H('6b3b2a'), 'elder': H('b0aca4'), 'child': H('4a2c1c'), 'worker': H('1c1622')}

def person(kind, pose, t):
    """24x32 townsperson. pose: walk / stand / kneel / weep / pull / blank (forgotten: hands lowered, faceless)."""
    c = Canvas(24, 32)
    cl = CLOTH[kind]
    small = kind == 'child'
    top = 14 if small else 6
    bob = int(abs(math.sin(t * math.pi * 2)) * 1) if pose == 'walk' else 0
    if pose == 'kneel' or pose == 'weep':
        top += 7
    hx = 12
    # body / robe
    if pose in ('kneel', 'weep'):
        c.poly([(hx - 4, top + 6), (hx + 4, top + 6), (hx + 6, 31), (hx - 6, 31)], cl[1])
        c.poly([(hx - 2, top + 7), (hx + 2, top + 7), (hx + 3, 30), (hx - 2, 30)], cl[2])
    else:
        c.poly([(hx - 4, top + 6 + bob), (hx + 4, top + 6 + bob), (hx + 5, 28), (hx - 5, 28)], cl[1])
        c.line(hx + 2, top + 7 + bob, hx + 3, 27, cl[2])
        # legs
        s = int(math.sin(t * math.pi * 2) * 3) if pose in ('walk', 'pull') else 0
        c.rect(hx - 3 + s, 28, 2, 4, cl[0]); c.rect(hx + 1 - s, 28, 2, 4, cl[0])
    # head
    head_y = top + 2 + bob + (2 if pose == 'weep' and t % 0.5 < 0.25 else 0)
    hr = 2 if small else 3
    c.rect(hx - hr, head_y - hr, hr * 2 + 1, hr * 2 + 1, SKIN[1])
    c.rect(hx - hr, head_y - hr - 1, hr * 2 + 1, 2, HAIR[kind])
    if kind == 'woman':
        c.rect(hx - hr - 1, head_y - hr, 1, hr * 2 + 3, HAIR[kind])
    if pose != 'blank':
        c.px(hx + 1, head_y, SKIN[0])
    if pose == 'weep':
        c.px(hx + 1, head_y + 1, H('8fe0d6'))
    # arms
    ay = top + 8 + bob
    if pose == 'pull':
        r = int(math.sin(t * math.pi * 2) * 2)
        c.line(hx, ay, hx + 6 + r, ay - 8, cl[2], 2)
    elif pose == 'weep':
        c.line(hx - 1, ay, hx + 1, head_y + 1, cl[2], 2)
    elif pose == 'kneel':
        c.line(hx, ay, hx + 4, ay + 3, cl[2], 2)
    elif pose == 'reach':
        c.line(hx, ay, hx + 7, ay - 2, cl[2], 2)
    else:
        c.line(hx - 3, ay, hx - 4, ay + 7, cl[2], 2)
    return outline(c.img)

def kid(who, pose, t):
    """40x48 child characters for the home scene. who: eda / ilyan."""
    c = Canvas(40, 48)
    if who == 'eda':
        dress = [H('8a7f6a'), H('c9bc9a'), H('ebe2c8')]; hair = [H('4a2614'), H('6b3b2a'), H('8a5236')]
    else:
        dress = [H('172033'), H('25344d'), H('3a5170')]; hair = [H('15111b'), H('2c2335'), H('3a3045')]
    breath = 1 if math.sin(t * math.pi * 2) > 0.3 else 0
    sway = math.sin(t * math.pi * 2) * (1.6 if pose == 'hum' else 0.6)
    cx = 20
    # sitting figure (they sit on the floor by the window)
    c.poly([(cx - 7, 28), (cx + 7, 28), (cx + 11, 46), (cx - 11, 46)], dress[1])
    c.poly([(cx - 3, 29), (cx + 3, 29), (cx + 5, 45), (cx - 2, 45)], dress[2])
    c.line(cx - 11, 46, cx + 11, 46, dress[0])
    hx, hy = cx + int(round(sway)), 20 - breath
    # hair back
    c.ellipse(hx, hy, 7, 7, hair[1])
    if who == 'eda':
        for i in range(5): c.line(hx - 6 + i, hy, hx - 8 + i, hy + 12 + (i % 2), hair[0 if i % 2 else 1], 1)
    # face
    c.ellipse(hx + 1, hy + 1, 5, 5, SKIN[2]); c.ellipse(hx + 2, hy + 2, 3, 3, SKIN[2])
    c.rect(hx - 5, hy - 6, 11, 4, hair[1]); c.rect(hx - 4, hy - 7, 9, 2, hair[2])
    # eyes: closed (humming) or open
    if pose in ('hum',):
        c.line(hx + 1, hy + 1, hx + 2, hy + 1, hair[0]); c.line(hx + 4, hy + 1, hx + 5, hy + 1, hair[0])
        mo = 1 + int(abs(math.sin(t * math.pi * 4)) * 1.5)
        c.rect(hx + 3, hy + 4, 1, mo, H('5a2a2a'))
    else:
        c.px(hx + 2, hy + 1, hair[0]); c.px(hx + 5, hy + 1, hair[0])
        c.px(hx + 3, hy + 4, H('8a5a4a'))
    c.px(hx + 0, hy + 3, H('d98a80'))  # cheek
    # arms / music box
    box = None
    if pose == 'give':
        k = min(1.0, t * 2)
        ex = cx + 6 + int(k * 6)
        c.line(cx + 3, 31, ex, 32, dress[1], 2); box = (ex + 1, 31)
    elif pose == 'hold':
        c.line(cx - 3, 31, cx + 1, 34, dress[1], 2); c.line(cx + 4, 31, cx + 2, 34, dress[1], 2); box = (cx + 1, 33)
    elif pose == 'reach':
        c.line(cx + 3, 31, cx + 13, 27, dress[1], 2)
    elif pose == 'listen':
        c.line(cx - 4, 31, cx - 2, 38, dress[1], 2); c.line(cx + 4, 31, cx + 6, 36, dress[1], 2)
    else:
        c.line(cx - 4, 31, cx - 2, 38, dress[1], 2); c.line(cx + 4, 31, cx + 2, 38, dress[1], 2)
    if box:
        bx, by = box
        c.rect(bx - 3, by - 3, 7, 5, H('b38f3f')); c.rect(bx - 3, by - 4, 7, 1, H('ecd07a')); c.px(bx, by - 1, H('6b5326'))
    o = Canvas(40, 48); o.paste(outline(c.img), 0, 0)
    if pose == 'hum':
        # three little notes drifting up and away
        for k in range(3):
            ph = (t * 1.0 + k / 3.0) % 1.0
            nx, ny = hx + 9 + int(ph * 8), hy - 4 - int(ph * 14)
            a = int(255 * (1 - ph))
            o.px(nx, ny, (236, 208, 122, a)); o.px(nx + 1, ny, (236, 208, 122, a)); o.px(nx + 1, ny - 1, (236, 208, 122, a))
            o.px(nx + 1, ny - 2, (236, 208, 122, a))
    return o

def mourning_bell():
    c = Canvas(128, 128)
    BR = [H('1e140a'), H('3e2a14'), H('6a4a22'), H('9a7136'), H('c9a25a'), H('f0d08a')]
    c.rect(56, 0, 16, 10, BR[1]); c.ellipse(64, 6, 10, 6, BR[2]); c.ellipse(64, 6, 6, 3, BR[0])
    body = [(22, 112), (26, 52), (34, 26), (48, 14), (64, 10), (80, 14), (94, 26), (102, 52), (106, 112), (114, 120), (14, 120)]
    c.poly(body, BR[2])
    c.poly([(30, 110), (33, 54), (40, 30), (52, 18), (64, 14), (64, 110)], BR[3])
    c.poly([(40, 108), (42, 58), (48, 36), (56, 24), (60, 22), (58, 108)], BR[4])
    c.poly([(90, 30), (98, 54), (101, 110), (92, 110)], BR[1])
    for y, col in ((44, BR[5]), (47, BR[1]), (98, BR[5]), (101, BR[1])):
        c.line(26, y, 102, y, col)
    # engraved band of faceless figures
    for i in range(9):
        x = 30 + i * 8
        c.ellipse(x, 72, 2, 2, BR[1]); c.rect(x - 2, 75, 5, 8, BR[1])
    c.poly([(14, 118), (114, 118), (114, 123), (14, 123)], BR[0])
    o = outline(c.img)
    return o

def home_bg():
    c = Canvas(512, 216)
    W = [H('1a120c'), H('2a1d13'), H('3b2919'), H('4d3622')]
    for x in range(0, 512, 12):
        c.rect(x, 0, 12, 170, W[1] if (x // 12) % 2 else W[2])
        c.rect(x, 0, 1, 170, W[0])
    c.rect(0, 170, 512, 46, W[0]); c.rect(0, 170, 512, 2, W[3])
    for x in range(0, 512, 24): c.rect(x, 172, 1, 44, W[1])
    # window with moon and the distant bell tower
    wx, wy = 220, 40
    c.rect(wx - 4, wy - 4, 80, 92, W[0]); c.rect(wx, wy, 72, 84, H('1d2236'))
    c.ellipse(wx + 52, wy + 20, 8, 8, H('d9d6c8'))
    c.rect(wx + 14, wy + 40, 10, 44, H('121522')); c.poly([(wx + 12, wy + 40), (wx + 19, wy + 26), (wx + 26, wy + 40)], H('121522'))
    c.rect(wx + 35, wy, 2, 84, W[1]); c.rect(wx, wy + 41, 72, 2, W[1])
    for i in range(30): c.px(wx + random.Random(i).randint(1, 70), wy + random.Random(i * 7).randint(1, 50), H('8f93b0'))
    # moonlight shaft on the floor
    for y in range(170, 216):
        for x in range(wx - 10 + (y - 170), wx + 80 + (y - 170)):
            if dither_ok(x, y, 0.18): c.px(x, y, (120, 130, 170, 255))
    # bed, table, candle, shelf with toys
    c.rect(40, 130, 110, 40, W[2]); c.rect(40, 126, 110, 6, H('8a7f6a')); c.rect(40, 118, 12, 52, W[3])
    c.rect(360, 140, 70, 6, W[3]); c.rect(366, 146, 4, 24, W[2]); c.rect(420, 146, 4, 24, W[2])
    c.rect(392, 128, 4, 12, H('d9cca5'))
    c.rect(330, 70, 100, 4, W[3]); c.rect(340, 60, 8, 10, H('a8323a')); c.rect(360, 62, 10, 8, H('3a5170'))
    return c

def fog():
    c = Canvas(512, 72)
    rnd = random.Random(3)
    blobs = [(rnd.randint(0, 512), rnd.randint(20, 60), rnd.randint(40, 110), rnd.randint(10, 22)) for _ in range(26)]
    for y in range(72):
        for x in range(512):
            v = 0.0
            for bx, by, rx, ry in blobs:
                dx = min(abs(x - bx), 512 - abs(x - bx)) / rx
                dy = (y - by) / ry
                v += max(0.0, 1 - (dx * dx + dy * dy))
            v = min(1.0, v * 0.7) * min(1.0, y / 30)
            if v > 0 and dither_ok(x, y, v):
                c.px(x, y, (200, 205, 225, 255))
    return c

def stained_glass():
    sh = Sheet('glass', 32, 48, (16, 47))
    def win(t):
        c = Canvas(32, 48)
        st = [H('1c1a20'), H('3e3840'), H('57505a')]
        c.rect(4, 8, 24, 38, st[1]); c.poly([(4, 10), (16, 0), (28, 10)], st[1])
        cols = [H('6d1a22'), H('a8323a'), H('2f4a7a'), H('4f7ab0'), H('b38f3f'), H('ecd07a')]
        rnd = random.Random(5)
        for y in range(4, 44, 4):
            for x in range(7, 26, 4):
                if y < 10 and abs(x - 15) > (y - 2) * 1.2: continue
                col = cols[rnd.randint(0, 5)]
                lit = 0.65 + 0.35 * math.sin(t * 2 * math.pi + x * 0.3 + y * 0.2)
                col = tuple(int(v * lit) for v in col[:3]) + (255,)
                c.rect(x, y, 3, 3, col)
        c.rect(15, 4, 2, 40, st[0]); c.rect(6, 24, 20, 2, st[0])
        return Canvas(32, 48) if False else (lambda o: o)(_o(c))
    def _o(c):
        o = Canvas(32, 48); o.paste(outline(c.img), 0, 0); return o
    sh.add_anim('glass', [win(i / 4) for i in range(4)], 2)
    register('glass', sh.save('props'))

def build():
    s = Sheet('townsfolk', 24, 32, (12, 31))
    for kind in ('man', 'woman', 'elder', 'child', 'worker'):
        s.add_anim(kind + '_walk', [person(kind, 'walk', i / 4) for i in range(4)], 6)
        s.add_anim(kind + '_stand', [person(kind, 'stand', i / 2) for i in range(2)], 2)
        s.add_anim(kind + '_kneel', [person(kind, 'kneel', i / 2) for i in range(2)], 2)
        s.add_anim(kind + '_weep', [person(kind, 'weep', i / 4) for i in range(4)], 4)
        s.add_anim(kind + '_blank', [person(kind, 'blank', i / 2) for i in range(2)], 1)
        s.add_anim(kind + '_reach', [person(kind, 'reach', 0)], 1)
    s.add_anim('worker_pull', [person('worker', 'pull', i / 4) for i in range(4)], 5)
    register('townsfolk', s.save('sprites'))
    k = Sheet('kids', 40, 48, (20, 47))
    for who in ('eda', 'ilyan'):
        k.add_anim(who + '_idle', [kid(who, 'idle', i / 6) for i in range(6)], 4)
        k.add_anim(who + '_listen', [kid(who, 'listen', i / 6) for i in range(6)], 4)
        k.add_anim(who + '_hold', [kid(who, 'hold', i / 6) for i in range(6)], 4)
        k.add_anim(who + '_reach', [kid(who, 'reach', i / 4) for i in range(4)], 4)
    k.add_anim('eda_hum', [kid('eda', 'hum', i / 12) for i in range(12)], 8)
    k.add_anim('eda_give', [kid('eda', 'give', i / 5) for i in range(5)], 6, False)
    register('kids', k.save('sprites'))
    save_img(mourning_bell(), 'cinematic/mourning_bell.png')
    save_img(home_bg(), 'cinematic/home.png')
    save_img(fog(), 'fx/fog.png')
    stained_glass()

if __name__ == '__main__':
    build(); write_meta(); print('cinematic art done')
