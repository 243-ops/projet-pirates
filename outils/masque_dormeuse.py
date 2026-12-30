#!/usr/bin/env python3
"""Peint le sol de la Vieille Dormeuse, l'île-tortue (vue de dessus, 136 m, x vers la droite, z vers le bas) :

- assets/textures/dormeuse_sol.png : rouge = sentiers, vert = herbe et mousse des joints, bleu = algues et laisses au pied de la carapace,
  alpha = la plaie, corne à vif ;
- assets/textures/dormeuse_ecailles.png : rouge = distance au joint (0 à 5 m), vert = hasard de l'écaille, bleu = cernes de croissance,
  alpha = carapace.

Lus par scenes/world/carapace.gdshader et scripts/decor_dormeuse.gd. Tables et formules recopiées de scripts/carapace.gd.
"""
import pathlib

import numpy as np
from PIL import Image

N, L = 1024, 136.0
POS, AXE = np.array([680., -450.]), np.radians(100)
g = (np.arange(N) + .5) / N * L - L / 2
X, Z = np.meshgrid(g, g)
alea = np.random.default_rng(8)
d0 = -POS / np.hypot(*POS)
D = np.array([d0[0] * np.cos(AXE) - d0[1] * np.sin(AXE), d0[0] * np.sin(AXE) + d0[1] * np.cos(AXE)])
U, V = X * D[0] + Z * D[1], -X * D[1] + Z * D[0]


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


GERMES = np.array([(26, 0), (13, 0), (0, 0), (-13, 0), (-26, 0), (20, 17), (6.5, 17), (-6.5, 17), (-20, 17), (20, -17), (6.5, -17), (-6.5, -17), (-20, -17)], float)
A, B, BORD, RAYONS, PLACE = 38., 33., .85, 26, 9.6
PLAIE, R_PLAIE = np.array([-5.16, -29.25]), 9.5
grand, fin = .6 * bruit(8) + .4 * bruit(3.5), .5 * bruit(1.4) + .5 * bruit(.6)
ondule = (grand - .5) * 2.0 + (fin - .5) * 1.1

E = np.hypot(U / A, V / B)
d2 = np.stack([(U - a) ** 2 + (V - b) ** 2 for a, b in GERMES])
ordre = np.argsort(d2, 0)
p1, p2 = ordre[0], ordre[1]
e1, e2 = np.take_along_axis(d2, p1[None], 0)[0], np.take_along_axis(d2, p2[None], 0)[0]
milieu = (e2 - e1) / (2 * np.hypot(*(GERMES[p1] - GERMES[p2]).transpose(2, 0, 1)))
bord = np.abs(E - BORD) * 33
tour = np.arctan2(V / B, U / A) / (2 * np.pi) * RAYONS % RAYONS
f = tour % 1
joint = np.where(E > BORD, np.minimum(bord, np.minimum(f, 1 - f) * 2 * np.pi / RAYONS * np.hypot(U, V)), np.minimum(bord, milieu))
hasard = alea.random(64)[np.where(E > BORD, 14 + tour.astype(int), p1)]
# Cernes : chaque écaille a grandi autour de son germe, un peu décalé vers l'arrière.
cerne = np.where(E > BORD, joint * .9, joint) + .25 * (grand - .5)
dehors = PLAIE / np.hypot(*PLAIE)
t = np.clip((U - PLAIE[0]) * dehors[0] + (V - PLAIE[1]) * dehors[1], 0, 20)
d = np.hypot(U - PLAIE[0] - dehors[0] * t, V - PLAIE[1] - dehors[1] * t) + .55 * np.sin(U * 1.3) + .4 * np.sin(V * 1.7 + 2) + 2.2 * (t > 0) * pente(0, 6, t)
carapace = E < 1.0
saine = d > R_PLAIE + 4.0 + .5 * (fin - .5)
alpha = (carapace & saine) * 1.0
plaie = carapace & ~saine & (d > R_PLAIE - .8)
ecailles = np.stack([np.clip(joint / 5, 0, 1), hasard, .5 + .5 * np.sin(cerne * 7.5), alpha], -1)

