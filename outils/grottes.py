#!/usr/bin/env python3
"""Creuse les grottes du jeu : python3 outils/grottes.py [noms…]   (demande numpy, scipy, scikit-image)

Chaque grotte est un volume de vide (salles + galeries) taillé dans la roche, avec strates, bosses, stalactites et mares.
Sort dans assets/fabrique/grottes/ :  <id>.glb (parois, couleur des sommets = creux sombres)
et <id>.json (entrée, salles, et les endroits où poser filons, lampes, cristaux, objets au sol : lu par scripts/grotte.gd).
« bouche » = le rocher percé posé sur les îles, par où l'on entre.
"""
import json, struct, sys
from pathlib import Path
import numpy as np
from scipy.ndimage import map_coordinates, zoom
from skimage.measure import marching_cubes

SORTIE = Path(__file__).resolve().parent.parent / "assets/fabrique/grottes"
PAS = 0.45

# salles : nombre de grandes salles ; large : leur rayon ; pente : descente par salle ; pics : stalactites par salle ; mares : salles inondées
GROTTES = {
    "depart":    dict(graine=11, salles=4, large=(4.5, 6.5), pente=1.2, pics=9, mares=1, bosse=0.8),
    "recif":     dict(graine=23, salles=3, large=(4.0, 5.5), pente=0.8, pics=5, mares=1, bosse=1.0),
    "mycelia":   dict(graine=37, salles=5, large=(5.0, 7.5), pente=1.4, pics=8, mares=1, bosse=0.9),
    "marais":    dict(graine=41, salles=5, large=(4.5, 7.0), pente=1.0, pics=12, mares=3, bosse=0.8),
    "braisebec": dict(graine=53, salles=6, large=(5.5, 9.0), pente=1.8, pics=7, mares=3, bosse=1.2),
    "givre":     dict(graine=67, salles=6, large=(5.5, 9.0), pente=1.6, pics=16, mares=1, bosse=0.7),
    "coques":    dict(graine=71, salles=5, large=(5.0, 7.5), pente=1.2, pics=9, mares=2, bosse=1.0),
    "valcendre": dict(graine=97, salles=8, large=(6.0, 11.0), pente=2.0, pics=7, mares=2, bosse=1.1),
    "orvelane":  dict(graine=83, salles=8, large=(5.5, 10.0), pente=2.2, pics=10, mares=2, bosse=1.0),
}


def bruit(forme, echelle, de, octaves=3):
    """Bruit lisse 3D : grilles de hasard agrandies, `echelle` = taille des bosses en mailles (z, y, x)."""
    total = np.zeros(forme, np.float32)
    force = 1.0
    e = np.array(echelle, float)
    for _ in range(octaves):
        petit = np.maximum(np.ceil(np.array(forme) / e).astype(int) + 3, 4)
        g = de.standard_normal(petit).astype(np.float32)
        z = zoom(g, (np.array(forme) + 2 * e) / petit, order=3)[:forme[0], :forme[1], :forme[2]]
        total[:z.shape[0], :z.shape[1], :z.shape[2]] += force * z
        force *= 0.5
        e = np.maximum(e * 0.5, 1.5)
    return total


