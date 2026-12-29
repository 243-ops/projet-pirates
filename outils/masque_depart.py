#!/usr/bin/env python3
"""Dessine le plan du sol de l'Île du Départ : assets/textures/depart_sol.png (vue de dessus, 128 m, x vers la droite, z vers le bas).

Rouge = sentiers et terre battue ; vert = prairie ; bleu = sous-bois (les arbres y poussent).
Lu par scenes/world/sol.gdshader (couleur du sol), scripts/herbe.gd (brins) et scripts/decor_depart.gd (plantes).
"""
import pathlib

import numpy as np
from PIL import Image

N, L = 512, 128.0
g = (np.arange(N) + .5) / N * L - L / 2
X, Z = np.meshgrid(g, g)
alea = np.random.default_rng(4)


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


grand = .6 * bruit(9) + .4 * bruit(4)
fin = .5 * bruit(1.6) + .5 * bruit(.7)
ondule = (grand - .5) * 2.2 + (fin - .5) * 1.1


def courbe(points):
    """Points d'une courbe douce qui passe par les étapes données."""
    p = np.array(points, float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    r = []
    for k in range(1, len(p) - 2):
        for t in np.linspace(0, 1, 31)[:-1]:
            a, b, c, d = p[k - 1:k + 3]
            r.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(r + [p[-2]])


# Sentiers : demi-largeur, étapes (x, z).
SENTIERS = [
    (2.6, [(0, 56), (0, 48), (-3, 41), (-4, 33)]),                      # du ponton à la rue
    (2.0, [(-37, 30), (-40, 22), (-38, 14), (-36, 6)]),                 # de la rue au village
    (1.8, [(-36.5, -5), (-38, -10), (-38.3, -16), (-33.5, -23), (-28.5, -28.5)]),             # du village au palais
    (1.6, [(0, 30), (8, 31), (15, 28), (22, 25)]),                      # de la rue au terrain de Gaspard
    (1.0, [(-1, 28), (3, 21), (3, 13), (8, 6), (7, -1), (10, -7)]),     # vers le fruit, en haut de la colline
    (.8, [(-26, -20), (-14, -19), (-2, -15), (5, -10), (10, -8)]),      # du palais à la colline
    (.8, [(24, 14), (31, 6), (37, -6), (40, -18), (46, -26)]),          # vers la côte est
    (.8, [(-45, -9), (-49, -16), (-51, -23)]),                          # vers la crique de l'ouest
    (.7, [(-20, -40), (-6, -44), (8, -48), (19, -52)]),                 # le long de la côte nord
]
# Terre battue : x, z, demi-taille en x et z.
PLACES = [(2, 50, 11, 5), (-36, 0, 9.5, 9.5), (30, 24, 12, 12), (-19, 30, 21, 5), (-28, -28, 6, 3), (-24, 27, 7, 7), (10, -8, 1.8, 1.8),
    (-42.8, -6.8, 1.7, 1.7), (-45.6, 1.6, 1.8, 1.8), (-42.2, 9.4, 1.7, 1.7)]
# Bosquets : x, z, rayon.
BOSQUETS = [(24, -16, 10), (2, -25, 8), (27, 0, 6), (-4, -3, 6), (-12, 8, 6), (-39, 41, 6), (-45, -30, 6), (-13, -42, 7),
    (-12, -30, 6), (43, -9, 7), (45, 7, 5), (37, -30, 8), (14, -42, 7), (18, 42, 5), (-51, -15, 4), (-20, 11, 5), (-19, -9, 5)]

usure = np.zeros_like(X)
for demi, etapes in SENTIERS:
    d = np.full_like(X, 1e9)
    for x, z in courbe(etapes):
        d = np.minimum(d, (X - x) ** 2 + (Z - z) ** 2)
    d = np.sqrt(d) + ondule * .8
    usure = np.maximum(usure, 1 - pente(demi * .45, demi * 1.25, d))
for x, z, a, b in PLACES:
    d = np.hypot((X - x) / a, (Z - z) / b) + ondule * .15
    usure = np.maximum(usure, (1 - pente(.8, 1.12, d)) * .95)
# Sous les pavés (rue, places), rien ne pousse.
usure[(np.abs(X + 19) < 19.6) & (np.abs(Z - 30) < 3.7)] = 1
usure[(np.abs(X + 24) < 5.6) & (np.abs(Z - 28) < 5.6)] = 1
bois = np.zeros_like(X)
for x, z, r in BOSQUETS:
    bois = np.maximum(bois, 1 - pente(r * .55, r * 1.15, np.hypot(X - x, Z - z) + ondule * 1.6))
rive = np.hypot(X, Z) + ondule * 2.4
# La prairie s'arrête avant la plage ; quelques trouées de sable plus haut.
herbe = (1 - pente(46, 52.5, rive)) * pente(.24, .42, grand + .25 * fin)
# Côté port, le sable monte jusqu'à la rue.
herbe *= 1 - (1 - pente(9, 17, np.hypot(X - 2, (Z - 52) * 1.1) + ondule)) * .95
herbe = np.clip(herbe - usure * .85, 0, 1)
bois = np.clip(bois * (1 - pente(48, 53, rive)) - usure, 0, 1)
image = np.stack([usure, herbe, bois], -1)
sortie = pathlib.Path(__file__).resolve().parent.parent / "assets" / "textures" / "depart_sol.png"
Image.fromarray((image * 255).round().astype(np.uint8)).save(sortie)
print(sortie)
