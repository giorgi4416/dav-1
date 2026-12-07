"""Memory of Eda: mem_choir — one drawn, animated shot (the memory's own dialogue plays over it in the world)."""
from build import Shot, Layer
from films.memories_common import *

MUSIC = "res://assets/audio/music/memory.ogg"
TAIL = 0.0
SHOTS = [Shot('choir', 8.0, [Layer('bg', choir_bg), Layer('fig', choir_fig, anim=True, fps=12, dur=2.0, loop=True, z=2), Layer('motes', lambda c, t: motes(c, t, (140, 0, 140, 210), '#c89070', n=12, seed=11, period=4.0), region=(130, 0, 160, 216), anim=True, fps=12, dur=4.0, loop=True, z=3)], cut='cut', in_t=0.1, keep=('#e86a50',))]