def union(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def tracer(c, de):
    """Entrée en (0,0,0) vers -Z, puis une chaîne de salles avec des culs-de-sac."""
    noeuds = [dict(p=np.array([0.0, 0.0, 1.0]), r=2.0, h=2.9)]
    liens = []
    noeuds.append(dict(p=np.array([0.0, -0.3, -7.0]), r=2.1, h=3.0))
    liens.append((0, 1, 1.75))
    cap = -np.pi / 2
    dernier = 1
    for i in range(c["salles"]):
        for essai in range(400):
            r = de.uniform(*c["large"])
            base = dernier if essai < 200 else int(de.integers(1, len(noeuds)))
            a = cap + de.normal(0, 0.75 + essai * 0.01)
            d = noeuds[base]["r"] + r + de.uniform(4.0, 8.0)
            p = noeuds[base]["p"] + np.array([np.cos(a) * d, 0, np.sin(a) * d])
            p[1] = noeuds[base]["p"][1] - c["pente"] * de.uniform(0.5, 1.4)
            if p[2] < -r - 2 and all(np.hypot(*(p - n["p"])[[0, 2]]) > r + n["r"] + 3.0 for n in noeuds):
                break
        else:
            continue
        noeuds.append(dict(p=p, r=r, h=de.uniform(0.75, 1.05) * r + 1.4))
        liens.append((base, len(noeuds) - 1, de.uniform(1.7, 2.3)))
        cap = np.arctan2(p[2] - noeuds[base]["p"][2], p[0] - noeuds[base]["p"][0])
        if de.random() > 0.3:
            dernier = len(noeuds) - 1
    return noeuds, liens


def concretion(t, r0, onde):
    """Rayon d'une stalactite selon la distance à sa pointe : bout rond, bourrelets de calcaire, base évasée."""
    t = np.clip(t, 0, 2.0)
    return np.sqrt(np.clip(t * 5, 0, 1)) * (0.3 + 0.35 * r0 * t + 0.65 * r0 * t ** 3 + 0.07 * np.sin(onde * 5.5) * np.clip(t * 3, 0, 1))


def adoucir(sol, axes, mini):
    """Le long des couloirs, le sol monte ou descend en pente douce."""
    relief = sol.copy()
    for pts in axes:
        L = np.concatenate([[0], np.cumsum([np.hypot(*(b - a)[[0, 2]]) for a, b in zip(pts[:-1], pts[1:])])])
        s = np.arange(0, L[-1], 0.3)
        q = np.array([[np.interp(k, L, [p[i] for p in pts]) for i in (0, 2)] for k in s])
        ou = ((q - mini[[0, 2]]) / PAS).T
        h = map_coordinates(sol, ou, order=1, mode="nearest")
        # Moyenne glissante de 5 m : la plus forte marche devient une rampe.
        n = 17
        doux = np.convolve(np.pad(h, n // 2, mode="edge"), np.ones(n) / n, "valid")
        pente = np.abs(np.diff(doux)).max() / 0.3 if len(doux) > 1 else 0
        if pente > 0.7:
            print("  pente forte :", round(float(pente), 2))
        X2, Z2 = np.meshgrid(mini[0] + np.arange(sol.shape[0]) * PAS, mini[2] + np.arange(sol.shape[1]) * PAS, indexing="ij")
        d2 = ((X2[..., None] - q[:, 0]) ** 2 + (Z2[..., None] - q[:, 1]) ** 2)
        k = d2.argmin(-1)
        w = np.clip(1.6 - np.sqrt(np.take_along_axis(d2, k[..., None], -1)[..., 0]) / 1.8, 0, 1)
        relief = relief * (1 - w) + doux[k] * w
    return relief


def creuser(nom, c):
    de = np.random.default_rng(c["graine"])
    noeuds, liens = tracer(c, de)
    P = np.array([n["p"] for n in noeuds])
    marge = 4.0 + c["large"][1]
    mini = P.min(0) - [marge, 4.5, marge]
    maxi = P.max(0) + [marge, c["large"][1] + 5.5, marge]
    maxi[2] = 4.5
    taille = np.ceil((maxi - mini) / PAS).astype(int)
    x, y, z = (mini[i] + np.arange(taille[i], dtype=np.float32) * PAS for i in range(3))
    X, Y, Z = np.meshgrid(x, y, z, indexing="ij")
    forme = X.shape
    vide = np.full(forme, 50.0, np.float32)
    # Hauteur du sol : moyenne des sols proches.
    poids = np.zeros((forme[0], forme[2]), np.float32) + 1e-9
    sol = np.zeros_like(poids)
    X2, Z2 = X[:, 0, :], Z[:, 0, :]

    def marquer(d, h, force=1.0):
        nonlocal sol, poids
        w = force * np.exp(-np.maximum(d, 0) * 1.3) + 1e-9 * np.exp(-d * 0.05)
        sol = sol + w * h
        poids = poids + w

    galeries, axes = [], []
    for a, b, r in liens:
        A, B = noeuds[a]["p"], noeuds[b]["p"]
        ab = B - A
        # Galerie en zigzag léger : deux coudes.
        n = np.array([-ab[2], 0, ab[0]]) / (np.hypot(ab[0], ab[2]) + 1e-6)
        pts = [A, A + ab * 0.35 + n * de.normal(0, 1.2), A + ab * 0.68 + n * de.normal(0, 1.2), B]
        if a == 0:
            pts = [A, B]
        for s in ([0.55] if a == 0 else [0.42, 0.58]):
            q0, q1 = (pts[0], pts[-1]) if a == 0 else (pts[1], pts[2])
            v = (q1 - q0) / np.linalg.norm((q1 - q0)[[0, 2]])
            q = q0 + (q1 - q0) * (s if a == 0 else (s - 0.35) / 0.3)
            galeries.append([round(float(x), 2) for x in (*q, v[0], v[2], r)])
        axes.append(pts)
        for q0, q1 in zip(pts[:-1], pts[1:]):
            v = q1 - q0
            t = np.clip(((X - q0[0]) * v[0] + (Z - q0[2]) * v[2]) / (v[0] ** 2 + v[2] ** 2), 0, 1)
            dx, dz = X - q0[0] - t * v[0], Z - q0[2] - t * v[2]
            dy = Y - (q0[1] + t * v[1]) - r * 0.62
            d = np.sqrt(dx ** 2 + dz ** 2 + (dy * 0.85) ** 2) - r
            vide = union(vide, d, 0.8)
            t2 = t[:, 0, :]
            marquer(np.sqrt(dx[:, 0, :] ** 2 + dz[:, 0, :] ** 2) - r, q0[1] + t2 * v[1])
    for n in noeuds[2:]:
        p, r, h = n["p"], n["r"], n["h"]
        rx, rz = r * de.uniform(0.85, 1.15), r * de.uniform(0.85, 1.15)
        q = np.sqrt(((X - p[0]) / rx) ** 2 + ((Z - p[2]) / rz) ** 2 + ((Y - p[1] - 0.6) / h) ** 2)
        vide = union(vide, (q - 1) * min(r, h), 1.6)
        marquer(np.hypot(X2 - p[0], Z2 - p[2]) - r, p[1], 2.0)
    sol /= poids
    # Mares : un creux au milieu de certaines salles.
    mares = []
    for i in de.permutation(np.arange(2, len(noeuds)))[: c["mares"]]:
        n = noeuds[i]
        a = de.uniform(0, 2 * np.pi)
        r = n["r"] * de.uniform(0.38, 0.5)
        m = n["p"] + np.array([np.cos(a), 0, np.sin(a)]) * n["r"] * 0.3
        d = np.hypot(X2 - m[0], Z2 - m[2])
        sol -= 1.15 * np.clip(1.25 - d / r, 0, 1) ** 0.7
        mares.append([round(float(v), 2) for v in (m[0], n["p"][1] - 0.28, m[2], r * 1.35)])
    # Bosses de la roche : grandes masses, strates couchées, petits éclats.
    e = 1 / PAS
    grosse = bruit(forme, (5.5 * e, 3.6 * e, 5.5 * e), de)
    strate = bruit(forme, (6 * e, 0.8 * e, 6 * e), de, 2)
    eclat = np.abs(bruit(forme, (1.5 * e, 1.3 * e, 1.5 * e), de, 2))
    calme = np.clip((np.hypot(X, np.minimum(Z + 3, 0)) - 1.5) / 4, 0.15, 1)
    vide += (grosse * 0.42 * c["bosse"] + strate * 0.16 - eclat * 0.26 + 0.1) * calme
    # Stalactites, stalagmites, colonnes.
    for n in noeuds[2:]:
        for _ in range(c["pics"]):
            a, d = de.uniform(0, 2 * np.pi), n["r"] * np.sqrt(de.uniform(0.12, 0.95))
            cx, cz = n["p"][0] + np.cos(a) * d, n["p"][2] + np.sin(a) * d
            i, k = int((cx - mini[0]) / PAS), int((cz - mini[2]) / PAS)
            if not (0 <= i < forme[0] and 0 <= k < forme[2]):
                continue
            colonne = np.where(vide[i, :, k] < 0)[0]
            if len(colonne) < 5:
                continue
            haut, bas = y[colonne[-1]], max(y[colonne[0]], sol[i, k])
            r0 = de.uniform(0.35, 0.85)
            L = min(de.uniform(1.4, 4.0) * r0 * 1.8, (haut - bas) * 0.55)
            rad = np.hypot(X - cx, Z - cz)
            pic = (rad - concretion((Y - (haut - L)) / L, r0, Y + cx)) * 0.8
            pic = np.maximum(pic, (haut - L) - Y)
            vide = -union(-vide, pic, 0.35)
            if de.random() < 0.55:
                L2 = L * de.uniform(0.3, 0.7)
                pic = (rad - concretion((bas + L2 - Y) / L2, r0 * 1.2, Y * 1.3 + cz)) * 0.8
                vide = -union(-vide, np.maximum(pic, Y - bas - L2), 0.35)
    # Le passage du mineur : un couloir toujours libre d'une salle à l'autre, sans marche trop haute.
    sol = adoucir(sol, axes, mini)
    for pts in axes:
        for q0, q1 in zip(pts[:-1], pts[1:]):
            v = q1 - q0
            t2 = np.clip(((X2 - q0[0]) * v[0] + (Z2 - q0[2]) * v[2]) / (v[0] ** 2 + v[2] ** 2), 0, 1)
            loin = np.hypot(X2 - q0[0] - t2 * v[0], Z2 - q0[2] - t2 * v[2])[:, None, :]
            haut = Y - sol[:, None, :]
            vide = union(vide, np.maximum(loin - 1.35 + 0.12 * np.maximum(haut, 0) ** 1.5, np.maximum(haut - 2.6, -haut - 1.0)), 0.35)
    # Le sol de terre battue, un peu bosselé.
    creux = bruit((forme[0], 4, forme[2]), (2.6 * e, 4, 2.6 * e), de, 2)[:, 0, :] * 0.07
    vide = -union(-vide, -((sol + creux)[:, None, :] - Y), 0.35)
    # Bouche de sortie : on laisse l'entrée ouverte (la lumière du jour y entre), le reste est fermé.
    for ax in (0, 1):
        for bord in (0, -1):
            vide[(slice(None),) * ax + (bord,)] = 3.0
    vide[:, :, 0] = 3.0
    somm, faces, norm, _ = marching_cubes(vide, 0.0, spacing=(PAS,) * 3)
    faces, somm, norm = garder_le_plus_grand(faces, somm, norm)
    somm = somm + mini
    couleur = creux_sombres(vide, somm, norm, mini)
    faces = orienter(faces, somm, norm)
    ecrire(nom, somm, norm, couleur, faces)
    fiche = placer(nom, noeuds, somm, norm, mares, sol, vide, mini, de)
    fiche["galeries"] = galeries
    fiche["plan"] = dessiner_plan(nom, vide, sol, mares, mini)
    fiche["boite"] = [[round(float(v), 2) for v in mini], [round(float(v), 2) for v in maxi]]
    (SORTIE / f"{nom}.json").write_text(json.dumps(fiche, ensure_ascii=False))
    print(nom, len(faces), "triangles,", {k: len(v) for k, v in fiche.items()}, "étendue", np.round(maxi - mini, 0))


def dessiner_plan(nom, vide, sol, mares, mini):
    """La grotte vue de dessus pour la mini-carte (<id>_plan.png) ; rend [centre x, centre z, demi-côté]."""
    from PIL import Image, ImageFilter
    i, k = np.meshgrid(np.arange(sol.shape[0]), np.arange(sol.shape[1]), indexing="ij")
    j = np.clip(((sol + 1.0 - mini[1]) / PAS).astype(int), 0, vide.shape[1] - 1)
    ouvert = vide[i, j, k] < 0
    N = 256
    centre = np.array([mini[0] + sol.shape[0] * PAS / 2, mini[2] + sol.shape[1] * PAS / 2])
    demi = max(sol.shape) * PAS / 2 + 2
    u = (np.arange(N) + 0.5) / N * 2 * demi - demi
    ii = ((u + centre[0] - mini[0]) / PAS).astype(int)
    kk = ((u + centre[1] - mini[2]) / PAS).astype(int)
    dedans = (ii >= 0) & (ii < sol.shape[0])
    dedans2 = (kk >= 0) & (kk < sol.shape[1])
    m = np.zeros((N, N), np.float32)
    m[np.ix_(dedans2, dedans)] = ouvert[np.ix_(ii[dedans], kk[dedans2])].T
    lisse = lambda a, r: np.asarray(Image.fromarray((a * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r)), np.float32) / 255
    s = np.clip(lisse(m, 1.6) * 3 - 1, 0, 1)[..., None]
    bord = np.clip(1 - np.abs(lisse(m, 1.6) - 0.5) * 5, 0, 1)[..., None]
    img = np.array([38, 30, 26]) * (1 - s) + np.array([168, 142, 104]) * s
    U, V = np.meshgrid(u + centre[0], u + centre[1])
    for a in mares:
        e = (np.clip((a[3] * 0.8 - np.hypot(U - a[0], V - a[2])) * 1.5, 0, 1)[..., None]) * s
        img = img * (1 - e) + np.array([70, 104, 116]) * e
    img = img * (1 - bord) + np.array([14, 10, 8]) * bord
    Image.fromarray(img.astype(np.uint8)).save(SORTIE / f"{nom}_plan.png")
    return [round(float(v), 2) for v in (*centre, demi)]


def garder_le_plus_grand(faces, somm, norm):
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    n = len(somm)
    g = coo_matrix((np.ones(len(faces) * 2), (np.r_[faces[:, 0], faces[:, 1]], np.r_[faces[:, 1], faces[:, 2]])), shape=(n, n))
    _, lab = connected_components(g, directed=False)
    grand = np.bincount(lab).argmax()
    garde = lab == grand
    nouveau = np.cumsum(garde) - 1
    return nouveau[faces[garde[faces[:, 0]]]], somm[garde], norm[garde]


def lire(vide, p, mini):
    return map_coordinates(vide, ((p - mini) / PAS).T, order=1, mode="nearest")


def creux_sombres(vide, somm, norm, mini):
    """Occultation : combien d'air devant chaque point (le vide est négatif)."""
    g = np.stack([lire(vide, somm + np.eye(3)[i] * PAS, mini) - lire(vide, somm - np.eye(3)[i] * PAS, mini) for i in range(3)], 1)
    norm[:] = -g / (np.linalg.norm(g, axis=1, keepdims=True) + 1e-9)  # vers l'air
    ao = np.zeros(len(somm))
    for d, w in ((0.5, 0.3), (1.0, 0.3), (2.0, 0.25), (3.5, 0.15)):
        ao += w * np.clip(-lire(vide, somm + norm * d, mini) / d, 0, 1)
    return np.clip(0.18 + ao * 1.1, 0, 1)


def orienter(faces, somm, norm):
    a, b, c = somm[faces[:, 0]], somm[faces[:, 1]], somm[faces[:, 2]]
    envers = (np.cross(b - a, c - a) * norm[faces[:, 0]]).sum(1) < 0
    faces = faces.copy()
    faces[envers] = faces[envers][:, ::-1]
    return faces


def espacer(points, ecart, maxi, de, deja=None):
    choisis = [] if deja is None else list(deja)
    debut = len(choisis)
    for i in de.permutation(len(points))[:6000]:
        p = points[i][:3]
        if all(np.linalg.norm(p - q[:3]) > ecart for q in choisis):
            choisis.append(points[i])
            if len(choisis) - debut >= maxi:
                break
    return choisis[debut:]


def placer(nom, noeuds, somm, norm, mares, sol, vide, mini, de):
    i = np.clip(((somm[:, 0] - mini[0]) / PAS).astype(int), 0, sol.shape[0] - 1)
    k = np.clip(((somm[:, 2] - mini[2]) / PAS).astype(int), 0, sol.shape[1] - 1)
    haut = somm[:, 1] - sol[i, k]
    tout = np.c_[somm, norm]
    sec = np.ones(len(somm), bool)
    for m in mares:
        sec &= np.hypot(somm[:, 0] - m[0], somm[:, 2] - m[2]) > m[3] + 0.4
    loin = somm[:, 2] < -5.0
    degage = lire(vide, somm + norm * 1.6, mini) < -0.9  # place pour le joueur devant
    mur = (np.abs(norm[:, 1]) < 0.35) & loin
    n = len(noeuds) - 2
    filons = espacer(tout[mur & degage & sec & (haut > 0.6) & (haut < 1.2)], 3.4, 5 * n, de)
    lampes = espacer(tout[mur & degage & (haut > 1.9) & (haut < 2.3)], 8.5, 3 * n + 2, de)
    cristaux = espacer(tout[loin & (norm[:, 1] > -0.2) & (haut > -0.1) & (haut < 2.5) & (np.abs(norm[:, 1]) < 0.8)], 2.2, 9 * n, de, filons + lampes)
    plat = tout[(norm[:, 1] > 0.94) & (haut < 0.35) & loin & sec & (lire(vide, somm + [0, 1.0, 0], mini) < -0.75)]
    objets = espacer(plat, 2.0, 12 * n, de)
    fond = max(noeuds[2:], key=lambda s: np.linalg.norm(s["p"]))["p"]
    tresor = min(plat, key=lambda s: np.linalg.norm(s[:3] - fond))
    r = lambda l: [[round(float(v), 3) for v in s] for s in l]
    return dict(salles=[[round(float(v), 2) for v in (*s["p"], s["r"], s["h"])] for s in noeuds[2:]], mares=mares,
                filons=r(filons), lampes=r(lampes), cristaux=r(cristaux), sols=r(objets), tresor=r([tresor]))


def ecrire(nom, somm, norm, gris, faces):
    couleur = np.clip(np.c_[gris, gris, gris, np.ones(len(gris))] * 255, 0, 255).astype(np.uint8)
    blocs = [somm.astype("<f4").tobytes(), norm.astype("<f4").tobytes(), couleur.tobytes(), faces.astype("<u4").tobytes()]
    vues, ou = [], 0
    for i, b in enumerate(blocs):
        vues.append(dict(buffer=0, byteOffset=ou, byteLength=len(b), target=34963 if i == 3 else 34962))
        ou += len(b)
    acc = [dict(bufferView=0, componentType=5126, count=len(somm), type="VEC3", min=somm.min(0).astype(float).tolist(), max=somm.max(0).astype(float).tolist()),
           dict(bufferView=1, componentType=5126, count=len(somm), type="VEC3"),
           dict(bufferView=2, componentType=5121, normalized=True, count=len(somm), type="VEC4"),
           dict(bufferView=3, componentType=5125, count=faces.size, type="SCALAR")]
    j = dict(asset=dict(version="2.0"), scene=0, scenes=[dict(nodes=[0])], nodes=[dict(mesh=0, name="Roche")], buffers=[dict(byteLength=ou)],
             bufferViews=vues, accessors=acc, meshes=[dict(name="Roche", primitives=[dict(attributes=dict(POSITION=0, NORMAL=1, COLOR_0=2), indices=3)])])
    t = json.dumps(j).encode()
    t += b" " * (-len(t) % 4)
    d = b"".join(blocs)
    SORTIE.mkdir(parents=True, exist_ok=True)
    (SORTIE / f"{nom}.glb").write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(t) + len(d)) + struct.pack("<II", len(t), 0x4E4F534A) + t + struct.pack("<II", len(d), 0x004E4942) + d)


def bouche(k):
    """Rocher percé d'une entrée (3 formes) : ouverture vers +Z, seuil à y = 0, la galerie se perd dans le noir."""
    global PAS
    avant, PAS = PAS, 0.22
    de = np.random.default_rng(500 + k)
    mini, maxi = np.array([-6.5, -2.4, -7.0]), np.array([6.5, 7.0, 5.0])
    t = np.ceil((maxi - mini) / PAS).astype(int)
    x, y, z = (mini[i] + np.arange(t[i], dtype=np.float32) * PAS for i in range(3))
    X, Y, Z = np.meshgrid(x, y, z, indexing="ij")
    roc = np.full(X.shape, 50.0, np.float32)
    for i in range(7):
        a = np.pi + i / 6 * np.pi * 1.0 + de.normal(0, 0.1)
        c = np.array([np.cos(a) * 3.3, de.uniform(0.2, 0.8), np.sin(a) * 3.2 - 0.6])
        r = np.array([de.uniform(2.0, 2.8), de.uniform(2.6, 4.2), de.uniform(1.9, 2.7)])
        roc = union(roc, (np.sqrt(((X - c[0]) / r[0]) ** 2 + ((Y - c[1]) / r[1]) ** 2 + ((Z - c[2]) / r[2]) ** 2) - 1) * r.min(), 0.7)
    dome = (np.sqrt((X / 3.4) ** 2 + ((Y - 2.0) / 3.1) ** 2 + ((Z + 2.2) / 3.2) ** 2) - 1) * 3.0
    roc = union(roc, dome, 0.8)
    e = 1 / PAS
    roc += bruit(X.shape, (2.6 * e, 1.6 * e, 2.6 * e), de) * 0.3 + bruit(X.shape, (4 * e, 0.45 * e, 4 * e), de, 2) * 0.1 - np.abs(bruit(X.shape, (0.9 * e, 0.9 * e, 0.9 * e), de, 2)) * 0.16
    trou = np.sqrt((X / 1.45) ** 2 + ((Y - 1.0) / 1.55) ** 2) - 1 + np.clip(-3.6 - Z, 0, 9) * 0.9 + bruit(X.shape, (1.6 * e,) * 3, de, 2) * 0.05
    roc = -union(-roc, trou * 1.4, 0.3)
    roc[0], roc[-1], roc[:, 0], roc[:, -1], roc[:, :, 0], roc[:, :, -1] = 1, 1, 1, 1, 1, 1
    somm, faces, norm, _ = marching_cubes(roc, 0.0, spacing=(PAS,) * 3)
    faces, somm, norm = garder_le_plus_grand(faces, somm, norm)
    somm += mini
    gris = creux_sombres(-roc, somm, norm, mini)
    fond = np.clip((-0.6 - somm[:, 2]) / 2.2, 0, 1) * (np.hypot(somm[:, 0] / 1.9, (somm[:, 1] - 1) / 2.0) < 1)
    gris *= 1 - fond * 0.97
    ecrire(f"bouche_{k}", somm, norm, gris, orienter(faces, somm, norm))
    print("bouche", k, len(faces))
    PAS = avant


if __name__ == "__main__":
    noms = sys.argv[1:] or [*GROTTES, "bouche"]
    for nom in noms:
        if nom == "bouche":
            for k in range(3):
                bouche(k)
        else:
            creuser(nom, GROTTES[nom])
