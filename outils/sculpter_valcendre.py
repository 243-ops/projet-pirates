"""Sculpte le relief de Valcendre : un grand volcan, deux cônes, une coulée de lave, des cultures en terrasses et une cité en gradins.
Usage : python3 outils/sculpter_valcendre.py <dossier>   puis   godot --headless --path . -s res://outils/ranger_royaume.gd -- <dossier> valcendre
Les lieux doivent rester d'accord avec scripts/valcendre.gd."""
import sys
from pays import *

hasard = np.random.default_rng(31)
# Lieux plats : x, z, rayon, altitude.
PLATS = [(-345, -70, 20, 2.4), (-270, -40, 30, 12.0), (-116, -30, 36, 42.0),  # port, grand-place, palais-forge
         (10, 218, 36, 21.0), (248, 246, 34, 12.0), (-132, 168, 24, 21.0),    # Cent-Marches, bains, clos
         (-78, -222, 26, 31.0), (-62, 62, 13, 27.0),                          # carrière des Scorieux, carrefour
         (52, 62, 15, 55.0), (100, -106, 21, 97.0)]                           # la Veille, arène du chef
# Terrasses gardées pour ce que le souverain fait bâtir (scripts/regnes/valcendre.gd) : martinet, grenier, verger, canal, serre, fete, treilles, theatre, observatoire.
PLATS += [(-44, -51, 8.2, 32.6),
         (22, 170, 8.2, 19.5),
         (55, 188, 10.2, 19.5),
         (-23, 200, 8.2, 21.0),
         (49, 206, 8.7, 19.5),
         (-40, 168, 10.2, 18.0),
         (-102, 156, 9.7, 19.5),
         (-78, 138, 10.2, 19.5),
         (-96, 174, 8.2, 18.2)]
ROUTES = [
    (3.6, 1, [(-362, -70), (-328, -70), (-298, -58), (-270, -40)], 0.8),
    (3.2, 1, [(-270, -40), (-250, 4), (-230, 32), (-208, 12), (-202, -30), (-184, -62), (-164, -40), (-146, -18), (-116, -30)], 0.3),
    (2.6, 1, [(-270, -40), (-262, -84), (-236, -112)], 0.6),
    (2.8, 0, [(-250, 4), (-246, 60), (-206, 118), (-132, 168)], 1.0),
    (2.8, 0, [(-146, -18), (-140, 30), (-104, 52), (-62, 62)], 0.9),
    (2.6, 0, [(-132, 168), (-104, 116), (-62, 62)], 1.0),
    (2.6, 0, [(-132, 168), (-76, 214), (10, 218)], 0.8),
    (2.6, 0, [(10, 218), (92, 246), (170, 226), (248, 246)], 0.8),
    (2.4, 0, [(10, 218), (-8, 160), (-38, 112), (-62, 62)], 0.6),
    (2.2, 0, [(-62, 62), (-24, 102), (26, 104), (52, 62)], 1.0),
    (2.0, 0, [(52, 62), (24, 26), (18, -22), (36, -66), (66, -96), (100, -106)], 1.1),
    (2.2, 0, [(-236, -112), (-176, -150), (-126, -196), (-78, -222)], 1.1),
    (2.0, 0, [(-78, -222), (-70, -150), (-64, -70), (-62, 0), (-62, 62)], 1.1),
]
VOLCAN = (150.0, -40.0)
CRATERE = 33.0
CONES = [(28, -262, 92, 58, 11), (292, 142, 84, 50, 9)]  # x, z, rayon, hauteur, cratère
COULEE = [(168, -56), (206, -92), (250, -138), (296, -172), (342, -206), (400, -246)]


# --- Côte : un rayon par direction (les bateaux s'en servent aussi).
def cote(a):
    c = 404 + 26 * np.sin(2 * a + 2.4) + 20 * np.sin(3 * a + 0.5) + 15 * np.sin(5 * a + 1.9) + 12 * np.sin(8 * a + 0.3) + 8 * np.sin(13 * a + 1.1) + 5 * np.sin(21 * a) + 3 * np.sin(37 * a + 2)
    ecart = np.abs(np.angle(np.exp(1j * (a + np.pi - 0.2))))  # la baie du port, à l'ouest
    return c * (1 - lisse(0.42, 0.1, ecart)) + 366 * lisse(0.42, 0.1, ecart)


