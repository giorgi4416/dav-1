"""LULLABY — the third ending, drawn and animated by hand. Words: Story.ENDINGS.lullaby.lines."""
from build import Shot, Layer
from films.endings_common import *

MUSIC = "res://assets/audio/music/ending_lullaby.ogg"
TAIL = 1.0

SHOTS = [
    Shot('y1_open', 10.0, [
        Layer('bg', lambda c, t: box_bg(c, t, 0.7)),
        Layer('fig', y1_box, anim=True, fps=12, dur=6.0, z=2),
    ], captions=[(1.0, 9.6, "He did not raise the blade. He opened the music box, and hummed the part she had always waited for.")], in_t=2.0,
        keep=('#f0c870', '#fff0b0', '#c8964a')),
    Shot('y2_sing', 10.5, [
        Layer('bg', y2_bg),
        Layer('fig', y2_pair, anim=True, fps=12, dur=10.0, z=2),
    ], captions=[(1.0, 10.0, "She remembered. She sang the high part. He sang flat.")], in_t=1.6, keep=('#fff0c0', '#3f74e0')),
    Shot('y3_bell', 9.5, [
        Layer('bg', s4_bg),
        Layer('bell', s4_bell, anim=True, fps=12, dur=4.0, loop=True, z=2),
    ], captions=[(1.0, 9.0, "The Bell did not break. It turned. Each dawn, now, it does not take — it gives back.")],
        sfx=[(1.0, 'great_bell'), (5.0, 'great_bell')], in_t=1.6, keep=('#fff0c8', '#f2b478')),
    Shot('y4_name', 8.5, [
        Layer('bg', slate_bg),
        Layer('fig', y4_slate, anim=True, fps=12, dur=7.5, z=2),
    ], captions=[(0.8, 8.0, "One name each morning, so the city can bear to hold it.")], in_t=1.4),
    Shot('y5_roof', 13.0, [
        Layer('bg', roof_bg),
        Layer('fig', y5_pair, region=(140, 90, 150, 110), anim=True, fps=12, dur=5.5, z=2),
    ], captions=[(1.6, 7.4, "The first morning, the name was mine."), (8.0, 12.4, "— Eda")], in_t=2.2, keep=('#fff0c0', '#ffcc90')),
]
