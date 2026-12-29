#!/usr/bin/env python3
"""Fabrique les sapins du jeu à partir des jeunes sapins scannés de Poly Haven (fir_sapling_medium, CC0).

Usage : python3 outils/sapins.py <dossier contenant fir_sapling_medium.gltf> assets/polyhaven/nature
Les vrais arbres comptent 700 000 triangles (chaque aiguille est modelée). On photographie quelques branches de dessus et de profil,
puis on repose ces images à l'endroit exact de chaque vraie branche : `sapin_1..3.glb` (2 000 à 3 000 triangles).
Images : `sapin_branches_*` (vertes) et `sapin_neige_*` (chargées de neige). Demande numpy, scipy et Pillow.
"""
import json
import pathlib
import struct
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree

SRC, OUT = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
G = json.loads((SRC / "fir_sapling_medium.gltf").read_text())
B = (SRC / "fir_sapling_medium.bin").read_bytes()
TYPES, TAILLES = {5126: np.float32, 5123: np.uint16, 5125: np.uint32}, {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}
RANGS, LARGE, HAUT = 8, 512, 256  # planche : 8 rangées, dessus à gauche, profil à droite
alea = np.random.default_rng(5)


def lire(i):
    a = G["accessors"][i]
    v, k, t = G["bufferViews"][a["bufferView"]], TAILLES[a["type"]], np.dtype(TYPES[a["componentType"]])
    o = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    return np.frombuffer(B[o:o + a["count"] * k * t.itemsize], t).reshape(-1, k)


def morceau(arbre, p):
    q = G["meshes"][arbre]["primitives"][p]
    at = q["attributes"]
    return lire(at["POSITION"]), lire(at["TEXCOORD_0"]), lire(at["NORMAL"]), lire(q["indices"]).reshape(-1, 3).astype(int)


def composantes(P, F):
    u = np.unique((P * 1e4).round().astype(int), axis=0, return_inverse=True)[1].ravel()
    f, n = u[F], u.max() + 1
    return connected_components(coo_matrix((np.ones(len(f) * 2), (np.r_[f[:, 0], f[:, 1]], np.r_[f[:, 1], f[:, 2]])), (n, n)), directed=False)[1][u]


def axe(P):
    """Ligne centrale d'une branche : 7 points de la base (près du tronc) au bout."""
    a, b = P[np.argmin(np.hypot(P[:, 0], P[:, 2]))], P[np.argmax(np.hypot(P[:, 0], P[:, 2]))]
    d = (b - a) * [1, 0, 1]
    long = np.linalg.norm(d)
    d = d / max(long, 1e-6)
    s = (P - a) @ d
    pts = []
    for t in np.linspace(0, long, 7):
        w = np.exp(-((s - t) / (long * .06 + .01)) ** 2) + 1e-9
        pts.append((P * w[:, None]).sum(0) / w.sum())
    return np.array(pts), d, long


ecorce = np.asarray(Image.open(SRC / "textures/fir_sapling_medium_branches_diff_1k.jpg").convert("RGB"), float) / 255
aiguille = np.asarray(Image.open(SRC / "textures/fir_sapling_medium_twigs_diff_1k.jpg").convert("RGB"), float) / 255


