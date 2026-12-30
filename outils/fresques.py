"""Grave les fresques des « Pages de Pierre » et l'alphabet des signes (images de relief : clair = pierre, sombre = creux).
Lancer : python3 outils/fresques.py   →  assets/textures/fresques/<site>.png (1024 × 768) et signes.png (planche 5 × 3).
Ajouter une fresque : une entrée dans FRESQUES, une liste de motifs [nom, x, y, taille, angle, …] (x de 0 à 400, y de 0 à 300)."""
import math
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SORTIE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "textures", "fresques")
K = 4  # finesse du trait


class Graveur:
    def __init__(self, l, h):
        self.im = Image.new("L", (l * K, h * K), 0)
        self.d = ImageDraw.Draw(self.im)
        self.pose = (0, 0, 1, 0)

    def p(self, pts):
        x, y, s, a = self.pose
        c, n = math.cos(math.radians(a)), math.sin(math.radians(a))
        return [((x + (u * c - v * n) * s) * K, (y + (u * n + v * c) * s) * K) for u, v in pts]

    def trait(self, pts, e=2.2, ferme=False):
        q = self.p(pts + ([pts[0]] if ferme else []))
        r = e * K / 2
        self.d.line(q, fill=255, width=int(e * K), joint="curve")
        for u, v in (q[0], q[-1]):
            self.d.ellipse([u - r, v - r, u + r, v + r], fill=255)

    def plein(self, pts, ton=205):
        self.d.polygon(self.p(pts), fill=ton)

    def arc(self, cx, cy, r, a0, a1, e=2.2, ry=None):
        ry = ry or r
        n = max(8, int(abs(a1 - a0) / 6))
        self.trait([(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + ry * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)], e)

    def rond(self, cx, cy, r, e=2.2):
        self.arc(cx, cy, r, 0, 360, e)

    def disque(self, cx, cy, r, ton=205):
        self.plein([(cx + r * math.cos(t * math.tau / 28), cy + r * math.sin(t * math.tau / 28)) for t in range(28)], ton)


# --- Motifs : dessinés autour de (0, 0), à peu près de -20 à 20 -----------------------------------------------------

def personne(g, geste="debout", *_):
    g.disque(0, -17, 4.6)
    g.plein([(-4, -11), (4, -11), (7.5, 9), (-7.5, 9)], 190)
    g.trait([(-3, 9), (-3.5, 19)], 2.6); g.trait([(3, 9), (3.5, 19)], 2.6)
    bras = {"debout": [(-9, 2), (9, 2)], "leve": [(-11, -22), (11, -22)], "tend": [(13, -9), (14, -4)], "tombe": [(-10, 6), (10, 6)], "porte": [(-8, -25), (8, -25)]}[geste]
    g.trait([(-4, -9), bras[0]], 2.4); g.trait([(4, -9), bras[1]], 2.4)

def foule(g, n=5, geste="debout", *_):
    x0, y0, s, a = g.pose
    for i in range(n):
        g.pose = (x0 + (i - (n - 1) / 2) * 17 * s, y0 + (2.5 if i % 2 else 0) * s, s * (0.94 if i % 2 else 1.0), a)
        personne(g, geste)
    g.pose = (x0, y0, s, a)

def vagues(g, n=5, rangs=2, *_):
    for r in range(rangs):
        for i in range(n):
            x = (i - (n - 1) / 2) * 22 + (11 if r % 2 else 0)
            y = r * 13
            g.arc(x, y, 9, 180, 380, 2.4)
            g.arc(x + 4.5, y, 4.2, 0, -230, 2.0)

def tour(g, h=40, cloche=True, *_):
    g.trait([(-9, 20), (-7, 20 - h), (7, 20 - h), (9, 20)], 2.4, True)
    for i in range(1, int(h / 8)):
        g.trait([(-8.4, 20 - 8 * i), (8.4, 20 - 8 * i)], 1.1)
    y = 20 - h
    if cloche:
        g.arc(0, y, 7, 180, 360, 2.2)
        g.plein([(-3.4, y - 1), (-2, y - 5), (2, y - 5), (3.4, y - 1)], 230)
    else:
        g.trait([(-7, y), (-3, y - 5), (0, y + 1), (4, y - 4), (7, y)], 2.0)

