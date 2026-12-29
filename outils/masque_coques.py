#!/usr/bin/env python3
"""Dessine le plan du sol du Cimetière des Coques : assets/textures/coques_sol.png (vue de dessus, 92 m, x vers la droite, z vers le bas).

Rouge = sentiers de sable tassé ; vert = dunes à oyats ; bleu = vase, algues et débris de coques.
Lu par scenes/world/coques_sol.gdshader et scripts/decor_coques.gd. Les épaves viennent de ile_thematique.gd (EPAVES).
"""
import pathlib

import numpy as np
from PIL import Image

N, L = 512, 92.0
g = (np.arange(N) + .5) / N * L - L / 2
X, Z = np.meshgrid(g, g)
alea = np.random.default_rng(57)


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

# Même découpe de la côte que scripts/relief.gd (graine 49, criques 5,76).
A, G = np.arctan2(Z, X), 49.0
crique = np.clip(.5 + .28 * np.sin(A * 3 + G) + .2 * np.sin(A * 5 + G * 2.3) + .12 * np.sin(A * 11 + G * 4.1), 0, 1) * 5.76
rive = np.hypot(X, Z) + crique

# Sentiers : demi-largeur, étapes (x, z).
SENTIERS = [
    (1.4, [(24, -23), (20, -19), (15, -15), (11, -11)]),                      # de la grève à l'arène
    (1.1, [(11, -11), (6, -5), (1, -1), (-3, 0), (-5, -2)]),                  # la brèche du galion
    (1.2, [(12, -10), (16.5, -5), (20, 0), (23, 6)]),                         # le camp d'Octave
    (1.0, [(21, 10), (14, 14), (7.5, 19), (2, 24)]),                          # la stèle
    (1.0, [(0, 23), (-6, 17), (-12, 11.5), (-18, 9), (-23, 8)]),              # les tombes
    (.8, [(-12, 11.5), (-6, 8), (-1, 4), (3, -2)]),
    (.9, [(9, -13), (3, -17), (-4, -17.5), (-9.4, -18)]),                     # la grotte
]
PLACES = [(23, 6.8, 7, 7), (-22.7, 7.7, 5.5, 5.5), (1.5, 24, 3.2, 3), (11.7, -11.2, 6.5, 6.5)]
# Coques échouées : x, z, demi-longueur, demi-largeur, cap.
COQUES = [(-8.5, -6.1, 14, 4.5, 118.6), (20, 25.8, 8, 3, -52), (15.5, -28, 7, 2.6, 68), (-25, 21, 6, 2.4, 40), (29.5, -13.5, 4, 2, 20)]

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
terre = 1 - pente(29.5, 32.5, rive + ondule * 1.3)
usure *= 1 - pente(33, 35, rive + ondule)
# La vase : au pied des coques, dans les creux, et la laisse d'algues le long de la rive.
vase = .85 * pente(.56, .7, .6 * bruit(5) + .4 * grand) * terre
vase = np.maximum(vase, .9 * (1 - pente(.5, 1.5, np.abs(rive - 31.6 + ondule * 1.2))) * pente(.3, .55, bruit(1.8)))
for x, z, a, b, cap in COQUES:
    t = np.radians(cap)
    s, o = (X - x) * np.sin(t) + (Z - z) * np.cos(t), (X - x) * np.cos(t) - (Z - z) * np.sin(t)
    vase = np.maximum(vase, 1 - pente(1.0, 1.45, np.hypot(s / a, o / b) + ondule * .12))
vase = np.clip(vase - usure * .7, 0, 1)
herbe = np.clip(terre * pente(.47, .64, .6 * bruit(6) + .4 * bruit(2.4) + .12 * fin) - 1.6 * np.clip(usure - .08, 0, 1) - vase, 0, 1)
sortie = pathlib.Path(__file__).resolve().parent.parent / "assets" / "textures" / "coques_sol.png"
Image.fromarray((np.stack([usure, herbe, vase], -1) * 255).round().astype(np.uint8)).save(sortie)
print(sortie)
