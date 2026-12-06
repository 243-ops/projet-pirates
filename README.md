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
- La première barque : on monte à bord au ponton et on navigue autour de l'île

## Jouer

1. Installe [Godot 4.6 ou plus récent](https://godotengine.org/download) (gratuit).
2. Clone ce dépôt, puis dans Godot : **Importer** › `project.godot`.
3. Appuie sur **F5**.

| Touche | Action |
|---|---|
| Z Q S D / flèches | Se déplacer (W A S D en QWERTY) |
| Maj | Courir |
| Espace | Sauter |
| Souris | Caméra |
| E | Parler, monter dans la barque, débarquer |
| Clic gauche | Utiliser le pouvoir |
| 1 / 2 / 3 / 4 | Changer la forme, la taille, la vitesse, le rebond |
| C | Changer de tenue |
| Échap | Libérer la souris |

## Feuille de route

1. **Prototype** (presque fini) : île, fruit, pouvoir, mission d'entraînement contre des bandits, petite ville avec des habitants
2. **La mer** : premier bateau et navigation (faits), premier combat naval, autres îles
3. **Montrer le jeu** : démo jouable, page Steam
4. **Agrandir** : équipage, gros bateaux, nouvelles îles, coopération en ligne

## Contribuer

Toute aide est bienvenue : code (GDScript), modèles 3D, sons, musique, idées de pouvoirs, tests.
Lis [CONTRIBUTING.md](CONTRIBUTING.md) et choisis une tâche dans [TACHES.md](TACHES.md) (idéal pour débuter).

## Licence

- Code : **GNU GPL v3**, voir [LICENSE](LICENSE). Tu peux réutiliser et modifier le code, à condition de publier tes modifications sous la même licence.
- Personnages 3D : [KayKit Adventurers](https://kaylousberg.itch.io/kaykit-adventurers) de Kay Lousberg, licence CC0 (voir `assets/personnages/LICENCE_KayKit.txt`).

---

## English

An open-world 3D pirate game made with **Godot 4**. Start on a small island, find a mysterious fruit that grants a power, then recruit a crew, buy bigger and bigger ships and set sail to explore.

What makes it different: **powers have no skill tree**. Players understand and change the power's *rules* (shape, size, speed, bounce… more to come) to invent their own techniques.

The project is an early **prototype** and is looking for contributors! The game and its code are written in French; contributions in English are welcome.

**Play:** install [Godot 4.6+](https://godotengine.org/download), import `project.godot`, press F5. Move with WASD, mouse for camera, E to talk / board the boat, left click to use the power, keys 1–4 to change its rules.

**Contribute:** see [CONTRIBUTING.md](CONTRIBUTING.md) and pick a task in [TACHES.md](TACHES.md).

**License:** code under **GNU GPL v3**; 3D characters by KayKit (CC0).