def cloche(g, muette=False, *_):
    g.plein([(-13, 11), (-9, 3), (-7.5, -9), (-4, -14), (4, -14), (7.5, -9), (9, 3), (13, 11)], 205)
    g.rond(0, -17.5, 3, 2.2); g.disque(0, 15, 3.2)
    if muette:
        g.trait([(-18, 17), (18, -19)], 3.4)
    else:
        for r in (20, 26):
            g.arc(0, 0, r, -35, 35, 1.8); g.arc(0, 0, r, 145, 215, 1.8)

def navire(g, drapeau=False, vide=False, *_):
    g.plein([(-22, 6), (22, 6), (15, 17), (-15, 17)], 205)
    g.trait([(22, 6), (27, 0)], 2.4); g.trait([(0, 6), (0, -23)], 2.4)
    if not vide:
        g.trait([(-13, -17), (13, -17), (15, 1), (-15, 1)], 2.0, True); g.trait([(-14, -8), (14, -8)], 1.1)
    if drapeau:
        g.plein([(0, -31), (15, -27), (0, -22)], 235); g.trait([(0, -20), (0, -32)], 2.2)

def soleil(g, *_):
    g.disque(0, 0, 8, 190); g.rond(0, 0, 11, 1.8)
    for i in range(12):
        a = math.tau * i / 12
        g.trait([(14 * math.cos(a), 14 * math.sin(a)), (20 * math.cos(a), 20 * math.sin(a))], 2.0)

def lune(g, *_):
    g.plein([(12 * math.cos(math.radians(t)), 12 * math.sin(math.radians(t))) for t in range(60, 301, 10)]
            + [(5 + 9.5 * math.cos(math.radians(t)), 9.5 * math.sin(math.radians(t))) for t in range(270, 89, -10)], 205)

def etoile(g, *_):
    g.plein([((9 if i % 2 == 0 else 3) * math.sin(math.tau * i / 8), -(9 if i % 2 == 0 else 3) * math.cos(math.tau * i / 8)) for i in range(8)], 220)

def main(g, *_):
    g.plein([(-8, 18), (-9, 0), (9, -1), (8, 18)], 200)
    for x, y in ((-7.5, -13), (-2.6, -19), (2.6, -18), (7.4, -12)):
        g.trait([(x * 0.95, 2), (x * 1.1, y)], 4.0)
    g.trait([(8, 9), (16, -1)], 4.2)
    g.arc(0, 6, 4, 0, 400, 1.3)

def livre(g, ouvert=True, *_):
    if ouvert:
        for s in (-1, 1):
            g.trait([(0, -9), (s * 9, -13), (s * 22, -10), (s * 22, 11), (s * 9, 8), (0, 12)], 2.4)
            for y in (-5, 0, 5):
                g.trait([(s * 5, y - 1.5), (s * 17, y - 2.5)], 1.3)
        g.trait([(0, -9), (0, 12)], 2.2)
    else:
        g.plein([(-14, -17), (14, -17), (14, 17), (-14, 17)], 190)
        g.trait([(-14, -17), (14, -17), (14, 17), (-14, 17)], 2.6, True)
        g.trait([(-20, 0), (20, 0)], 3.4); g.rond(0, 0, 5, 2.6)

def tortue(g, *_):
    g.plein([(26 * math.cos(math.radians(t)), 4 + 19 * math.sin(math.radians(t))) for t in range(180, 361, 8)], 190)
    g.arc(0, 4, 26, 180, 360, 2.6, 19); g.trait([(-28, 5), (28, 5)], 2.6)
    g.disque(34, 0, 6.5); g.trait([(27, 5), (32, 3)], 4.0)
    g.trait([(14, 7), (20, 16)], 4.5); g.trait([(-14, 7), (-22, 15)], 4.5)

