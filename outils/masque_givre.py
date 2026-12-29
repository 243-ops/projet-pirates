#!/usr/bin/env python3
"""Dessine le plan du sol de Dent-de-Givre : assets/textures/givre_sol.png (vue de dessus, 92 m, x vers la droite, z vers le bas).

Rouge = neige piétinée ; vert = bosquets de sapins et neige profonde ; bleu = neige maigre soufflée par le vent (herbe rase, cailloux).
Lu par scenes/world/glacier_sol.gdshader et scripts/decor_givre.gd. Les pics viennent de scripts/relief.gd (RELIEFS).
"""
import pathlib

import numpy as np
from PIL import Image

N, L = 512, 92.0
g = (np.arange(N) + .5) / N * L - L / 2
X, Z = np.meshgrid(g, g)
alea = np.random.default_rng(37)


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

rive = np.hypot(X, Z)

# Sentiers : demi-largeur, étapes (x, z).
SENTIERS = [
    (1.2, [(-15, 23), (-11, 17), (-7, 12), (-1, 10), (3, 9)]),                        # du camp à la grotte
    (.9, [(-15, 21), (-17, 17), (-18.6, 13.6)]),                                          # le trou de pêche
    (.9, [(-7, 12), (-10, 5), (-11, -3), (-14, -9), (-20, -11), (-26, -10)]),         # la stèle
    (.9, [(-14, -9), (-8, -16), (-3, -23), (2, -28)]),                                # l'épave
    (.8, [(-13, 26), (-5, 27), (3, 28), (9, 29.5), (15, 30)]),                        # la rampe et l'arène
]
PLACES = [(-15.1, 23.6, 5.6, 5.2), (4.1, -30.2, 4.5, 2.6), (-27.1, -10.2, 4, 4), (3, 9, 3, 2.4), (9.2, 29.6, 4.5, 3)]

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
terre = 1 - pente(34, 38, rive + ondule * 1.3)
usure *= 1 - pente(36, 39, rive + ondule)
lac = 1 - pente(8.2, 9.4, np.hypot(X + 23.1, Z - 6.4))
maigre = np.clip(pente(.52, .68, .7 * bruit(7) + .3 * bruit(2.4)) + pente(31, 36, rive + ondule * 2) * .8 - usure, 0, 1) * (1 - lac)
bois = np.clip(terre * pente(.47, .58, .75 * bruit(9) + .25 * bruit(3)) - 1.6 * usure - lac, 0, 1)
sortie = pathlib.Path(__file__).resolve().parent.parent / "assets" / "textures" / "givre_sol.png"
Image.fromarray((np.stack([usure, bois, maigre], -1) * 255).round().astype(np.uint8)).save(sortie)
print(sortie)
