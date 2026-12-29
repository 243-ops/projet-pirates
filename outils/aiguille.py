#!/usr/bin/env python3
"""Sculpte la roche du Récif des Mouettes : la grande aiguille, la petite, et l'arche qui les relie.

La forme est décrite par une fonction de distance (colonnes, arche, éboulis), puis usée comme par la mer et le vent :
bancs de pierre inclinés, fissures debout, grain. Résultat : assets/fabrique/aiguille.glb (nœuds « Roche » et « Solide »,
le second, léger, sert de collision). Repère : centre de l'île, sable du plateau à y = 1.

  pip install scipy scikit-image fast-simplification trimesh
  python3 outils/aiguille.py
"""
import pathlib

import fast_simplification
import numpy as np
import trimesh
from scipy.spatial import cKDTree
from skimage import measure

PAS = 0.13
MIN, MAX = np.array([-22.5, -2.0, -26.0]), np.array([0.5, 30.5, -3.5])
axes = [np.arange(a, b, PAS, dtype=np.float32) for a, b in zip(MIN, MAX)]
X, Y, Z = np.meshgrid(*axes, indexing="ij")
alea = np.random.default_rng(12)
TABLE = alea.random((64, 64, 64)).astype(np.float32)


def bruit(x, y, z):
    """Bruit lisse entre -1 et 1."""
    ix, iy, iz = (np.floor(v).astype(np.int32) for v in (x, y, z))
    fx, fy, fz = x - ix, y - iy, z - iz
    fx, fy, fz = (f * f * (3 - 2 * f) for f in (fx, fy, fz))
    r = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                poids = (fx if a else 1 - fx) * (fy if b else 1 - fy) * (fz if c else 1 - fz)
                r = r + poids * TABLE[(ix + a) & 63, (iy + b) & 63, (iz + c) & 63]
    return r * 2 - 1


def fondre(a, b, k):
    h = np.clip(.5 + .5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)


def profil(points):
    p = np.array(points, np.float32)
    return lambda y: np.interp(y, p[:, 0], p[:, 1]).astype(np.float32)


def colonne(cx, cz, rayon, dx, dz, haut, aplati=1.0, tour=0.0):
    """Aiguille : rayon et décalage de l'axe selon la hauteur."""
    x, z = X - cx - profil(dx)(Y), Z - cz - profil(dz)(Y)
    c, s = np.cos(tour), np.sin(tour)
    u, v = x * c + z * s, (z * c - x * s) * aplati
    return np.maximum((np.hypot(u, v) - profil(rayon)(Y)) * .85, Y - haut)


# Grandes ondulations : les colonnes ne sont pas rondes.
gx, gz = X + 1.0 * bruit(X * .22 + 9, Y * .13, Z * .22), Z + 1.0 * bruit(X * .22, Y * .13 + 31, Z * .22)
X0, Z0 = X, Z
X, Z = gx, gz
grande = colonne(-14, -12, [(-2, 5.8), (1, 4.8), (3, 4.2), (8, 3.7), (13, 3.2), (17, 2.7), (21, 1.95), (25, 1.2), (28, .45)],
                 [(1, 0), (10, -.5), (20, .6), (28, 1.6)], [(1, 0), (14, .5), (28, -.6)], 27.4, 1.18, .5)
epaule = colonne(-16.4, -10.2, [(-2, 3.2), (1, 2.6), (6, 2.1), (11, 1.5), (14.5, .5)], [(1, 0), (14, .5)], [(1, 0), (14, -.5)], 14, 1.0)
petite = colonne(-7, -19, [(-2, 3.4), (1, 2.6), (4, 2.0), (9, 1.7), (12, 1.2), (14.8, .35)], [(1, 0), (14, -.6)], [(1, 0), (14, .4)], 14.4, 1.15, -.4)
roche = fondre(fondre(grande, epaule, 1.0), petite, .8)
# L'arche : une courbe qui part haut dans la grande aiguille et redescend sur la petite.
A, B, C = (np.array(p, np.float32) for p in ((-13.4, 9.6, -13.0), (-10.0, 11.6, -16.4), (-7.2, 7.6, -18.8)))
arche = np.full_like(X, 99.0)
for t in np.linspace(0, 1, 40):
    p = (1 - t) ** 2 * A + 2 * t * (1 - t) * B + t * t * C
    r = 1.15 + .9 * abs(2 * t - 1) ** 2
    arche = np.minimum(arche, np.sqrt((X - p[0]) ** 2 + ((Y - p[1]) * .82) ** 2 + (Z - p[2]) ** 2) - r)
roche = fondre(roche, arche, 1.3)
X, Z = X0, Z0