def maisons(g, n=4, *_):
    for i in range(n):
        x, h = (i - (n - 1) / 2) * 13, 9 + 4 * ((i * 7) % 3)
        g.trait([(x - 5, 0), (x - 5, -h), (x, -h - 6), (x + 5, -h), (x + 5, 0)], 2.0, True)
        g.trait([(x, 0), (x, -4)], 2.6)

def sablier(g, *_):
    g.trait([(-11, -19), (11, -19)], 3.0); g.trait([(-11, 19), (11, 19)], 3.0)
    g.trait([(-9, -18), (-8, -9), (0, 0), (-8, 9), (-9, 18)], 2.2); g.trait([(9, -18), (8, -9), (0, 0), (8, 9), (9, 18)], 2.2)
    g.plein([(-6, 17), (6, 17), (0, 7)], 220); g.plein([(-6, -10), (6, -10), (0, -2)], 220)

def flamme(g, *_):
    g.plein([(0, -22), (6, -10), (11, -13), (13, 3), (7, 16), (-7, 16), (-13, 3), (-8, -6), (-4, -3)], 200)

def vent(g, *_):
    for y, l in ((-10, 16), (0, 22), (10, 14)):
        g.trait([(-22, y), (l - 8, y)], 2.4); g.arc(l - 8, y - 5, 5, 90, -170, 2.4)

def mur(g, n=6, *_):
    for r in range(3):
        for i in range(n):
            x = (i - n / 2) * 15 + (7 if r % 2 else 0)
            g.trait([(x, r * 8), (x + 13, r * 8), (x + 13, r * 8 + 6.4), (x, r * 8 + 6.4)], 1.5, True)

def montagne(g, *_):
    g.trait([(-30, 18), (-10, -16), (0, -2), (9, -12), (30, 18)], 2.6)
    g.trait([(-15, -8), (-10, -4), (-5, -8)], 1.6)

def pavillon(g, avec_main=False, *_):
    g.trait([(-14, 24), (-14, -24)], 3.0)
    g.trait([(-14, -22), (4, -19), (18, -23), (18, 1), (4, 5), (-14, 1)], 2.4, True)
    if avec_main:
        x, y, s, a = g.pose
        g.pose = (x + 2 * s, y - 9 * s, s * 0.42, a); main(g); g.pose = (x, y, s, a)

def poisson(g, *_):
    g.trait([(-10, 0), (-3, -5), (6, -4), (12, 0), (6, 4), (-3, 5)], 2.0, True); g.trait([(-10, 0), (-17, -5), (-17, 5)], 2.0, True); g.disque(7, -1, 1.2)

def plume(g, *_):
    g.trait([(-14, 20), (12, -18)], 2.0)
    g.plein([(-4, 6), (-4, -8), (12, -20), (10, -4)], 190)

def table(g, *_):
    g.trait([(-26, -2), (26, -2)], 3.4); g.trait([(-20, -2), (-20, 14)], 2.6); g.trait([(20, -2), (20, 14)], 2.6)

def pas(g, n=6, *_):
    for i in range(n):
        x, y = (i - n / 2) * 12, 3 if i % 2 else -3
        g.plein([(x, y - 2), (x + 6, y - 2.4), (x + 7, y), (x + 6, y + 2.4), (x, y + 2)], 215)

def visage(g, *_):
    g.arc(0, 0, 13, 0, 360, 2.4, 17); g.disque(-5, -4, 1.8); g.disque(5, -4, 1.8); g.trait([(0, -3), (-1.5, 4)], 1.8); g.arc(0, 6, 5, 20, 160, 1.8)

def frise(g, *_):
    """Le cadre : une grecque en vagues tout autour."""
    g.pose = (0, 0, 1, 0)
    g.trait([(12, 12), (388, 12), (388, 288), (12, 288)], 2.0, True)
    g.trait([(24, 24), (376, 24), (376, 276), (24, 276)], 1.4, True)
    for i in range(29):
        for y, s in ((18, 1), (282, -1)):
            g.arc(24 + 12.6 * i, y, 4, 180 if s > 0 else 0, 360 if s > 0 else 180, 1.3)

