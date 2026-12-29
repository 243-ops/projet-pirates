#!/usr/bin/env python3
"""Fabrique les deux textures découpées du Marais des Lanternes dans assets/textures/marais/ :

- rameau.webp : une brindille retombante et ses longues feuilles (feuilles scannées de Poly Haven, CC0) ;
- mousse.webp : trois rideaux de mousse pendante, dessinés brin par brin.
Usage : python3 outils/textures_marais.py
"""
import math
import pathlib
import random

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter
from scipy import ndimage

RACINE = pathlib.Path(__file__).resolve().parent.parent / "assets"
SORTIE = RACINE / "textures" / "marais"
random.seed(8)


def etaler(image, seuil=40):
    """Remplit le transparent avec la couleur voisine : pas de liseré sombre une fois l'image réduite."""
    a = np.array(image)
    plein = a[..., 3] > seuil
    i = ndimage.distance_transform_edt(~plein, return_distances=False, return_indices=True)
    a[..., :3] = a[..., :3][i[0], i[1]]
    return Image.fromarray(a)


def feuilles():
    """Découpe les feuilles une à une (les restes de scan, plus petits, sont jetés)."""
    source = Image.open(RACINE / "polyhaven" / "nature" / "island_tree_01_leaves_couleur.webp").convert("RGBA")
    a = np.array(source)
    # Le bord des morceaux perdus est noir : on ne garde que ce qui a une couleur de feuille.
    masque = (a[..., 3] > 128) & (a[..., :3].max(-1) > 45)
    masque = ndimage.binary_opening(masque, iterations=3)
    marques, n = ndimage.label(masque)
    liste = []
    for k, zone in enumerate(ndimage.find_objects(marques), 1):
        h, l = zone[0].stop - zone[0].start, zone[1].stop - zone[1].start
        if h < a.shape[0] * .2 or l > h:
            continue
        f = a[zone].copy()
        f[..., 3] = np.where(marques[zone] == k, 255, 0)
        liste.append(etaler(Image.fromarray(f)))
    return liste


