"""Memory of Eda: mem_rooftop — one drawn, animated shot (the memory's own dialogue plays over it in the world)."""
from build import Shot, Layer
from films.memories_common import *

MUSIC = "res://assets/audio/music/memory.ogg"
TAIL = 0.0
SHOTS = [Shot('rooftop', 8.0, [Layer('bg', rooftop_bg), Layer('fig', rooftop_kids, region=(100, 60, 180, 140), anim=True, fps=12, dur=4.0, z=2, loop=False), Layer('song', rooftop_song, region=(196, 50, 70, 100), anim=True, fps=12, dur=2.0, loop=True, z=3)], cut='cut', in_t=0.1, keep=('#fff0c0', '#ffcc90', '#fff0c8'))]
