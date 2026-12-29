#!/usr/bin/env python3
"""Dessine le plan du sol de l'Îlot du Naufragé : assets/textures/ilot_sol.png (vue de dessus, 28 m, x vers la droite, z vers le bas).

Rouge = sable tassé par les pas d'Yvon ; vert = herbe de dune, autour du palmier ; bleu = gravier au pied des rochers.
Lu par scenes/world/sol.gdshader (matière ilot.tres), scripts/herbe.gd et scripts/decor_ilot.gd.
"""
import pathlib

import numpy as np
from PIL import Image

N, L = 256, 28.0
g = (np.arange(N) + .5) / N * L - L / 2
X, Z = np.meshgrid(g, g)
alea = np.random.default_rng(3)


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


ondule = (bruit(2.2) - .5) * 1.8 + (bruit(.8) - .5) * 1.5
brins = pente(.3, .62, .5 * bruit(.45) + .5 * bruit(1.1))
# Même découpe de la côte que scripts/plage.gd (graine 2, criques 1,6).
A, G = np.arctan2(Z, X), 2.0
crique = np.clip(.5 + .28 * np.sin(A * 3 + G) + .2 * np.sin(A * 5 + G * 2.3) + .12 * np.sin(A * 11 + G * 4.1), 0, 1) * 1.6
terre = 1 - pente(6.7, 8.1, np.hypot(X, Z) + crique + ondule * .5)


def taches(liste, bord=1.0):
    m = np.zeros_like(X)
    for x, z, r in liste:
        m = np.maximum(m, 1 - pente(r * .55, r * 1.1, np.hypot(X - x, Z - z) + ondule * bord))
    return m


usure = np.maximum(taches([(1.6, 1.2, 2.3), (.6, -1.2, 1.5), (4.4, -.6, 1.3)]), .7 * taches([(-.6, -4.2, 1.4), (2.6, -3, 1.2), (1, 4.4, 1.2)]))
herbe = taches([(-4.3, -2.3, 2.9), (-2.6, -3.4, 1.7), (3, -2.9, 1.0), (4.0, 4.6, 1.2), (-1.6, 6.2, 1.0), (-6, .8, 1.2)], 1.1)
gravier = taches([(-8, -2.8, 2.8), (-3, 8.6, 2.0), (4.4, -8.6, 2.0)])
usure *= terre * .55
herbe = np.clip(herbe * terre * (.35 + .65 * brins) - usure * 1.6, 0, 1)
gravier = np.clip(gravier * .75 - herbe, 0, 1)
sortie = pathlib.Path(__file__).resolve().parent.parent / "assets" / "textures" / "ilot_sol.png"
Image.fromarray((np.stack([usure, herbe, gravier], -1) * 255).round().astype(np.uint8)).save(sortie)
print(sortie)