angle, r = np.arctan2(z, x), np.hypot(x, z)
d = cote(angle) - r
est = lisse(0.2, 0.8, np.cos(angle + 0.5))  # falaises de lave froide au nord-est
fond = np.maximum(d * 0.16, -14)
h = np.where(d < 0, fond, 2.6 * lisse(0, 30, d) + 0.02 * np.clip(d, 0, 30))
h += lisse(14, 180, d) * (8 + 7 * bruit(220, 4, 51)) + lisse(40, 150, d) * 4 * bruit(64, 4, 52)
h += est * lisse(3 + 5 * bruit(36, 3, 59), 18, d) * (11 + 8 * bruit(50, 4, 53))
# Épaule du pays : une pente large et douce qui monte vers le volcan (c'est elle qu'on a taillée en terrasses).
vx, vz = VOLCAN
dv = np.hypot(x - vx, z - vz)
h += 34 * np.clip(1 - dv / 345, 0, 1) ** 1.15 * lisse(0, 60, d)
# La colline de la cité : plate en bas, plate en haut.
colline = 12 + 30 * np.clip((x + 240 + 10 * bruit(90, 2, 65) + (z + 30) ** 2 / 420) / 100, 0, 1)
dans_ville = lisse(1.06, 0.84, (np.abs((x + 186) / 128) ** 2.6 + np.abs((z + 30) / 118) ** 2.6) ** (1 / 2.6) + 0.10 * bruit(70, 3, 66))
# Le volcan : cône creusé de ravines, cratère au sommet.
dm = dv + 15 * bruit(80, 3, 56)
env = np.clip(1 - dm / 205, 0, 1)
av = np.arctan2(z - vz, x - vx)
aretes = np.abs(np.sin(4.5 * av + 1.2 * bruit(110, 3, 61) + dm * 0.006))
h += env ** 1.55 * 142 * (1 - 0.20 * (1 - aretes) * lisse(30, 80, dm)) + env ** 0.9 * lisse(0, 0.3, env) * 6 * bruit(40, 4, 62, plis=True)
for cx, cz, cr, ch, cc in CONES:
    dc = np.hypot(x - cx, z - cz) + 7 * bruit(40, 3, 63 + int(cr))
    e = np.clip(1 - dc / cr, 0, 1)
    h += e ** 1.3 * ch * lisse(0, 30, d)
sec = lisse(4, 40, d)
for tour in range(4):
    h = h * (1 - sec) + erosion(h, 45000, hasard) * sec
h = gaussian_filter(h, 0.7)
# Cratères.
bord = 136 + 7 * bruit(30, 3, 71)
h = np.where(dv < 75, np.minimum(h, bord), h)
cuve = 104 + 34 * lisse(CRATERE - 9, CRATERE + 7, dv + 3 * bruit(18, 3, 72))
h = np.minimum(h, np.where(dv < CRATERE + 7, cuve, 999))
for cx, cz, cr, ch, cc in CONES:
    dc = np.hypot(x - cx, z - cz)
    creuse = (1 - lisse(0, cc * 1.6, dc)) * cc * 0.95
    h -= creuse

# --- Coulée de lave : un lit creusé du cratère à la mer.
lit = courbe(COULEE)
dl, ou = distance_a(lit, 60)
yl = map_coordinates(gaussian_filter(h, 3), [lit[:, 1] + N / 2, lit[:, 0] + N / 2], order=1)
yl[:14] = np.minimum(yl[:14], 118.5)
for i in range(1, len(yl)):
    yl[i] = min(yl[i], yl[i - 1] - 0.05)
for _ in range(30):
    yl[1:-1] = (yl[:-2] + yl[2:]) * 0.25 + yl[1:-1] * 0.5
dl = np.where(np.isfinite(dl), dl, 99) + 1.6 * bruit(14, 3, 73)
w = (1 - lisse(7.5, 26, dl)) * lisse(-6, 16, d)
h = h * (1 - w) + (yl[ou] + 3.0 - 4.4 * (1 - lisse(4.0, 8.0, dl))) * w

