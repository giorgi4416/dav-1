import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from paint import *

OUT = sys.argv[1]
SKIN = ['#1a1420', '#382a36', '#614a54', '#8f7378', '#bfa29f', '#e6cfc4']
VEIL = ['#07060c', '#121220', '#20213a', '#363a5c', '#5a6188']

c = Canvas(bg='#050409')
# a cold window light from the left: a faint shaft on the dark wall
c.poly([(40, 0), (110, 0), (170, 216), (70, 216)], '#0b0c18', smooth=False, rough=2, seed=2)
veil = [(214, 4), (262, 0), (320, 20), (352, 70), (366, 140), (372, 216), (232, 216), (236, 170), (248, 120), (250, 70), (232, 26)]
vm = c.form(veil, VEIL, rough=1.2, seed=3, light=(-0.9, -0.3, 0.3), pillow=22, streak=1.5, cell=6, bias=-0.1)
for pts in [[(260, 10), (300, 60), (318, 130), (322, 214)], [(256, 40), (276, 100), (284, 160), (290, 214)], [(330, 60), (346, 130), (352, 214)]]:
    c.stroke(pts, 2.2, VEIL[0], w1=1.0, clip=vm, alpha=0.9)
neck = [(212, 130), (238, 120), (244, 216), (204, 216), (214, 166)]
nm = c.form(neck, SKIN, rough=0.3, seed=5, light=(-0.9, -0.2, 0.4), pillow=8, bias=-0.2)
c.poly([(210, 128), (240, 118), (242, 150), (222, 146)], SKIN[0], clip=nm, rough=1.0, seed=6)       # shadow under the jaw
c.poly([(228, 146), (244, 140), (246, 216), (234, 216)], SKIN[1], clip=nm, rough=1.0, seed=7)
face = [(210, 30), (198, 44), (194, 60), (197, 68), (190, 82), (183, 94), (186, 97), (191, 98), (192, 103), (189, 105),
        (192, 108), (190, 111), (195, 117), (194, 124), (198, 131), (210, 134), (226, 128), (238, 118), (246, 96), (246, 40)]
fm = c.mask(face, smooth=True, rough=0.0)
c.shade(fm, SKIN[2:], light=(-0.8, -0.5, 0.5), pillow=14, noise=0.1, seed=8)
c.poly([(222, 40), (250, 40), (250, 120), (238, 118), (226, 128), (220, 112), (224, 92), (218, 70)], SKIN[2], clip=fm, rough=1.4, seed=11)
c.poly([(234, 44), (250, 44), (250, 112), (238, 116), (234, 92)], SKIN[1], clip=fm, rough=1.0, seed=12)
c.poly([(196, 66), (208, 63), (218, 68), (216, 80), (204, 82), (197, 76)], SKIN[3], clip=fm, rough=0.6, seed=13)
c.poly([(199, 71), (209, 69), (215, 73), (209, 77), (201, 77)], SKIN[2], rough=0.3, seed=14)
c.stroke([(198, 75), (205, 77.5), (212, 75.5)], 1.0, SKIN[0])
c.stroke([(196, 63), (205, 60), (215, 62)], 1.6, SKIN[1], w1=0.8)
c.poly([(200, 86), (214, 84), (218, 96), (206, 104), (198, 98)], SKIN[5], clip=fm, rough=1.0, seed=15)
c.poly([(185, 92), (191, 76), (195, 88), (192, 96)], SKIN[5], clip=fm, rough=0.4, seed=16)
c.poly([(190, 96), (195, 95), (196, 99), (191, 99)], SKIN[2], rough=0.3, seed=17)
c.poly([(190, 103.5), (197, 103), (198, 106.5), (191, 107)], '#9a5c62', rough=0.2, seed=18)
c.poly([(191, 108.5), (198, 108.5), (198, 112), (193, 112.5)], '#b67474', rough=0.2, seed=19)
c.stroke([(190.5, 107.5), (198, 107.8)], 0.9, SKIN[1])
c.poly([(196, 120), (208, 118), (210, 130), (200, 132)], SKIN[3], clip=fm, rough=1.0, seed=20)
c.rim(fm, SKIN[5], -1, -0.3, 1.0, alpha=0.9)
# hair under the veil, at the temple
hair = [(214, 26), (236, 18), (250, 34), (248, 64), (238, 48), (226, 36)]
c.form(hair, ['#0e0a0e', '#241a1e', '#3e2c2c'], rough=0.8, seed=21, light=(-0.9, -0.3, 0.3), pillow=4, streak=1.0)
# veil edge falling over the brow
edge = [(200, 22), (222, 6), (254, 8), (246, 22), (228, 28), (212, 34), (200, 40)]
c.form(edge, VEIL, rough=0.8, seed=22, light=(-0.9, -0.5, 0.3), pillow=4)

# the tear
c.stroke([(205, 79), (207, 90), (209, 102), (209, 112)], 1.3, '#dfe8ff', w1=0.8)
c.stroke([(205.5, 81), (207.5, 92)], 0.6, '#ffffff')

col, a = c.image()
pal = make_palette([col], 28, keep=('#e9f0ff', '#ffffff'))
apply_palette(col, a, pal).resize((1152, 648), Image.NEAREST).save(OUT)
