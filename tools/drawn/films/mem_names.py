"""Memory of Eda: mem_names — one drawn, animated shot (the memory's own dialogue plays over it in the world)."""
from build import Shot, Layer
from films.memories_common import *

MUSIC = "res://assets/audio/music/memory.ogg"
TAIL = 0.0
SHOTS = [Shot('names', 8.0, [Layer('bg', names_bg), Layer('fig', names_eda, anim=True, fps=12, dur=2.0, loop=True, z=2)], cut='cut', in_t=0.1, keep=('#dfe8ff',))]
