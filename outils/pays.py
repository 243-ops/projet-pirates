"""Outils communs pour sculpter le relief d'un royaume (1024 x 1024 m, un point par mètre). Voir outils/sculpter_valcendre.py.
Repère : x vers l'est, z vers le sud, (0, 0) = centre de l'île."""
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.spatial import cKDTree

N = 1024
z, x = np.mgrid[0:N, 0:N].astype(float) - N / 2


def bruit(echelle, octaves=5, graine=0, plis=False):
    """Bruit lisse par interpolation de grilles aléatoires ; plis = crêtes pointues."""
    g = np.random.default_rng(graine)
    total, force = np.zeros((N, N)), 1.0
    for o in range(octaves):
        pas = echelle / 2 ** o
        n = int(N / pas) + 6
        grille = g.uniform(-1, 1, (n, n))
        d = g.uniform(1, 2, 2)
        v = map_coordinates(grille, [(z + N / 2) / pas + d[0], (x + N / 2) / pas + d[1]], order=3)
        total += force * (1 - 2.2 * np.abs(v) if plis else v)
        force *= 0.5
    return total / 1.6


def lisse(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def erosion(h, gouttes, hasard, pas=70):
    """Des gouttes d'eau descendent la pente, creusent des ravines et déposent plus bas."""
    p = hasard.uniform(4, N - 5, (gouttes, 2))
    v = np.zeros((gouttes, 2))
    charge, eau = np.zeros(gouttes), np.ones(gouttes)
    for _ in range(pas):
        gz, gx = np.gradient(h)
        i = p.astype(int)
        pente = np.stack([gz[i[:, 0], i[:, 1]], gx[i[:, 0], i[:, 1]]], 1)
        v = v * 0.55 - pente * 0.9
        norme = np.linalg.norm(v, axis=1, keepdims=True) + 1e-6
        q = np.clip(p + v / np.maximum(norme, 0.6), 2, N - 3)
        j = q.astype(int)
        chute = h[i[:, 0], i[:, 1]] - h[j[:, 0], j[:, 1]]
        capacite = np.clip(chute, 0, 1.5) * np.minimum(norme[:, 0], 2) * eau * 1.6
        echange = np.where(chute < 0, np.minimum(charge, -chute), (charge - capacite) * np.where(charge > capacite, 0.25, 0.3))
        echange = np.clip(echange, -0.12, 0.3)
        depot = np.zeros_like(h)
        np.add.at(depot, (i[:, 0], i[:, 1]), echange)
        h = h + gaussian_filter(np.clip(depot, -0.6, 0.6), 0.9)
        charge = np.maximum(charge - echange, 0)
        eau *= 0.975
        p = q
    return h


def aplanir(h, plats):
    """Endroits plats : (x, z, rayon, altitude)."""
    for px, pz, pr, ph in plats:
        dp = np.hypot(x - px, z - pz)
        bord = pr * 0.55 + abs(ph - np.median(h[dp < pr + 10])) * 1.6 + 8
        w = 1 - lisse(pr, pr + bord, dp)
        h = h * (1 - w) + ph * w
    return h


def courbe(pts):
    """Ligne douce passant par tous les points, un point par mètre."""
    P = np.array(pts, float)
    P = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]])
    trace = []
    for k in range(1, len(P) - 2):
        n = int(np.hypot(*(P[k + 1] - P[k])))
        for t in np.linspace(0, 1, n, endpoint=False):
            a, b, c, e = P[k - 1:k + 3]
            trace.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - e) * t * t + (3 * b - a - 3 * c + e) * t ** 3))
    trace.append(P[-2])
    return np.array(trace)


def distance_a(trace, portee=40):
    """Distance de chaque point du pays à une ligne, et numéro du point le plus proche."""
    dist, ou = cKDTree(trace).query(np.stack([x.ravel(), z.ravel()], 1), distance_upper_bound=portee)
    return dist.reshape(N, N), np.minimum(ou, len(trace) - 1).reshape(N, N)


