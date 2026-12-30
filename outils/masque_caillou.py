#!/usr/bin/env python3
"""Dessine le plan du sol du Caillou-du-Phare : assets/textures/caillou_sol.png (vue de dessus, 44 m, x vers la droite, z vers le bas).

Rouge = dalles du sentier ; vert = herbe rase et salée ; bleu = creux moussus.
Lu par scenes/world/sous_bois.gdshader, scripts/herbe.gd et scripts/decor_caillou.gd. Le relief vient de scripts/relief.gd (« caillou »).
"""
import pathlib

import numpy as np
from PIL import Image

N, L = 384, 44.0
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


def ici(angle, r):
    """Même repère que scripts/lieux.gd : angle 0 = vers le centre du monde."""
    p = np.array([285., 300.]) / np.hypot(285, 300)
    c, s = np.cos(np.radians(angle)), np.sin(np.radians(angle))
    return (p[0] * c - p[1] * s) * r, (p[0] * s + p[1] * c) * r


grand, fin = .6 * bruit(4) + .4 * bruit(2), .5 * bruit(.8) + .5 * bruit(.35)
ondule = (grand - .5) * 1.4 + (fin - .5) * .8
A, G = np.arctan2(Z, X), 9.0
crique = np.clip(.5 + .28 * np.sin(A * 3 + G) + .2 * np.sin(A * 5 + G * 2.3) + .12 * np.sin(A * 11 + G * 4.1), 0, 1) * 18 * .16
rive = np.hypot(X, Z) + crique
usure = np.zeros_like(X)
for demi, etapes in [(.9, [ici(5, 13), ici(12, 10.5), ici(18, 5.2)]), (.8, [ici(14, 10), ici(36, 9.2), ici(54, 8.6)])]:
    p = np.array(etapes)
    d = np.full_like(X, 1e9)
    for a, b in zip(p[:-1], p[1:]):
        t = np.clip(((X - a[0]) * (b - a)[0] + (Z - a[1]) * (b - a)[1]) / ((b - a) @ (b - a)), 0, 1)
        d = np.minimum(d, np.hypot(X - a[0] - t * (b - a)[0], Z - a[1] - t * (b - a)[1]))
    usure = np.maximum(usure, 1 - pente(demi * .6, demi * 1.3, d + ondule * .5))
tx, tz = ici(180, 3)
usure = np.maximum(usure, 1 - pente(4.0, 5.3, np.hypot(X - tx, Z - tz) + ondule))
terre = 1 - pente(12.4, 14.4, rive + ondule * 1.4)
usure *= 1 - pente(14, 15.5, rive + ondule)
noir = np.clip(.8 * pente(.52, .66, grand) * terre - usure, 0, 1)
herbe = np.clip(terre * pente(.28, .5, grand + .3 * fin) - 1.5 * usure - noir * .7, 0, 1)
sortie = pathlib.Path(__file__).resolve().parent.parent / "assets" / "textures" / "caillou_sol.png"
Image.fromarray((np.stack([usure, herbe, noir], -1) * 255).round().astype(np.uint8)).save(sortie)
print(sortie)
