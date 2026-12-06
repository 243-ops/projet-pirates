# Tâches pour débuter

*Good first tasks — English summary under each one.*

Tu veux aider ? Choisis une tâche, ouvre une *Issue* pour dire que tu t'en occupes, puis suis [CONTRIBUTING.md](CONTRIBUTING.md).

## 1. Nouvelle règle de pouvoir : « explose à l'impact »

- Ajouter une variable `explose` (booléen) dans `scripts/powers/pouvoir.gd` et l'afficher dans `decrire()`.
- Ajouter la touche **5** (`regle_explosion`) dans `scripts/game_state.gd` et la gérer dans `scenes/player/player.gd`, comme les touches 1 à 4.
- Dans `scripts/powers/projectile.gd` : à l'impact, infliger des dégâts à tout ce qui a `subir_degats()` dans un rayon d'environ 3 m, avec un petit effet visuel.

*EN: New power rule "explodes on impact" (key 5): area damage around the hit point.*

## 2. Sons : vagues, vent et musique d'ambiance

- Trouver ou créer des sons **CC0** : vagues, vent léger, mouettes, et une musique calme de bord de mer.
- Les ranger dans `assets/sons/` avec leur licence, et les jouer en boucle dans `scenes/main.tscn`.

*EN: CC0 ambient sounds (waves, wind, seagulls) and calm background music.*

## 3. Effets visuels du pouvoir

- Une traînée de particules derrière le projectile, de la couleur du pouvoir, et un éclat à l'impact.
- Tout se passe dans `scripts/powers/projectile.gd` (le projectile est construit en code dans `configurer()`).

*EN: Particle trail on power projectiles and a burst on impact.*

## 4. Modèle 3D : maisons de village

- 2 ou 3 maisons low-poly colorées, dans le style des personnages KayKit (voir `docs/capture.png`).
- Format **.glb**, dans `assets/batiments/`, création perso ou **CC0**, avec la licence.
- Elles remplaceront les maisons provisoires en CSG du village (`scenes/world/maison.tscn`).

*EN: 2–3 colourful low-poly village houses (.glb), KayKit-like style.*

## 5. Modèle 3D : la barque du joueur

- Une barque low-poly avec mât et voile, environ 3 m × 8 m, la proue vers -Z.
- Format **.glb**, dans `assets/bateaux/`, création perso ou **CC0**, avec la licence.
- Elle remplacera la barque provisoire en CSG (`scenes/bateaux/barque.tscn`).

*EN: The player's first boat, a small low-poly sailing boat (~3×8 m, bow towards -Z).*

## 6. Menu pause

- Échap met le jeu en pause (`get_tree().paused = true`) et affiche **Reprendre**, **Commandes** et **Quitter**.
- Le menu marche pendant la pause (`process_mode = PROCESS_MODE_ALWAYS`). Nouvelle scène `scenes/ui/menu_pause.tscn`.

*EN: Pause menu on Escape (Resume, Controls, Quit).*
