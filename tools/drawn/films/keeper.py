"""THE KEEPER'S SILENCE — the first ending, drawn and animated by hand. Words: Story.ENDINGS.keeper.lines."""
from build import Shot, Layer
from films.endings_common import *

MUSIC = "res://assets/audio/music/ending_keeper.ogg"
TAIL = 1.0
KEEP = ('#ffc95e', '#fff4cc', '#3f74e0', '#ffffff')

SHOTS = [
    Shot('k1_mask', 9.0, [
        Layer('bg', lambda c, t: (heart_bg(c, t), heart_light(c, t, ((0, 0.45), (5.0, 0.45), (8.0, 1.0)))), anim=True, fps=12, dur=8.0),
        Layer('fig', k1_hands, anim=True, fps=12, dur=6.0, z=2),
    ], captions=[(1.2, 8.6, "Ilyan set down his mask, and stepped into the Bell.")], in_t=2.2, keep=KEEP),
    Shot('k2_steps', 10.5, [
        Layer('bg', steps_bg),
        Layer('fig', k2_girl, anim=True, fps=12, dur=7.0, z=2),
    ], captions=[(1.0, 10.0, "At dawn, a girl woke on the steps of the Sunken Parish with no memory of how she came there.")], in_t=2.0, keep=KEEP),
    Shot('k3_candle', 10.5, [
        Layer('bg', k3_bg),
        Layer('fig', k3_hands, anim=True, fps=12, dur=9.0, z=2),
    ], captions=[(0.8, 10.0, "An old lamplighter gave her a candle. The girl hummed a tune she did not know she knew.")], in_t=1.4, keep=KEEP),
    Shot('k4_bell', 9.0, [
        Layer('bg', s4_bg),
        Layer('bell', s4_bell, anim=True, fps=12, dur=4.0, loop=True, z=2),
    ], captions=[(1.0, 8.6, "Every dawn, the Bell still rings. It rings with a different voice now.")], sfx=[(1.0, 'great_bell'), (5.0, 'great_bell')],
        in_t=1.6, keep=('#fff0c8', '#f2b478')),
    Shot('k5_whose', 8.0, [
        Layer('bg', lambda c, t: (heart_bg(c, t), heart_light(c, t, ((0, 0.9), (2.0, 0.9), (6.0, 0.25)), cool=round(min(1.0, t / 6.0) * 4) / 4)),
              anim=True, fps=12, dur=6.0),
        Layer('fig', k5_mask, z=2),
    ], captions=[(1.6, 7.6, "No one remembers whose.")], in_t=2.0, keep=KEEP),
]
