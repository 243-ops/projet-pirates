# Tâches pour débuter

*Good first tasks — English summary under each one.*

Tu veux aider ? Choisis une tâche, ouvre une *Issue* pour dire que tu t'en occupes, puis suis [CONTRIBUTING.md](CONTRIBUTING.md).

*Les tâches 1 (tir guidé), 2 (volume réglable) et 3 (troisième île) sont faites. — Tasks 1 to 3 are done.*

## 4. Modèle 3D : maisons de village

- 2 ou 3 maisons low-poly colorées, dans le style des personnages KayKit (voir `docs/capture.png`).
- Format **.glb**, dans `assets/batiments/`, création perso ou **CC0**, avec la licence.
- Elles remplaceront les maisons provisoires en CSG du village (`scenes/world/maison.tscn`).

*EN: 2–3 colourful low-poly village houses (.glb), KayKit-like style.*

## 5. Modèle 3D : la barque du joueur et le navire des bandits

- Une barque low-poly avec mât et voile, environ 3 m × 8 m, et un navire plus gros (environ 4 m × 12 m), la proue vers -Z.
- Format **.glb**, dans `assets/bateaux/`, création perso ou **CC0**, avec la licence.
- Ils remplaceront les bateaux provisoires en CSG (`scenes/bateaux/barque.tscn` et `navire_bandit.tscn`).

*EN: Low-poly models for the player's boat (~3×8 m) and the bandit ship (~4×12 m), bow towards -Z.*

## 6. Un nouveau membre d'équipage

- Ajouter une entrée dans `scripts/equipage.gd` (nom, modèle KayKit, teinte, rôle).
- Placer un PNJ avec le script `scenes/pnj/recrue.gd` quelque part (voir `Canonniere` dans `scenes/world/village.tscn`).
- Lui donner un effet : par exemple un cuisinier qui soigne le joueur à bord, ou un navigateur qui rend le bateau plus rapide (dans `scenes/bateaux/barque.gd`, comme la canonnière).
- Attention : le sloop n'a que 3 places (`Place1` à `Place3` dans `scenes/bateaux/modeles/sloop.tscn`).

*EN: A new crew member with their own bonus (cook, navigator…), recruited with the existing recruit NPC script.*

## 7. Une nouvelle mission annexe

- Choisir un habitant (ou en ajouter un) et lui donner le script `scenes/pnj/donneur_mission.gd`.
- Régler dans l'inspecteur : `id_mission`, `titre_mission`, `compteur`, `nombre`, `recompense` et les lignes de dialogue.
- Pour des objets à ramasser : placer des nœuds avec `scenes/items/objet_mission.gd` et le même `compteur` (voir les herbes de lune dans `scenes/world/ile_recif.tscn`).
- Idée : un collectionneur de coquillages (apparence `COQUILLAGE`), ou un marchand qui veut qu'on coule La Murène Noire.

*EN: A new side quest using the mission-giver NPC and collectible items.*

## 8. Une meilleure musique

- La musique actuelle est calculée par `outils/generer_sons.py` (fonction `musique()`).
- Tu peux y écrire une nouvelle mélodie, ou composer un vrai morceau (création perso ou **CC0**) au format `.ogg` dans `assets/sons/`.
- Idéalement : un morceau calme pour l'île, et un plus rythmé pour les combats navals.

*EN: Better music: a calm island theme and a livelier naval-battle theme (own work or CC0, .ogg).*

## Quête principale et nouvelles îles

- [x] Le Chant des Sept Cloches (12 chapitres, toutes les îles, deux fins) et Aubemer, la cité engloutie
- [x] Île Sablier (grande, désert) : le Grand Sablier, l'oasis, le caravansérail, le Marchand d'Heures
- [x] Haut-Perchoir : pitons, ponts de corde, colonnes de vent, village d'osier
- [x] La Vieille Dormeuse, l'île-tortue : le village des Berceurs, la grande conque, la carrière de Maître Rabot
- [x] Caillou-du-Phare (minuscule)
- [x] Aurore boréale sur la Mer de Givre

## Les vingt royaumes

- [x] 1. Orvelane : « Le Trône vide », et le premier royaume à gouverner
- [x] 2. Valcendre : « La Couronne refondue », la cité en terrasses, le volcan et le palais-forge
- [ ] 3 à 20 : voir `PLAN.md`
