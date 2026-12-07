"""THE LAST HYMN — drawing toolkit for the hand-drawn cinematics.

Every picture is drawn shape by shape: silhouettes are authored as control points (smoothed with
Catmull-Rom curves), lit with hard cel bands, then finished by hand with brush strokes (folds, hair,
lines, highlights). The picture is painted at 3x and reduced to the game's 384x216 pixel grid with a
small fixed palette per shot, so every frame of a shot shares exactly the same colours.
"""
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

W, H = 384, 216
SS = 3


def hexc(c):
    if isinstance(c, str):
        c = c.lstrip('#')
        return tuple(int(c[i:i + 2], 16) / 255.0 for i in (0, 2, 4))
    return tuple(c)


def mix(a, b, t):
    a, b = hexc(a), hexc(b)
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def lerp(a, b, t):
    return a + (b - a) * t


def ease(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def ease_out(t):
    t = max(0.0, min(1.0, t))
    return 1 - (1 - t) ** 3


def ease_in(t):
    t = max(0.0, min(1.0, t))
    return t ** 3


def lerp_pts(a, b, t):
    """In-between two key drawings of the same shape (same number of control points)."""
    assert len(a) == len(b), (len(a), len(b))
    return [(p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t) for p, q in zip(a, b)]


def keys(t, frames):
    """Pose at time t from key drawings [(t0, pts0), (t1, pts1), ...] with eased in-betweens."""
    if t <= frames[0][0]:
        return frames[0][1]
    for (t0, a), (t1, b) in zip(frames, frames[1:]):
        if t <= t1:
            return lerp_pts(a, b, ease((t - t0) / max(1e-6, t1 - t0)))
    return frames[-1][1]


def keyv(t, frames):
    """Scalar value at time t from [(t0, v0), (t1, v1), ...] with eased in-betweens."""
    if t <= frames[0][0]:
        return frames[0][1]
    for (t0, a), (t1, b) in zip(frames, frames[1:]):
        if t <= t1:
            return lerp(a, b, ease((t - t0) / max(1e-6, t1 - t0)))
    return frames[-1][1]


def move(pts, dx=0.0, dy=0.0):
    return [(x + dx, y + dy) for x, y in pts]


def rot(pts, ang, cx, cy, sx=1.0, sy=1.0):
    c, s = math.cos(ang), math.sin(ang)
    out = []
    for x, y in pts:
        x, y = (x - cx) * sx, (y - cy) * sy
        out.append((cx + x * c - y * s, cy + x * s + y * c))
    return out


def flipx(pts, cx):
    return [(2 * cx - x, y) for x, y in pts]


def catmull(pts, closed=True, n=8):
    """Smooth curve through the control points."""
    if len(pts) < 3:
        return list(pts)
    P = list(pts)
    out = []
    m = len(P)
    rng = range(m) if closed else range(m - 1)
    for i in rng:
        p0 = P[(i - 1) % m] if closed else P[max(i - 1, 0)]
        p1 = P[i]
        p2 = P[(i + 1) % m] if closed else P[min(i + 1, m - 1)]
        p3 = P[(i + 2) % m] if closed else P[min(i + 2, m - 1)]
        for k in range(n):
            t = k / n
            t2, t3 = t * t, t * t * t
            x = 0.5 * ((2 * p1[0]) + (-p0[0] + p2[0]) * t + (2 * p0[0] - 5 * p1[0] + 4 * p2[0] - p3[0]) * t2 + (-p0[0] + 3 * p1[0] - 3 * p2[0] + p3[0]) * t3)
            y = 0.5 * ((2 * p1[1]) + (-p0[1] + p2[1]) * t + (2 * p0[1] - 5 * p1[1] + 4 * p2[1] - p3[1]) * t2 + (-p0[1] + 3 * p1[1] - 3 * p2[1] + p3[1]) * t3)
            out.append((x, y))
    if not closed:
        out.append(P[-1])
    return out


def _hash(i, seed):
    x = math.sin(i * 127.1 + seed * 311.7) * 43758.5453
    return x - math.floor(x)


def roughen(pts, amt, seed=0, closed=True):
    """Hand-cut edge: each point of the dense outline is nudged along its normal (stable per point,
    so a shape keeps the same edge from drawing to drawing and does not 'boil')."""
    if amt <= 0:
        return pts
    n = len(pts)
    out = []
    for i, (x, y) in enumerate(pts):
        a = pts[(i - 1) % n] if closed else pts[max(i - 1, 0)]
        b = pts[(i + 1) % n] if closed else pts[min(i + 1, n - 1)]
        tx, ty = b[0] - a[0], b[1] - a[1]
        l = math.hypot(tx, ty) or 1.0
        nx, ny = -ty / l, tx / l
        k = i // 2
        r = (_hash(k, seed) - 0.5) * 2 * amt * (0.6 + 0.4 * _hash(k + 77, seed))
        out.append((x + nx * r, y + ny * r))
    return out


def value_noise(h, w, cell, seed, aniso=1.0):
    rs = np.random.RandomState(seed)
    gh = max(2, int(h / (cell * aniso)) + 2)
    gw = max(2, int(w / cell) + 2)
    g = (rs.rand(gh, gw) * 255).astype(np.uint8)
    im = Image.fromarray(g).resize((w, h), Image.BICUBIC)
    return np.asarray(im).astype(np.float32) / 255.0


class Canvas:
    def __init__(self, w=W, h=H, ss=SS, bg=None, ox=0, oy=0):
        self.w, self.h, self.ss = w, h, ss
        self.ox, self.oy = ox, oy      # this canvas covers [ox, ox+w) x [oy, oy+h) of the picture
        self.W, self.H = w * ss, h * ss
        self.rgb = np.zeros((self.H, self.W, 3), np.float32)
        self.a = np.zeros((self.H, self.W), np.float32)
        if bg is not None:
            self.rgb[:] = hexc(bg)
            self.a[:] = 1.0
        self._noise = {}

    # ------------------------------------------------------------------ shapes
    def _sc(self, pts):
        s = self.ss
        return [((x - self.ox) * s, (y - self.oy) * s) for x, y in pts]

    def mask(self, pts, smooth=True, rough=0.0, seed=1, closed=True):
        """A silhouette from control points. Returns a float mask (0..1) at the working resolution."""
        P = catmull(pts, True) if smooth else list(pts)
        P = roughen(P, rough, seed)
        im = Image.new('L', (self.W, self.H), 0)
        ImageDraw.Draw(im).polygon(self._sc(P), fill=255)
        return np.asarray(im).astype(np.float32) / 255.0

    def ellipse_mask(self, cx, cy, rx, ry, rough=0.0, seed=1, ang=0.0):
        pts = [(cx + math.cos(a) * rx, cy + math.sin(a) * ry) for a in np.linspace(0, 2 * math.pi, 28, endpoint=False)]
        if ang:
            pts = rot(pts, ang, cx, cy)
        return self.mask(pts, smooth=True, rough=rough, seed=seed)

    def rect_mask(self, x0, y0, x1, y1):
        m = np.zeros((self.H, self.W), np.float32)
        s = self.ss
        x0, x1, y0, y1 = x0 - self.ox, x1 - self.ox, y0 - self.oy, y1 - self.oy
        m[max(0, int(y0 * s)):max(0, int(y1 * s)), max(0, int(x0 * s)):max(0, int(x1 * s))] = 1.0
        return m

    def stroke_mask(self, pts, w0, w1=None, smooth=True, closed=False, taper_in=0.0):
        """A tapered brush stroke along the points (width w0 at the start, w1 at the end, in pixels)."""
        if w1 is None:
            w1 = w0
        P = catmull(pts, closed, 6) if smooth and len(pts) > 2 else list(pts)
        n = len(P)
        if n < 2:
            return np.zeros((self.H, self.W), np.float32)
        left, right = [], []
        for i in range(n):
            a = P[max(i - 1, 0)]
            b = P[min(i + 1, n - 1)]
            tx, ty = b[0] - a[0], b[1] - a[1]
            l = math.hypot(tx, ty) or 1.0
            nx, ny = -ty / l, tx / l
            u = i / (n - 1)
            wd = lerp(w0, w1, u)
            if taper_in > 0 and u < taper_in:
                wd *= 0.25 + 0.75 * (u / taper_in)
            wd *= 0.5
            left.append((P[i][0] + nx * wd, P[i][1] + ny * wd))
            right.append((P[i][0] - nx * wd, P[i][1] - ny * wd))
        im = Image.new('L', (self.W, self.H), 0)
        d = ImageDraw.Draw(im)
        d.polygon(self._sc(left + right[::-1]), fill=255)
        r0 = max(w0, 0.3) * 0.5 * self.ss
        x, y = (P[0][0] - self.ox) * self.ss, (P[0][1] - self.oy) * self.ss
        if taper_in <= 0:
            d.ellipse((x - r0, y - r0, x + r0, y + r0), fill=255)
        return np.asarray(im).astype(np.float32) / 255.0

    # ------------------------------------------------------------------ painting
    def fill(self, m, col, alpha=1.0):
        c = np.array(hexc(col), np.float32)
        k = (m * alpha)[..., None]
        self.rgb = self.rgb * (1 - k) + c * k
        self.a = np.maximum(self.a, m * alpha)

    def poly(self, pts, col, rough=0.0, seed=1, smooth=True, alpha=1.0, clip=None):
        m = self.mask(pts, smooth, rough, seed)
        if clip is not None:
            m = m * clip
        self.fill(m, col, alpha)
        return m

    def stroke(self, pts, w0, col, w1=None, clip=None, alpha=1.0, smooth=True, taper_in=0.0):
        m = self.stroke_mask(pts, w0, w1, smooth, taper_in=taper_in)
        if clip is not None:
            m = m * clip
        self.fill(m, col, alpha)
        return m

    def noise(self, cell, seed, aniso=1.0):
        k = (cell, seed, aniso)
        if k not in self._noise:
            self._noise[k] = value_noise(self.H, self.W, cell * self.ss, seed, aniso)
        return self._noise[k]

    def shade(self, m, ramp, light=(-0.6, -0.8, 0.55), pillow=10.0, bias=0.0, noise=0.09, seed=3,
              cell=6.0, streak=0.0, flat=0.0):
        """Cel-light a form: its silhouette is 'inflated' into a soft relief, lit from `light`,
        and cut into the hard colour bands of `ramp` (darkest first). `noise` breaks the band edges
        like brush strokes; `streak` stretches that noise into long drawn strokes (cloth, hair)."""
        mm = Image.fromarray((np.clip(m, 0, 1) * 255).astype(np.uint8))
        r = max(1, int(pillow * self.ss))
        h1 = np.asarray(mm.filter(ImageFilter.GaussianBlur(r))).astype(np.float32) / 255.0
        h2 = np.asarray(mm.filter(ImageFilter.GaussianBlur(max(1, r // 3)))).astype(np.float32) / 255.0
        hgt = h1 * 0.7 + h2 * 0.3
        gy, gx = np.gradient(hgt)
        k = 40.0 * pillow / 10.0
        nx, ny, nz = -gx * k, -gy * k, np.ones_like(gx)
        ln = np.sqrt(nx * nx + ny * ny + nz * nz)
        L = np.array(light, np.float32)
        L = L / np.linalg.norm(L)
        d = (nx * L[0] + ny * L[1] + nz * L[2]) / ln
        d = d * (1 - flat) + flat * 0.5
        if noise > 0:
            nz_ = self.noise(cell * (1 + streak * 0.5), seed, 1.0 + streak * 2.5)
            d = d + (nz_ - 0.5) * 2 * noise
        d = d + bias
        n = len(ramp)
        # bands: darkest below 0.15, then evenly up to 0.95
        th = np.linspace(0.15, 0.85, n - 1) if n > 1 else []
        idx = np.zeros(d.shape, np.int32)
        for t in th:
            idx += (d > t)
        cols = np.array([hexc(c) for c in ramp], np.float32)
        out = cols[idx]
        k2 = np.clip(m, 0, 1)[..., None]
        self.rgb = self.rgb * (1 - k2) + out * k2
        self.a = np.maximum(self.a, m)
        return m

    def form(self, pts, ramp, rough=0.6, seed=1, clip=None, smooth=True, **kw):
        m = self.mask(pts, smooth, rough, seed)
        if clip is not None:
            m = m * clip
        self.shade(m, ramp, seed=seed + 11, **kw)
        return m

    def rim(self, m, col, dx, dy, width=1.0, alpha=1.0, rough=0.0, seed=5):
        """A rim of light on the edge of form m facing (dx, dy)."""
        s = width * self.ss
        ox, oy = int(round(-dx * s)), int(round(-dy * s))
        sh = np.roll(np.roll(m, oy, axis=0), ox, axis=1)
        edge = np.clip(m - sh, 0, 1)
        if rough > 0:
            edge = edge * (self.noise(3, seed) > (0.5 - rough * 0.5))
        self.fill(edge, col, alpha)
        return edge

    def inner_shadow(self, m, col, dx, dy, width=2.0, alpha=1.0):
        return self.rim(m, col, -dx, -dy, width, alpha)

    def outline(self, m, col, width=1.0, alpha=1.0):
        mm = Image.fromarray((np.clip(m, 0, 1) * 255).astype(np.uint8))
        k = int(width * self.ss) * 2 + 1
        dil = np.asarray(mm.filter(ImageFilter.MaxFilter(k))).astype(np.float32) / 255.0
        self.fill(np.clip(dil - m, 0, 1), col, alpha)

    def glow(self, cx, cy, radii, cols, alphas=None, rough=1.5, seed=9, sy=1.0, clip=None):
        """Light falling on a surface, in hard steps: concentric pools, largest first."""
        alphas = alphas or [1.0] * len(radii)
        for i, (r, c, a) in enumerate(zip(radii, cols, alphas)):
            m = self.ellipse_mask(cx, cy, r, r * sy, rough=rough * (r / 30 + 0.5), seed=seed + i)
            if clip is not None:
                m = m * clip
            self.fill(m, c, a)

    def gradient(self, top, bottom, y0=0, y1=None, steps=6, m=None, horizontal=False):
        """A banded sky or wall gradient (stepped, like painted pixel art)."""
        y1 = self.oy + self.h if y1 is None else y1
        for i in range(steps):
            t = i / max(1, steps - 1)
            c = mix(top, bottom, t)
            if horizontal:
                band = self.rect_mask(y0 + (y1 - y0) * i / steps, self.oy, y0 + (y1 - y0) * (i + 1) / steps + 1, self.oy + self.h)
            else:
                band = self.rect_mask(self.ox, y0 + (y1 - y0) * i / steps, self.ox + self.w, y0 + (y1 - y0) * (i + 1) / steps + 1)
            if m is not None:
                band = band * m
            self.fill(band, c)

    def darken(self, m, amt, tint=(0.05, 0.05, 0.12)):
        k = (np.clip(m, 0, 1) * amt)[..., None]
        self.rgb = self.rgb * (1 - k) + np.array(hexc(tint), np.float32) * k

    # ------------------------------------------------------------------ output
    def image(self):
        """The painting at 1x (RGBA, not yet reduced to the palette)."""
        rgb = (np.clip(self.rgb, 0, 1) * 255).astype(np.uint8)
        a = (np.clip(self.a, 0, 1) * 255).astype(np.uint8)
        im = Image.fromarray(np.dstack([rgb, a]), 'RGBA')
        # premultiplied box reduction
        pm = self.rgb * self.a[..., None]
        pim = Image.fromarray((np.clip(pm, 0, 1) * 255).astype(np.uint8))
        small = np.asarray(pim.resize((self.w, self.h), Image.BOX)).astype(np.float32) / 255.0
        sa = np.asarray(Image.fromarray(a).resize((self.w, self.h), Image.BOX)).astype(np.float32) / 255.0
        col = small / np.maximum(sa[..., None], 1e-4)
        return col, sa


def make_palette(images, n=32, keep=()):
    """One palette for a whole shot, from its composite pictures; `keep` colours (small bright accents:
    a flame, a tear, blood) are always in it."""
    stack = np.concatenate([(np.clip(c, 0, 1) * 255).astype(np.uint8).reshape(-1, 3) for c in images], 0)
    side = int(math.ceil(math.sqrt(len(stack))))
    pad = np.zeros((side * side, 3), np.uint8)
    pad[:len(stack)] = stack
    pad[len(stack):] = stack[0]
    im = Image.fromarray(pad.reshape(side, side, 3))
    q = im.quantize(colors=n, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    p = np.array(q.getpalette()[:n * 3], np.float32).reshape(-1, 3) / 255.0
    if keep:
        p = np.concatenate([p, np.array([hexc(k) for k in keep], np.float32)], 0)
    return p


def apply_palette(col, alpha, pal, hard_alpha=True):
    """Reduce a painted layer to the shot's palette (nearest colour, no dithering)."""
    h, w, _ = col.shape
    flat = col.reshape(-1, 3)
    # perceptual weighting
    wts = np.array([0.30, 0.59, 0.11], np.float32) ** 0.5
    d = ((flat[:, None, :] - pal[None, :, :]) * wts) ** 2
    idx = d.sum(-1).argmin(1)
    out = (pal[idx].reshape(h, w, 3) * 255).astype(np.uint8)
    a = alpha
    if hard_alpha:
        a = (alpha > 0.5).astype(np.float32)
    return Image.fromarray(np.dstack([out, (a * 255).astype(np.uint8)]), 'RGBA')