def rature(g, l=60, h=40, *_):
    """Gratté récemment : coups de burin serrés."""
    alea = np.random.default_rng(5)
    for i in range(int(l * h / 14)):
        x, y = alea.uniform(-l / 2, l / 2), alea.uniform(-h / 2, h / 2)
        a = alea.normal(-0.9, 0.25)
        g.trait([(x, y), (x + 7 * math.cos(a), y + 7 * math.sin(a))], alea.uniform(1.6, 3.4))


FRESQUES = {
    # Âge des Bâtisseurs de marées
    "depart": [["main", 200, 92, 2.0], ["foule", 88, 160, 1.15, 0, 4, "leve"], ["foule", 312, 160, 1.15, 0, 4, "leve"], ["vagues", 200, 216, 1.25, 0, 11, 3], ["soleil", 70, 66, 1.0], ["lune", 330, 66, 1.4]],
    "caillou": [["mur", 128, 150, 1.5, 0, 7], ["mur", 128, 188, 1.5, 0, 7], ["vagues", 306, 168, 1.05, 0, 5, 4], ["personne", 72, 118, 1.25, 0, "tend"], ["personne", 122, 118, 1.25, 0, "leve"], ["personne", 172, 118, 1.25, 0, "tend"], ["vent", 300, 92, 1.4], ["poisson", 270, 246, 1.2], ["poisson", 330, 252, 1.0]],
    "dormeuse": [["tortue", 190, 176, 3.0], ["maisons", 160, 124, 1.5, 0, 5], ["tour", 232, 100, 1.0, 0, 32], ["vagues", 200, 238, 1.2, 0, 12, 1], ["etoile", 60, 60, 1.2], ["etoile", 110, 48, 0.8], ["etoile", 330, 62, 1.3], ["etoile", 290, 44, 0.8], ["foule", 196, 146, 0.42, 0, 9, "debout"]],
    "perchoir": [["montagne", 110, 186, 2.6], ["montagne", 290, 196, 2.3], ["tour", 84, 126, 1.0, 0, 26, False], ["vent", 200, 80, 1.9], ["vent", 306, 120, 1.2], ["personne", 200, 210, 1.5, 0, "leve"], ["etoile", 60, 56, 1.0], ["etoile", 340, 56, 1.0]],
    # Âge des Cités sonnantes
    "mycelia": [["tour", 60 + 0, 176, 1.5, 0, 44], ["tour", 107, 166, 1.7, 0, 50], ["tour", 154, 156, 1.9, 0, 54], ["tour", 204, 150, 2.1, 0, 56], ["tour", 254, 156, 1.9, 0, 54], ["tour", 301, 166, 1.7, 0, 50], ["tour", 346, 176, 1.5, 0, 44], ["vagues", 200, 226, 1.2, 0, 12, 2]],
    "escale": [["table", 200, 188, 3.2], ["livre", 200, 146, 1.9], ["foule", 80, 190, 1.4, 0, 3, "tend"], ["foule", 320, 190, 1.4, 0, 3, "leve"], ["plume", 200, 92, 1.0], ["navire", 90, 76, 1.0], ["navire", 310, 76, 1.0], ["pas", 200, 254, 1.6, 0, 12]],
    "sablier": [["sablier", 200, 136, 3.4], ["foule", 84, 190, 1.35, 0, 3, "porte"], ["foule", 316, 190, 1.35, 0, 3, "porte"], ["soleil", 82, 80, 1.3], ["lune", 312, 80, 1.7], ["pas", 200, 246, 1.6, 0, 12]],
    "aubemer": [["livre", 200, 150, 3.4], ["cloche", 200, 58, 1.0], ["foule", 72, 216, 1.2, 0, 4, "tend"], ["foule", 330, 216, 1.2, 0, 4, "tend"], ["visage", 66, 92, 1.0], ["visage", 106, 110, 0.8], ["visage", 334, 92, 1.0], ["visage", 294, 110, 0.8]],
    # Âge de la Grande Coupure
    "marais": [["livre", 200, 128, 2.4, 0, False], ["personne", 128, 150, 1.7, 0, "tend"], ["personne", 272, 150, 1.7, 0, "debout"], ["mur", 200, 196, 1.6, 0, 13], ["foule", 200, 252, 0.95, 0, 14, "tombe"], ["plume", 262, 82, 1.0]],
    "braisebec": [["tour", 90, 176, 1.8, 0, 46, False], ["tour", 140, 180, 1.6, 0, 34, False], ["flamme", 88, 88, 1.4], ["flamme", 140, 110, 1.1], ["flamme", 190, 190, 1.2], ["foule", 306, 200, 1.2, 0, 4, "tombe"], ["rature", 292, 100, 1.0, 0, 130, 76], ["vagues", 200, 246, 1.1, 0, 13, 1]],
    "givre": [["montagne", 100, 120, 2.2], ["montagne", 270, 112, 2.6], ["foule", 176, 196, 1.2, 0, 10, "debout"], ["pas", 200, 240, 1.7, 0, 13], ["etoile", 60, 58, 1.1], ["etoile", 200, 52, 0.9], ["etoile", 342, 60, 1.4], ["tortue", 326, 186, 0.7]],
    "coques": [["cloche", 90, 92, 1.8, 0, True], ["cloche", 200, 84, 2.0, 0, True], ["cloche", 310, 92, 1.8, 0, True], ["vagues", 194, 160, 1.4, 0, 10, 4], ["maisons", 120, 252, 1.4, 0, 5], ["maisons", 280, 252, 1.4, 0, 5]],
    # Âge des Premiers pavillons
    "recif": [["pavillon", 206, 110, 3.0, 0, True], ["navire", 90, 190, 1.5, 0, True], ["navire", 316, 194, 1.5, 0, True], ["foule", 206, 214, 1.0, 0, 5, "leve"], ["vagues", 200, 250, 1.2, 0, 12, 1]],
    "ilot": [["personne", 130, 156, 2.2, 0, "tend"], ["personne", 262, 156, 2.2, -4, "tend"], ["navire", 330, 84, 1.0, 0, False, True], ["flamme", 198, 190, 1.4], ["etoile", 100, 60, 1.2], ["etoile", 200, 52, 1.0], ["vagues", 200, 238, 1.2, 0, 12, 1]],
    "orvelane": [["visage", 80, 88, 1.4], ["visage", 140, 88, 1.4], ["visage", 200, 88, 1.4], ["visage", 260, 88, 1.4], ["visage", 320, 88, 1.4], ["livre", 200, 180, 2.4], ["pavillon", 92, 190, 1.7, 0, True], ["pavillon", 318, 190, 1.7, 0, True], ["pas", 200, 252, 1.5, 0, 13]],
}

