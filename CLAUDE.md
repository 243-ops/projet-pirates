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
- `scenes/items/cible.gd` + `tonneau.tscn` + `rocher.tscn` : cibles destructibles (pas encore placées sur l'île).
- Le projectile inflige des dégâts à tout nœud qui a `subir_degats(degats, origine)`.

## En cours : prochaines étapes demandées par Momo

1. **Interface** : barre de vie, or, invite « E : parler à … », boîte de dialogue
   (signaux déjà prêts dans GameState : vie_change, or_change, invite_change, dialogue_affiche, dialogue_ferme).
2. **Mission d'entraînement** : PNJ instructeur (Barbarian sans chapeau) → détruire 4 tonneaux + 2 rochers,
   puis 3 bandits simples (Barbarian teinté, hache `1H_Axe`) qui poursuivent et attaquent ; récompense en pièces d'or.
3. **Mini-ville** à l'ouest de l'île avec des PNJ à qui parler (touche E) : vieux marin (Knight sans casque),
   marchande (Mage sans `Mage_Hat`), capitaine du port près du ponton. Maisons simples en CSG.
   Un PNJ = groupe « interactif », `distance_interaction`, `texte_invite()`, `interagir(joueur)`, `fin_dialogue()`.
4. **Premier bateau** au ponton, débloqué après la mission : E pour embarquer (`player.embarquer(pont)`),
   ZQSD pour naviguer, E près d'une côte pour débarquer (`player.debarquer(position)`).
5. Agrandir l'île (rayon ~60) pour tout faire tenir. Plan prévu : colline au nord-est, village à l'ouest,
   terrain d'entraînement au sud-est, ponton au sud.

## Conventions

- Pas de `class_name` : utiliser `preload()` (évite les erreurs au premier lancement sans cache).
- Typer les variables quand l'inférence échoue (`var boite: AABB = …`).
- Modèles 3D : uniquement CC0 (KayKit, Kenney, Quaternius) dans `assets/`, avec leur licence.

## Tester sans écran

```bash
godot --headless --path . --import            # importer les assets
godot --headless --path . --quit-after 200    # lancer la scène principale et voir les erreurs
godot --headless --path . -s res://_test.gd   # script de test (extends SceneTree), à supprimer après
```