def rameau():
    N = 1024
    toile = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    choix = feuilles()
    print(len(choix), "feuilles")
    d = ImageDraw.Draw(toile)
    tiges = []
    for x0, x1, long in [(500, 480, 960), (500, 215, 800), (500, 800, 830)]:
        points = [(x0 + (x1 - x0) * math.sin(t * math.pi / 2) ** .8 + 12 * math.sin(t * 7 + x1), 8 + long * t) for t in np.linspace(0, 1, 40)]
        tiges.append(points)
        for k in range(39):
            d.line([points[k], points[k + 1]], fill=(74, 58, 36, 255), width=int(9 - 6 * k / 39))
    poses = []
    for points in tiges:
        for k in range(5, 40, 2):
            for cote in (-1, 1):
                poses.append((points[min(k + random.randint(0, 1), 39)], cote * random.uniform(18, 62), 1.0 - .35 * abs(k / 39 - .45)))
        poses.append((points[-1], random.uniform(-9, 9), .9))
    random.shuffle(poses)
    for (x, y), angle, taille in poses:
        f = random.choice(choix)
        h = int(random.uniform(150, 215) * taille)
        f = f.resize((int(h * f.width / f.height * .82), h), Image.LANCZOS)
        f = ImageEnhance.Brightness(f).enhance(random.uniform(.62, 1.12))
        # La queue de la feuille est en bas de l'image : on la retourne, la pointe pend.
        carre = Image.new("RGBA", (2 * h, 2 * h), (0, 0, 0, 0))
        carre.paste(f.transpose(Image.FLIP_TOP_BOTTOM), (h - f.width // 2, h))
        carre = carre.rotate(angle, Image.BICUBIC)
        toile.alpha_composite(carre.crop((max(0, h - int(x)), max(0, h - int(y)), 2 * h, 2 * h)), (max(0, int(x) - h), max(0, int(y) - h)))
    etaler(toile).resize((512, 512), Image.LANCZOS).save(SORTIE / "rameau.webp", quality=88, exact=True)


def mousse():
    L, H = 1536, 1536
    toile = Image.new("RGBA", (L, H), (96, 104, 72, 0))
    d = ImageDraw.Draw(toile)
    for rideau in range(3):
        x0 = 256 + 512 * rideau
        for passe in range(3):
            for _ in range(150):
                u = random.gauss(0, .34)
                if abs(u) > .92:
                    continue
                x = x0 + u * 235
                long = H * (.97 - .75 * abs(u) ** 1.2) * random.uniform(.3, 1.0)
                y = random.uniform(0, 40) + (random.uniform(0, .3) * H if passe == 2 else 0)
                clair = [.42, .72, 1.0][passe] * random.uniform(.8, 1.2)
                teinte = random.choice([(150, 158, 112), (138, 142, 104), (164, 165, 124), (118, 130, 84)])
                c = tuple(int(min(v * clair, 255)) for v in teinte)
                phase, onde = random.uniform(0, 9), random.uniform(3, 11)
                pas = 14
                px, py = x, y
                n = int(long / pas)
                for k in range(n):
                    if py > H - 12:
                        break
                    t = k / max(n, 1)
                    qx = x + onde * math.sin(phase + k * .33) + (x0 - x) * t * .35
                    qy = py + pas
                    d.line([(px, py), (qx, qy)], fill=c + (255,), width=max(2, int(7 * (1 - t) + 2)))
                    # Petits crochets frisés tout du long.
                    if random.random() < .8:
                        s = random.choice((-1, 1))
                        e = random.uniform(8, 22) * (1.1 - t * .6)
                        d.line([(qx, qy), (qx + s * e, qy + e * .7), (qx + s * e * .8, qy + e * 1.5)], fill=c + (255,), width=3)
                    px, py = qx, qy
    etaler(toile).resize((768, 768), Image.LANCZOS).save(SORTIE / "mousse.webp", quality=86, exact=True)


SORTIE.mkdir(parents=True, exist_ok=True)
rameau()
mousse()


def nenuphar():
    """Feuille de nénuphar vue de dessus (256 px) : fendue, nervurée, piquée de brun, bord roussi."""
    n = 512
    y, x = np.mgrid[0:n, 0:n] / (n / 2) - 1
    r, a = np.hypot(x, y), np.arctan2(y, x)
    de = np.random.default_rng(8)
    flou = lambda s: (lambda b: (b - b.min()) / np.ptp(b))(ndimage.gaussian_filter(de.random((n, n)), s, mode="wrap"))
    bord = .93 + .02 * np.sin(a * 7 + 1) + .012 * np.sin(a * 17)
    alpha = np.clip((bord - r) * 60, 0, 1) * np.clip((np.abs(a) - .1 - .12 * r) * 40 * r, 0, 1)
    nerf = np.maximum(0, 1 - np.abs(np.sin(a * 9 + .15 * np.sin(r * 9))) * (4 + 20 * r)) * np.clip(1.1 - r, 0, 1)
    t = np.clip(.5 * flou(30) + .35 * flou(6) + .5 * r ** 5, 0, 1)[..., None]
    c = np.array([.17, .28, .07]) * (1 - t) + np.array([.42, .4, .13]) * t
    c = c * (.75 + .5 * flou(2))[..., None] + nerf[..., None] * np.array([.12, .14, .06])
    brun = np.clip((flou(5) - .68) * 9 + np.clip((r - .86) * 8, 0, 1) * flou(12) * 1.6, 0, 1)[..., None]
    c = c * (1 - brun) + np.array([.2, .12, .05]) * brun
    im = Image.fromarray((np.dstack([np.clip(c, 0, 1), alpha]) * 255).astype(np.uint8)).resize((256, 256), Image.LANCZOS)
    im.save(SORTIE / "nenuphar.webp", quality=90)


nenuphar()
