"""Memory of Eda: mem_lullaby — one drawn, animated shot (the memory's own dialogue plays over it in the world)."""
from build import Shot, Layer
from films.memories_common import *

MUSIC = "res://assets/audio/music/memory.ogg"
TAIL = 0.0
SHOTS = [Shot('lullaby', 11.5, [Layer('bg', attic_bg), Layer('rain', attic_rain, region=(170, 44, 52, 52), anim=True, fps=12, dur=0.5, loop=True, z=1), Layer('fig', s6_fig, anim=True, fps=12, dur=11.0, z=2)], cut='cut', in_t=0.1, keep=('#ffc95e', '#fff4cc'))]
