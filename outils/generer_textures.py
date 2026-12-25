"""Fabrique les textures de la mer (numpy + Pillow), libres de droits (CC0).

- vagues_normale.png : relief des petites rides, calculé à partir d'un spectre de vagues ;
- ecume.png : dentelle d'écume.
Les deux se répètent sans raccord. Usage : python3 outils/generer_textures.py
"""
import os
import numpy as np
from PIL import Image

N = 512
SORTIE = os.path.join(os.path.dirname(__file__), "..", "assets", "textures")
hasard = np.random.default_rng(12)

k = np.fft.fftfreq(N) * N
kx, ky = np.meshgrid(k, k)
norme = np.hypot(kx, ky)
norme[0, 0] = 1
direction = 0.35 + 0.65 * np.abs((kx * 0.85 + ky * 0.53) / norme) ** 2
spectre = np.exp(-(3.5 / norme) ** 2) / norme ** 2.1 * np.exp(-(norme / 70) ** 2) * direction
spectre[0, 0] = 0
phase = np.exp(2j * np.pi * hasard.random((N, N)))
hauteur = np.fft.ifft2(spectre * phase).real
gx = np.roll(hauteur, -1, 1) - np.roll(hauteur, 1, 1)
gy = np.roll(hauteur, -1, 0) - np.roll(hauteur, 1, 0)
force = 0.42 / np.sqrt((gx ** 2 + gy ** 2).mean())
n = np.dstack([-gx * force, gy * force, np.ones_like(gx)])
n /= np.linalg.norm(n, axis=2, keepdims=True)
Image.fromarray(((n * 0.5 + 0.5) * 255).round().astype(np.uint8)).save(os.path.join(SORTIE, "vagues_normale.png"))

# Écume : distance au bord des cellules d'un diagramme de Voronoï déformé, à deux échelles.
y, x = np.mgrid[0:N, 0:N] / N
def periodique(ordre):
    s = np.exp(-(norme / ordre) ** 2) * (norme > 0)
    b = np.fft.ifft2(s * np.exp(2j * np.pi * hasard.random((N, N)))).real
    return b / np.abs(b).max()
def cellules(nombre, deforme):
    pts = hasard.random((nombre, 2))
    px, py = x + periodique(9) * deforme, y + periodique(9) * deforme
    d1 = np.full((N, N), 9.0); d2 = d1.copy()
    for a, b in pts:
        dx = np.abs(px - a) % 1; dx = np.minimum(dx, 1 - dx)
        dy = np.abs(py - b) % 1; dy = np.minimum(dy, 1 - dy)
        d = np.hypot(dx, dy)
        d2 = np.where(d < d1, d1, np.minimum(d2, d)); d1 = np.minimum(d1, d)
    return np.clip((d2 - d1) * np.sqrt(nombre) * 1.6, 0, 1)
dentelle = 1 - np.minimum(cellules(60, .04), cellules(230, .02) * 1.25)
dentelle = np.clip(dentelle ** 1.6 * 0.8 + periodique(6) * 0.28 + 0.08, 0, 1)
Image.fromarray((dentelle * 255).astype(np.uint8)).save(os.path.join(SORTIE, "ecume.png"))
