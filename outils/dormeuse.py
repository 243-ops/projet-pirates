#!/usr/bin/env python3
"""Sculpte le corps de la Vieille Dormeuse, l'île-tortue : tête, cou, quatre nageoires, queue. Résultat : assets/fabrique/dormeuse.glb.

Repère de la tortue : x vers la tête, z vers son flanc gauche, sable à y = 1 (scripts/carapace.gd place le tout sur l'île ; la carapace est
le relief de l'île). Couleur des sommets : rouge = creux (ombre), vert = joint entre deux écailles, bleu = hasard de l'écaille.
Nœuds « Peau » (vue) et « Solide » (collision). Paupières et yeux : scripts/dormeuse.gd.

  pip install scipy scikit-image fast-simplification trimesh
"""
import pathlib

import fast_simplification
import numpy as np
import trimesh
from scipy.ndimage import map_coordinates
from scipy.spatial import cKDTree
from skimage import measure

alea = np.random.default_rng(5)
TABLE = alea.random((64, 64, 64)).astype(np.float32)


def bruit(x, y, z):
    ix, iy, iz = (np.floor(v).astype(np.int32) for v in (x, y, z))
    fx, fy, fz = x - ix, y - iy, z - iz
    fx, fy, fz = (f * f * (3 - 2 * f) for f in (fx, fy, fz))
    r = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                r = r + (fx if a else 1 - fx) * (fy if b else 1 - fy) * (fz if c else 1 - fz) * TABLE[(ix + a) & 63, (iy + b) & 63, (iz + c) & 63]
    return r * 2 - 1


def fondre(a, b, k):
    h = np.clip(.5 + .5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)


