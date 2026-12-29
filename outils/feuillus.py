#!/usr/bin/env python3
"""Compose les bouquets de feuilles des arbres d'Orvelane (scripts/arbre_feuillu.gd) dans assets/textures/feuillus/bouquets.webp :
quatre branchettes de profil (2 x 2), tige en bas au milieu, faites de feuilles scannées de Poly Haven (tree_small_02, CC0).
Usage : python3 outils/feuillus.py
"""
import math
import pathlib
import random

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance
from scipy import ndimage

RACINE = pathlib.Path(__file__).resolve().parent.parent / "assets"
SORTIE = RACINE / "textures" / "feuillus"
random.seed(21)
N = 1024


def etaler(image, seuil=40):
    a = np.array(image)
    i = ndimage.distance_transform_edt(a[..., 3] <= seuil, return_distances=False, return_indices=True)
    a[..., :3] = a[..., :3][i[0], i[1]]
    return Image.fromarray(a)


def feuilles():
    """Découpe les feuilles isolées, la pointe vers le haut."""
    a = np.array(Image.open(RACINE / "polyhaven/nature/tree_small_02_leaves_couleur.webp").convert("RGBA"))
    a[:, 455:, 3] = 0  # brindilles et bandes : on ne veut que les feuilles seules
    masque = ndimage.binary_opening((a[..., 3] > 128) & (a[..., 1] > 62), iterations=9)
    marques, _ = ndimage.label(masque)
    liste = []
    for k, zone in enumerate(ndimage.find_objects(marques), 1):
        aire = (marques[zone] == k).sum()
        h, l = marques[zone].shape
        if aire < 3500 or aire > 14000 or l < h * 1.15:
            continue
        f = a[zone].copy()
        f[..., 3] = np.where(marques[zone] == k, 255, 0)
        liste.append(etaler(Image.fromarray(f)).rotate(90, expand=True))
    return liste


def bouquet(choix, graine):
    random.seed(graine)
    t = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    d = ImageDraw.Draw(t)
    poses = []
    bas = (N / 2, N - 6)
    n = random.randint(7, 9)
    for i in range(n):
        u = (i + .5) / n * 2 - 1
        long = N * (.88 - .3 * abs(u) ** 1.6) * random.uniform(.85, 1.0)
        angle = u * .92 + random.uniform(-.08, .08)
        pts = []
        for q in range(26):
            s = q / 25
            an = angle * (.35 + .75 * s)
            pts.append((bas[0] + math.sin(an) * long * s * .93, bas[1] - math.cos(an) * long * s))
        for q in range(25):
            d.line([pts[q], pts[q + 1]], fill=(70, 56, 40, 255), width=int(11 - 8 * q / 25))
        for q in range(5, 26):
            for cote in (-1, 1):
                if random.random() < .95:
                    poses.append((pts[q], -math.degrees(angle) + cote * random.uniform(20, 80), q / 25))
        poses.append((pts[-1], -math.degrees(angle), 1))
    random.shuffle(poses)
    for rang, ((x, y), angle, s) in enumerate(poses):
        f = random.choice(choix)
        h = int(random.uniform(78, 112) * (1.05 - .2 * s))
        f = f.resize((int(h * random.uniform(.4, .62)), h), Image.LANCZOS)
        # Celles du dessous restent dans l'ombre.
        f = ImageEnhance.Brightness(f).enhance((.5 + .6 * rang / len(poses)) * random.uniform(.88, 1.12))
        c = Image.new("RGBA", (2 * h, 2 * h), (0, 0, 0, 0))
        c.paste(f, (h - f.width // 2, 0))
        c = c.rotate(angle, Image.BICUBIC)
        ox, oy = int(x) - h, int(y) - h
        t.alpha_composite(c.crop((max(0, -ox), max(0, -oy), 2 * h, 2 * h)), (max(0, ox), max(0, oy)))
    return t


def main():
    SORTIE.mkdir(parents=True, exist_ok=True)
    choix = feuilles()
    print(len(choix), "feuilles")
    planche = Image.new("RGBA", (2 * N, 2 * N), (0, 0, 0, 0))
    for k in range(4):
        planche.paste(bouquet(choix, 5 + k), (k % 2 * N, k // 2 * N))
    planche = etaler(planche).resize((1024, 1024), Image.LANCZOS)
    planche.save(SORTIE / "bouquets.webp", quality=88, exact=True)


main()
