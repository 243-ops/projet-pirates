#!/usr/bin/env python3
"""Dessine le plan du sol de Mycélia : assets/textures/mycelia_sol.png (vue de dessus, 92 m, x vers la droite, z vers le bas).

Rouge = sentiers de boue ; vert = mousse ; bleu = terre noire et litière sous les géants.
Lu par scenes/world/sous_bois.gdshader et scripts/decor_mycelia.gd. Les falaises viennent de scripts/relief.gd (RELIEFS).
"""
import pathlib

import numpy as np
from PIL import Image

N, L = 512, 92.0
g = (np.arange(N) + .5) / N * L - L / 2
X, Z = np.meshgrid(g, g)
alea = np.random.default_rng(21)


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

# Même découpe de la côte que scripts/relief.gd (graine 46, criques 6,7) : rien ne pousse sur la pente de sable.
A, G = np.arctan2(Z, X), 46.0
crique = np.clip(.5 + .28 * np.sin(A * 3 + G) + .2 * np.sin(A * 5 + G * 2.3) + .12 * np.sin(A * 11 + G * 4.1), 0, 1) * 6.72
rive = np.hypot(X, Z) + crique

# Sentiers : demi-largeur, étapes (x, z).
SENTIERS = [
    (1.5, [(-39, -6), (-33, -5.5), (-27, -4.5), (-22, -3.5)]),                       # de la grève à l'arène
    (1.2, [(-17, -8), (-15, -13), (-13.5, -18), (-12.5, -23)]),                      # vers le hameau
    (1.1, [(-10, -21), (-5, -18.5), (0, -17), (3.4, -13.5), (3.8, -7), (4.4, 1.5)]),  # vers la rampe et le Grand Chapeau
    (.8, [(4.4, 1.5), (2.6, 6), (2.5, 12), (-1.5, 17), (-7, 20.5), (-10.5, 22.5)]),  # d'une butte à l'autre
    (.9, [(2, -16), (10, -14.5), (18, -15), (25, -15)]),                             # vers la stèle
    (.8, [(25, -14), (28, -8), (26, -3), (21.5, 1.5)]),                              # au bord de l'étang
    (.7, [(-20, 3), (-23, 10), (-24, 18), (-21, 27)]),                               # par la côte, au sud
]
PLACES = [(-18.7, -2.9, 6.8, 6.2), (-12.6, -25, 6.4, 5.6), (24.9, -14.9, 2.6, 2.6)]
# Pied des géants (positions tirées par ile_thematique.gd) : x, z, rayon du chapeau.
GEANTS = [(6.5, 6.2, 14), (1.8, 24.7, 4), (12.7, 7.9, 3.2), (-3.2, -15.8, 4.6), (6.8, 26, 3.9), (-18.9, 12.2, 2.3), (10.6, 16.4, 3.7), (-5.2, 5, 5), (-1, 12, 4.5),
    (3.1, -23, 3.6), (4.4, -29, 2.2), (4.6, -11.3, 2.7), (11.3, -22.5, 2.7), (-11.8, 12.9, 2), (.8, 30.8, 1.4), (14.9, 22.4, 1.4), (-17.3, 26.3, 1.6), (6.9, 16, 2.3),
    (-9.5, 7.6, 2.1), (10.5, -9.8, 1.5), (7.9, -18.1, 2.9), (-1.5, -5.2, 3), (8.2, -1, 1.6), (-14.4, 25.5, 1.6), (16.7, 11.1, 2.5), (26, -2.5, 1.6)]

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
terre = 1 - pente(35.6, 39, rive + ondule * 1.3)
usure *= 1 - pente(38, 41, rive + ondule)
noir = .75 * pente(.5, .68, grand)
for x, z, r in GEANTS:
    noir = np.maximum(noir, 1 - pente(r * .8, r * 1.35 + .8, np.hypot(X - x, Z - z) + ondule * 1.2))
noir = np.clip(noir * terre - usure, 0, 1)
mousse = np.clip(terre * (.35 + .65 * pente(.25, .5, grand + .25 * fin)) - 1.4 * np.clip(usure - .15, 0, 1) - noir * .75, 0, 1)
sortie = pathlib.Path(__file__).resolve().parent.parent / "assets" / "textures" / "mycelia_sol.png"
Image.fromarray((np.stack([usure, mousse, noir], -1) * 255).round().astype(np.uint8)).save(sortie)
print(sortie)
