"""Sculpte le relief du royaume d'Orvelane (1024 x 1024 m, un point par mètre), avec érosion.
Usage : python3 outils/sculpter_royaume.py <dossier>   puis   godot --headless --path . -s res://outils/ranger_royaume.gd -- <dossier>
Repère : x vers l'est, z vers le sud, (0, 0) = centre de l'île. Les lieux doivent rester d'accord avec scripts/orvelane.gd."""
import sys
import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.spatial import cKDTree

N = 1024
hasard = np.random.default_rng(12)
z, x = np.mgrid[0:N, 0:N].astype(float) - N / 2

# Lieux plats : x, z, rayon, altitude.
PLATS = [(-368, 40, 20, 2.4), (-292, 36, 36, 9.0), (-196, 0, 36, 31.0),  # port, place, château
         (-60, 232, 46, 13.0), (262, 118, 40, 27.0),                     # Les Meules, Combe-aux-Ruches
         (-88, -205, 24, 27.0), (-150, -318, 24, 24.0),                  # camp des Ronces, abbaye en ruine
         (104, -118, 15, 82.0), (22, -30, 14, 21.0), (150, 260, 12, 13.0)]  # fanal, carrefour, bergerie
# Routes : largeur, pavée ou non, points.
ROUTES = [
    (3.6, 1, [(-384, 40), (-350, 40), (-322, 38), (-292, 36)]),
    (3.2, 1, [(-292, 36), (-262, 60), (-232, 54), (-222, 26), (-196, 0)]),
    (2.6, 1, [(-292, 36), (-300, 70), (-286, 104)]), (2.6, 1, [(-292, 36), (-296, -4), (-280, -40)]),
    (2.8, 0, [(-286, 104), (-230, 160), (-150, 205), (-60, 232)]),
    (2.8, 0, [(-262, 60), (-190, 78), (-110, 30), (-40, -8), (22, -30)]),
    (2.4, 0, [(-60, 232), (-30, 160), (-32, 80), (-40, -8)]),
    (2.6, 0, [(22, -30), (90, 0), (150, 62), (210, 92), (262, 118)]),
    (2.2, 0, [(-60, 232), (40, 250), (150, 260), (220, 200), (262, 118)]),
    (2.0, 0, [(-280, -40), (-240, -110), (-160, -160), (-88, -205)]),
    (1.8, 0, [(-88, -205), (-110, -262), (-150, -318)]),
    (2.0, 0, [(-40, -8), (-70, -90), (-88, -205)]),
    (2.2, 0, [(22, -30), (60, -62), (130, -44), (205, -52), (262, -92), (276, -160), (238, -216), (176, -236),
              (112, -214), (74, -166), (104, -118)]),
]
LAC = (70, 92, 46, 15.5)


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


# --- Côte : un rayon par direction (l'île est « en étoile » : les bateaux s'en servent aussi).
def cote(a):
    c = 412 + 24 * np.sin(2 * a + 0.8) + 18 * np.sin(3 * a + 2.1) + 17 * np.sin(5 * a + 0.4) + 13 * np.sin(9 * a + 1) + 9 * np.sin(14 * a + 2) + 5 * np.sin(23 * a) + 3 * np.sin(41 * a + 1)
    ecart = np.abs(np.angle(np.exp(1j * (a - np.pi + 0.105))))  # la baie du port, à l'ouest
    return c * (1 - lisse(0.42, 0.1, ecart)) + 383 * lisse(0.42, 0.1, ecart)


angle = np.arctan2(z, x)
r = np.hypot(x, z)
d = cote(angle) - r
nord = lisse(0.25, 0.75, -np.sin(angle + 0.25))  # falaises au nord
fond = np.maximum(d * 0.16, -14)
plage = np.where(d < 0, fond, 2.6 * lisse(0, 30, d) + 0.02 * np.clip(d, 0, 30))
h = plage + lisse(14, 190, d) * (9 + 9 * bruit(230, 4, 1)) + lisse(40, 150, d) * 5 * bruit(70, 4, 2)
h += nord * lisse(3 + 5 * bruit(40, 3, 9), 22, d) * (13 + 7 * bruit(60, 4, 3))
# Collines du bois, au nord-ouest, et épaulement du château.
h += 14 * np.exp(-((x + 120) ** 2 + (z + 200) ** 2) / 110 ** 2) * (1 + 0.6 * bruit(60, 3, 5))
h += 20 * np.exp(-((x + 185) ** 2 + (z + 5) ** 2) / 62 ** 2)
# Le mont Veilleur.
dm = np.hypot((x - 176) * 0.95, (z + 150) * 1.05) + 26 * bruit(90, 3, 6)
env = np.clip(1 - dm / 205, 0, 1)
# Des arêtes partent du sommet, avec des couloirs entre elles.
am = np.arctan2(z + 150, x - 176)
aretes = 1 - np.abs(np.sin(2.5 * am + 1.5 * bruit(120, 3, 11) + dm * 0.004))
aretes = 0.8 + (aretes - 0.8) * lisse(6, 75, np.hypot(x - 176, z + 150))
h += env ** 1.6 * 160 * (0.55 + 0.5 * aretes + 0.26 * bruit(110, 6, 7, plis=True)) * lisse(0, 70, d)
h += env ** 0.8 * lisse(0, 0.25, env) * (15 * bruit(58, 4, 12, plis=True) + 7 * bruit(24, 4, 8))