def photo(couches, cadre):
    """couches : (points 2D + profondeur, normales, uv, triangles, image). cadre : (x0, x1, y0, y1). Rend couleur, normale, découpe."""
    f = 3
    W, H = LARGE * f, HAUT * f
    x0, x1, y0, y1 = cadre
    X, Z, C, N = [], [], [], []
    for Q, NN, UV, F, image in couches:
        q = np.stack([(Q[:, 0] - x0) / (x1 - x0) * W, (y1 - Q[:, 1]) / (y1 - y0) * H], 1)
        a, b, c = q[F[:, 0]], q[F[:, 1]], q[F[:, 2]]
        aire = np.abs((b[:, 0] - a[:, 0]) * (c[:, 1] - a[:, 1]) - (b[:, 1] - a[:, 1]) * (c[:, 0] - a[:, 0])) / 2
        arete = np.maximum(np.linalg.norm(b - a, axis=1), np.linalg.norm(c - a, axis=1))
        n = np.minimum(np.ceil(aire * 2.5 + arete * 1.2).astype(int) + 1, 4000)
        k = np.repeat(np.arange(len(F)), n)
        r = alea.random((len(k), 2))
        r[r.sum(1) > 1] = 1 - r[r.sum(1) > 1]
        w = np.stack([1 - r.sum(1), r[:, 0], r[:, 1]], 1)[:, :, None]
        X.append((q[F[k]] * w).sum(1))
        Z.append((Q[F[k], 2][:, :, None] * w).sum(1)[:, 0])
        uv = (UV[F[k]] * w).sum(1) % 1.0
        h, l = image.shape[:2]
        C.append(image[(uv[:, 1] * h).astype(int) % h, (uv[:, 0] * l).astype(int) % l])
        N.append((NN[F[k]] * w).sum(1))
    X, Z, C, N = map(np.concatenate, (X, Z, C, N))
    p = X.astype(int)
    ok = (p[:, 0] >= 0) & (p[:, 0] < W) & (p[:, 1] >= 0) & (p[:, 1] < H)
    p, Z, C, N = p[ok], Z[ok], C[ok], N[ok]
    o = np.argsort(Z)
    i = p[o, 1] * W + p[o, 0]
    ombre = .45 + .55 * np.clip((Z[o] - np.percentile(Z, 5)) / (np.ptp(np.percentile(Z, [5, 90])) + 1e-6), 0, 1)
    couleur, normale, plein = np.zeros((H * W, 3)), np.zeros((H * W, 3)), np.zeros(H * W)
    couleur[i], normale[i], plein[i] = C[o] * ombre[:, None], N[o], 1
    r = lambda v: v.reshape(H, W, -1).reshape(HAUT, f, LARGE, f, -1).mean((1, 3))
    plein = r(plein)
    return r(couleur) / np.maximum(plein, 1e-3), r(normale) / np.maximum(plein, 1e-3), np.clip(plein[:, :, 0] * 1.7, 0, 1)


def etendre(img, alpha):
    """Prolonge les couleurs sous la découpe : pas de liseré sombre de loin."""
    i = nd.distance_transform_edt(alpha < .3, return_distances=False, return_indices=True)
    return img[i[0], i[1]]


arbres = []
for t in range(3):
    P, U, N, F = morceau(t, 0)
    c = composantes(P, F)
    tronc = np.argmax([np.ptp(P[c == k][:, 1]) for k in range(c.max() + 1)])
    A, UA, NA, FA = morceau(t, 1)
    ca = composantes(A, FA)
    proche = c[cKDTree(P).query(A)[1]]
    # Une aiguille entière suit la branche de sa majorité (ici : de son premier sommet).
    premier = np.zeros(ca.max() + 1, int)
    premier[ca[::-1]] = proche[::-1]
    proche = premier[ca]
    branches = []
    for k in range(c.max() + 1):
        if k == tronc:
            continue
        pts, d, long = axe(P[c == k])
        if long > .12 and (proche == k).sum() > 4000:
            branches.append((k, pts, d, long))
    arbres.append(dict(P=P, U=U, N=N, F=F, c=c, tronc=tronc, A=A, UA=UA, NA=NA, FA=FA, proche=proche, branches=branches))
    print("sapin", t + 1, len(branches), "branches, haut de", round(float(P[c == tronc][:, 1].max()), 2))

