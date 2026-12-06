# Projet Pirates – notes pour Claude Code

Jeu de pirates en monde ouvert, en 3D, avec Godot 4 (testé en 4.6.2, utilisé par Momo en 4.7.2).
Univers **100 % original** : ne rien reprendre d'un manga, d'un film ou d'un autre jeu (noms, personnages, lieux, monnaie, style).
Licence du code : GNU GPL v3. Dépôt public : https://github.com/243-ops/projet-pirates
Tout le code, les commentaires, les noms de nœuds et les textes du jeu sont **en français**.

## Vision

- Personnage personnalisable, première quête : trouver un fruit qui donne un pouvoir.
- Pouvoir façon Aveltuner : pas d'arbre de compétences, le joueur modifie les **règles** du pouvoir
  (forme, taille, vitesse, rebond… à étendre) dans `scripts/powers/pouvoir.gd`.
- Ensuite : équipage, bateaux de plus en plus gros, combats navals, exploration d'îles.

## État actuel (ce qui marche)

- Île (plage, colline praticable, palmiers, ponton), océan à vagues (shader).
- Joueur : modèle KayKit « Rogue » animé, chapeau de pirate, ZQSD/caméra souris, course, saut,
  tenue (C), vie (100), quête du fruit, pouvoir (clic gauche) et règles (1 à 4).
- `scripts/personnage_modele.gd` : composant réutilisable pour afficher un modèle KayKit,
  jouer ses animations, cacher ses accessoires, le teindre, lui ajouter un chapeau.
- `scripts/game_state.gd` (autoload) : fruit, or, messages, quête, dialogues, touches (créées en code).
- `scenes/items/cible.gd` + `tonneau.tscn` + `rocher.tscn` : cibles destructibles.
- Le projectile inflige des dégâts à tout nœud qui a `subir_degats(degats, origine)`.
- `scenes/ui/hud.tscn` : interface (vie, or, quête, messages, invite « E : … », boîte de dialogue),
  branchée uniquement sur les signaux de GameState.
- `scenes/pnj/pnj.tscn` : habitant générique (groupe « interactif »), modèle/parties cachées/teinte
  réglables dans l'inspecteur ; signaux `va_parler` (remplir `lignes` juste avant) et `dialogue_termine`.
- `scenes/ennemis/bandit.tscn` : Barbarian teinté à la hache, repère et poursuit le joueur, barre de vie.
- `scenes/missions/entrainement.tscn` (terrain au sud-est, autour de (30, 1, 24)) : Maître Gaspard,
  cibles puis bandits apparaissent sur des `Marker3D`, récompense 100 or + `GameState.debloquer_bateau()`.
- Île agrandie : plage de rayon 60, ponton à z = 64.
- `scenes/world/village.tscn` (à l'ouest, autour de (-36, 1, 0)) : maisons CSG (`maison.tscn`, script `@tool`
  avec couleurs/taille réglables), puits, étal ; le vieux Bartok (Knight assis), Margot la marchande
  (`marchande.gd` : soupe qui soigne contre 15 or).
- Capitaine Mérou (`capitaine.gd`) au pied du ponton : présente la barque une fois débloquée.
- `scenes/bateaux/barque.tscn` : amarrée au bout du ponton, interactive après `bateau_pret`.
  Pas de physique : elle reste hors d'un disque de rayon 62 et hors du ponton ; E pour débarquer
  à moins de 67 m du centre (ou au bout du ponton). Elle a sa propre caméra.

## En cours : prochaines étapes demandées par Momo

1. ~~Interface~~ (fait).
2. ~~Mission d'entraînement~~ (fait).
3. ~~Mini-ville~~ (fait). Un objet interactif = groupe « interactif », `distance_interaction`,
   `texte_invite()`, `interagir(joueur)`, et `fin_dialogue()` s'il lance un dialogue.
4. ~~Premier bateau~~ (fait).
5. ~~Agrandir l'île~~ (fait, rayon 60). Plan : colline au nord-est, village à l'ouest,
   terrain d'entraînement au sud-est, ponton au sud.

Idées pour la suite (à valider avec Momo) : sauvegarde, menu pause, sons, une deuxième île
à rejoindre en barque, premier combat naval, nouvelles règles de pouvoir (voir TACHES.md).

## Conventions

- Pas de `class_name` : utiliser `preload()` (évite les erreurs au premier lancement sans cache).
- Typer les variables quand l'inférence échoue (`var boite: AABB = …`).
- Modèles 3D : uniquement CC0 (KayKit, Kenney, Quaternius) dans `assets/`, avec leur licence.

## Tester sans écran

```bash
godot --headless --path . --import            # importer les assets
godot --headless --path . --quit-after 200    # lancer la scène principale et voir les erreurs
godot --headless --path . -s res://_test.gd   # script de test (extends SceneTree), à supprimer après
# capture d'écran (rendu réel) : dans le script, root.get_viewport().get_texture().get_image().save_png(…)
xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path . -s res://_test.gd
```
