"""Memory of Eda: mem_garden — one drawn, animated shot (the memory's own dialogue plays over it in the world)."""
from build import Shot, Layer
from films.memories_common import *

MUSIC = "res://assets/audio/music/memory.ogg"
TAIL = 0.0
SHOTS = [Shot('garden', 8.0, [Layer('bg', garden_bg), Layer('fig', garden_hand, region=(140, 40, 244, 176), anim=True, fps=12, dur=6.0, z=2), Layer('motes', lambda c, t: motes(c, t, (0, 60, 384, 150), '#e8ecd0', n=14, seed=7, period=4.0), region=(0, 50, 384, 166), anim=True, fps=12, dur=4.0, loop=True, z=3)], cut='cut', in_t=0.1, keep=('#e8ece0', '#e0c060'))]