# Même côte que scripts/relief.gd (graine 12, rayon 66).
T, G = np.arctan2(Z, X), 12.0
crique = np.clip(.5 + .28 * np.sin(T * 3 + G) + .2 * np.sin(T * 5 + G * 2.3) + .12 * np.sin(T * 11 + G * 4.1), 0, 1) * 66 * .16
rive = np.hypot(X, Z) + crique
# Sentiers (repère de la tortue) : demi-largeur, étapes.
SENTIERS = [
    (1.7, [(-9.5, -57), (-8, -48), (-6.5, -40), (-5.2, -31)]),                          # de la grève à la plaie
    (1.3, [(-6, -42), (4, -42), (11, -41), (15.5, -37), (14, -27), (13, -18), (9.5, -9), (5, -4)]),       # la montée du flanc droit
    (1.2, [(-14.5, 40), (-13.6, 30), (-13, 19), (-9, 9.5), (-4, 4)]),                      # la montée du flanc gauche
    (1.1, [(-14.5, 40), (-7, 44), (1, 46)]),                                              # vers le camp des écailleurs
    (1.1, [(15.5, -37), (24, -44), (38, -30), (45, -16), (54, -10), (62, -6)]),             # le tour jusqu'à la tête
]
PLACES = [(-5.2, -29.3, 8.4), (0, 0, 7.2), (2, 46, 5.2)]
usure = np.zeros_like(X)
for demi, etapes in SENTIERS:
    p = np.array(etapes, float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    m = np.full_like(X, 1e9)
    for k in range(1, len(p) - 2):
        a, b, c, e = p[k - 1:k + 3]
        for s in np.linspace(0, 1, 24):
            q = .5 * (2 * b + (c - a) * s + (2 * a - 5 * b + 4 * c - e) * s * s + (3 * b - a - 3 * c + e) * s ** 3)
            m = np.minimum(m, (U - q[0]) ** 2 + (V - q[1]) ** 2)
    usure = np.maximum(usure, 1 - pente(demi * .45, demi * 1.25, np.sqrt(m) + ondule * .8))
for a, b, r in PLACES:
    usure = np.maximum(usure, (1 - pente(.75, 1.12, np.hypot(U - a, V - b) / r + ondule * .18)) * .92)
terre = 1 - pente(57.5, 61.5, rive + ondule * 1.3)
usure *= 1 - pente(60, 64, rive + ondule)
dessus = alpha > .7
# La verdure part des joints et mange les vieilles écailles ; sur la plage, seulement en haut.
vert = np.where(dessus, 1 - pente(.6, 2.6 + 2.6 * grand, joint + ondule * .7), 0)
vert = np.maximum(vert, np.where(dessus, pente(.56, .7, grand) * .9 * (1 - pente(.86, .97, E)), 0))
vert = np.maximum(vert, np.where(E > 1.02, terre * pente(.42, .62, grand + .2 * fin) * pente(1.03, 1.12, E) * .9, 0))
vert = np.clip(vert - 1.5 * np.clip(usure - .15, 0, 1), 0, 1) * ~plaie
bleu = np.where(E > .97, 1 - pente(1.0, 1.14, E + ondule * .03), 0) * (1 - usure) * (d > R_PLAIE + 3)
dossier = pathlib.Path(__file__).resolve().parent.parent / "assets" / "textures"
Image.fromarray((np.stack([usure, vert, bleu, plaie * 1.0], -1) * 255).round().astype(np.uint8)).save(dossier / "dormeuse_sol.png")
Image.fromarray((ecailles * 255).round().astype(np.uint8)).save(dossier / "dormeuse_ecailles.png")
print(dossier, D)