def erosion(h, gouttes, pas=70):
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


sec = lisse(4, 40, d)
for tour in range(5):
    h = h * (1 - sec) + erosion(h, 45000) * sec
h = gaussian_filter(h, 0.7)

# --- Lac : une cuvette, dont les bords tiennent l'eau.
lx, lz, lr, ln = LAC
dl = np.hypot(x - lx, (z - lz) * 1.25) + 9 * bruit(40, 3, 21)
h = h * lisse(lr + 8, lr + 46, dl) + (ln + 1.1) * (1 - lisse(lr + 8, lr + 46, dl))
h -= (1 - lisse(lr * 0.45, lr + 6, dl)) * 5.0

# --- Endroits plats.
for px, pz, pr, ph in PLATS:
    dp = np.hypot(x - px, z - pz)
    bord = pr * 0.55 + abs(ph - np.median(h[dp < pr + 10])) * 1.6 + 8
    w = 1 - lisse(pr, pr + bord, dp)
    h = h * (1 - w) + ph * w

# --- Routes : on suit la pente, adoucie, et on taille ou remblaie autour.
masque_route = np.zeros((N, N))
for largeur, pavee, pts in ROUTES:
    P = np.array(pts, float)
    P = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]])
    trace = []
    for k in range(1, len(P) - 2):
        n = int(np.hypot(*(P[k + 1] - P[k])))
        for t in np.linspace(0, 1, n, endpoint=False):
            a, b, c, e = P[k - 1:k + 3]
            trace.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - e) * t * t + (3 * b - a - 3 * c + e) * t ** 3))
    trace.append(P[-2])
    trace = np.array(trace)
    y = map_coordinates(h, [trace[:, 1] + N / 2, trace[:, 0] + N / 2], order=1)
    debut, fin = y[0], y[-1]
    for _ in range(400):
        y[1:-1] = (y[:-2] + y[2:]) * 0.25 + y[1:-1] * 0.5
    for _ in range(60):  # jamais plus de 30 cm par mètre
        y[1:] = np.clip(y[1:], y[:-1] - 0.30, y[:-1] + 0.30)
        y[:-1] = np.clip(y[:-1], y[1:] - 0.30, y[1:] + 0.30)
    y[0], y[-1] = debut, fin
    dist, ou = cKDTree(trace).query(np.stack([x.ravel(), z.ravel()], 1), distance_upper_bound=40)
    dist, ou = dist.reshape(N, N), np.minimum(ou, len(y) - 1).reshape(N, N)
    ecart = np.where(np.isfinite(dist), np.abs(h - y[ou]), 0)
    portee = largeur + 3 + np.minimum(ecart * 1.3, 22)
    w = np.where(np.isfinite(dist), 1 - lisse(largeur + 0.8, portee + 1, np.minimum(dist, 99)), 0)
    h = h * (1 - w) + y[ou] * w
    trait = (1 - lisse(largeur * 0.6, largeur + 0.7, np.where(np.isfinite(dist), dist, 99) + 0.7 * bruit(7, 2, 33)))
    masque_route = np.maximum(masque_route, trait * (1.0 if pavee else 0.5))
    print("route", pts[0], "->", pts[-1], len(trace), "m, pente max %.2f" % np.abs(np.diff(y)).max())
for px, pz, pr, _ in PLATS[:3]:  # le port, la place et la cour sont pavés
    masque_route = np.maximum(masque_route, 1 - lisse(pr * 0.62, pr * 0.72, np.hypot(x - px, z - pz) + 2 * bruit(9, 2, 34)))
