"""Builds a hand-drawn cinematic: python3 tools/drawn/build.py <film> [shot ...] [--preview DIR]

A film module (tools/drawn/films/<film>.py) lists SHOTS. Each shot has layers; a layer is either one
drawing (static) or a run of drawings at `fps` (animated). Drawings that repeat are held (stored once).
Each shot gets one palette; every layer is reduced to it and packed into an atlas, and the timeline
(captions, sounds, pans, transitions) is written to assets/drawn/<film>/film.json for the game's player.
"""
import sys, os, json, math, hashlib, importlib, multiprocessing as mp
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from paint import Canvas, make_palette, apply_palette, W, H, ease

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))


class Layer:
    def __init__(self, name, draw, region=(0, 0, W, H), anim=False, fps=12, dur=None, loop=False,
                 pan=None, z=0, start=0.0):
        self.name, self.draw, self.region = name, draw, region
        self.anim, self.fps, self.dur, self.loop = anim, fps, dur, loop
        self.pan, self.z, self.start = pan, z, start


class Shot:
    def __init__(self, id, dur, layers, captions=(), sfx=(), cut='fade', in_t=1.2, out_t=None, keep=(), ncol=32):
        self.id, self.dur, self.layers = id, dur, layers
        self.captions, self.sfx, self.cut, self.in_t, self.out_t = list(captions), list(sfx), cut, in_t, out_t
        self.keep, self.ncol = keep, ncol


_JOB = None
DRAFT = False


def _render(i):
    L = _JOB
    x, y, w, h = L.region
    c = Canvas(w, h, ox=x, oy=y)
    t = i / L.fps if L.anim else 0.0
    L.draw(c, t)
    return c.image()


