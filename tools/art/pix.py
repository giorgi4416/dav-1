"""Tiny pixel-art toolkit used by every generator in THE LAST HYMN asset pipeline.
All drawing is aliased (no antialiasing) so output stays crisp in Godot with nearest filtering."""
import math, random, os, json
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
OUT = os.path.join(ROOT, 'assets')

def hexc(h, a=255):
    h = h.lstrip('#')
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)

OUTLINE = hexc('0d0a12')

def new(w, h):
    return Image.new('RGBA', (w, h), (0, 0, 0, 0))

class Canvas:
    def __init__(self, w, h):
        self.img = new(w, h)
        self.d = ImageDraw.Draw(self.img)
        self.w, self.h = w, h
    def px(self, x, y, c):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < self.w and 0 <= y < self.h:
            self.img.putpixel((x, y), c)
    def get(self, x, y):
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.img.getpixel((x, y))
        return (0, 0, 0, 0)
    def rect(self, x, y, w, h, c):
        if w <= 0 or h <= 0: return
        self.d.rectangle([int(x), int(y), int(x + w - 1), int(y + h - 1)], fill=c)
    def line(self, x0, y0, x1, y1, c, t=1):
        x0, y0, x1, y1 = [int(round(v)) for v in (x0, y0, x1, y1)]
        dx, dy = abs(x1 - x0), -abs(y1 - y0)
        sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
        err = dx + dy
        while True:
            if t <= 1: self.px(x0, y0, c)
            else:
                r = (t - 1) / 2.0
                for ox in range(-int(math.floor(r)), int(math.ceil(r)) + 1):
                    for oy in range(-int(math.floor(r)), int(math.ceil(r)) + 1):
                        self.px(x0 + ox, y0 + oy, c)
            if x0 == x1 and y0 == y1: break
            e2 = 2 * err
            if e2 >= dy: err += dy; x0 += sx
            if e2 <= dx: err += dx; y0 += sy
    def poly(self, pts, c):
        self.d.polygon([(int(round(x)), int(round(y))) for x, y in pts], fill=c)
    def ellipse(self, cx, cy, rx, ry, c):
        self.d.ellipse([int(round(cx - rx)), int(round(cy - ry)), int(round(cx + rx)), int(round(cy + ry))], fill=c)
    def circle_outline(self, cx, cy, r, c):
        self.d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=c)
    def paste(self, other, x, y):
        self.img.alpha_composite(other.img if isinstance(other, Canvas) else other, (int(x), int(y)))

def outline(img, color=OUTLINE, diag=False):
    """Add a 1px outline around opaque pixels (alpha > 0) of img; returns new image."""
    w, h = img.size
    src = img.load()
    out = img.copy()
    o = out.load()
    nb = [(1, 0), (-1, 0), (0, 1), (0, -1)]
    if diag: nb += [(1, 1), (-1, -1), (1, -1), (-1, 1)]
    for y in range(h):
        for x in range(w):
            if src[x, y][3] == 0:
                for dx, dy in nb:
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 200:
                        o[x, y] = color
                        break
    return out

def shade_ramp(c, k):
    r, g, b, a = c
    return (max(0, min(255, int(r * k))), max(0, min(255, int(g * k))), max(0, min(255, int(b * k))), a)

def lerp_c(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(4))

def dither_ok(x, y, level):
    """4x4 Bayer ordered dither: returns True if pixel should be 'on' for level 0..1"""
    bayer = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
    return (bayer[y % 4][x % 4] + 0.5) / 16.0 < level

class Sheet:
    """Collects animation frames of identical size into one atlas + metadata."""
    def __init__(self, name, fw, fh, origin):
        self.name, self.fw, self.fh, self.origin = name, fw, fh, origin
        self.frames = []
        self.anims = {}
    def add_anim(self, anim, frames, fps=10, loop=True):
        start = len(self.frames)
        self.frames.extend(frames)
        self.anims[anim] = {'start': start, 'count': len(frames), 'fps': fps, 'loop': loop}
    def save(self, folder='sprites', cols=None):
        n = len(self.frames)
        cols = cols or min(n, max(1, 2048 // self.fw))
        rows = (n + cols - 1) // cols
        atlas = new(cols * self.fw, rows * self.fh)
        for i, f in enumerate(self.frames):
            img = f.img if isinstance(f, Canvas) else f
            atlas.alpha_composite(img, ((i % cols) * self.fw, (i // cols) * self.fh))
        path = os.path.join(OUT, folder)
        os.makedirs(path, exist_ok=True)
        atlas.save(os.path.join(path, self.name + '.png'))
        return {'file': 'res://assets/%s/%s.png' % (folder, self.name), 'fw': self.fw, 'fh': self.fh,
                'cols': cols, 'origin': list(self.origin), 'anims': self.anims}

META = {}
def register(meta_name, meta):
    META[meta_name] = meta

def write_meta():
    """Sprite metadata is emitted as a GDScript constant so it ships inside the export without filters."""
    path = os.path.join(ROOT, 'scripts', 'data')
    os.makedirs(path, exist_ok=True)
    existing = {}
    fn = os.path.join(os.path.dirname(__file__), 'sprite_meta.json')
    if os.path.exists(fn):
        existing = json.load(open(fn))
    existing.update(META)
    json.dump(existing, open(fn, 'w'), indent=0, sort_keys=True)
    with open(os.path.join(path, 'sprite_meta.gd'), 'w') as f:
        f.write('# AUTO-GENERATED by tools/art/*.py — do not edit by hand.\nextends RefCounted\nconst DATA := ')
        f.write(json.dumps(existing, sort_keys=True))
        f.write('\n')

def save_img(img, rel):
    p = os.path.join(OUT, rel)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    (img.img if isinstance(img, Canvas) else img).save(p)
