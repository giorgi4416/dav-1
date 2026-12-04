"""Original score + sound effects for THE LAST HYMN, synthesized from scratch with numpy.
Every cue is built around EDA'S MELODY, the leitmotif Ilyan still remembers."""
import numpy as np, os, wave, subprocess, random

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
OUT = os.path.join(ROOT, 'assets', 'audio')
SR = 32000
rng = np.random.default_rng(1234)

def midi(n): return 440.0 * 2 ** ((n - 69) / 12.0)
def t_arr(d): return np.arange(int(d * SR)) / SR

def env_adsr(n, a, d, s, r, total):
    e = np.zeros(n)
    A, D, R = int(a * SR), int(d * SR), int(r * SR)
    hold = max(0, int(total * SR) - A - D)
    i = 0
    seg = min(A, n); e[:seg] = np.linspace(0, 1, A)[:seg]; i = seg
    seg = min(D, n - i); e[i:i + seg] = np.linspace(1, s, D)[:seg]; i += seg
    seg = min(hold, n - i); e[i:i + seg] = s; i += seg
    seg = min(R, n - i); e[i:i + seg] = np.linspace(s, 0, R)[:seg]
    return e

# ------------------------------------------------------------- instruments
def musicbox(f, dur=2.5, vel=0.5):
    t = t_arr(dur)
    parts = [(1, 1.0, 3.0), (2.0, 0.35, 5.0), (3.01, 0.12, 7.0), (4.2, 0.08, 9.0), (5.4, 0.04, 12)]
    y = sum(a * np.sin(2 * np.pi * f * k * t) * np.exp(-t * dk) for k, a, dk in parts)
    y *= np.minimum(1, t * 400)
    return y * vel

def bell(f, dur=6.0, vel=0.6):
    t = t_arr(dur)
    parts = [(0.5, 0.6, 0.5), (1.0, 1.0, 0.8), (1.183, 0.6, 1.0), (1.506, 0.4, 1.3), (2.0, 0.35, 1.6), (2.514, 0.25, 2.0), (2.662, 0.2, 2.4), (3.011, 0.15, 3.0), (4.166, 0.08, 4.0)]
    y = sum(a * np.sin(2 * np.pi * f * k * t + k) * np.exp(-t * dk) for k, a, dk in parts)
    y *= np.minimum(1, t * 300)
    return y * vel * 0.35

def formant_gain(freq, vowel='a'):
    F = {'a': [(700, 130, 1.0), (1220, 70, 0.5), (2600, 160, 0.25)], 'o': [(450, 80, 1.0), (800, 80, 0.5), (2830, 100, 0.12)],
         'u': [(325, 50, 1.0), (700, 60, 0.3), (2530, 170, 0.08)]}[vowel]
    g = 0.02
    for fc, bw, a in F:
        g += a / (1 + ((freq - fc) / bw) ** 2)
    return g

def choir(f, dur, vel=0.4, vowel='a', voices=3, atk=0.6, rel=1.2):
    t = t_arr(dur + rel)
    y = np.zeros_like(t)
    for v in range(voices):
        det = 1 + (v - (voices - 1) / 2) * 0.004
        vib = 1 + 0.006 * np.sin(2 * np.pi * (5.0 + v * 0.3) * t + v)
        ph = 2 * np.pi * np.cumsum(f * det * vib) / SR
        for k in range(1, 24):
            if f * k > 5000: break
            y += formant_gain(f * k * det, vowel) * np.sin(k * ph) / voices
    e = env_adsr(len(t), atk, 0.3, 0.85, rel, dur)
    return y * e * vel

def strings(f, dur, vel=0.3, atk=0.8, rel=1.2, bright=10):
    t = t_arr(dur + rel)
    y = np.zeros_like(t)
    for v in range(3):
        det = 1 + (v - 1) * 0.003
        vib = 1 + 0.004 * np.sin(2 * np.pi * 5.2 * t + v * 2)
        ph = 2 * np.pi * np.cumsum(f * det * vib) / SR
        for k in range(1, bright):
            y += np.sin(k * ph) / k / 3 * (0.85 ** k)
    return y * env_adsr(len(t), atk, 0.4, 0.8, rel, dur) * vel

def organ(f, dur, vel=0.3, atk=0.3, rel=0.8):
    t = t_arr(dur + rel)
    y = sum(a * np.sin(2 * np.pi * f * k * t) for k, a in ((0.5, 0.5), (1, 1), (2, 0.5), (3, 0.25), (4, 0.2), (6, 0.08), (8, 0.06)))
    trem = 1 + 0.03 * np.sin(2 * np.pi * 4.5 * t)
    return y * trem * env_adsr(len(t), atk, 0.2, 0.9, rel, dur) * vel * 0.4

def pluck(f, dur=1.5, vel=0.4):
    t = t_arr(dur)
    y = sum((0.7 ** k) * np.sin(2 * np.pi * f * (k + 1) * t) * np.exp(-t * (3 + k * 2)) for k in range(6))
    return y * np.minimum(1, t * 800) * vel

def drum(dur=0.8, f0=90, f1=38, vel=0.8, noise=0.2):
    t = t_arr(dur)
    f = f1 + (f0 - f1) * np.exp(-t * 18)
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 5)
    y += noise * rng.standard_normal(len(t)) * np.exp(-t * 30)
    return y * vel

def noise_band(dur, lo, hi, amp=1.0):
    n = int(dur * SR)
    x = rng.standard_normal(n)
    X = np.fft.rfft(x)
    fr = np.fft.rfftfreq(n, 1 / SR)
    m = np.exp(-((np.log(fr + 1) - np.log((lo + hi) / 2)) ** 2) / (2 * (np.log(hi / lo) / 2) ** 2))
    y = np.fft.irfft(X * m, n)
    return y / (np.abs(y).max() + 1e-9) * amp

def lowpass(x, fc):
    X = np.fft.rfft(x); fr = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(X / np.sqrt(1 + (fr / fc) ** 4), len(x))