# Branches modèles : sept longueurs du premier sapin ; la huitième rangée porte la cime.
a = arbres[0]
tri = sorted(a["branches"], key=lambda b: b[3])
modeles = [tri[int(q * (len(tri) - 1))] for q in (.12, .3, .48, .62, .76, .88, 1.0)]
vert, neige, relief, decoupe = (np.zeros((RANGS * HAUT, 2 * LARGE, n)) for n in (3, 3, 3, 2))
tailles = []


def repere(Q, NN, base, d, courbe, long, dessus):
    l = np.array([-d[2], 0, d[0]])
    s, w = (Q - base) @ d, (Q - base) @ l
    h = Q[:, 1] - np.interp(s, np.linspace(0, long, 7), courbe[:, 1])
    n = np.stack([NN @ d, NN @ l, NN[:, 1]], 1)
    return (np.stack([s, w, h], 1), n) if dessus else (np.stack([s, h, w], 1), n[:, [0, 2, 1]])


for rang in range(RANGS):
    cime = rang == RANGS - 1
    if cime:
        T = a["P"][a["c"] == a["tronc"]]
        haut = T[:, 1].max()
        pts = np.array([[*T[np.abs(T[:, 1] - y).argmin()]] for y in np.linspace(haut - 1.1, haut, 7)])
        long = 1.1 + .75
        qui, quoi = a["A"][:, 1] > haut - 1.1, a["P"][:, 1] > haut - 1.3
    else:
        k, pts, d, long = modeles[rang]
        qui, quoi = a["proche"] == k, a["c"] == k
    fa, fb = a["FA"][qui[a["FA"]].all(1)], a["F"][quoi[a["F"]].all(1)]
    demi, epais = 0, 0
    for vue in range(2):
        if cime:
            # La cime se photographie debout : l'axe est vertical.
            def r(Q, NN):
                s = Q[:, 1] - pts[0][1]
                return np.stack([s, Q[:, 0 if vue else 2] - pts[0][0 if vue else 2], Q[:, 2 if vue else 0]], 1), np.stack([NN[:, 1], NN[:, 0 if vue else 2], np.abs(NN[:, 2 if vue else 0])], 1)
        else:
            def r(Q, NN):
                return repere(Q, NN, pts[0], d, pts, long, vue == 0)
        qa, na = r(a["A"], a["NA"])
        qb, nb = r(a["P"], a["N"])
        v = qa[np.unique(fa)]
        fin = max(np.percentile(v[:, 0], 99.7) + .02, long if not cime else 0)
        lat = np.percentile(np.abs(v[:, 1]), 99.2) + .01
        if vue == 0:
            demi = lat
        else:
            epais = lat
        img, nor, dec = photo([(qa, na, a["UA"], fa, aiguille), (qb, nb, a["U"], fb, ecorce)], (0, fin, -lat, lat))
        y, x = rang * HAUT, vue * LARGE
        zone = np.s_[y:y + HAUT, x:x + LARGE]
        # Neige : elle s'accroche là où les aiguilles sont serrées, en paquets, et bouche les trous.
        grain = nd.gaussian_filter(alea.normal(size=dec.shape), 9) * 22 + nd.gaussian_filter(alea.normal(size=dec.shape), 3) * 5
        if vue == 0 and not cime:
            paquet = nd.gaussian_filter(dec, 7) * 1.25 + grain * .16 - .42
        else:
            plein = dec > .5
            cumul = np.cumsum(plein, 0) if not cime else np.cumsum(plein[:, ::-1], 1)[:, ::-1]
            paquet = nd.gaussian_filter(np.where(plein & (cumul < 15), 1., 0.), 2.5) * 1.5 + grain * .1 - .35
        m = np.clip(paquet * 5, 0, 1)
        bosse = nd.gaussian_filter(np.clip(paquet, 0, .6), 3)
        gx, gy = np.gradient(bosse, axis=1) * 9, np.gradient(bosse, axis=0) * 9
        blanc = np.array([.83, .88, .95]) * (.78 + .5 * np.clip(bosse, 0, .45))[..., None]
        vert[zone] = etendre(img, dec)
        neige[zone] = etendre(np.where(m[..., None] > .02, img * (1 - m[..., None]) + blanc * m[..., None], img), np.maximum(dec, m))
        nor = nor * [.6, .6, 0] + [0, 0, 1]
        nor = nor * (1 - m[..., None]) + np.stack([-gx, gy, np.ones_like(gx)], -1) * m[..., None]
        relief[zone] = etendre(nor / np.linalg.norm(nor, axis=2, keepdims=True), np.maximum(dec, m)) * .5 + .5
        decoupe[zone] = np.stack([dec, np.maximum(dec, m * .98)], -1)
        for bord in (np.s_[y:y + 2, x:x + LARGE], np.s_[y + HAUT - 2:y + HAUT, x:x + LARGE], np.s_[y:y + HAUT, x + LARGE - 2:x + LARGE]):
            decoupe[bord] = 0
    tailles.append((long, fin, demi, epais))


