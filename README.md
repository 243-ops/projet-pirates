# Projet Pirates

*Français · [English below](#english)*

![Capture du prototype](docs/capture.png)

Un jeu de pirates en monde ouvert, en 3D, fait avec **Godot 4**. On commence sur une petite île, on trouve un fruit mystérieux qui donne un pouvoir, puis on recrute un équipage, on achète des bateaux de plus en plus gros et on part explorer les mers.

L'idée qui le rend différent : **le pouvoir n'a pas d'arbre de compétences**. Le joueur comprend et modifie ses *règles* (forme, taille, vitesse, rebond… et bien d'autres à venir) pour inventer ses propres techniques.

Le projet est au stade de **prototype** et cherche des contributeurs !

## Ce qui marche déjà

- Une île avec plage, colline, palmiers, ponton, petit village et océan à vagues
- Un pirate animé (déplacement, course, saut, caméra à la souris), avec sa vie et des tenues
- Une interface : vie, pièces d'or, quête, dialogues avec les habitants
- La première quête : trouver le fruit et obtenir son pouvoir
- Le pouvoir et ses règles modifiables en direct
- La mission d'entraînement de Maître Gaspard : briser des tonneaux et des rochers, puis repousser des bandits
- Un village avec des habitants à qui parler, et une marchande qui vend de la soupe qui soigne
- La première barque : on monte à bord au ponton et on navigue d'île en île
- Une deuxième île, le Récif des Mouettes, avec un camp de bandits et leur trésor
- Des combats navals au canon contre le navire des bandits
- Une règle de pouvoir « explosion », avec des effets visuels
- Un sloop à acheter au capitaine, et un équipage à recruter (canonnière, vigie, charpentier) qui aide en mer
- Des navires pillards qui rôdent au large, et des bandits qui lâchent des pièces d'or
- Une boussole qui montre les îles et l'objectif de la quête, et des choix dans les dialogues
- Un viseur pour lancer son pouvoir précisément
- Une rue commerçante avec des boutiques où l'on entre (taverne, forge, herboristerie) et des habitants qui se promènent
- Des missions annexes pour gagner de l'or : cueillir des herbes sur le Récif, retrouver une cargaison, chasser les pillards
- Cent fruits différents, dont un tiré au hasard au départ : chacun a ses effets (brûler, geler, empoisonner, aveugler, attirer…) et sa défense (bouclier, esquive, voile, aura…)
- Des combinaisons : enchaînements de techniques, contre-attaques après une défense, arme à la main (F)
- Un pirate qui commence en haillons : plus de 100 tenues à acheter ou à coudre avec des matériaux récoltés sur les îles
- Six compétences qui progressent (combat, couture, récolte, navigation, commerce, défense) et un panneau Personnage (C)
- Des techniques à enregistrer (R, puis Tab pour changer) : une petite lance rapide perce les armures
- Des niveaux d'expérience qui débloquent rebond, explosion, éventail et maîtrise
- La forge (armes), la couturière et le chantier naval (coque, canons, voiles)
- Quatre bateaux (barque, sloop, brick, frégate) et neuf recrues, dont deux porteurs de fruit
- Un îlot où attend un naufragé, et le palais de la reine qui vend d'autres fruits
- Un ciel réaliste, des textures de sable, d'herbe, de bois et de roche, un vrai navire pour la Murène Noire
- Un menu pause, la sauvegarde automatique de la partie
- Des sons et une musique (créés pour le jeu, par synthèse)

## Jouer

1. Installe [Godot 4.7 ou plus récent](https://godotengine.org/download) (gratuit).
2. Clone ce dépôt, puis dans Godot : **Importer** › `project.godot`.
3. Appuie sur **F5**.

| Touche | Action |
|---|---|
| Z Q S D / flèches | Se déplacer (W A S D en QWERTY) |
| Maj | Courir |
| Espace | Sauter |
| Souris | Caméra |
| E | Parler, monter dans la barque, débarquer, ouvrir un coffre |
| Clic gauche | Utiliser le pouvoir (en barque : tirer au canon) |
| 1 / 2 / 3 / 4 / 5 | Changer la forme, la taille, la vitesse, le rebond, l'explosion |
| 1 / 2 (en dialogue) | Choisir une réponse |
| C | Changer de tenue |
| Échap ou P | Pause |

## Feuille de route

1. **Prototype** (fait) : île, fruit, pouvoir, mission d'entraînement contre des bandits, petite ville avec des habitants
2. **La mer** (en cours) : barque, sloop, navigation, combat naval, équipage et deuxième île (faits) ; autres îles, autres fruits
3. **Montrer le jeu** : démo jouable, page Steam
4. **Agrandir** : équipage, gros bateaux, nouvelles îles, coopération en ligne

## Contribuer

Toute aide est bienvenue : code (GDScript), modèles 3D, sons, musique, idées de pouvoirs, tests.
Lis [CONTRIBUTING.md](CONTRIBUTING.md) et choisis une tâche dans [TACHES.md](TACHES.md) (idéal pour débuter).

## Licence

- Code : **GNU GPL v3**, voir [LICENSE](LICENSE). Tu peux réutiliser et modifier le code, à condition de publier tes modifications sous la même licence.
- Personnages 3D : [KayKit Adventurers](https://kaylousberg.itch.io/kaykit-adventurers) de Kay Lousberg, licence CC0 (voir `assets/personnages/LICENCE_KayKit.txt`).
- Ciel, textures et modèles (navire, rochers, tonneaux, canon) : [Poly Haven](https://polyhaven.com), licence CC0 (voir `assets/polyhaven/LICENCE.txt`), allégés avec [Blender](https://www.blender.org).
- Sons et musique : créés pour le projet par synthèse (`outils/generer_sons.py`), licence CC0 (voir `assets/sons/LICENCE.txt`).

---

## English

An open-world 3D pirate game made with **Godot 4**. Start on a small island, find a mysterious fruit that grants a power, then recruit a crew, buy bigger and bigger ships and set sail to explore.

What makes it different: **powers have no skill tree**. Players understand and change the power's *rules* (shape, size, speed, bounce… more to come) to invent their own techniques.

The project is an early **prototype** and is looking for contributors! The game and its code are written in French; contributions in English are welcome.

**Play:** install [Godot 4.7+](https://godotengine.org/download), import `project.godot`, press F5. Move with WASD, mouse for camera, E to talk / board the boat, left click to use the power (or fire the cannon at sea), keys 1–5 to change its rules, Esc to pause, keys 1–2 to answer in dialogues. The game saves automatically. At sea: sink pirate ships for gold, buy a sloop and recruit a crew.

**Contribute:** see [CONTRIBUTING.md](CONTRIBUTING.md) and pick a task in [TACHES.md](TACHES.md).

**License:** code under **GNU GPL v3**; 3D characters by KayKit (CC0); sounds and music made for the project (CC0).
