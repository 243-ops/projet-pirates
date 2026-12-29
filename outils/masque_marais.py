#!/usr/bin/env python3
"""Dessine le plan du sol du Marais des Lanternes : assets/textures/marais_sol.png (vue de dessus, 92 m, x vers la droite, z vers le bas).

Rouge = sentiers de boue ; vert = mousse ; bleu = terre noire et litière sous les vieux arbres.
Lu par scenes/world/sous_bois.gdshader et scripts/decor_marais.gd. Les falaises viennent de scripts/relief.gd (RELIEFS).
"""
import pathlib

import numpy as np
from PIL import Image

N, L = 512, 92.0
g = (np.arange(N) + .5) / N * L - L / 2
X, Z = np.meshgrid(g, g)
alea = np.random.default_rng(58)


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

# Même découpe de la côte que scripts/relief.gd (graine 10, criques 6,4) : rien ne pousse sur la pente de sable.
A, G = np.arctan2(Z, X), 10.0
crique = np.clip(.5 + .28 * np.sin(A * 3 + G) + .2 * np.sin(A * 5 + G * 2.3) + .12 * np.sin(A * 11 + G * 4.1), 0, 1) * 6.4
rive = np.hypot(X, Z) + crique

# Sentiers : demi-largeur, étapes (x, z).
SENTIERS = [
    (1.4, [(39, -6), (33, -3), (26, 0), (20, 3)]),                          # de la grève à l'arène
    (1.1, [(11, 5), (7, 4), (3.6, 2.3)]),                                   # vers les passerelles
    (1.1, [(4.75, 17.3), (6, 21), (7, 25)]),                                # le hameau
    (1.0, [(8, 28), (10, 33), (11, 39)]),                                   # du hameau à la mer
    (.9, [(11, 25), (17, 21.5), (19.5, 15), (18.5, 9)]),                    # du hameau à l'arène
    (1.0, [(-16, 9.3), (-20, 12), (-24, 14), (-31, 17), (-38, 20)]),        # la stèle
    (.8, [(-22, 11), (-24, 4), (-22.5, -5), (-19, -13), (-19, -18)]),       # de la stèle au camp
    (1.0, [(-14, -13.7), (-17, -17), (-24, -24), (-30, -29)]),              # le camp
    (.7, [(-15, -22), (-8, -28), (2, -28), (12, -26), (20, -19), (24, -9), (21, -1)]),  # par le nord
]
PLACES = [(17.4, 4.6, 7.6, 7.2), (7.1, 26, 6.6, 5.8), (-19.2, -19, 5.6, 5.4), (-24.2, 14.1, 2.6, 2.6)]
# Pied des arbres (scripts/ile_thematique.gd, ARBRES_MARAIS) : x, z, rayon du couvert.
GEANTS = [(4.4, -12.2, 9), (9.2, -4.4, 3.6), (-24.7, -8, 3.4), (-5.1, -24.6, 4), (-4.7, 27.9, 4), (18.3, 20.9, 3.6), (-14.6, -9, 3), (16.9, -25.4, 3.6),
    (29.4, -3.7, 3.2), (-11.4, -2.7, 3), (8.5, -22.7, 3.4), (-12.7, 22.6, 4), (23.4, 15, 3.6), (21.4, -18.1, 3.4), (-30, 8, 3), (-24, 24, 3.4), (28, -12, 3)]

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
sortie = pathlib.Path(__file__).resolve().parent.parent / "assets" / "textures" / "marais_sol.png"
Image.fromarray((np.stack([usure, mousse, noir], -1) * 255).round().astype(np.uint8)).save(sortie)
print(sortie)
