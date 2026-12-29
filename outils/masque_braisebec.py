#!/usr/bin/env python3
"""Dessine le plan du sol de Braisebec : assets/textures/braisebec_sol.png (vue de dessus, 104 m, x vers la droite, z vers le bas).

Rouge = sentiers de cendre tassée ; vert = premières herbes et mousses ; bleu = scories et terre brûlée.
Lu par scenes/world/volcan_sol.gdshader et scripts/decor_braisebec.gd. Le volcan vient de scripts/relief.gd (RELIEFS).
"""
import pathlib

import numpy as np
from PIL import Image

N, L = 512, 104.0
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

# Même découpe de la côte que scripts/relief.gd (graine 23, criques 7,2) : rien ne pousse sur la pente de sable.
A, G = np.arctan2(Z, X), 23.0
crique = np.clip(.5 + .28 * np.sin(A * 3 + G) + .2 * np.sin(A * 5 + G * 2.3) + .12 * np.sin(A * 11 + G * 4.1), 0, 1) * 7.2
rive = np.hypot(X, Z) + crique

# Sentiers : demi-largeur, étapes (x, z).
SENTIERS = [
    (1.4, [(-33, 30), (-28, 25), (-28, 18), (-31, 11), (-34, 4)]),                     # de la grève à la forge
    (1.2, [(-30, -5), (-25, -9.5), (-21, -13), (-17, -19), (-13, -27), (-7, -33)]),    # la grotte, puis la stèle
    (.8, [(-3, -35), (4, -32), (11, -29.5), (19, -27), (26, -22), (31, -17)]),         # par le nord jusqu'au trésor
    (.7, [(35, -9), (35, 0), (32, 11), (27, 21), (23, 26)]),                           # la côte est
    (.9, [(-25, 27), (-17, 27), (-9, 26), (0, 26.5), (8, 28), (13, 31)]),              # entre le volcan et les orgues
]
PLACES = [(-35.5, -3.5, 7.6, 7.6), (-26, 23.5, 7, 6.5), (33.8, -13.8, 5.6, 5.6), (-4.6, -36, 3, 2.6)]
VOLCAN = (5.0, -.6)
# Bouches de lave et coulées : x, z, rayon brûlé.
FEUX = [(-17.4, -20.6, 4.5), (14.6, -22.7, 5), (13, 24, 5), (17, 30, 5), (20, 35, 5), (22, 39, 5), (33.8, -13.8, 8)]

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
terre = 1 - pente(39.5, 43, rive + ondule * 1.3)
usure *= 1 - pente(42.5, 45, rive + ondule)
pied = np.hypot(X - VOLCAN[0], Z - VOLCAN[1]) + ondule * 2.4
brule = np.maximum(1 - pente(25, 31.5, pied), .8 * pente(.56, .72, grand))
for x, z, r in FEUX:
    brule = np.maximum(brule, 1 - pente(r * .7, r * 1.3, np.hypot(X - x, Z - z) + ondule))
brule = np.clip(brule * (.25 + .75 * terre) - usure * .8, 0, 1)
herbe = np.clip(terre * pente(.5, .68, .6 * bruit(6) + .4 * bruit(2.2) + .15 * fin) - 1.5 * np.clip(usure - .1, 0, 1) - brule, 0, 1)
sortie = pathlib.Path(__file__).resolve().parent.parent / "assets" / "textures" / "braisebec_sol.png"
Image.fromarray((np.stack([usure, herbe, brule], -1) * 255).round().astype(np.uint8)).save(sortie)
print(sortie)
