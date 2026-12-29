#!/usr/bin/env python3
"""Télécharge les ressources Poly Haven (CC0) du jeu dans assets/polyhaven/.

Poly Haven (https://polyhaven.com) : ciels HDRI, textures PBR et modèles 3D, tous en CC0.
Usage : python3 outils/telecharger_polyhaven.py
Pour ajouter une ressource, compléter les listes ci-dessous puis relancer (les fichiers déjà là sont gardés).
"""
import json
import pathlib
import urllib.request

RACINE = pathlib.Path(__file__).resolve().parent.parent / "assets" / "polyhaven"
API = "https://api.polyhaven.com/files/"
# Poly Haven demande un User-Agent qui identifie le programme.
ENTETES = {"User-Agent": "godot-telechargeur-ressources/1.0"}

# Ciels : identifiant Poly Haven -> résolution
CIELS = {"kloofendal_48d_partly_cloudy_puresky": "2k"}
# Textures : identifiant -> nom dans le jeu
TEXTURES = {
    "coast_sand_01": "sable",
    "leafy_grass": "herbe",
    "weathered_planks": "bois",
    "rock_face": "roche",
    "brown_mud_02": "terre",
    "forrest_ground_01": "sousbois",
    # Récif des Mouettes : l'aiguille et la lande.
    "rock_boulder_dry": "falaise",
    "coast_land_rocks_01": "lande",
    # Mycélia : terre noire de sous-bois et rocher couvert de lichens.
    "mud_forest": "humus",
    "mossy_rock": "rocher_moussu",
    # Marais des Lanternes : écorce des vieux arbres.
    "bark_willow_02": "ecorce",
    # Braisebec : dalles de lave.
    "volcanic_rock_tiles": "dalles_lave",
    # Dent-de-Givre : neige soufflée, neige piétinée, neige fondue sur l'herbe rase.
    "snow_02": "neige",
    "snow_01": "neige_pas",
    "snow_03": "neige_maigre",
    # Bâtiments (scripts/batisseur.gd) et rues.
    "cobblestone_floor_08": "paves",
    "old_stone_wall": "pierre",
    "red_plaster_weathered": "enduit",
    "rough_wood": "poutre",
    # Intérieurs (scripts/interieur.gd).
    "weathered_brown_planks": "plancher",
    "dark_wooden_planks": "lambris",
    "monastery_stone_floor": "dalles",
}
# Cartes de texture à garder : clé de l'API -> suffixe du fichier
CARTES = {"Diffuse": "couleur", "nor_gl": "normale", "Rough": "rugosite"}
# Modèles (glTF, textures 1k) : identifiant -> nom de dossier
MODELES = {
    "dutch_ship_medium": "navire_hollandais",
    "barrel_03": "tonneau",
    "cannon_01": "canon",
    "coast_rocks_05": "rochers_cote",
}


def lire_json(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers=ENTETES), timeout=60) as r:
        return json.load(r)


def telecharger(url, chemin):
    chemin.parent.mkdir(parents=True, exist_ok=True)
    if chemin.exists():
        return
    print("  ", chemin.relative_to(RACINE))
    with urllib.request.urlopen(urllib.request.Request(url, headers=ENTETES), timeout=300) as r:
        chemin.write_bytes(r.read())


def main():
    for ident, res in CIELS.items():
        f = lire_json(API + ident)["hdri"][res]["hdr"]
        telecharger(f["url"], RACINE / "ciels" / f"{ident}_{res}.hdr")
    for ident, nom in TEXTURES.items():
        d = lire_json(API + ident)
        for cle, suffixe in CARTES.items():
            telecharger(d[cle]["1k"]["jpg"]["url"], RACINE / "textures" / f"{nom}_{suffixe}.jpg")
    for ident, nom in MODELES.items():
        g = lire_json(API + ident)["gltf"]["1k"]["gltf"]
        dossier = RACINE / "modeles" / nom
        telecharger(g["url"], dossier / f"{ident}.gltf")
        for rel, f in g["include"].items():
            telecharger(f["url"], dossier / rel)
    # Les listes des dossiers nature/ et objets/ sont tenues à la main, plus bas dans le même fichier.
    licence = RACINE / "LICENCE.txt"
    ancien = licence.read_text() if licence.exists() else ""
    suite = ancien[ancien.index("\nDossier nature/"):] if "\nDossier nature/" in ancien else ""
    licence.write_text(
        "Ressources de Poly Haven (https://polyhaven.com), licence CC0 1.0 (domaine public).\n"
        "https://creativecommons.org/publicdomain/zero/1.0/\n\n"
        + "\n".join(f"- {i} : https://polyhaven.com/a/{i}" for i in [*CIELS, *TEXTURES, *MODELES]) + "\n" + suite,
        encoding="utf-8")
    print("Terminé.")


if __name__ == "__main__":
    main()
