#!/usr/bin/env python3
"""Télécharge les plantes et rochers scannés de Poly Haven (CC0) et prépare leurs textures.

Usage : python3 outils/nature_textures.py <dossier des sources> <dossier de sortie> nom [nom…]
Ensuite : outils/nature.py (Blender) fabrique les .glb allégés à partir des mêmes sources.
Pour chaque texture : `<nom>_couleur.webp` (creux assombris, découpe dans la transparence) et `<nom>_normale.webp`.
Les petites plantes sont en 512 pixels, les arbres et les rochers en 1024.
"""
import concurrent.futures as cf
import io
import json
import pathlib
import sys
import urllib.request

import numpy as np
from PIL import Image

ENTETES = {"User-Agent": "godot-telechargeur-ressources/1.0"}
# Objets faits de main d'homme : leurs cartes « mask » ne sont pas des découpes.
OBJETS = ("barrel", "crate", "basket", "bucket", "lantern")
# Meubles vus de près : textures en 1024.
MEUBLES = ("GothicCabinet_01", "GothicCommode_01", "GothicBed_01", "treasure_chest", "wooden_table_02", "ArmChair_01", "wooden_bookshelf_worn")
GRANDS = ("tree", "boulder", "cliff", "rock", "searsia")


def lire(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers=ENTETES), timeout=100).read()


def prendre(nom, sources):
    infos = json.loads(lire("https://api.polyhaven.com/files/" + nom))
    f = infos["gltf"]["1k"]["gltf"]
    dossier = sources / nom
    a_lire = [(f["url"], dossier / (nom + ".gltf"))] + [(v["url"], dossier / p) for p, v in f["include"].items()]
    # La découpe des feuilles est à part : le glTF ne la contient pas.
    for cle, cartes in infos.items():
        if "alpha" in cle.lower() or "opacity" in cle.lower() or cle.lower().endswith("mask"):
            image = cartes["1k"].get("png") or cartes["1k"].get("jpg")
            a_lire.append((image["url"], dossier / "alpha" / (cle.lower() + ".png")))
    for url, chemin in a_lire:
        if not chemin.exists():
            chemin.parent.mkdir(parents=True, exist_ok=True)
            chemin.write_bytes(lire(url))
    return [k for k in infos if isinstance(infos[k], dict)]


def preparer(nom, sources, sortie):
    cles = prendre(nom, sources)
    dossier = sources / nom
    alphas = {p.stem: p for p in (dossier / "alpha").glob("*.png")} if (dossier / "alpha").exists() else {}
    objet = sortie.name == "objets"
    cote = 1024 if any(g in nom for g in GRANDS) or objet and nom in MEUBLES else 512
    for diff in (dossier / "textures").glob("*_diff_1k.*"):
        base = diff.name.split("_diff_1k")[0]
        def carte(suffixe):
            trouve = list(diff.parent.glob(base + suffixe + "_1k.*"))
            return Image.open(trouve[0]).convert("RGB").resize((cote, cote), Image.LANCZOS) if trouve else None
        c = np.asarray(carte("_diff")).astype(np.float32)
        arm = carte("_arm")
        if arm is not None:
            c *= (0.45 + 0.55 * np.asarray(arm)[..., :1] / 255.0)
        image = Image.fromarray(c.clip(0, 255).astype(np.uint8))
        feuille = "leaves" in base or not any("leaves" in d.name for d in diff.parent.iterdir())
        if alphas and feuille and not objet and not any(g in nom for g in OBJETS):
            choix = next((p for k, p in sorted(alphas.items()) if "alpha" in k), next(iter(alphas.values())))
            image.putalpha(Image.open(choix).convert("L").resize((cote, cote), Image.LANCZOS))
        image.save(sortie / (base + "_couleur.webp"), quality=88, method=6)
        n = carte("_nor_gl")
        if n:
            n.save(sortie / (base + "_normale.webp"), quality=88, method=6)
        # Objets de métal : ombre, rugosité et métal dans une troisième image.
        if objet and arm is not None and np.asarray(arm)[..., 2].mean() > 12:
            arm.save(sortie / (base + "_orm.webp"), quality=85, method=6)
    return "%s alpha=%s %s" % (nom, list(alphas), "" if alphas else cles)


if __name__ == "__main__":
    sources, sortie = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
    sortie.mkdir(parents=True, exist_ok=True)
    with cf.ThreadPoolExecutor(4) as e:
        for r in e.map(lambda n: preparer(n, sources, sortie), sys.argv[3:]):
            print(r)