h = aplanir(h, PLATS)
# --- Cité en gradins de 6 m.
ville = dans_ville * lisse(28, 34, np.hypot(x + 270, z + 40)) * lisse(37, 42, np.hypot(x + 116, z + 30)) * lisse(30, 50, np.hypot(x + 345, z + 70))
h = h * (1 - dans_ville * (ville > 0)) + colline * dans_ville * (ville > 0)
h, _, mur_ville = marches(h, (ville > 0.5).astype(float), 6.0, 1.0, 1.4)
# --- Terrasses de culture, de 1,5 m.
t = lisse(262, 200, np.hypot((x - 10) * 0.86, (z - 205) * 1.25) + 26 * bruit(70, 3, 81))       # Cent-Marches
t = np.maximum(t, lisse(104, 74, np.hypot((x + 150) * 0.9, z - 168) + 16 * bruit(50, 3, 82)))    # le clos
t *= (d > 30) * (h > 5.0) * (h < 84)
for cx, cz, cr, ch, cc in CONES:
    t *= np.hypot(x - cx, z - cz) > cr * 0.8
for px, pz, pr, _ in PLATS:
    t *= np.hypot(x - px, z - pz) > pr + 3
gz, gx = np.gradient(gaussian_filter(h, 8))
t = gaussian_filter(t * (np.hypot(gx, gz) < 0.5), 2) > 0.5
h, k, mur = marches(h, t.astype(float), 1.5)
h, route = tailler_routes(h, ROUTES)
for px, pz, pr, _ in PLATS[:3]:  # le port, la place et la cour sont pavés
    route = np.maximum(route, 1 - lisse(pr * 0.72, pr * 0.84, np.hypot(x - px, z - pz) + 2 * bruit(9, 2, 34)))
for i, pr in ((3, 15), (4, 13)):
    route = np.maximum(route, 0.5 * (1 - lisse(pr, pr + 3, np.hypot(x - PLATS[i][0], z - PLATS[i][1]) + 3 * bruit(9, 2, 35))))

# --- Cultures : chaque terrasse est coupée en parcelles ; riz inondé, vert ou doré, vigne près du clos.
pres_route = gaussian_filter(route, 2.5) > 0.05
col = (x + 14 * bruit(40, 2, 83)) / 46 + k * 0.37
part = np.floor(col)
des = np.abs(np.sin(part * 127.1 + k * 311.7) * 43758.5) % 1.0
culture = np.select([des < 0.40, des < 0.68, des < 0.86], [0.93, 0.72, 0.56], 0.66)
vigne = np.hypot(x + 150, z - 168) < 112
culture = np.where(vigne, np.where(des < 0.75, 0.45, 0.56), culture)
digue = (np.abs(col - np.round(col)) < 0.014) | (gaussian_filter(mur.astype(float), 0.8) > 0.12)
champs = np.where(t & ~pres_route, np.where(digue, 0.2, culture), 0.0)
h += np.where(t & digue & ~mur & ~pres_route, 0.16, 0)
champs = np.where(mur_ville & (route < 0.05), 0.18, champs)
# Entre les maisons de la cité : terre battue par les sabots, avec des touffes d'herbe qui résistent.
usee = lisse(0.45, 0.9, dans_ville) * (0.33 + 0.2 * bruit(16, 3, 91)) * (1 - gaussian_filter(mur_ville.astype(float), 1.2) * 2).clip(0, 1)
# De même autour des hameaux.
for px, pz, pr, _ in PLATS[3:6]:
    usee = np.maximum(usee, lisse(pr + 5, pr * 0.6, np.hypot(x - px, z - pz)) * (0.3 + 0.24 * bruit(14, 3, 92)))
sol_use = np.maximum(route, usee)

# --- Forêt : érables sur les pentes, rien sur la cendre.
gz, gx = np.gradient(h)
raide = np.hypot(gx, gz)
foret = 0.85 * lisse(-0.05, 0.3, bruit(95, 3, 91)) * lisse(24, 50, d)
foret = np.maximum(foret, 0.8 * lisse(250, 190, dv) * lisse(0.0, 0.35, bruit(50, 3, 92)))
foret *= lisse(0.85, 0.55, raide) * lisse(82, 58, h) * (1 - lisse(0, 0.12, gaussian_filter(route, 2.2)))
foret *= (gaussian_filter((champs > 0).astype(float), 3) < 0.05) * (dl > 22)
for px, pz, pr, _ in PLATS:
    foret *= lisse(pr + 4, pr + 14, np.hypot(x - px, z - pz))
foret *= 1 - 0.9 * dans_ville
ranger(sys.argv[1], h, sol_use, champs, foret, cote, True)
