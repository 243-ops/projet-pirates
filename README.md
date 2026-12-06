# Projet Pirates – prototype

Le squelette du prototype : une île, l'océan, un pirate jouable, la première quête (trouver le fruit) et un pouvoir dont on modifie les règles.

## Ouvrir le projet

1. Télécharge **Godot 4.6** ou plus récent (version standard, gratuite) : https://godotengine.org/download
2. Dézippe ce dossier.
3. Dans Godot : **Importer**, choisis le fichier `project.godot`, puis **Importer et éditer**.
4. Appuie sur **F5** pour lancer le jeu.

## Commandes

| Touche | Action |
|---|---|
| Z Q S D (ou les flèches) | Se déplacer |
| Maj | Courir |
| Espace | Sauter |
| Souris | Tourner la caméra |
| Clic gauche | Utiliser le pouvoir (après avoir mangé le fruit) |
| 1 / 2 / 3 / 4 | Changer la forme, la taille, la vitesse, le rebond du pouvoir |
| C | Changer de tenue |
| Échap | Libérer la souris |

Les touches suivent leur position sur le clavier, donc ZQSD en AZERTY et WASD en QWERTY.

## Organisation

```
project.godot              réglages du projet
scenes/main.tscn           la scène de départ (île, océan, joueur, interface)
scenes/main.gd             relie la quête et les messages à l'écran
scenes/player/             le pirate : déplacement, caméra, tenue, pouvoir
scenes/world/              l'île, les palmiers, le ponton, l'océan (shader de vagues)
scenes/items/              le fruit mystérieux de la première quête
scripts/game_state.gd      état global du jeu et création des touches
scripts/powers/pouvoir.gd  les « règles » d'un pouvoir (forme, taille, vitesse, rebond)
scripts/powers/projectile.gd  ce que lance le pouvoir, construit à partir de ses règles
```

## Le système de pouvoir

Au lieu d'un arbre de compétences, un pouvoir est fait de règles que le joueur change lui-même.
Pour en ajouter une (par exemple « explose à l'impact ») :

1. ajoute une variable dans `scripts/powers/pouvoir.gd` ;
2. ajoute une touche dans `scripts/game_state.gd` ;
3. code son effet dans `scripts/powers/projectile.gd`.

## Remplacer les formes simples par de vrais modèles

Les formes actuelles (capsule, cylindres) sont provisoires. Pour les remplacer :

- modèles gratuits CC0 : Kenney (kenney.nl), Quaternius (quaternius.com), KayKit ;
- ou tes propres modèles faits dans Blender, exportés au format **glTF (.glb)** ;
- glisse le fichier .glb dans le dossier du projet, puis remplace le nœud `Corps` du joueur ou les palmiers.

## Prochaines étapes

1. Un vrai modèle de pirate et ses animations.
2. Un écran de création du personnage (tenue, couleurs, chapeau).
3. Un petit bateau au ponton, et la navigation.
4. Des cibles ou des ennemis pour tester le pouvoir.
5. Des règles de pouvoir à découvrir en explorant plutôt que toutes disponibles dès le début.