SIGNES = ["demander", "mer", "porter", "vent", "chant", "partage", "temps", "livre", "fermer", "feu", "chemin", "silence", "pavillon", "ami", "nom"]


def signe(g, nom):
    """Un signe simple dans un cercle : lisible d'un coup d'œil."""
    x, y, s, a = g.pose
    g.rond(0, 0, 40, 3.4)
    g.pose = (x, y, s * 1.25, a)
    if nom == "demander": g.pose = (x, y, s * 1.35, a); main(g)
    elif nom == "mer": g.pose = (x, y - 14 * s, s * 1.15, a); vagues(g, 2, 3)
    elif nom == "porter": g.pose = (x - 4 * s, y + 4 * s, s * 0.92, a); tortue(g)
    elif nom == "vent": vent(g)
    elif nom == "chant": g.pose = (x, y, s * 1.2, a); cloche(g)
    elif nom == "partage":
        g.rond(0, 0, 18, 3.0); g.trait([(0, -18), (0, 18)], 2.6); g.trait([(-18, 0), (18, 0)], 2.6)
    elif nom == "temps": sablier(g)
    elif nom == "livre": g.pose = (x, y, s * 1.3, a); livre(g)
    elif nom == "fermer": g.pose = (x, y, s * 1.3, a); livre(g, False)
    elif nom == "feu": flamme(g)
    elif nom == "chemin": g.pose = (x, y, s * 1.0, a - 38); pas(g, 5)
    elif nom == "silence": g.pose = (x, y, s * 1.35, a); cloche(g, True)
    elif nom == "pavillon": g.pose = (x, y, s * 1.05, a); pavillon(g)
    elif nom == "ami":
        for d in (-11, 11):
            g.pose = (x + d * s, y, s * 1.1, a); personne(g, "debout")
    elif nom == "nom": g.pose = (x, y, s * 1.45, a); visage(g)
    g.pose = (x, y, s, a)


