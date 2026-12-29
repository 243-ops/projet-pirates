#!/usr/bin/env python3
"""Dessine le plan du sol du Haut-Perchoir : assets/textures/perchoir_sol.png (vue de dessus, 125 m, x vers la droite, z vers le bas).

Rouge = sentiers ; vert = pré ras ; bleu = éboulis moussus au pied des pitons.
Lu par scenes/world/sous_bois.gdshader et scripts/decor_perchoir.gd. Les falaises viennent de scripts/relief.gd (RELIEFS).
"""
import pathlib

import numpy as np
from PIL import Image

N, L = 640, 125.0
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
A, G = np.arctan2(Z, X), 26.0
crique = np.clip(.5 + .28 * np.sin(A * 3 + G) + .2 * np.sin(A * 5 + G * 2.3) + .12 * np.sin(A * 11 + G * 4.1), 0, 1) * 8.8
rive = np.hypot(X, Z) + crique

# Sentiers : demi-largeur, étapes (x, z).
SENTIERS = [
    (1.6, [(49, -11), (42, -9.5), (36, -8.5), (30, -7)]),                            # de la grève à l'arène
    (1.3, [(18, -4), (14, -2), (11.3, -.8)]),                                        # vers le souffle de l'arrivée
    (1.0, [(17, -11), (12, -15), (7, -18.5), (2.9, -21)]),                           # le souffle du nord
    (1.1, [(27, 3), (30, 8), (32, 13)]),                                             # le camp des dénicheurs
    (1.0, [(11.3, 3), (12, 10), (11, 18), (8.5, 25), (8, 29.6)]),                     # la grande colonne
    (1.0, [(3, 32), (-4, 38), (-14, 39), (-24, 36), (-32, 32), (-36.4, 30.1)]),        # le souffle de l'ouest
]
PLACES = [(24.3, -5.7, 8.6, 8.6), (33, 14, 6, 5.4), (11.3, -.8, 2.6, 2.6), (2.9, -21, 2.4, 2.4), (-36.4, 30.1, 2.4, 2.4), (8, 29.6, 2.6, 2.6)]
# Pied des pitons (scripts/pitons.gd) : x, z, rayon.
GEANTS = [(-20, 4, 12), (-4, -26, 8), (-6, 28, 8.5), (4, 1, 6.8), (-42, -18, 7), (-40, 24, 6.5), (20, 30, 5.4), (22, -31, 3.6), (29, -36.5, 2.4), (-24, -41, 4.2),
    (-19, -45.5, 2.6), (-15, 47, 3), (46, 25, 3.8), (42, 30.5, 2.6), (-33, 43, 3.4), (14, -42, 2.2)]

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
terre = 1 - pente(48.5, 52, rive + ondule * 1.3)
usure *= 1 - pente(50.5, 54, rive + ondule)
noir = .75 * pente(.5, .68, grand)
for x, z, r in GEANTS:
    noir = np.maximum(noir, 1 - pente(r * .8, r * 1.35 + .8, np.hypot(X - x, Z - z) + ondule * 1.2))
noir = np.clip(noir * terre - usure, 0, 1)
mousse = np.clip(terre * (.35 + .65 * pente(.25, .5, grand + .25 * fin)) - 1.4 * np.clip(usure - .15, 0, 1) - noir * .75, 0, 1)
sortie = pathlib.Path(__file__).resolve().parent.parent / "assets" / "textures" / "perchoir_sol.png"
Image.fromarray((np.stack([usure, mousse, noir], -1) * 255).round().astype(np.uint8)).save(sortie)
print(sortie)