# Bancs de pierre : des marches un peu inclinées, plus ou moins épaisses, les dures dépassent.
niveau = Y + .3 * X - .16 * Z + .5 * bruit(X * .3, Y * .3, Z * .3)
bandes = np.cumsum(alea.uniform(.45, 1.7, 60)) - 14
saillie = alea.uniform(-.22, .26, 61).astype(np.float32)
k = np.searchsorted(bandes, niveau)
bord = np.minimum(np.abs(niveau - bandes[np.clip(k - 1, 0, 59)]), np.abs(niveau - bandes[np.clip(k, 0, 59)])).astype(np.float32)
roche += saillie[k] * np.clip(bord / .22, 0, 1) + .16 * np.clip(1 - bord / .12, 0, 1)
# La pierre se casse en blocs : chaque cellule avance ou recule, avec une face plate et un joint creux.
def blocs(cote, haut, force, joint, graine):
    h = np.random.default_rng(graine)
    n = [int(np.ceil((b - a) / c)) + 2 for a, b, c in zip(MIN, MAX, (cote, haut, cote))]
    p = np.stack(np.meshgrid(*[np.arange(k) for k in n], indexing="ij"), -1).reshape(-1, 3) + h.uniform(-.45, .45, (n[0] * n[1] * n[2], 3))
    echelle = np.array([1 / cote, 1 / haut, 1 / cote])
    ici = np.stack([X[pres], Y[pres], Z[pres]], -1)
    # Les blocs suivent la pente des bancs.
    ici[:, 1] += .3 * ici[:, 0] - .16 * ici[:, 2] + 6.0
    d, i = cKDTree(p).query((ici - MIN) * echelle, k=2, workers=-1)
    avance = h.uniform(-force, force, len(p))[i[:, 0]]
    penche = h.normal(0, .17, (len(p), 3))[i[:, 0]]
    facette = (penche * ((ici - MIN) * echelle - p[i[:, 0]])).sum(1) * cote
    roche[pres] += (avance + facette + joint * np.exp(-(d[:, 1] - d[:, 0]) / .07)).astype(np.float32)


pres = np.abs(roche) < 1.8
blocs(1.9, 3.1, .3, .16, 3)
pres = np.abs(roche) < 1.2
blocs(.8, 1.05, .12, .08, 4)
# Fissures debout et blocs : arêtes d'un bruit étiré vers le haut.
f1 = 1 - np.abs(bruit(X * .55 + 5, Y * .09, Z * .55))
f2 = 1 - np.abs(bruit(X * 1.2 + 20, Y * .25 + 7, Z * 1.2))
roche += .5 * np.clip((f1 - .9) / .1, 0, 1) ** 1.5 + .16 * np.clip((f2 - .84) / .16, 0, 1)
roche += .14 * bruit(X * .8, Y * .8 + 3, Z * .8) + .09 * bruit(X * 1.9, Y * 1.9, Z * 1.9) + .07 * bruit(X * 4.1, Y * 4.1, Z * 4.1)
# La mer et le sable ont creusé le pied.
roche += .35 * np.exp(-((Y - 2.0) / .55) ** 2)

sommets, faces, _, _ = measure.marching_cubes(roche.astype(np.float32), 0, spacing=(PAS,) * 3)
sommets += MIN
forme = trimesh.Trimesh(sommets, faces[:, ::-1], process=True)
if forme.volume < 0:
    forme.invert()
# Rien de flottant : on garde le plus gros morceau.
forme = max(forme.split(only_watertight=False), key=lambda m: len(m.faces))


def alleger(m, n):
    v, f = fast_simplification.simplify(m.vertices.astype(np.float32), m.faces, 1 - n / len(m.faces))
    return trimesh.Trimesh(v, f, process=True)


vue, solide = alleger(forme, 70000), alleger(forme, 5000)
# Creux et bosses : la distance un peu en avant de la surface dit si le coin est enfermé (ombre des fissures).
ombre = np.zeros(len(vue.vertices))
for loin, poids in ((.35, .3), (.9, .35), (2.0, .35)):
    p = vue.vertices + vue.vertex_normals * loin
    i = [np.clip(((p[:, a] - MIN[a]) / PAS).round().astype(int), 0, roche.shape[a] - 1) for a in range(3)]
    ombre += poids * np.clip(roche[i[0], i[1], i[2]] / loin, 0, 1)
gris = (np.clip(ombre, 0, 1) * 255).astype(np.uint8)
vue.visual = trimesh.visual.ColorVisuals(vue, vertex_colors=np.stack([gris] * 3 + [np.full_like(gris, 255)], -1))
scene = trimesh.Scene()
scene.add_geometry(vue, node_name="Roche", geom_name="Roche")
scene.add_geometry(solide, node_name="Solide", geom_name="Solide")
sortie = pathlib.Path(__file__).resolve().parent.parent / "assets" / "fabrique" / "aiguille.glb"
sortie.write_bytes(scene.export(file_type="glb", include_normals=True))
print(sortie, len(vue.faces), len(solide.faces), vue.bounds.round(1).tolist())
