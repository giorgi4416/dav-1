"""THE UNSUNG DAWN — the second ending, drawn and animated by hand. Words: Story.ENDINGS.unsung.lines."""
from build import Shot, Layer
from films.endings_common import *

MUSIC = "res://assets/audio/music/ending_unsung.ogg"
TAIL = 1.0

SHOTS = [
    Shot('u1_break', 9.0, [
        Layer('bg', heartwall_bg),
        Layer('fig', u1_strike, anim=True, fps=12, dur=7.5, z=2),
    ], captions=[(2.4, 8.6, "The Resonance Blade struck the Bell's heart, and the Last Bell broke.")], sfx=[(1.2, 'break'), (1.3, 'great_bell')],
        in_t=1.4, keep=('#fff4c8', '#f6c060', '#fff6d8', '#ffffff')),
    Shot('u2_weep', 10.5, [
        Layer('bg', lambda c, t: street_bg(c, t, 0.0)),
        Layer('fig', u2_near, anim=True, fps=12, dur=7.0, z=2),
    ], captions=[(0.8, 10.0, "Thirty years of grief came home at once. Orvela fell to its knees in the streets and wept.")], in_t=1.8),
    Shot('u3_slate', 9.5, [
        Layer('bg', slate_bg),
        Layer('fig', u3_slate, anim=True, fps=12, dur=8.5, z=2),
    ], captions=[(0.8, 9.0, "Maud read sixty-two names aloud. Tobiah's slate filled, and stayed full.")], in_t=1.4),
    Shot('u4_out', 8.5, [
        Layer('bg', morning_bg),
        Layer('fig', u4_candle, region=(100, 0, 100, 180), anim=True, fps=12, dur=8.0, z=2),
    ], captions=[(0.8, 8.0, "Eda's voice went out with the Bell, like a candle at morning.")], in_t=1.4, keep=('#ffc95e', '#fff4cc')),
    Shot('u5_sing', 10.0, [
        Layer('bg', lambda c, t: street_bg(c, t, 1.0)),
        Layer('fig', u5_near, region=(150, 60, 160, 156), anim=True, fps=12, dur=7.0, z=2),
    ], captions=[(1.0, 9.6, "Orvela wept for forty days. Then, slowly, it began to sing again.")], in_t=2.0),
    Shot('u6_kept', 9.5, [
        Layer('bg', lambda c, t: box_bg(c, t, 0.3)),
        Layer('fig', u6_ilyan, anim=True, fps=12, dur=7.0, z=2),
    ], captions=[(1.0, 9.0, "Every song but one. That one, Ilyan kept.")], in_t=1.6, keep=('#f0c870', '#fff0b0', '#c8964a', '#3f74e0')),
]