def reverb(x, secs=2.8, mix=0.35, damp=3000):
    n = int(secs * SR)
    ir = rng.standard_normal(n) * np.exp(-np.arange(n) / SR * (6.9 / secs))
    ir = lowpass(ir, damp)
    ir[:int(0.02 * SR)] *= np.linspace(0, 1, int(0.02 * SR))
    ir /= np.sqrt((ir ** 2).sum())
    N = 1
    while N < len(x) + n: N *= 2
    wet = np.fft.irfft(np.fft.rfft(x, N) * np.fft.rfft(ir, N), N)[:len(x) + n]
    out = np.zeros(len(x) + n)
    out[:len(x)] += x * (1 - mix)
    out += wet * mix * 1.2
    return out

class Track:
    def __init__(self, length):
        self.L = int(length * SR)
        self.buf = np.zeros(self.L + SR * 12)
    def add(self, sig, at, gain=1.0):
        i = int(at * SR)
        if i >= len(self.buf): return
        seg = sig[:len(self.buf) - i]
        self.buf[i:i + len(seg)] += seg * gain
    def render(self, loop=True, rev=(2.8, 0.35)):
        y = reverb(self.buf, *rev) if rev else self.buf
        if loop:
            out = y[:self.L].copy()
            tail = y[self.L:]
            k = 0
            while k < len(tail):
                seg = tail[k:k + self.L]; out[:len(seg)] += seg; k += self.L
        else:
            out = y
            nz = np.nonzero(np.abs(out) > 1e-4)[0]
            out = out[:nz[-1] + 1] if len(nz) else out
        peak = np.abs(out).max() + 1e-9
        return out / peak * 0.85

