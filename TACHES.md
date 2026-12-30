# Tâches pour débuter

*Good first tasks — English summary under each one.*

Tu veux aider ? Choisis une tâche, ouvre une *Issue* pour dire que tu t'en occupes, puis suis [CONTRIBUTING.md](CONTRIBUTING.md).

## 1. Nouvelle règle de pouvoir : « tête chercheuse »

- Ajouter une variable `chercheur` (booléen) dans `scripts/powers/pouvoir.gd`, et l'afficher dans `decrire()`.
- Ajouter la touche **7** (`regle_chercheur`) dans `scripts/game_state.gd` et la gérer dans `scenes/player/player.gd`, comme les touches 5 et 6.
- Dans `scripts/powers/projectile.gd` : chaque image, tourner doucement la vitesse vers l'ennemi le plus proche (groupe « ennemi »).
- Regarde comment la règle « explosion » a été ajoutée : c'est le même chemin.

*EN: New power rule "homing" (key 7): the projectile slowly turns towards the nearest enemy.*

## 2. Volume réglable

- Dans le menu pause (`scenes/ui/menu_pause.tscn`), ajouter deux curseurs (`HSlider`) : volume de la musique et volume des sons.
- Créer deux bus audio « Musique » et « Effets » (fichier `default_bus_layout.tres`), et les utiliser dans `scripts/sons.gd` et `scenes/world/ambiance.gd`.
- Enregistrer les réglages dans `GameState.drapeaux` pour qu'ils soient sauvegardés.

*EN: Music and sound-effect volume sliders in the pause menu, saved with the game.*

## 3. Une troisième île

- Copier `scenes/world/ile_recif.tscn` et en faire une nouvelle île (autre forme, autres décors), avec son propre script si besoin.
- La placer dans `scenes/main.tscn`, loin des deux autres (l'océan va de -550 à 550 en X et en Z).
- Idée : un phare, un ermite à qui parler (voir `scenes/pnj/pnj.tscn`), une énigme pour ouvrir un coffre (`scenes/items/coffre.tscn`).

*EN: A third island to sail to, with its own scenery, a character and a treasure.*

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