def tailler_routes(h, routes):
    """Routes (largeur, pavée, points, talus) : on suit la pente, adoucie, et on taille ou remblaie autour. Talus : 1,3 = doux, 0,3 = murs."""
    masque = np.zeros((N, N))
    for largeur, pavee, pts, talus in routes:
        trace = courbe(pts)
        y = map_coordinates(h, [trace[:, 1] + N / 2, trace[:, 0] + N / 2], order=1)
        debut, fin = y[0], y[-1]
        for _ in range(400):
            y[1:-1] = (y[:-2] + y[2:]) * 0.25 + y[1:-1] * 0.5
        pas = np.arange(len(y)) * 0.27
        y = np.clip(y, np.maximum(debut - pas, fin - pas[::-1]), np.minimum(debut + pas, fin + pas[::-1]))
        for _ in range(200):  # jamais plus de 30 cm par mètre
            y[1:] = np.clip(y[1:], y[:-1] - 0.30, y[:-1] + 0.30)
            y[:-1] = np.clip(y[:-1], y[1:] - 0.30, y[1:] + 0.30)
        y[0], y[-1] = debut, fin
        dist, ou = distance_a(trace)
        ecart = np.where(np.isfinite(dist), np.abs(h - y[ou]), 0)
        portee = largeur + 1.5 + talus + np.minimum(ecart * talus, 22)
        w = np.where(np.isfinite(dist), 1 - lisse(largeur + 0.8, portee + 1, np.minimum(dist, 99)), 0)
        h = h * (1 - w) + y[ou] * w
        trait = 1 - lisse(largeur * 0.6, largeur + 0.7, np.where(np.isfinite(dist), dist, 99) + 0.7 * bruit(7, 2, 33))
        masque = np.maximum(masque, trait * (1.0 if pavee else 0.5))
        print("route", pts[0], "->", pts[-1], len(trace), "m, pente max %.2f" % np.abs(np.diff(y)).max())
    return h, masque


def marches(h, zone, pas, flou=8.0, epais=1.0):
    """Taille le terrain en gradins de « pas » mètres là où zone = 1. Rend (sol, numéro du gradin, vrai sur les murs)."""
    doux = gaussian_filter(h, flou)
    gz, gx = np.gradient(doux)
    pente = np.hypot(gx, gz)
    k = np.floor(doux / pas)
    f = doux / pas - k
    fen = np.clip(pente / pas * epais, 0.03, 0.6)
    monte = np.clip((f - (1 - fen)) / fen, 0, 1)
    return h * (1 - zone) + (k + monte) * pas * zone, k, (monte > 0) & (zone > 0.5)


def creux_et_cretes(h):
    return np.clip(0.5 + (h - gaussian_filter(h, 5)) * 0.16 + (gaussian_filter(h, 3) - gaussian_filter(h, 16)) * 0.035, 0, 1)


def ranger(sortie, h, route, champs, foret, cote, sombre=False):
    """Écrit les données brutes pour outils/ranger_royaume.gd, et un aperçu ombré."""
    gz, gx = np.gradient(h)
    raide = np.hypot(gx, gz)
    (np.round(h * 256) / 256).astype("<f4").tofile(sortie + "/hauteurs.raw")
    m = np.stack([route, champs, foret, creux_et_cretes(h)], -1)
    (np.clip(m, 0, 1) * 255).astype(np.uint8).tofile(sortie + "/masques.raw")
    a = np.arange(360) * np.pi / 180
    cote(a).astype("<f4").tofile(sortie + "/cote.raw")
    print("altitude", h.min(), h.max(), "| terre", int((h > 0.4).sum()), "m2 | pente > 45 :", int((raide > 1).sum()))
    ombre = np.clip(0.55 + (gx * 0.6 + gz * 0.6) * -0.6, 0.15, 1.2)[..., None]
    c = np.where(h[..., None] < 0, [40, 90, 130], np.where(h[..., None] < 2.4, [110, 100, 95] if sombre else [215, 195, 145], [105, 140, 65]))
    c = np.where((raide > 0.75)[..., None], [125, 115, 105], c)
    c = np.where((h > 72)[..., None], [70, 62, 60] if sombre else [235, 240, 250], c)
    c = np.where((champs > 0.1)[..., None], [150, 140, 125], c)
    c = np.where((champs > 0.35)[..., None], [205, 175, 75], c)
    c = np.where((champs > 0.6)[..., None], [110, 160, 60], c)
    c = np.where((champs > 0.85)[..., None], [90, 130, 150], c)
    c = c * (1 - 0.5 * foret[..., None])
    c = np.where((route > 0.25)[..., None], [230, 200, 160], c)
    Image.fromarray(np.clip(c * ombre, 0, 255).astype(np.uint8)).save(sortie + "/apercu.png")