def enregistrer(nom, rgb, alpha=None):
    v = rgb if alpha is None else np.concatenate([rgb, alpha[..., None]], 2)
    Image.fromarray((np.clip(v, 0, 1) * 255).round().astype(np.uint8)).save(OUT / nom, quality=88, method=6, exact=True)


enregistrer("sapin_branches_couleur.webp", vert, decoupe[..., 0])
enregistrer("sapin_neige_couleur.webp", neige, decoupe[..., 1])
enregistrer("sapin_branches_normale.webp", relief)
enregistrer("sapin_neige_normale.webp", relief)
for f, n in (("diff", "couleur"), ("nor_gl", "normale")):
    Image.open(SRC / f"textures/fir_sapling_medium_branches_{f}_1k.jpg").convert("RGB").resize((512, 512)).save(OUT / f"sapin_tronc_{n}.webp", quality=88, method=6)


def glb(chemin, surfaces):
    """surfaces : (matière, positions, normales, tangentes, uv, indices)."""
    bloc, vues, acces, prims = b"", [], [], []

    def ajouter(v, sorte, comp):
        nonlocal bloc
        v = np.ascontiguousarray(v)
        vues.append({"buffer": 0, "byteOffset": len(bloc), "byteLength": v.nbytes})
        e = {"bufferView": len(vues) - 1, "componentType": comp, "count": len(v), "type": sorte}
        if sorte == "VEC3":
            e["min"], e["max"] = v.min(0).tolist(), v.max(0).tolist()
        acces.append(e)
        bloc += v.tobytes() + b"\0" * (-v.nbytes % 4)
        return len(acces) - 1
    for k, (_, P, N, T, U, I) in enumerate(surfaces):
        at = {"POSITION": ajouter(P.astype("f4"), "VEC3", 5126), "NORMAL": ajouter(N.astype("f4"), "VEC3", 5126),
              "TANGENT": ajouter(T.astype("f4"), "VEC4", 5126), "TEXCOORD_0": ajouter(U.astype("f4"), "VEC2", 5126)}
        prims.append({"attributes": at, "indices": ajouter(I.astype("u4").ravel(), "SCALAR", 5125), "material": k})
    j = json.dumps({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": chemin.stem}],
                    "meshes": [{"name": chemin.stem, "primitives": prims}], "materials": [{"name": s[0], "doubleSided": True} for s in surfaces],
                    "buffers": [{"byteLength": len(bloc)}], "bufferViews": vues, "accessors": acces}).encode()
    j += b" " * (-len(j) % 4)
    chemin.write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(j) + len(bloc)) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(bloc), 0x004E4942) + bloc)