def save(name, y, ogg=True):
    os.makedirs(os.path.dirname(os.path.join(OUT, name)), exist_ok=True)
    pcm = (np.clip(y, -1, 1) * 32767).astype(np.int16)
    wav_path = os.path.join(OUT, name + '.wav')
    with wave.open(wav_path, 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(pcm.tobytes())
    if ogg:
        subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', wav_path, '-c:a', 'libvorbis', '-q:a', '3', os.path.join(OUT, name + '.ogg')], check=True)
        os.remove(wav_path)

# ------------------------------------------------------------- EDA'S MELODY
# D dorian. (midi, beats). The phrase Ilyan cannot finish appears truncated in early cues.
EDA = [(69, 1), (74, 1), (76, .5), (77, .5), (76, 1), (74, 1), (72, 1), (74, 2),
       (69, 1), (72, 1), (74, .5), (76, .5), (77, 1), (79, 1), (77, .5), (76, .5), (74, 3)]
EDA_FIRST = EDA[:8]
CH_DM = [50, 57, 62, 65]; CH_BB = [46, 53, 58, 62]; CH_F = [41, 53, 57, 60]; CH_C = [48, 55, 60, 64]
CH_GM = [43, 55, 58, 62]; CH_A = [45, 52, 57, 61]

def place_melody(tr, mel, start, bpm, inst, gain=1.0, transpose=0):
    b = 60 / bpm; t = start
    for n, d in mel:
        if n: tr.add(inst(midi(n + transpose), d * b), t, gain)
        t += d * b
    return t

def music():
    # TITLE / "Hymn for Eda" — music box alone, then choir answers
    bpm = 66; b = 60 / bpm; L = 32 * b * 2
    tr = Track(L)
    t = place_melody(tr, EDA, 0.0, bpm, lambda f, d: musicbox(f, 2.4, 0.5))
    place_melody(tr, EDA, t + b, bpm, lambda f, d: musicbox(f, 2.4, 0.45))
    for i, ch in enumerate([CH_DM, CH_BB, CH_F, CH_C, CH_DM, CH_GM, CH_BB, CH_A]):
        for n in ch: tr.add(choir(midi(n), 7 * b, 0.10, 'o'), i * 8 * b, 1)
    tr.add(noise_band(L, 200, 900, 0.04), 0)
    save('music/title', tr.render(rev=(3.5, 0.45)))

    # SUNKEN PARISH — organ drone in rain, a far bell, fragments of the melody
    bpm = 56; b = 60 / bpm; L = 48 * b
    tr = Track(L)
    for i, ch in enumerate([CH_DM, CH_BB, CH_DM, CH_C, CH_DM, CH_GM]):
        for n in ch[:3]: tr.add(organ(midi(n), 7.5 * b, 0.22), i * 8 * b)
    for i in range(3): tr.add(bell(midi(50), 8, 0.6), (i * 16 + 2) * b)
    place_melody(tr, EDA_FIRST[:5], 18 * b, bpm, lambda f, d: musicbox(f, 2.2, 0.25))
    tr.add(noise_band(L, 1500, 7000, 0.10), 0)  # rain
    save('music/parish', tr.render())

    # ASHEN ORCHARD — slow strings, wind, sparse pentatonic plucks like falling ash
    bpm = 60; b = 60 / bpm; L = 48 * b
    tr = Track(L)
    for i, ch in enumerate([[45, 52, 60], [41, 48, 57], [43, 50, 59], [40, 47, 55], [45, 52, 60], [38, 45, 53]]):
        for n in ch: tr.add(strings(midi(n), 7.5 * b, 0.18, 2.0, 2.5, 7), i * 8 * b)
    r = random.Random(5)
    pent = [69, 72, 74, 76, 79, 81, 84]
    for k in range(26):
        tr.add(pluck(midi(r.choice(pent)), 2.0, 0.18), r.uniform(0, L - 2))
    place_melody(tr, EDA_FIRST, 24 * b, bpm, lambda f, d: pluck(f, 2.2, 0.25), transpose=-12 + 3)
    w = noise_band(L, 150, 600, 0.12) * (0.6 + 0.4 * np.sin(np.linspace(0, 6 * np.pi, int(L * SR))))
    tr.add(w, 0)
    save('music/orchard', tr.render(rev=(3.0, 0.4)))

    # GLASS RESERVOIR — glassy arpeggios, water drips, a deep held drone
    bpm = 72; b = 60 / bpm; L = 64 * b
    tr = Track(L)
    arps = [[64, 67, 71, 74], [62, 66, 69, 74], [60, 64, 67, 71], [62, 66, 69, 72]]
    for bar in range(16):
        ch = arps[(bar // 2) % 4]
        for s in range(8):
            n = ch[s % 4] + (12 if s >= 4 else 0)
            tr.add(M(musicbox(midi(n), 1.6, 0.11), bell(midi(n), 1.2, 0.08)), bar * 4 * b + s * 0.5 * b)
    tr.add(organ(midi(40), L - 2, 0.25, 3, 3), 0)
    r = random.Random(8)
    for k in range(30):
        f0 = r.uniform(900, 1800); t = t_arr(0.15)
        tr.add(np.sin(2 * np.pi * np.cumsum(f0 * np.exp(-t * 18)) / SR) * np.exp(-t * 30) * 0.25, r.uniform(0, L))
    save('music/reservoir', tr.render(rev=(4.0, 0.5)))

    # UNDERCHOIR — choir chords, unsettling clusters, bells far below
    bpm = 50; b = 60 / bpm; L = 40 * b
    tr = Track(L)
    for i, ch in enumerate([CH_DM, [46, 53, 58, 61], CH_GM, [45, 52, 56, 61], CH_DM]):
        for n in ch: tr.add(choir(midi(n), 7.5 * b, 0.12, 'a' if i % 2 == 0 else 'o', 3, 2.0, 2.0), i * 8 * b)
    for i in range(5): tr.add(bell(midi(38 + (i % 2) * 3), 7, 0.8), (i * 8 + 4) * b)
    place_melody(tr, EDA_FIRST, 8 * b, bpm, lambda f, d: choir(f, d * b * 0.9, 0.07, 'u', 2, 0.3, 0.8), transpose=-12)
    save('music/underchoir', tr.render(rev=(5.0, 0.55)))

    # THE LAST BELL — tolls and spectral voices; the full melody in a high, distant choir
    bpm = 48; b = 60 / bpm; L = 48 * b
    tr = Track(L)
    for i in range(6): tr.add(bell(midi(38), 9, 1.0), i * 8 * b); tr.add(bell(midi(45), 6, 0.4), i * 8 * b + 4 * b)
    place_melody(tr, EDA, 4 * b, bpm, lambda f, d: choir(f, d * b, 0.09, 'u', 3, 0.5, 1.2))
    tr.add(organ(midi(26), L - 3, 0.3, 4, 3), 0)
    save('music/lastbell', tr.render(rev=(6.0, 0.6)))

    # BOSS — ostinato strings, war drums, choir stabs
    bpm = 116; b = 60 / bpm; L = 32 * b
    tr = Track(L)
    ost = [50, 50, 53, 52, 50, 50, 55, 53]
    for bar in range(8):
        root = [0, 0, -2, -4, 0, 0, 3, -1][bar]
        for s, n in enumerate(ost):
            tr.add(strings(midi(n + root - 12), 0.45 * b, 0.35, 0.01, 0.15, 12), bar * 4 * b + s * 0.5 * b)
        for k in (0, 1.5, 2, 3, 3.5):
            tr.add(drum(0.6, 110 if k in (0, 2) else 150, 40, 0.8 if k in (0, 2) else 0.45, 0.3), bar * 4 * b + k * b)
        if bar % 2 == 0:
            for n in ([62, 65, 69] if bar % 4 == 0 else [58, 62, 65]):
                tr.add(choir(midi(n), 1.6 * b, 0.11, 'a', 3, 0.05, 0.6), bar * 4 * b)
    for i in range(4): tr.add(bell(midi(50), 4, 0.5), i * 8 * b)
    save('music/boss', tr.render(rev=(2.0, 0.25)))

    # FINAL — the melody itself as a battle hymn
    bpm = 104; b = 60 / bpm; L = 40 * b
    tr = Track(L)
    t = place_melody(tr, EDA, 4 * b, bpm, lambda f, d: choir(f, d * b, 0.13, 'a', 4, 0.05, 0.4))
    for bar in range(10):
        for k in (0, 1, 2, 2.5, 3):
            tr.add(drum(0.7, 100, 36, 0.7, 0.25), bar * 4 * b + k * b)
        ch = [CH_DM, CH_BB, CH_F, CH_C, CH_DM, CH_GM, CH_BB, CH_A, CH_DM, CH_DM][bar]
        for s in range(8):
            tr.add(strings(midi(ch[s % 3] - 12), 0.45 * b, 0.22, 0.01, 0.15, 10), bar * 4 * b + s * 0.5 * b)
        tr.add(bell(midi(ch[0]), 3, 0.5), bar * 4 * b)
    save('music/final', tr.render(rev=(2.6, 0.3)))

    # ENDING — music box and choir, the melody finally finished, resolving to D major
    bpm = 60; b = 60 / bpm; L = 40 * b
    tr = Track(L)
    t = place_melody(tr, EDA, 0, bpm, lambda f, d: musicbox(f, 2.5, 0.45))
    place_melody(tr, EDA, t + b, bpm, lambda f, d: choir(f, d * b, 0.1, 'o', 3, 0.3, 1.0))
    place_melody(tr, EDA, t + b, bpm, lambda f, d: musicbox(f, 2.5, 0.3), transpose=12)
    for i, ch in enumerate([CH_DM, CH_BB, CH_F, CH_C, [50, 57, 62, 66]]):
        for n in ch: tr.add(strings(midi(n), 7.5 * b, 0.14, 2.0, 3.0, 8), i * 8 * b)
    tr.add(bell(midi(62), 10, 0.6), 32 * b)
    save('music/ending', tr.render(loop=False, rev=(4.0, 0.45)))

    # MEMORY sting — the fragment, played once
    tr = Track(6)
    place_melody(tr, EDA_FIRST[:6], 0, 80, lambda f, d: musicbox(f, 2.0, 0.5))
    save('music/memory', tr.render(loop=False, rev=(3.0, 0.5)))

def prologue():
    """The opening cinematic score. Section times are mirrored in scripts/cinematic/prologue.gd."""
    L = 88.0
    tr = Track(L)
    # S1 (0-15) Orvela before: distant bell, warm strings, a hint of the melody
    tr.add(bell(midi(38), 9, 0.7), 0.8)
    for i, ch in enumerate([[50, 57, 62, 66], [43, 55, 59, 62], [45, 52, 57, 61]]):
        for n in ch: tr.add(strings(midi(n), 4.6, 0.13, 1.5, 1.6, 8), 2.0 + i * 4.4)
    place_melody(tr, EDA_FIRST[:5], 5.0, 66, lambda f, d: musicbox(f, 2.0, 0.22))
    # S2 (15-28) the Great Silence: minor organ, rain, a lone toll
    for i, ch in enumerate([CH_DM, CH_BB, [45, 52, 57, 60]]):
        for n in ch[:3]: tr.add(organ(midi(n), 4.2, 0.2, 0.8, 1.0), 15.0 + i * 4.2)
    tr.add(noise_band(13, 1500, 7000, 0.07), 15.0)
    tr.add(bell(midi(43), 6, 0.5), 21.0)
    # S3 (28-46) building the Bell: hammer-like drums, rising choir, THE FIRST RING at 40
    for k in range(10):
        tr.add(drum(0.5, 160, 70, 0.35 + k * 0.03, 0.5), 29.0 + k * 1.05)
    for n in [38, 45, 50, 53]:
        tr.add(choir(midi(n), 9.0, 0.08, 'o', 3, 4.0, 1.0), 31.0)
    tr.add(bell(midi(26), 12, 1.6), 40.0)
    tr.add(bell(midi(38), 10, 1.0), 40.0)
    tr.add(drum(2.0, 70, 24, 1.0, 0.6), 40.0)
    tr.add(noise_band(4.0, 80, 600, 0.25) * np.exp(-t_arr(4.0) * 1.2), 40.0)
    tr.add(organ(midi(38), 5.0, 0.12, 1.0, 2.0), 41.5)   # the hollow, peaceful aftermath
    # S4 (46-66) Ilyan and Eda: the whole melody on the music box, a warm pad underneath
    place_melody(tr, EDA, 47.0, 54, lambda f, d: musicbox(f, 2.6, 0.5))
    for i, ch in enumerate([CH_DM, CH_BB, CH_F, CH_C, CH_DM]):
        for n in ch[1:]: tr.add(strings(midi(n), 3.9, 0.07, 1.2, 1.4, 6), 47.0 + i * 3.9)
    # S5 (66-78) the bell returns; the song breaks apart
    tr.add(bell(midi(26), 10, 1.2), 66.0)
    tr.add(bell(midi(38), 8, 0.8), 66.0)
    frag = [(69, 1), (0, 1.5), (74, 1), (0, 2), (76, 0.5), (0, 2.5), (77, 1)]
    place_melody(tr, frag, 68.0, 60, lambda f, d: musicbox(f * 0.995, 2.4, 0.35))
    # S6 (78-88) silence, one far toll, the pilgrim wakes
    tr.add(bell(midi(38), 8, 0.35), 80.5)
    save('music/prologue', tr.render(loop=False, rev=(3.5, 0.45)))

def M(*a):
    n = max(len(x) for x in a)
    y = np.zeros(n)
    for x in a: y[:len(x)] += x
    return y

def sfx():
    def S(name, y, rev=None):
        if rev: y = reverb(y, *rev)
        y = y / (np.abs(y).max() + 1e-9) * 0.9
        save('sfx/' + name, y, ogg=False)
    t = t_arr
    def swish(d, f0, f1, amp=1.0):
        n = noise_band(d, f0, f1, 1.0)
        tt = t(d)
        e = np.sin(np.pi * np.minimum(1, tt / d)) ** 2
        return n * e * amp
    S('swing1', swish(0.18, 900, 4000)); S('swing2', swish(0.2, 700, 3500)); S('swing3', M(swish(0.28, 400, 3000), drum(0.28, 140, 60, 0.3, 0)[:int(0.28 * SR)]))
    S('heavy', M(swish(0.4, 300, 2500), bell(midi(62), 0.4, 0.4)[:int(0.4 * SR)]))
    hit = drum(0.25, 220, 70, 0.8, 0.9) + noise_band(0.25, 2000, 6000, 0.3) * np.exp(-t(0.25) * 30)
    S('hit', hit)
    S('enemy_hurt', M(drum(0.3, 300, 120, 0.6, 0.5), choir(midi(52), 0.2, 0.3, 'u', 1, 0.01, 0.1)[:int(0.3 * SR)]))
    S('parry', M(bell(midi(86), 1.2, 1.0), bell(midi(93), 1.2, 0.5), noise_band(1.2, 3000, 8000, 0.2) * np.exp(-t(1.2) * 20)), (1.5, 0.3))
    S('dodge', swish(0.25, 300, 1500, 0.8))
    S('jump', M(swish(0.12, 500, 2000, 0.6), drum(0.12, 200, 120, 0.2, 0)))
    S('land', drum(0.15, 120, 50, 0.7, 0.6))
    S('step', noise_band(0.05, 300, 1500) * np.exp(-t(0.05) * 60))
    S('hurt', M(drum(0.35, 160, 50, 0.8, 0.6), strings(midi(49), 0.2, 0.4, 0.01, 0.1, 12)[:int(0.35 * SR)]))
    S('death', M(bell(midi(38), 3.0, 1.0), choir(midi(50), 1.5, 0.4, 'o', 3, 0.2, 1.4)[:int(3.0 * SR)]), (3, 0.5))
    vig = np.zeros(int(3 * SR))
    for i, n in enumerate([62, 69, 74, 78]):
        s = bell(midi(n), 2.4, 0.6); k = int(i * 0.12 * SR); vig[k:k + len(s)] += s[:len(vig) - k]
    S('checkpoint', vig, (2.5, 0.4))
    pk = np.zeros(int(1.4 * SR))
    for i, n in enumerate([74, 79, 86]):
        s = musicbox(midi(n), 1.0, 0.6); k = int(i * 0.08 * SR); pk[k:k + len(s)] += s[:len(pk) - k]
    S('pickup', pk, (1.5, 0.3))
    S('ui_move', musicbox(midi(81), 0.15, 0.6)); S('ui_ok', M(musicbox(midi(86), 0.4, 0.6), musicbox(midi(81), 0.4, 0.3))); S('ui_back', musicbox(midi(74), 0.3, 0.6))
    S('toll', bell(midi(57), 3.0, 1.0), (2.5, 0.4))
    S('great_bell', M(bell(midi(31), 7.0, 1.4), bell(midi(43), 6.0, 0.9), bell(midi(50), 4.0, 0.4), drum(1.5, 60, 25, 0.8, 0.3)), (4.0, 0.5))
    S('wave', M(bell(midi(69), 0.8, 0.8), swish(0.8, 800, 4000, 0.4)))
    S('break', M(drum(0.6, 90, 30, 1.0, 1.0), noise_band(0.6, 200, 2000, 0.6) * np.exp(-t(0.6) * 6)))
    S('gate', M(organ(midi(38), 1.2, 0.8, 0.05, 0.6)[:int(1.8 * SR)], noise_band(1.8, 100, 600, 0.3) * np.exp(-t(1.8) * 2)))
    S('heal', M(musicbox(midi(74), 1.5, 0.5), musicbox(midi(81), 1.5, 0.3)), (2, 0.4))
    S('dash', M(swish(0.22, 1200, 6000), bell(midi(88), 0.22, 0.3)[:int(0.22 * SR)]))
    S('splash', noise_band(0.5, 400, 3000) * np.exp(-t(0.5) * 9))
    S('shoot', M(swish(0.18, 1500, 5000, 0.5), pluck(midi(76), 0.18, 0.6)))
    S('slam', M(drum(0.9, 80, 28, 1.0, 0.8), noise_band(0.9, 60, 400, 0.8) * np.exp(-t(0.9) * 5)))
    S('roar', M(choir(midi(38), 1.5, 0.6, 'a', 4, 0.1, 0.6), choir(midi(44), 1.5, 0.4, 'o', 3, 0.1, 0.6)), (2.5, 0.4))
    S('blip', musicbox(midi(88), 0.05, 0.4))
    S('telegraph', M(bell(midi(93), 0.5, 0.7), bell(midi(94), 0.5, 0.5)))
    S('flame', noise_band(0.8, 200, 1200) * env_adsr(int(0.8 * SR), 0.05, 0.2, 0.6, 0.4, 0.4))
    S('glass', M(bell(midi(96), 0.8, 0.6), bell(midi(101), 0.6, 0.4)[:int(0.8 * SR)], noise_band(0.8, 4000, 9000, 0.2) * np.exp(-t(0.8) * 12)))
    S('door', M(organ(midi(31), 2.5, 0.9, 0.3, 1.0)[:int(3.5 * SR)], bell(midi(43), 3.5, 0.6)), (3, 0.5))
    S('memory', M(musicbox(midi(74), 2.0, 0.5), musicbox(midi(78), 2.0, 0.3)), (3, 0.5))
    S('boss_die', M(bell(midi(38), 5, 1.0), choir(midi(50), 3, 0.5, 'o', 3, 0.2, 2)[:int(5 * SR)]), (4, 0.5))

def v4():
    """4.0: the opening film score 'The Man Who Remembers a Song', the cathedral menu, and new cues.
    Section times are mirrored in scripts/cinematic/opening.gd (OPENING_TIMES)."""
    t = t_arr
    def wind(d, amp=0.08):
        n = noise_band(d, 150, 900, 1.0)
        mod = 0.6 + 0.4 * np.sin(2 * np.pi * 0.11 * t(d)) * np.sin(2 * np.pi * 0.037 * t(d) + 1)
        return n * mod * amp
    def breath(d=1.4, amp=0.12):
        tt = t(d); e = np.sin(np.pi * np.minimum(1, tt / d)) ** 3
        return noise_band(d, 300, 2200, 1.0) * e * amp
    def clink(f=1900, amp=0.5):
        return M(bell(f, 0.9, amp), bell(f * 1.47, 0.6, amp * 0.5), noise_band(0.9, 3000, 8000, 0.15) * np.exp(-t(0.9) * 25))
    L = 80.0
    tr = Track(L)
    # S1 (0-12) silence -> wind, a metallic sound, a faint melody, breathing
    tr.add(wind(L, 0.05), 0.0)
    tr.add(clink(1500, 0.35), 3.0)
    place_melody(tr, EDA_FIRST[:4], 5.0, 50, lambda f, d: lowpass(musicbox(f, 2.0, 0.10), 1400))
    tr.add(breath(1.5, 0.10), 8.0); tr.add(breath(1.6, 0.12), 10.2)
    tr.add(strings(midi(38), 12.0, 0.05, 6.0, 4.0, 4), 8.0)
    # S2 (12-30) the stranger: low drone, a heartbeat, unease; head rises (14), hands (18), box (23)
    for i, ch in enumerate([[38, 45, 50], [36, 43, 50], [34, 41, 50]]):
        for n in ch: tr.add(strings(midi(n), 6.2, 0.06, 2.0, 2.0, 5), 12.0 + i * 6.0)
    for k in range(6): tr.add(drum(0.4, 70, 40, 0.18, 0.0), 14.5 + k * 2.4)
    tr.add(breath(1.4, 0.10), 16.4)
    tr.add(clink(1200, 0.25), 23.0)
    # S3 (30-50) the box plays; memory fragments — warm pad, a girl's voice humming the melody, it dissolves
    frag = [(69, 1), (74, 1), (76, .5), (77, .5), (0, 1.2), (76, 1)]
    place_melody(tr, frag, 30.0, 58, lambda f, d: musicbox(f * 0.996, 2.4, 0.42))
    for i, ch in enumerate([CH_DM, CH_BB, CH_F, CH_C]):
        for n in ch[1:]: tr.add(strings(midi(n), 4.4, 0.07, 1.4, 1.6, 7), 33.0 + i * 4.0)
    place_melody(tr, EDA[:8], 34.0, 62, lambda f, d: choir(f, d * 60 / 62 + 0.25, 0.20, 'a', 1, 0.08, 0.5))
    place_melody(tr, EDA[:8], 34.0, 62, lambda f, d: musicbox(f, 2.2, 0.16))
    tr.add(noise_band(3.0, 2000, 7000, 0.05) * np.linspace(0, 1, int(3 * SR)), 46.0)     # the memory tearing
    tr.add(clink(2600, 0.3), 48.6)
    # S4 (50-80) he stands, takes the box and the blade, walks toward the far light; the title
    tr.add(drum(0.5, 120, 60, 0.3, 0.4), 51.0)
    tr.add(clink(900, 0.35), 54.5)
    for i, ch in enumerate([CH_DM, CH_BB, CH_GM, CH_A]):
        for n in ch: tr.add(strings(midi(n), 4.2, 0.09 + i * 0.015, 1.5, 1.6, 8), 56.0 + i * 3.0)
    for n in [38, 45, 50, 57]:
        tr.add(choir(midi(n), 10.0, 0.08, 'o', 3, 1.2, 3.0), 67.5)
    tr.add(bell(midi(26), 12, 1.4), 67.5); tr.add(bell(midi(38), 10, 0.8), 67.5)
    place_melody(tr, EDA_FIRST[:5], 71.0, 60, lambda f, d: musicbox(f, 2.4, 0.3))
    save('music/opening', tr.render(loop=False, rev=(3.8, 0.45)))

    # MENU — a ruined cathedral: low organ drone, wind, far choir, the melody in fragments
    bpm = 52; b = 60 / bpm; L = 40 * b
    tr = Track(L)
    tr.add(wind(L, 0.035), 0)
    for i, ch in enumerate([CH_DM, CH_BB, CH_DM, CH_GM, CH_F]):
        for n in ch[:3]: tr.add(organ(midi(n), 7.6 * b, 0.12, 2.0, 2.0), i * 8 * b)
        for n in ch[1:]: tr.add(choir(midi(n + 12), 7.0 * b, 0.05, 'o', 2, 2.5, 2.5), i * 8 * b + 0.5)
    place_melody(tr, EDA_FIRST[:5], 4 * b, bpm, lambda f, d: musicbox(f, 2.4, 0.18))
    place_melody(tr, EDA[8:13], 24 * b, bpm, lambda f, d: musicbox(f, 2.4, 0.15))
    tr.add(bell(midi(26), 9, 0.35), 18 * b)
    save('music/menu', tr.render(rev=(4.5, 0.5)))

    def S(name, y, rev=None):
        if rev: y = reverb(y, *rev)
        y = y / (np.abs(y).max() + 1e-9) * 0.9
        save('sfx/' + name, y, ogg=False)
    # rope creak: two slow stretched-wood squeaks
    d = 1.2; tt = t(d)
    f = 180 + 90 * np.sin(2 * np.pi * 0.9 * tt)
    creak = np.sin(2 * np.pi * np.cumsum(f) / SR) * (np.sin(2 * np.pi * 23 * tt) > 0.2) * np.sin(np.pi * tt / d) ** 2
    S('rope_creak', M(lowpass(creak, 1800) * 0.6, noise_band(d, 400, 1600, 0.2) * np.sin(np.pi * tt / d)))
    # the great bell pulled by hand — enormous toll with a choir sting and a long shimmer
    S('bell_pull', M(bell(midi(26), 9.0, 1.6), bell(midi(38), 8.0, 1.0), bell(midi(45), 6.0, 0.5),
                     drum(1.8, 55, 22, 1.0, 0.4),
                     choir(midi(50), 5.0, 0.35, 'a', 4, 0.25, 3.0), choir(midi(57), 5.0, 0.3, 'a', 4, 0.25, 3.0),
                     choir(midi(62), 5.0, 0.22, 'o', 3, 0.35, 3.0)), (5.0, 0.55))
    # kindling a Vigil: a breath of air, a flame catching, the shrine bell and a rising chord
    vig = np.zeros(int(3.4 * SR))
    def put(sig, at):
        k = int(at * SR); vig[k:k + len(sig)] += sig[:len(vig) - k]
    put(noise_band(0.5, 300, 2500, 0.35) * np.linspace(0, 1, int(0.5 * SR)), 0.0)
    put(noise_band(0.9, 200, 1400, 0.4) * np.exp(-t(0.9) * 4), 0.45)
    for i, n in enumerate([62, 69, 74, 78, 81]):
        put(bell(midi(n), 2.4, 0.55), 0.5 + i * 0.11)
    put(choir(midi(62), 2.4, 0.25, 'o', 3, 0.3, 1.2), 0.6)
    S('kindle', vig, (2.8, 0.45))
    S('impact', M(drum(0.22, 260, 80, 0.9, 0.9), noise_band(0.22, 2500, 7000, 0.4) * np.exp(-t(0.22) * 26), bell(midi(91), 0.22, 0.2)))
    S('whoosh', noise_band(1.4, 200, 3000, 1.0) * np.sin(np.pi * np.minimum(1, t(1.4) / 1.4)) ** 2 * 0.6)
    S('menu_select', M(bell(midi(74), 1.2, 0.5), musicbox(midi(86), 0.8, 0.4)), (2.0, 0.35))

# ------------------------------------------------------------- 4.1: the three ending scores
# Times mirror scripts/cinematic/ending_film.gd: FACE 7, HIM 13, HANDS 18, ACT2 23, DAWN 57, TITLE 84, END 92.
CH_D = [50, 57, 62, 66]; CH_G = [43, 55, 59, 62]; CH_BBM = [46, 53, 58, 62]

def v41():
    t = t_arr
    def wind(d, amp=0.05):
        n = noise_band(d, 150, 900, 1.0)
        return n * (0.6 + 0.4 * np.sin(2 * np.pi * 0.11 * t(d))) * amp
    def clink(f=1900, amp=0.5):
        return M(bell(f, 0.9, amp), bell(f * 1.47, 0.6, amp * 0.5), noise_band(0.9, 3000, 8000, 0.15) * np.exp(-t(0.9) * 25))
    def pad(tr, chords, start, each, vel=0.07, inst='strings', bright=6):
        for i, ch in enumerate(chords):
            for n in ch:
                if inst == 'strings': tr.add(strings(midi(n), each + 0.6, vel, 1.4, 1.8, bright), start + i * each)
                elif inst == 'choir': tr.add(choir(midi(n), each + 0.6, vel, 'o', 3, 1.2, 1.8), start + i * each)
                else: tr.add(organ(midi(n), each + 0.6, vel, 1.0, 1.5), start + i * each)
    def rev_bell(f, d=3.0, vel=0.6):
        return np.flip(bell(f, d, vel)) * np.linspace(0.2, 1.0, int(d * SR))
    def intro(tr):
        # the Heart of the Bell: a held low D, wind of voices, the Bell's own song
        tr.add(organ(midi(26), 23.0, 0.10, 3.0, 3.0), 0.0)
        tr.add(organ(midi(38), 23.0, 0.06, 4.0, 3.0), 0.0)
        tr.add(wind(23.0, 0.035), 0.0)
        tr.add(bell(midi(26), 10, 0.9), 0.3); tr.add(bell(midi(50), 8, 0.4), 0.3)
        for n in [62, 65, 69]: tr.add(choir(midi(n), 9.0, 0.05, 'u', 4, 3.0, 3.0), 1.5)
        # 7: Eda's voice, alone, from far inside the Bell
        place_melody(tr, EDA_FIRST, 7.0, 56, lambda f, d: choir(f, d * 60 / 56 + 0.3, 0.17, 'a', 1, 0.1, 0.6))
        # 13: Ilyan — low strings under her
        for n in [38, 45]: tr.add(strings(midi(n), 6.0, 0.08, 2.0, 2.0, 4), 13.0)
        # 18: the hands reach — a rising swell, fingertips meet at ~21
        pad(tr, [CH_DM, CH_BB, CH_F], 17.5, 1.9, 0.06)
        tr.add(bell(midi(81), 3.0, 0.35), 21.0); tr.add(bell(midi(86), 3.0, 0.25), 21.15)
        tr.add(noise_band(2.0, 2000, 8000, 0.04) * np.linspace(0, 1, int(2 * SR)), 21.0)

    # ======================================================== THE KEEPER'S SILENCE
    L = 92.0
    tr = Track(L); intro(tr)
    pad(tr, [CH_DM, CH_DM], 23.0, 3.0, 0.06)
    for k in range(4): tr.add(drum(0.4, 70, 40, 0.16, 0.0), 23.5 + k * 1.5)
    tr.add(clink(1600, 0.35), 29.5); tr.add(clink(900, 0.45), 30.8)           # the mask slips, and lands
    place_melody(tr, EDA_FIRST, 32.0, 58, lambda f, d: strings(f, d * 60 / 58 + 0.4, 0.10, 0.3, 0.8, 5), transpose=-12)
    for i in range(8): tr.add(drum(0.5, 80, 40, 0.12 + i * 0.03, 0.1), 38.0 + i * 1.0)
    pad(tr, [CH_BB, CH_C, CH_DM], 38.0, 2.7, 0.06, 'choir')
    # 46: he steps into the Bell — the white
    tr.add(bell(midi(26), 12, 1.5), 46.0); tr.add(bell(midi(38), 10, 0.8), 46.0)
    tr.add(drum(1.8, 55, 22, 0.9, 0.4), 46.0)
    for n in [50, 57, 62, 66, 69]: tr.add(choir(midi(n), 8.0, 0.09, 'a', 4, 0.1, 4.0), 46.0)
    for n in [74, 78, 81]: tr.add(choir(midi(n), 8.0, 0.05, 'o', 2, 2.0, 3.0), 49.0)
    # 57: dawn on the Parish steps; the girl hums a tune she does not know she knows
    tr.add(wind(35.0, 0.02), 57.0)
    pad(tr, [CH_F, CH_C, CH_BB, CH_F], 58.0, 3.5, 0.05)
    place_melody(tr, EDA, 61.0, 62, lambda f, d: musicbox(f, 2.4, 0.34))
    # 72: the Bell rings — with a different voice (G, not D)
    tr.add(bell(midi(31), 12, 1.2), 72.0); tr.add(bell(midi(43), 9, 0.6), 72.0); tr.add(bell(midi(74), 6, 0.3), 72.05)
    pad(tr, [CH_G, CH_D], 73.0, 5.5, 0.06)
    # 84: title
    for n in CH_D: tr.add(choir(midi(n), 8.0, 0.07, 'o', 3, 1.0, 3.5), 84.0)
    tr.add(bell(midi(38), 9, 0.7), 84.0)
    save('music/ending_keeper', tr.render(loop=False, rev=(3.8, 0.45)))

    # ======================================================== THE UNSUNG DAWN
    tr = Track(L); intro(tr)
    for n in [74, 75, 81]: tr.add(strings(midi(n), 4.5, 0.05, 0.8, 1.0, 10), 23.0)     # her tears: a high, unresolved cluster
    for k in range(10): tr.add(drum(0.35, 90, 40, 0.12 + k * 0.05, 0.15), 27.0 + k * (0.55 - k * 0.025))
    for k in range(24): tr.add(strings(midi(38), 0.22, 0.10, 0.02, 0.1, 6), 27.0 + k * 0.2)
    # 32: the strike — the Bell breaks
    tr.add(drum(2.2, 60, 20, 1.2, 1.0), 32.0)
    tr.add(noise_band(3.0, 300, 9000, 0.9) * np.exp(-t(3.0) * 1.6), 32.0)
    for f in [midi(26), midi(26) * 1.13, midi(38) * 1.41, midi(50) * 0.94, midi(62) * 1.07, midi(74) * 1.33]:
        tr.add(bell(f, 9.0, 0.7), 32.0 + random.random() * 0.06)
    tr.add(rev_bell(midi(62), 4.0, 0.5), 34.0)
    for n in [50, 51, 57]: tr.add(choir(midi(n), 6.0, 0.06, 'u', 4, 1.0, 3.0), 33.0)
    # 38: her voice goes out like a candle — the phrase stops before it ends
    voice = Track(9.0)
    place_melody(voice, EDA_FIRST[:6], 0.0, 54, lambda f, d: choir(f, d * 60 / 54 + 0.25, 0.18, 'a', 1, 0.1, 0.5))
    v = voice.buf[:int(8.0 * SR)] * np.linspace(1.0, 0.0, int(8.0 * SR)) ** 1.5
    tr.add(lowpass(v, 2400), 38.0)
    tr.add(wind(11.0, 0.03), 46.0)
    tr.add(strings(midi(38), 10.0, 0.05, 3.0, 4.0, 3), 47.0)
    # 57: the city on its knees — thirty years of grief at once
    pad(tr, [CH_DM, CH_BB, CH_GM, CH_A], 57.0, 3.3, 0.07)
    for n in [57, 60, 62, 65]: tr.add(choir(midi(n), 12.0, 0.04, 'u', 5, 2.0, 3.0), 57.5)
    for k in range(8): tr.add(bell(midi(74 + [0, 3, 5, 7, 5, 3, 0, -2][k]), 2.2, 0.22), 64.0 + k * 0.8)     # sixty-two names
    # 70: the candle goes out
    tr.add(strings(midi(50), 6.0, 0.05, 1.0, 3.0, 3), 70.0)
    # 76: forty days later — the city sings again, a new hymn in F
    pad(tr, [CH_F, CH_C, CH_BB, CH_F], 76.0, 2.0, 0.08, 'choir')
    # 81: every song but one — that one, Ilyan kept
    place_melody(tr, EDA_FIRST[:5], 81.0, 58, lambda f, d: musicbox(f, 2.4, 0.34))
    for n in CH_F: tr.add(choir(midi(n), 8.0, 0.06, 'o', 3, 1.0, 3.5), 84.0)
    tr.add(bell(midi(41), 9, 0.6), 84.0)
    save('music/ending_unsung', tr.render(loop=False, rev=(3.8, 0.45)))

    # ======================================================== LULLABY
    tr = Track(L); intro(tr)
    tr.add(clink(2200, 0.3), 23.5)                                  # the lid of the music box
    place_melody(tr, EDA_FIRST, 24.0, 54, lambda f, d: musicbox(f * 0.985, 2.4, 0.38))   # he hums flat
    place_melody(tr, EDA_FIRST, 24.5, 54, lambda f, d: choir(f * 0.985, d * 60 / 54 + 0.2, 0.06, 'u', 1, 0.2, 0.6), transpose=-12)
    # 33: she remembers — she sings the high part
    place_melody(tr, EDA[8:], 33.0, 56, lambda f, d: choir(f, d * 60 / 56 + 0.3, 0.17, 'a', 1, 0.1, 0.6), transpose=12)
    place_melody(tr, EDA[8:], 33.0, 56, lambda f, d: musicbox(f * 0.985, 2.4, 0.22))
    pad(tr, [CH_DM, CH_BB, CH_F, CH_C], 33.0, 2.0, 0.05)
    # 40: the Bell turns — it gives back: reversed bells, names rising like small lights
    pad(tr, [CH_BB, CH_F, CH_C, CH_DM, CH_BB], 40.0, 2.0, 0.07)
    for k in range(5): tr.add(rev_bell(midi([62, 69, 74, 65, 70][k]), 2.5, 0.4), 39.5 + k * 2.0)
    for k in range(12): tr.add(musicbox(midi([74, 77, 79, 81, 84, 86][k % 6]), 1.6, 0.12), 41.0 + k * 0.7)
    # 50: their hands meet — D major
    pad(tr, [CH_G, CH_D], 50.0, 3.5, 0.08, 'choir')
    tr.add(bell(midi(74), 4, 0.4), 54.0); tr.add(bell(midi(81), 4, 0.3), 54.1)
    # 57: the Belfry roof at dawn — a duet
    tr.add(wind(35.0, 0.018), 57.0)
    pad(tr, [CH_D, CH_G, CH_BBM, CH_D, CH_G, CH_A, CH_D], 58.0, 3.6, 0.05)
    place_melody(tr, EDA, 60.0, 60, lambda f, d: musicbox(f * 0.99, 2.4, 0.28))
    place_melody(tr, EDA, 60.0, 60, lambda f, d: choir(f, d + 0.3, 0.13, 'a', 1, 0.1, 0.6), transpose=12)
    tr.add(bell(midi(38), 10, 0.6), 66.0)
    place_melody(tr, EDA[8:], 76.0, 60, lambda f, d: choir(f, d + 0.3, 0.10, 'a', 1, 0.1, 0.6), transpose=12)
    for n in CH_D: tr.add(choir(midi(n), 8.0, 0.07, 'o', 3, 1.0, 3.5), 84.0)
    tr.add(bell(midi(50), 9, 0.6), 84.0)
    save('music/ending_lullaby', tr.render(loop=False, rev=(3.8, 0.45)))

if __name__ == '__main__':
    import sys
    if 'sfx' in sys.argv or len(sys.argv) == 1: sfx(); print('sfx done')
    if 'music' in sys.argv or len(sys.argv) == 1: music(); print('music done')
    if 'prologue' in sys.argv or len(sys.argv) == 1: prologue(); print('prologue done')
    if 'v4' in sys.argv or len(sys.argv) == 1: v4(); print('v4 done')
    if 'v41' in sys.argv or len(sys.argv) == 1: v41(); print('v41 done')
