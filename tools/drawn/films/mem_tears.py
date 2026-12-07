"""Memory of Eda: mem_tears — one drawn, animated shot (the memory's own dialogue plays over it in the world)."""
from build import Shot, Layer
from films.memories_common import *

MUSIC = "res://assets/audio/music/memory.ogg"
TAIL = 0.0
SHOTS = [Shot('tears', 8.0, [Layer('bg', tears_bg), Layer('fig', tears_fig, anim=True, fps=12, dur=2.4, loop=True, z=2)], cut='cut', in_t=0.1, keep=('#dfe8ff', '#e8f0ff', '#8aa4d0'))]