px, pz = PLATS[3][:2]
masque_route = np.maximum(masque_route, 0.5 * (1 - lisse(12, 15, np.hypot(x - px, z - pz) + 3 * bruit(9, 2, 35))))

# --- Champs autour des Meules : parcelles rectangulaires, adoucies.
champs = np.zeros((N, N))
PARCELLES = [(-150, 262, 62, 40, 0.1, 0.75), (-128, 318, 66, 34, 0.05, 0.4), (-40, 318, 74, 38, -0.05, 0.8),
             (36, 296, 50, 44, -0.1, 0.45), (14, 196, 52, 40, 0.12, 0.8), (-118, 160, 40, 34, 0.5, 0.8), (90, 218, 60, 34, 0.05, 0.75)]
hd = gaussian_filter(h, 7)
for cx, cz, lx2, lz2, rot, genre in PARCELLES:
    u = (x - cx) * np.cos(rot) + (z - cz) * np.sin(rot)
    v = -(x - cx) * np.sin(rot) + (z - cz) * np.cos(rot)
    w = (1 - lisse(lx2 / 2 - 1.5, lx2 / 2, np.abs(u))) * (1 - lisse(lz2 / 2 - 1.5, lz2 / 2, np.abs(v)))
    w *= (masque_route < 0.05) * (d > 28)
    champs = np.where(w > 0.5, genre, champs)
    large = (1 - lisse(lx2 / 2, lx2 / 2 + 12, np.abs(u))) * (1 - lisse(lz2 / 2, lz2 / 2 + 12, np.abs(v)))
    large *= 1 - lisse(0, 0.2, gaussian_filter(masque_route, 3))
    h = h * (1 - large) + hd * large

# --- Forêt : où poussent les arbres (0 à 1).
gz, gx = np.gradient(h)
raide = np.hypot(gx, gz)
foret = lisse(155, 95, np.hypot((x + 135) * 0.85, z + 205) + 34 * bruit(60, 3, 41))
foret = np.maximum(foret, 0.8 * lisse(0.1, 0.45, bruit(95, 3, 42)) * lisse(20, 50, d))
foret = np.maximum(foret, 0.7 * lisse(200, 130, dm) * lisse(0.05, 0.4, bruit(50, 3, 43)))
foret *= lisse(30, 46, d) * lisse(0.75, 0.5, raide) * lisse(100, 82, h) * (1 - lisse(0, 0.12, gaussian_filter(masque_route, 2.2)))
foret *= (gaussian_filter((champs > 0).astype(float), 3) < 0.05) * lisse(lr + 8, lr + 16, dl)
for px, pz, pr, _ in PLATS:
    marge = 34 if (px, pz) in ((-292, 36), (-196, 0)) else 8
    foret *= lisse(pr + marge - 6, pr + marge + 4, np.hypot(x - px, z - pz))
# Creux sombres et crêtes claires.
creux = np.clip(0.5 + (h - gaussian_filter(h, 5)) * 0.16 + (gaussian_filter(h, 3) - gaussian_filter(h, 16)) * 0.035, 0, 1)

sortie = sys.argv[1]
(np.round(h * 256) / 256).astype("<f4").tofile(sortie + "/hauteurs.raw")
m = np.stack([masque_route, champs, foret, creux], -1)
(np.clip(m, 0, 1) * 255).astype(np.uint8).tofile(sortie + "/masques.raw")
a = np.arange(360) * np.pi / 180
cote(a).astype("<f4").tofile(sortie + "/cote.raw")
print("altitude", h.min(), h.max(), "| terre", int((h > 0.4).sum()), "m2 | pente > 45 :", int((raide > 1).sum()))
# Aperçu ombré.
from PIL import Image
ombre = np.clip(0.55 + (gx * 0.6 + gz * 0.6) * -0.6, 0.15, 1.2)[..., None]
c = np.where(h[..., None] < 0, [40, 90, 130], np.where(h[..., None] < 2.4, [215, 195, 145], [105, 140, 65]))
c = np.where((raide > 0.75)[..., None], [125, 115, 105], c)
c = np.where((h > 108)[..., None], [235, 240, 250], c)
c = np.where((champs > 0)[..., None], [205, 175, 75], c)
c = c * (1 - 0.5 * foret[..., None])
c = np.where((masque_route > 0.25)[..., None], [180, 150, 115], c)
Image.fromarray(np.clip(c * ombre, 0, 255).astype(np.uint8)).save(sortie + "/apercu.png")