def bruit(h, l, graine, octaves=6):
    alea = np.random.default_rng(graine)
    total = np.zeros((h, l))
    for o in range(octaves):
        n = 4 * 2 ** o
        petit = Image.fromarray((alea.random((n * 3 // 4 + 2, n + 2)) * 255).astype(np.uint8))
        total += np.asarray(petit.resize((l, h), Image.BICUBIC), dtype=float) / 255.0 * 0.55 ** o
    return (total - total.min()) / (total.max() - total.min())


def pierre(masque, l, h, graine, usure=1.0):
    """Du trait net au creux taillé : bords adoucis, fond du sillon rugueux, éclats et usure du temps."""
    m = masque.resize((l, h), Image.LANCZOS)
    net = np.asarray(m, dtype=float) / 255.0
    doux = np.asarray(m.filter(ImageFilter.GaussianBlur(l / 420.0)), dtype=float) / 255.0
    large = np.asarray(m.filter(ImageFilter.GaussianBlur(l / 130.0)), dtype=float) / 255.0
    grain, taches = bruit(h, l, graine, 8), bruit(h, l, graine + 50, 4)
    efface = np.clip((taches - 0.72) * 5.0, 0, 0.75) * usure
    creux = (0.75 * doux + 0.25 * net) * (1 - efface)
    r = 0.78 - 0.46 * creux * (0.85 + 0.3 * grain) + 0.06 * large + 0.13 * (grain - 0.5) + 0.10 * (taches - 0.5)
    # Quelques éclats : de petites pertes rondes.
    alea = np.random.default_rng(graine + 9)
    yy, xx = np.mgrid[0:h, 0:l]
    for i in range(int(26 * usure)):
        cx, cy, ray = alea.uniform(0, l), alea.uniform(0, h), alea.uniform(3, 15) * l / 1024
        d = np.hypot((xx - cx) * alea.uniform(0.7, 1.3), yy - cy) + (grain - 0.5) * ray * 1.4
        r -= 0.12 * np.clip(1 - d / ray, 0, 1)
    return Image.fromarray((np.clip(r, 0, 1) * 255).astype(np.uint8))


if __name__ == "__main__":
    os.makedirs(SORTIE, exist_ok=True)
    for k, (nom, motifs) in enumerate(FRESQUES.items()):
        g = Graveur(400, 300)
        frise(g)
        for m in motifs:
            g.pose = (m[1], m[2], m[3], m[4] if len(m) > 4 else 0)
            globals()[m[0]](g, *m[5:])
        pierre(g.im, 1024, 768, 11 + k * 7).save(os.path.join(SORTIE, nom + ".png"), optimize=True)
    g = Graveur(500, 300)
    for i, nom in enumerate(SIGNES):
        g.pose = (50 + 100 * (i % 5), 50 + 100 * (i // 5), 1.0, 0)
        signe(g, nom)
    # Les signes servent aussi à l'encre, dans le carnet : on garde le trait pur.
    trait = g.im.convert("L").resize((1280, 768), Image.LANCZOS)
    signes = Image.new("RGBA", trait.size, (255, 255, 255, 0))
    signes.putalpha(trait)
    signes.save(os.path.join(SORTIE, "signes.png"), optimize=True)