def render_layer(L, pool):
    global _JOB
    _JOB = L
    n = max(1, int(math.ceil((L.dur or 0) * L.fps))) if L.anim else 1
    if n == 1:
        return [_render(0)]
    idx = [0, n // 2, n - 1] if DRAFT else range(n)
    with mp.get_context('fork').Pool(4) as p:
        return p.map(_render, idx)


def composite(shot, frames_by_layer, pick):
    out = np.zeros((H, W, 3), np.float32)
    for L in sorted(shot.layers, key=lambda l: l.z):
        fr = frames_by_layer[L.name]
        col, a = fr[min(len(fr) - 1, pick(len(fr)))]
        x, y, w, h = L.region
        x0, y0 = max(0, x), max(0, y)
        x1, y1 = min(W, x + w), min(H, y + h)
        if x1 <= x0 or y1 <= y0:
            continue
        cc = col[y0 - y:y1 - y, x0 - x:x1 - x]
        aa = a[y0 - y:y1 - y, x0 - x:x1 - x][..., None]
        out[y0:y1, x0:x1] = out[y0:y1, x0:x1] * (1 - aa) + cc * aa
    return out


def pack(images, maxw=1024):
    """Shelf-pack images into a sheet no taller than 4096 (older phone GPUs); returns (sheet, rects)."""
    for w in (maxw, 2048, 4096):
        sheet, rects = _pack(images, max(w, maxw))
        if sheet.size[1] <= 4096:
            break
    return sheet, rects


def _pack(images, maxw):
    order = sorted(range(len(images)), key=lambda i: -images[i].size[1])
    rects = [None] * len(images)
    x = y = shelf = 0
    for i in order:
        w, h = images[i].size
        if x + w > maxw:
            x, y, shelf = 0, y + shelf, 0
        rects[i] = (x, y, w, h)
        x += w + 1
        shelf = max(shelf, h + 1)
    sheet = Image.new('RGBA', (maxw, max(1, y + shelf)), (0, 0, 0, 0))
    for im, r in zip(images, rects):
        sheet.paste(im, (r[0], r[1]))
    return sheet, rects


def build_shot(film, shot, outdir, preview=None):
    print('  shot', shot.id, flush=True)
    frames = {}
    for L in shot.layers:
        frames[L.name] = render_layer(L, None)
        print('    layer %-10s %d drawing(s)' % (L.name, len(frames[L.name])), flush=True)
    comps = [composite(shot, frames, f) for f in (lambda n: 0, lambda n: n // 2, lambda n: n - 1)]
    pal = make_palette(comps, shot.ncol, shot.keep)
    js = {'id': shot.id, 'dur': shot.dur, 'cut': shot.cut, 'in_t': shot.in_t, 'out_t': shot.out_t,
          'captions': shot.captions, 'sfx': shot.sfx, 'layers': []}
    for L in sorted(shot.layers, key=lambda l: l.z):
        uniq, seq, crops, keyof = [], [], [], {}
        for col, a in frames[L.name]:
            im = apply_palette(col, a, pal)
            bb = im.getbbox()
            if bb is None:
                bb = (0, 0, 1, 1)
            cr = im.crop(bb)
            k = hashlib.md5(cr.tobytes() + bytes(str(bb), 'ascii')).hexdigest()
            if k not in keyof:
                keyof[k] = len(uniq)
                uniq.append(cr)
                crops.append(bb)
            seq.append(keyof[k])
        sheet, rects = pack(uniq, 1024 if L.anim else max(64, uniq[0].size[0] + 2))
        fn = '%s_%s.png' % (shot.id, L.name)
        sheet.save(os.path.join(outdir, fn), optimize=True)
        x, y, w, h = L.region
        fr = [[r[0], r[1], r[2], r[3], x + bb[0], y + bb[1]] for r, bb in zip(rects, crops)]
        lj = {'name': L.name, 'tex': fn, 'frames': fr, 'fps': L.fps, 'loop': L.loop, 'start': L.start}
        if len(set(seq)) > 1:
            lj['seq'] = seq
        if L.pan:
            lj['pan'] = L.pan
        js['layers'].append(lj)
        print('    %-10s %d unique, sheet %dx%d' % (L.name, len(uniq), sheet.size[0], sheet.size[1]), flush=True)
    with open(os.path.join(cachedir(film), shot.id + '.json'), 'w') as f:
        json.dump(js, f)
    if preview:
        os.makedirs(preview, exist_ok=True)
        for k, pick in (('a', lambda n: 0), ('b', lambda n: n // 2), ('c', lambda n: n - 1)):
            im = Image.fromarray((np.clip(composite(shot, {L: [(np.asarray(apply_palette(c, a, pal))[..., :3] / 255.0, a) for c, a in v] for L, v in frames.items()}, pick), 0, 1) * 255).astype(np.uint8))
            im.resize((W * 3, H * 3), Image.NEAREST).save(os.path.join(preview, '%s_%s_%s.png' % (film, shot.id, k)))


def cachedir(film):
    d = os.path.join(ROOT, 'tools', 'drawn', 'cache', film)
    os.makedirs(d, exist_ok=True)
    return d


def main():
    args = sys.argv[1:]
    preview = None
    if '--preview' in args:
        i = args.index('--preview')
        preview = args[i + 1]
        del args[i:i + 2]
    global DRAFT
    if '--draft' in args:
        DRAFT = True
        args.remove('--draft')
    film = args[0]
    only = set(args[1:])
    mod = importlib.import_module('films.' + film)
    outdir = os.path.join(ROOT, 'assets', 'drawn', film)
    os.makedirs(outdir, exist_ok=True)
    print('film', film, flush=True)
    for shot in mod.SHOTS:
        if only and shot.id not in only:
            continue
        build_shot(film, shot, outdir, preview)
    shots = []
    for shot in mod.SHOTS:
        p = os.path.join(cachedir(film), shot.id + '.json')
        if os.path.exists(p):
            shots.append(json.load(open(p)))
    meta = {'id': film, 'music': mod.MUSIC, 'shots': shots, 'tail': getattr(mod, 'TAIL', 1.5)}
    with open(os.path.join(outdir, 'film.json'), 'w') as f:
        json.dump(meta, f, indent=0)
    print('wrote', os.path.join(outdir, 'film.json'), sum(s['dur'] for s in shots), 's')


if __name__ == '__main__':
    main()
