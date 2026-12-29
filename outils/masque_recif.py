#!/usr/bin/env python3
"""Dessine le plan du sol du Récif des Mouettes : assets/textures/recif_sol.png (vue de dessus, 80 m, x vers la droite, z vers le bas).

Rouge = terre battue (camp, sentiers) ; vert = herbe sèche ; bleu = lande caillouteuse (pied des rochers, crête, côte nord).
Lu par scenes/world/sol.gdshader (matière recif.tres), scripts/herbe.gd et scripts/decor_recif.gd.
"""
import pathlib

import numpy as np
from PIL import Image

N, L = 512, 80.0
g = (np.arange(N) + .5) / N * L - L / 2
X, Z = np.meshgrid(g, g)
alea = np.random.default_rng(9)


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

# Même découpe de la côte que scripts/plage.gd (graine 5, criques 6) : rien ne pousse sur la pente de sable.
A, G = np.arctan2(Z, X), 5.0
crique = np.clip(.5 + .28 * np.sin(A * 3 + G) + .2 * np.sin(A * 5 + G * 2.3) + .12 * np.sin(A * 11 + G * 4.1), 0, 1) * 6
rive = np.hypot(X, Z) + crique

# Sentiers : demi-largeur, étapes (x, z).
SENTIERS = [
    (1.7, [(-3, 34), (-1, 27), (3, 19), (6, 11)]),                 # de la plage au feu
    (1.0, [(5, 9), (-1, 4), (-6, -3), (-8.5, -8)]),                # vers l'aiguille
    (1.0, [(-8.5, -8), (-10, -15.5), (-10.5, -21), (-6, -25)]),    # sous l'arche, jusqu'à la crique du nord
    (.9, [(9, 9), (15, 5), (20, -1), (21, -7)]),                   # vers la stèle
    (.8, [(1, 21), (-8, 21), (-16, 17), (-21, 12)]),               # vers l'épave
]
PLACES = [(8, 14, 9.5, 7.5), (20.5, 13.5, 3, 3), (14.5, 21, 4, 3.5), (20.9, -7, 2.6, 2.6)]
CAILLOUX = [(-14, -12, 9.5), (-7, -19, 6.5), (8, -9, 5), (4, -27, 9), (18, -21, 7), (-25, -8, 6), (27, 2, 5), (-20, 20, 5)]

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
terre = 1 - pente(27.2, 29.6, rive + ondule * .7)
usure *= 1 - pente(29, 32, rive + ondule)
lande = np.zeros_like(X)
for x, z, r in CAILLOUX:
    lande = np.maximum(lande, 1 - pente(r * .5, r * 1.15, np.hypot(X - x, Z - z) + ondule * 2.0))
lande = np.clip(np.maximum(lande, .8 * pente(.56, .68, grand)) * terre - usure, 0, 1)
herbe = np.clip(terre * pente(.2, .4, grand + .3 * fin) - 1.5 * np.clip(usure - .3, 0, 1) - lande * .8, 0, 1)
sortie = pathlib.Path(__file__).resolve().parent.parent / "assets" / "textures" / "recif_sol.png"
Image.fromarray((np.stack([usure, herbe, lande], -1) * 255).round().astype(np.uint8)).save(sortie)
print(sortie)