longs = np.array([t[0] for t in tailles[:-1]])
for t, a in enumerate(arbres):
    P, N, T, U, I = [], [], [], [], []

    def bande(gauche, droite, normales, tang, u0, u1, v0, v1):
        """Ruban de deux lignes de points."""
        n, k = len(gauche), sum(map(len, P))
        s = np.linspace(u0, u1, n)
        P.append(np.stack([gauche, droite], 1).reshape(-1, 3))
        N.append(np.repeat(normales, 2, 0) if len(normales) == n else normales)
        T.append(np.tile([*tang, 1.0], (2 * n, 1)))
        U.append(np.stack([np.stack([s, np.full(n, v0)], 1), np.stack([s, np.full(n, v1)], 1)], 1).reshape(-1, 2))
        i = k + 2 * np.arange(n - 1)[:, None]
        I.append(np.concatenate([i + [0, 2, 1], i + [1, 2, 3]], 0))

    for _, pts, d, long in a["branches"]:
        ordre = np.argsort(np.abs(longs - long))[:2]
        rang = int(ordre[alea.integers(2)] if abs(longs[ordre[1]] - long) < .2 else ordre[0])
        ref = tailles[rang]
        e = long / ref[0]
        l = np.array([-d[2], 0, d[0]])
        # Le bout de la photo dépasse la branche : on prolonge l'axe dans sa dernière direction.
        s = np.linspace(0, ref[1] * e, 5)
        ligne = np.stack([np.interp(s, np.linspace(0, long, 7), pts[:, j]) for j in range(3)], 1)
        bout = pts[-1] - pts[-2]
        ligne += np.maximum(s - long, 0)[:, None] * (bout / np.linalg.norm(bout))
        v = rang / RANGS
        pas = 1 / RANGS
        w, h = ref[2] * e, ref[3] * e
        pli = np.array([0, -.28 * w, 0])
        for sens in (1, -1):
            bord = ligne + l * w * sens + pli * np.linspace(.4, 1.2, 5)[:, None]
            n = np.array([0, 1, 0]) + l * .45 * sens + d * .25
            nn = np.tile(n / np.linalg.norm(n), (5, 1))
            if sens > 0:
                bande(bord, ligne, nn, d, 0, .5, v, v + pas / 2)
            else:
                bande(ligne, bord, nn, d, 0, .5, v + pas / 2, v + pas)
        n = np.array([0, .8, 0]) + l * .6
        bande(ligne + [0, h, 0], ligne - [0, h, 0], np.tile(n / np.linalg.norm(n), (5, 1)), d, .5, 1, v, v + pas)
    # Cime : trois plans croisés.
    tr = a["P"][a["c"] == a["tronc"]]
    haut, ref = tr[:, 1].max(), tailles[-1]
    pied = tr[np.abs(tr[:, 1] - (haut - 1.1)).argmin()] * [1, 0, 1] + [0, haut - 1.1, 0]
    for k in range(3):
        u = np.array([np.cos(k * np.pi / 3), 0, np.sin(k * np.pi / 3)])
        axe_v = pied + np.linspace(0, ref[1], 3)[:, None] * [0, 1, 0]
        w = ref[2 if k % 2 == 0 else 3]
        n = np.array([-u[2], .7, u[0]])
        bande(axe_v + u * w, axe_v - u * w, np.tile(n / np.linalg.norm(n), (3, 1)), [0, 1, 0], .5 * (k % 2), .5 * (k % 2) + .5, 1 - 1 / RANGS, 1)
    # Tronc et grosses branches d'origine, tels quels (tronc) ; les branches sont déjà sur les photos.
    f = a["F"][(a["c"] == a["tronc"])[a["F"][:, 0]]]
    garde, i = np.unique(f, return_inverse=True)
    surf = [("T_sapin_tronc", a["P"][garde], a["N"][garde], np.tile([0, 1, 0, 1.], (len(garde), 1)), a["U"][garde], i.reshape(-1, 3)),
            ("T_sapin_branches", *map(np.concatenate, (P, N, T, U, I)))]
    glb(OUT / f"sapin_{t + 1}.glb", surf)
    print(f"sapin_{t + 1}.glb", len(f) + sum(map(len, I)), "triangles")
