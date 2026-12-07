"""Memory of Eda: mem_river — one drawn, animated shot (the memory's own dialogue plays over it in the world)."""
from build import Shot, Layer
from films.memories_common import *

MUSIC = "res://assets/audio/music/memory.ogg"
TAIL = 0.0
SHOTS = [Shot('river', 8.0, [Layer('bg', river_bg), Layer('fig', river_boat, anim=True, fps=12, dur=3.0, loop=True, z=2)], cut='cut', in_t=0.1, keep=('#f6c260', '#ffc95e', '#fff4cc'))]
