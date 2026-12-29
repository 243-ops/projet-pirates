#!/usr/bin/env python3
"""Dessine le plan du sol de l'Île Sablier : assets/textures/sablier_sol.png (vue de dessus, 160 m, x vers la droite, z vers le bas).

Rouge = pistes tassées ; vert = oasis ; bleu = reg (cailloux balayés par le vent) et éboulis au pied des buttes.
Lu par scenes/world/sablier_sol.gdshader et scripts/decor_sablier.gd. Les buttes viennent de relief.gd, les pierres d'ile_thematique.gd (GRES).
"""
import pathlib

import numpy as np
from PIL import Image

N, L = 640, 160.0
g = (np.arange(N) + .5) / N * L - L / 2
X, Z = np.meshgrid(g, g)
alea = np.random.default_rng(91)


def bruit(pas):
    n = int(L / pas) + 3
    v = alea.random((n, n))
    u, w = (X + L / 2) / pas, (Z + L / 2) / pas
    i, j = u.astype(int), w.astype(int)
    a, b = u - i, w - j
    a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b)
    return (v[j, i] * (1 - a) + v[j, i + 1] * a) * (1 - b) + (v[j + 1, i] * (1 - a) + v[j + 1, i + 1] * a) * b


def pente(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


grand, fin = .6 * bruit(8) + .4 * bruit(3.5), .5 * bruit(1.4) + .5 * bruit(.6)
ondule = (grand - .5) * 2.0 + (fin - .5) * 1.1

# Même découpe de la côte que scripts/relief.gd (graine 19, criques 11,52).
A, G = np.arctan2(Z, X), 19.0
crique = np.clip(.5 + .28 * np.sin(A * 3 + G) + .2 * np.sin(A * 5 + G * 2.3) + .12 * np.sin(A * 11 + G * 4.1), 0, 1) * 11.52
rive = np.hypot(X, Z) + crique

# Sentiers : demi-largeur, étapes (x, z).
SENTIERS = [
    (1.9, [(-50, -35), (-42, -29), (-34, -24), (-27, -19), (-18, -12)]),      # de la grève à l'arène, puis au Grand Sablier
    (1.5, [(14, 16), (17, 24), (19, 32), (21, 38)]),                          # le caravansérail
    (1.2, [(16, 43), (10, 45), (4, 45), (-1, 47)]),                           # l'oasis
    (1.2, [(5, -17), (6, -22), (2, -30), (-3, -39), (-6, -44)]),              # la grande butte
    (1.2, [(17, -6), (24, -9), (32, -12)]),                                   # le camp des pillards
    (1.0, [(-14, 13), (-20, 19), (-28, 23), (-36, 24)]),                      # la grande arche
]
PLACES = [(22, 41.5, 10, 10), (-26.5, -18.6, 9.5, 9.5), (35.7, -13, 6, 6), (0, 0, 19, 19)]
# Buttes : angle, distance, rayon. Pierres dressées : x, z, rayon.
BUTTES = [(262, 47, 18), (234, 60, 11), (172, 58, 9), (312, 54, 13), (330, 60, 8), (132, 56, 8)]
PIERRES = [(-40, 19, 5), (-28, 27, 5), (10, -56, 4), (21, -60, 4), (-41, 13, 4), (-45, 18, 3.5), (-37.5, 7.5, 3), (50, -8, 4), (54, 12, 4), (50.5, 17, 3), (6, 58, 4)]
MARE = (96, 40)

usure = np.zeros_like(X)
for demi, etapes in SENTIERS:
    p = np.array(etapes, float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    d = np.full_like(X, 1e9)
    for k in range(1, len(p) - 2):
        a, b, c, e = p[k - 1:k + 3]
        for t in np.linspace(0, 1, 31):
            q = .5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - e) * t * t + (3 * b - a - 3 * c + e) * t ** 3)
            d = np.minimum(d, (X - q[0]) ** 2 + (Z - q[1]) ** 2)
    usure = np.maximum(usure, 1 - pente(demi * .45, demi * 1.25, np.sqrt(d) + ondule * .8))
for x, z, a, b in PLACES:
    usure = np.maximum(usure, (1 - pente(.75, 1.12, np.hypot((X - x) / a, (Z - z) / b) + ondule * .18)) * .95)
terre = 1 - pente(64, 69, rive + ondule * 1.5)
usure *= 1 - pente(66, 70, rive + ondule)
usure *= .55 + .45 * pente(.35, .6, bruit(3))                                  # le sable recouvre les pistes par plaques
reg = pente(.55, .68, .7 * bruit(13) + .3 * grand) * terre
for angle, d, r in BUTTES:
    t = np.radians(angle)
    reg = np.maximum(reg, 1 - pente(1.0, 1.5, (np.hypot(X - np.cos(t) * d, Z - np.sin(t) * d) + ondule * 1.6) / r))
for x, z, r in PIERRES:
    reg = np.maximum(reg, 1 - pente(.6, 1.2, (np.hypot(X - x, Z - z) + ondule) / r))
t = np.radians(MARE[0])
eau = np.hypot(X - np.cos(t) * MARE[1], Z - np.sin(t) * MARE[1])
oasis = np.clip((1 - pente(11, 17, eau + ondule * 2.4)) - .7 * usure, 0, 1)
reg = np.clip(reg - usure * .6 - oasis, 0, 1)
herbe, vase = oasis, reg
sortie = pathlib.Path(__file__).resolve().parent.parent / "assets" / "textures" / "sablier_sol.png"
Image.fromarray((np.stack([usure, herbe, vase], -1) * 255).round().astype(np.uint8)).save(sortie)
print(sortie)
