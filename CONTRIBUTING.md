# Contribuer à Projet Pirates

Merci de vouloir aider ! *(English: see the end of this file.)*

## Comment aider

- **Code** (GDScript) : nouvelles règles de pouvoir, ennemis, PNJ, bateaux, interface.
- **Graphismes** : modèles 3D low-poly, décors, bateaux, effets visuels.
- **Son** : bruitages, musique de mer et de village.
- **Idées et tests** : propose des pouvoirs, signale les bugs dans les *Issues*.

## Étapes

1. Choisis une *Issue* (les **good first issue** sont faites pour commencer) et dis en commentaire que tu t'en occupes.
2. Fais un *fork* du dépôt et crée une branche : `git checkout -b ma-fonctionnalite`.
3. Teste dans Godot 4.6 ou plus récent : le jeu doit se lancer sans erreur.
4. Ouvre une *Pull Request* qui explique ce que tu as changé, avec une capture si c'est visible à l'écran.

## Règles du projet

- **Univers 100 % original** : aucun nom, personnage, lieu ou visuel tiré d'un manga, d'un film ou d'un autre jeu.
- **Code et textes du jeu en français** : noms de variables, de fonctions, de nœuds et commentaires.
- **Pas de `class_name`** : utilise `preload()` pour charger les scripts.
- **Ressources libres uniquement** : modèles, sons et images sous licence CC0 (ou créés par toi), avec leur fichier de licence dans `assets/`.
- En contribuant, tu acceptes que ton code soit publié sous la licence **GNU GPL v3** du projet.

## Organisation du code

```
scenes/main.tscn            scène de départ
scenes/player/              le pirate
scenes/world/               île, océan, palmiers
scenes/items/               fruit, tonneaux, rochers
scripts/game_state.gd       état global (autoload) : fruit, or, messages, dialogues, touches
scripts/personnage_modele.gd  affiche et anime un personnage KayKit
scripts/powers/             le pouvoir et ses règles
```

---

## English

Thanks for helping! Pick an issue (start with **good first issue**), fork, create a branch, test in Godot 4.6+, and open a pull request.
Rules: 100% original universe (nothing from existing manga, films or games), game code and texts in French, no `class_name` (use `preload()`), CC0 or self-made assets only. Contributions are published under the project's **GNU GPL v3** license.