def doux(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def grille(mini, maxi, pas):
    return np.meshgrid(*[np.arange(a, b, pas, dtype=np.float32) for a, b in zip(mini, maxi)], indexing="ij")


def oeuf(X, Y, Z, c, r):
    x, y, z = (X - c[0]) / r[0], (Y - c[1]) / r[1], (Z - c[2]) / r[2]
    n = np.sqrt(x * x + y * y + z * z)
    m = np.sqrt((x / r[0]) ** 2 + (y / r[1]) ** 2 + (z / r[2]) ** 2) + 1e-6
    return n * (n - 1) / m


def finir(nom, d, mini, pas, taille, creux, faces, solide):
    """Écailles sur la peau, puis maillages. `taille(p)` = largeur des écailles, `creux` = profondeur des joints."""
    X, Y, Z = grille(mini, np.array(mini) + np.array(d.shape) * pas - pas * .5, pas)
    d = d.astype(np.float32)
    d += .10 * bruit(X * .5, Y * .5, Z * .5) + .035 * bruit(X * 1.7, Y * 1.7, Z * 1.7)
    v, f, _, _ = measure.marching_cubes(d, 0, spacing=(pas,) * 3)
    v += mini
    # Germes des écailles : semés sur la surface, serrés là où la peau plie.
    t = taille(v)
    ordre = alea.permutation(len(v))
    germes = []
    case = {}
    for i in ordre:
        q, r = v[i], t[i]
        k = tuple(np.floor(q / 1.2).astype(int))
        if any(np.sum((q - g) ** 2) < (.5 * (r + s)) ** 2 for a in (-1, 0, 1) for b in (-1, 0, 1) for c in (-1, 0, 1) for g, s in case.get((k[0] + a, k[1] + b, k[2] + c), ())):
            continue
        case.setdefault(k, []).append((q, r))
        germes.append((*q, r))
    germes = np.array(germes)
    arbre = cKDTree(germes[:, :3])

    def joint(p):
        e, i = arbre.query(p, k=2, workers=-1)
        long = np.linalg.norm(germes[i[:, 0], :3] - germes[i[:, 1], :3], axis=1) + 1e-6
        return (e[:, 1] ** 2 - e[:, 0] ** 2) / (2 * long), germes[i[:, 0], 3], i[:, 0]

    pres = np.abs(d) < .7
    p = np.stack([X[pres], Y[pres], Z[pres]], -1)
    b, r, _ = joint(p)
    d[pres] += (creux * r * (np.exp(-(b / (.13 * r)) ** 2) - .35 * np.clip(b / (.5 * r), 0, 1))).astype(np.float32)
    v, f, _, _ = measure.marching_cubes(d, 0, spacing=(pas,) * 3)
    v += mini
    m = trimesh.Trimesh(v, f[:, ::-1], process=True)
    if m.volume < 0:
        m.invert()
    m = max(m.split(only_watertight=False), key=lambda k: len(k.faces))

    def alleger(n):
        a, c = fast_simplification.simplify(m.vertices.astype(np.float32), m.faces, max(0.0, 1 - n / len(m.faces)))
        return trimesh.Trimesh(a, c, process=True)

    vue, dur = alleger(faces), alleger(solide)
    ombre = np.zeros(len(vue.vertices))
    for loin, poids in ((.25, .3), (.7, .35), (1.6, .35)):
        q = ((vue.vertices + vue.vertex_normals * loin - mini) / pas).T
        ombre += poids * np.clip(map_coordinates(d, q, order=1, mode="nearest") / loin, 0, 1)
    b, r, i = joint(vue.vertices)
    c = np.stack([np.clip(ombre, 0, 1), np.exp(-(b / (.16 * r)) ** 2), alea.random(len(germes))[i], np.ones_like(b)], -1)
    vue.visual = trimesh.visual.ColorVisuals(vue, vertex_colors=(c * 255).astype(np.uint8))
    print(nom, len(vue.faces), len(dur.faces), len(germes), vue.bounds.round(1).tolist())
    return vue, dur


# --- Tête et cou ------------------------------------------------------------------
mini, pas = np.array([28., -1.5, -7.2]), .15
X, Y, Z = grille(mini, (64.8, 11.2, 7.2), pas)
W = np.abs(Z)
axe = np.clip((X - 28) / 20, 0, 1)
cou = (np.hypot((Y - 3.1 - .5 * axe) * .94, Z) - (4.9 - .9 * axe)) * .9
# Plis du cou.
cou += .2 * np.sin(X * 2.1 + .5 * np.sin(Y * .8) + .4 * bruit(X * .3, Y * .3, Z * .3) * 3) * doux(30, 34, X) * (1 - doux(43, 47, X)) + np.maximum(X - 50, 0) * .5
d = fondre(cou, oeuf(X, Y, Z, (52.4, 5.0, 0), (7.4, 4.5, 4.7)), 1.6)
d = fondre(d, oeuf(X, Y, W, (50.6, 3.7, 2.6), (5.2, 3.5, 2.9)), 1.4)
d = fondre(d, oeuf(X, Y, Z, (58.6, 4.0, 0), (4.3, 3.0, 3.0)), 1.7)
d = fondre(d, oeuf(X, Y, Z, (62.1, 3.0, 0), (1.35, 1.9, 1.35)), 1.1)
bas = oeuf(X, Y, Z, (55.6, 1.3, 0), (6.6, 1.75, 3.3))
d = fondre(d, bas, .7)
# Arcade au-dessus de l'œil, et l'orbite.
arc = oeuf(X, Y, W, (55.2, 7.1, 3.0), (2.5, .75, 1.35))
d = fondre(d, arc, .8)
d = fondre(d, oeuf(X, Y, W, (55.3, 3.9, 3.55), (2.2, .7, .9)), .7)
oeil = np.sqrt((X - 55.4) ** 2 + (Y - 5.55) ** 2 + (W - 3.35) ** 2)
d = -fondre(-d, oeil - 1.42, .25)
# Bouche fermée : une longue ligne qui remonte au coin ; elle a l'air de sourire.
ligne = 2.35 + .022 * (X - 58.5) ** 2 - .5 * doux(60.5, 63, X)
d += .42 * np.exp(-((Y - ligne) / .13) ** 2) * doux(50.8, 52.2, X)
d -= .16 * np.exp(-((Y - ligne - .42) / .3) ** 2) * doux(51.5, 54, X)
# Narines.
d = -fondre(-d, np.sqrt((X - 62.2) ** 2 + (Y - 4.75) ** 2 + (W - .72) ** 2) - .34, .2)
# Rides sous l'œil et à la commissure.
d += .09 * np.clip(np.sin(oeil * 5.2), 0, 1) * np.exp(-((oeil - 2.4) / .7) ** 2)
lisse = lambda p: np.interp(p[:, 0], [28, 44, 49, 55, 59, 61], [.75, .6, .95, 1.25, 1.1, .9]) * np.where(p[:, 1] < 2.2, .62, 1.0)
pieces = [finir("tete", d, mini, pas, lisse, .11, 60000, 5000)]


# --- Nageoires et queue -------------------------------------------------------------
def nageoire(nom, etapes, faces, solide, creux=.1, ecaille=.95):
    """etapes : x, y, z, demi-largeur, demi-épaisseur."""
    p = np.array(etapes, float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    c = []
    for k in range(1, len(p) - 2):
        a, b, q, e = p[k - 1:k + 3]
        for t in np.linspace(0, 1, 40, endpoint=k == len(p) - 3):
            c.append(.5 * (2 * b + (q - a) * t + (2 * a - 5 * b + 4 * q - e) * t * t + (3 * b - a - 3 * q + e) * t ** 3))
    c = np.array(c)
    pas = .19
    mini = c[:, :3].min(0) - [c[:, 3].max() + 1, 0, c[:, 3].max() + 1]
    maxi = c[:, :3].max(0) + [c[:, 3].max() + 1, 0, c[:, 3].max() + 1]
    mini[1], maxi[1] = -2.5, c[:, 1].max() + c[:, 4].max() + 1.2
    X, Y, Z = grille(mini, maxi, pas)
    x, z = X[:, 0, :], Z[:, 0, :]
    e, i = cKDTree(c[:, [0, 2]]).query(np.stack([x.ravel(), z.ravel()], -1))
    e, i = e.reshape(x.shape), i.reshape(x.shape)
    sens = np.gradient(c[:, [0, 2]], axis=0)
    sens /= np.linalg.norm(sens, axis=1)[:, None]
    cote = (x - c[i, 0]) * -sens[i, 1] + (z - c[i, 2]) * sens[i, 0]
    # Bord d'attaque épais, bord de fuite mince.
    signe = np.sign(cote) * np.sign(c[-1, 2]) * -1
    large, gros, haut = c[i, 3], c[i, 4] * (1 + .35 * signe * np.clip(e / c[i, 3], 0, 1)), c[i, 1]
    large, gros, haut = (np.repeat(k[:, None, :], X.shape[1], 1) for k in (large, gros, haut))
    n = np.sqrt((np.repeat(e[:, None, :], X.shape[1], 1) / large) ** 2 + ((Y - haut) / gros) ** 2)
    d = (n - 1) * gros * .85
    t = lambda q: np.full(len(q), ecaille) * (1 + .35 * bruit(q[:, 0] * .2, q[:, 1] * .2, q[:, 2] * .2))
    pieces.append(finir(nom, d, mini, pas, t, creux, faces, solide))


for s in (1, -1):
    nageoire("avant", [(24, 1.7, s * 20, 4.2, 2.6), (31, 1.9, s * 31, 4.6, 2.3), (33.5, 1.6, s * 41, 4.4, 1.7), (28, 1.2, s * 50, 3.6, 1.2), (18, .8, s * 55.5, 2.3, .8), (11, .45, s * 57, .7, .4)],
             36000, 1800)
    nageoire("arriere", [(-26, 1.5, s * 16, 3.6, 2.3), (-35, 1.6, s * 25, 4.0, 1.9), (-41, 1.2, s * 32, 3.8, 1.3), (-45, .8, s * 38.5, 1.6, .7)], 20000, 1000)
nageoire("queue", [(-31, 1.5, .1, 3.2, 2.4), (-39, 1.5, 1, 2.3, 1.7), (-46, 1.2, 3.5, 1.3, 1.0), (-51, .9, 7.5, .35, .3)], 12000, 500, .1, .8)

scene = trimesh.Scene()
for nom, k in (("Peau", 0), ("Solide", 1)):
    m = trimesh.util.concatenate([p[k] for p in pieces])
    scene.add_geometry(m, node_name=nom, geom_name=nom)
sortie = pathlib.Path(__file__).resolve().parent.parent / "assets" / "fabrique" / "dormeuse.glb"
sortie.write_bytes(scene.export(file_type="glb", include_normals=True))
print(sortie, sortie.stat().st_size // 1024, "Ko")
