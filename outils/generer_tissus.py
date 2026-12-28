"""Prépare les tissus des tenues dans assets/textures/tissus/ (numpy + Pillow).

- lin, cuir, laine : photos de Poly Haven (CC0) ramenées en gris, pour que le jeu leur donne n'importe quelle couleur ;
- plis : grands plis souples d'un vêtement porté ; cheveux : mèches fines (calculés ici, CC0).
Tout se répète sans raccord. Usage : python3 outils/generer_tissus.py
"""
import io
import json
import pathlib
import urllib.request

import numpy as np
from PIL import Image

SORTIE = pathlib.Path(__file__).resolve().parent.parent / "assets" / "textures" / "tissus"
API = "https://api.polyhaven.com/files/"
ENTETES = {"User-Agent": "godot-telechargeur-ressources/1.0"}
PHOTOS = {"rough_linen": ("lin", 1.0), "brown_leather": ("cuir", 1.5), "poly_wool_herringbone": ("laine", 0.9)}
N = 512


def lire(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers=ENTETES), timeout=120) as r:
        return r.read()


def normale(hauteur, force):
    gx = np.roll(hauteur, -1, 1) - np.roll(hauteur, 1, 1)
    gy = np.roll(hauteur, -1, 0) - np.roll(hauteur, 1, 0)
    k = force / np.sqrt((gx ** 2 + gy ** 2).mean())
    n = np.dstack([-gx * k, gy * k, np.ones_like(gx)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    return Image.fromarray(((n * 0.5 + 0.5) * 255).round().astype(np.uint8))


def photos():
    for ident, (nom, contraste) in PHOTOS.items():
        d = json.loads(lire(API + ident))
        gris = Image.open(io.BytesIO(lire(d["Diffuse"]["1k"]["jpg"]["url"]))).convert("L").resize((N, N), Image.LANCZOS)
        g = np.asarray(gris, float)
        g = 1.0 + (g / g.mean() - 1.0) * contraste
        Image.fromarray((np.clip(g * 0.88, 0, 1) * 255).astype(np.uint8)).save(SORTIE / f"{nom}_clair.png")
        n = Image.open(io.BytesIO(lire(d["nor_gl"]["1k"]["jpg"]["url"]))).convert("RGB").resize((N, N), Image.LANCZOS)
        n.save(SORTIE / f"{nom}_normale.png")


hasard = np.random.default_rng(7)
k = np.fft.fftfreq(N) * N
kx, ky = np.meshgrid(k, k)


def bruit(fx, fy):
    """Bruit doux qui se répète, d'environ fx motifs en largeur et fy en hauteur."""
    s = np.exp(-((kx / fx) ** 2 + (ky / fy) ** 2)) * ((kx != 0) | (ky != 0))
    b = np.fft.ifft2(s * np.exp(2j * np.pi * hasard.random((N, N)))).real
    return b / b.std()


def decaler(image, dx, dy):
    y, x = np.mgrid[0:N, 0:N]
    return image[(y + dy).astype(int) % N, (x + dx).astype(int) % N]


def plis():
    """Crêtes souples, plutôt verticales, un peu en biais, plus ou moins marquées selon l'endroit."""
    h = np.zeros((N, N))
    for fx, fy, poids in [(4, 2.2, 1.0), (7, 4.5, 0.5)]:
        b = decaler(bruit(fx, fy), bruit(2.5, 2.5) * 20, bruit(2.5, 2.5) * 20)
        h += poids * np.exp(-np.abs(b) * 1.7) * (0.35 + 0.65 / (1 + np.exp(-1.5 * bruit(2, 2))))
    h = np.fft.ifft2(np.fft.fft2(h) * np.exp(-((kx ** 2 + ky ** 2) / 20 ** 2))).real
    h = (h - h.mean()) / h.std()
    normale(h, 0.55).save(SORTIE / "plis_normale.png")
    clair = np.clip(0.9 + 0.05 * h, 0.7, 1.0)
    rgba = np.dstack([clair, clair, clair, np.full_like(clair, 0.72)])
    Image.fromarray((rgba * 255).astype(np.uint8)).save(SORTIE / "plis_clair.png")


def cheveux():
    h = decaler(bruit(70, 2) + 0.8 * bruit(24, 1.5) + 0.6 * bruit(9, 1.2), bruit(2, 2) * 7, 0)
    h /= h.std()
    normale(h, 0.38).save(SORTIE / "cheveux_normale.png")
    Image.fromarray((np.clip(0.84 + 0.1 * h, 0.5, 1) * 255).astype(np.uint8)).save(SORTIE / "cheveux_clair.png")


SORTIE.mkdir(parents=True, exist_ok=True)
photos()
plis()
cheveux()
(SORTIE / "LICENCE.txt").write_text(
    "Tissus de Poly Haven (https://polyhaven.com), licence CC0 1.0 : " + ", ".join(PHOTOS)
    + " (passés en gris par outils/generer_tissus.py).\nPlis et cheveux calculés par le même outil, domaine public (CC0).\n", encoding="utf-8")
