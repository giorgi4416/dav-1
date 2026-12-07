"""Memory of Eda: mem_bell — one drawn, animated shot (the memory's own dialogue plays over it in the world)."""
from build import Shot, Layer
from films.memories_common import *

MUSIC = "res://assets/audio/music/memory.ogg"
TAIL = 0.0
SHOTS = [Shot('bell', 8.0, [Layer('bg', s3_bg), Layer('fig', firstbell_fig, region=(0, 0, 300, 216), anim=True, fps=12, dur=4.0, z=2), Layer('motes', lambda c, t: motes(c, t, (200, 10, 180, 190), '#f6d68c', n=12, seed=9, period=4.0), region=(196, 0, 188, 216), anim=True, fps=12, dur=4.0, loop=True, z=3)], cut='cut', in_t=0.1, keep=('#f6d68c',))]
