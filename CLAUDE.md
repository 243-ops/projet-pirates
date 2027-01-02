# Projet Pirates – notes pour Claude Code

Jeu de pirates en monde ouvert, en 3D, avec **Godot 4.7.2** (la version de Momo : tester avec celle-ci).
Univers **inventé** : Momo veut l'ampleur, la variété d'îles et les mystères des grandes sagas de pirates (inspiration permise), mais rien n'est repris
tel quel : noms, personnages, lieux, monnaie, textes et style restent les nôtres.
Licence du code : GNU GPL v3. Dépôt public : https://github.com/243-ops/projet-pirates
Tout le code, les commentaires, les noms de nœuds et les textes du jeu sont **en français**.

## Vision

- Personnage personnalisable, première quête : trouver un fruit qui donne un pouvoir.
- Pouvoir façon Aveltuner : pas d'arbre de compétences, le joueur modifie les **règles** du pouvoir
  (forme, taille, vitesse, rebond… à étendre) dans `scripts/powers/pouvoir.gd`.
- Ensuite : équipage, bateaux de plus en plus gros, combats navals, exploration d'îles.
- Identité visuelle voulue : **réaliste stylisé**. Le pirate commence presque sans rien (chemise déchirée)
  et sa tenue évolue beaucoup (achats, couture avec des matériaux trouvés en explorant).
- Beaucoup de fruits (100), de tenues, de compétences et de combinaisons d'attaque/défense.
- Plus tard (à valider) : multijoueur (Nakama ou réseau intégré de Godot), matériaux Material Maker.

## État actuel (ce qui marche)

- Île (plage, colline praticable, palmiers, ponton), océan à vagues (shader).
- Joueur : personnage réaliste (`assets/corps/<sexe>/<Tenue>.glb`, voir « Personnages réalistes ») : `personnage_modele.gd` traduit
  les animations KayKit (`ALIAS`), `porter(partie, scene)` change Body/Legs/Feet/Head, `tenir()` met une arme en main ;
  `scripts/habillage.gd` rend visible chaque objet équipé (parties Quaternius par niveau pour torse/jambes/pieds,
  chapeaux, gants, capes, bijoux, bâton/gourdin faits en code, armes du pack pirate ; couleurs par niveau sauf objet teint). Chapeau de pirate, ZQSD/caméra souris, course, saut,
  vie (100), quête du fruit, pouvoir (clic gauche) et règles (1 à 9).
- `scripts/personnage_modele.gd` : composant réutilisable pour afficher un modèle KayKit,
  jouer ses animations, cacher ses accessoires, le teindre, lui ajouter un chapeau.
- `scripts/game_state.gd` (autoload) : fruit, or, messages, quête, dialogues, touches (créées en code).
- `scenes/items/cible.gd` + `tonneau.tscn` + `rocher.tscn` : cibles destructibles.
- Le projectile inflige des dégâts à tout nœud qui a `subir_degats(degats, origine)`.
- `scenes/ui/hud.tscn` : interface (vie, or, quête, messages, invite « E : … », boîte de dialogue),
  branchée uniquement sur les signaux de GameState.
- `scenes/pnj/pnj.tscn` : habitant générique (groupe « interactif »), modèle/parties cachées/teinte
  réglables dans l'inspecteur ; `tenue` Quaternius « hommes/Beach,Adventurer » (base, jambes, pieds, tête) ;
  les anciens modèles KayKit sont convertis tout seuls (`personnage_modele.gd` `KAYKIT_VERS_TENUES`, `ARMES_KAYKIT`) ; signaux `va_parler` (remplir `lignes` juste avant) et `dialogue_termine`.
- `scenes/ennemis/bandit.tscn` : bandit Quaternius (tenue tirée au hasard) à la hache, repère et poursuit le joueur, barre de vie.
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

- `scripts/effets.gd` (éclats, explosion, gerbe d'eau) ; le projectile a une traînée de particules.
- `scenes/ui/menu_pause.tscn` : Échap ou P (action « pause »), le jeu est en pause (`get_tree().paused`).
- Sauvegarde (`GameState.sauvegarder()` / `charger()`, fichier `user://sauvegarde.json`), rechargée au
  lancement par `main.gd`. Un nœud du groupe « sauvegarde » fournit `donnees_sauvegarde()` et
  `charger_sauvegarde(d)` ; pour un oui/non, `GameState.drapeaux["…"]`. Signal `partie_chargee` après chargement.
  Sauvegarde auto aux étapes importantes (mission finie, navire coulé, coffre…).
- Sons : `outils/generer_sons.py` les synthétise (numpy + ffmpeg) dans `assets/sons/*.ogg` (CC0).
  Autoload `Sons` : `Sons.jouer("nom", position_ou_rien)`. `scenes/world/ambiance.gd` : musique, vagues,
  vent, mouettes (musique coupable dans le menu pause).
- Îles = `scripts/ile.gd` (groupe « ile », `rayon`, ponton éventuel) ; `scripts/navigation.gd` : les bateaux
  évitent les îles et trouvent où débarquer. Île du Départ au centre (rayon 60).
- `scenes/world/ile_recif.tscn` : le Récif des Mouettes en (170, 0, -230), rayon 35, grande aiguille de
  pierre, camp de 4 bandits (dont un chef) qui garde un coffre (`scenes/items/coffre.tscn`, 250 or).
- Combat naval : groupe « navire » (`rayon_coque`, `subir_degats`, `velocite()`), `scripts/boulet.gd`
  (trajectoire balistique). La barque a une coque (100), tire au clic gauche avec aide à la visée, coule
  → retour à la plage, barque réparée au port. `scenes/bateaux/navire_bandit.tscn` : La Murène Noire
  patrouille autour du Récif, chasse la barque, tire en anticipant ; 150 or, ne revient pas une fois coulée.
- Le signal `GameState.joueur_reapparu` ramène la barque au port si on l'a laissée au loin.
- Bateau du joueur (`barque.gd`, groupe « barque_joueur ») : `niveau` 1 = barque, 2 = sloop (table `NIVEAUX` :
  coque, vitesse, canons, recharge…), modèles dans `scenes/bateaux/modeles/` (nœuds `Pont` et `Place1..3`).
  `ameliorer(n)` (le capitaine vend le sloop 400 or), `places_libres()`, niveau sauvegardé.
- Équipage : `scripts/equipage.gd` (données), `GameState.equipage` / `recruter(id)` / signal `equipage_change`.
  `scenes/pnj/recrue.gd` (PNJ à engager : `id_membre`, `prix`, `condition`) : Lina la canonnière et Ondine la vigie
  au village, Pépin le charpentier prisonnier sur le Récif. Les marins apparaissent à bord. Bonus : canonnière =
  recharge ×0,6, vigie = navires ennemis sur la boussole, charpentier = répare la coque en mer.
- Dialogues à choix : `choix` du PNJ (ou 4e argument de `demarrer_dialogue`), touches 1/2/3, puis lire
  `GameState.dernier_choix` dans `dialogue_termine` (-1 = parti avec E).
- Boussole (`scenes/ui/boussole.gd`, nord = -Z) : îles, objectif (`GameState.definir_quete(texte, position)` ou
  `definir_objectif`), navires ennemis si vigie.
- `scripts/piece_or.gd` : `PieceOr.semer(parent, position, total)` (les bandits lâchent `butin`).
- Viseur (`scenes/ui/viseur.gd`) : le pouvoir part vers `player.viser()` (rayon depuis le centre de l'écran) ;
  caméra décalée par `h_offset`/`v_offset`, bras raccourci sous un toit (`_ajuster_camera`).
- Rue commerçante `scenes/world/quartier.tscn` (origine (-20, 1, 30)) : boutiques où l'on entre
  (`scenes/world/boutique.gd`, `@tool`, porte côté +Z, enseigne, lumière) : Taverne du Hareng Joyeux,
  Forge de Brutus (armes), Herboristerie, étal d'Ophélie la couturière ; maisons, lampadaires, promeneurs (`scenes/pnj/promeneur.gd`, `points`).
- Missions annexes : `scenes/pnj/donneur_mission.gd` (id, compteur, nombre, récompense, lignes) +
  `GameState.missions` / `compteurs` / `ajouter_compteur()` / signal `missions_change` (liste en haut à droite
  du HUD). Objets à ramasser : `scenes/items/objet_mission.gd` (même compteur, posé au sol tout seul).
  Mélisse : 5 herbes de lune sur le Récif (150 or) ; Gros-Louis : couler 3 pillards (200 or) ;
  Anselme (près du ponton) : 3 caisses sur les plages de l'île du Départ (60 or).
- `scenes/bateaux/flotte_bandits.gd` : pillards sans drapeau (`drapeau_coule = ""`) qui réapparaissent (90 s), 60 or.

- Fruits : `scripts/fruits.gd`, 100 fruits générés (20 familles × 5) : effets des coups (`EFFETS`, appliqués dans
  `bandit.gd` `subir_attaque`), défense au clic droit (`DEFENSES` : bouclier, soin, renvoi, esquive, voile, aura), puissance.
  Fruit de départ au hasard (`obtenir_fruit("")`) ; la reine en propose 3 au hasard + un fruit mystère.
  Techniques : R enregistre les règles (max 4), Tab change ; lance petite (≤0,5) et rapide (≥30) = perforante.
  Ennemis : `subir_attaque({degats, origine: Vector3, perforant, element})`, `armure` du bandit.
- Joueur : garde (énergie de défense, barre bleue du HUD), arme sur F (`attaquer_arme`), enchaînements (changer
  de technique entre deux tirs : +15 % par cran) et contre-attaque (×1,5 juste après une défense).
- Tenues : `scripts/objets.gd` (12 matériaux, 103 objets : 8 emplacements × 6 niveaux + teintures). `GameState.inventaire`,
  `possedes`, `equipes`, `stat(nom)`, `protection()`, `obtenir_objet/equiper`. Tenue de départ `Objets.DEPART`.
  Matériaux : `scripts/recolte.gd` (nœud « Recolte » des îles) sème `scenes/items/ressource.gd` ; cuir sur les bandits.
  Boutiques : `scenes/pnj/marchand.gd` (`boutique` forge/tailleur, `materiaux_vendus`) : Brutus, Ophélie la couturière.
- Compétences : `GameState.COMPETENCES` (combat, couture, récolte, navigation, commerce, défense), `gagner_competence`,
  `niveau_competence` (30 XP par niveau, max 10), `prix()` (commerce), `bonus_combat()`.
- Panneau Personnage (touche C ou menu pause) : `scenes/ui/panneau_personnage.gd`, onglets Tenue, Sac, Couture,
  Compétences, Pouvoir (techniques à choisir ou oublier).
- Expérience : `GameState.gagner_xp()`, `niveau`, `DEBLOCAGES` (2 rebond, 3 explosion, 4 éventail touche 6, 5 maîtrise).
- `scripts/equipement.gd` : pièces de bateau
  (`piece_<niveau>_<id>`, chantier naval `chantier.gd` au port ; niveau ≥ 2 = charpentier de niveau suffisant).
- Bateaux niveaux 1 à 4 (barque, sloop, brick, frégate : `navire_modele.gd` procédural), vendus par le capitaine.
- Équipage : 9 membres avec niveaux (`xp_equipage`), `Equipage.total(competence)` ; recrues à la taverne,
  Kaël près de la fontaine, Yvon sur l'Îlot du Naufragé (`ilot.tscn`, (-240, 0, 170)). Conditions :
  `GameState.condition_remplie("drapeau,mission:id")`. Porteurs de fruit = tirs automatiques en mer.
- Archipel : `scripts/iles.gd` (`MERS`, `ILES` : nom, position, rayon, niveau, mer, thème, description, dangers,
  matériaux, bandits). Les îles à thème sont construites en code par `scripts/ile_thematique.gd` (créées par `main.gd`) :
  Mycélia (champignons), Escale des Mille Quais (pilotis, PNJ), Marais des Lanternes, Braisebec (volcan),
  Dent-de-Givre (glacier), Cimetière des Coques (épaves, coffre 600 or). Bandits plus forts selon le niveau.
  Sol sculpté : `scripts/relief.gd` (nœud « Plage », table `RELIEFS` : dômes, plateaux, pics, bassins, volcan ; `altitude(x, z)`, `accessible()`,
  `plats` = lieux et arène laissés plats) + `terrain.gdshader`. Escale a un plancher troué (canal, port : `_sur_le_quai`). Eau dormante à y = 0,72.
  Pièces en code : `champignon.gd`, `carcasse.gd` (épaves, mâts), `pierres.gd` (cristaux, orgues), `ouvrages.gd` (phare, ponts, fanions, lampions).
  Couleurs du décor par île : `_retoucher()` (`roche_teinte`, `feuilles_teinte`, `neige`). La lave brûle (`_brulures`).
  `modele_importe.gd` : `patine`, `gris`, `algues` vieillissent les modèles Kenney. `batisseur.gd` fond chaque maison en un seul maillage.
- Carte du monde (touche M) : `scenes/ui/carte.gd` (pause, survol = fiche, clic = objectif) ; elle note les îles
  visitées (`drapeaux["visite_<id>"]`, message + XP).
- Palais royal (`palais.tscn`, (-28, 1, -38)) : la reine Ysaline (`reine.gd`) vend un autre fruit 1500 or.

- Visuels : textures PBR de Poly Haven (`assets/polyhaven/`, `outils/telecharger_polyhaven.py`),
  matériaux partagés triplanaires `assets/materiaux/{sable,herbe,bois,roche}.tres`. Modèles importés via
  `scripts/modele_importe.gd` (`scene`, `longueur`, `fond`, `rotation_degres`, `collision`, `remplace` = nœuds CSG à cacher).
  Blender (portable, non versionné) allège un modèle : `blender -b -P outils/optimiser_modele.py -- entree.gltf sortie.glb 0.1 512`.
  Décor : `scripts/decor.gd` sème des modèles (palmiers, arbres, buissons, herbes, rochers) sur le sol `sols`
  d'une île, hors `zones_libres` (x, z, rayon), tirage fixe (`graine`) ; `palmier.tscn` = palmiers Quaternius
  (`modele_importe.gd` : `par_hauteur`, `variantes`). Packs : `assets/kenney/{pirate,nature,furniture}-kit`,
  `assets/quaternius/{pirate-kit,nature-megakit,hommes-modulaires,femmes-modulaires}` (Nature MegaKit incomplet : 36/115).
  Bâtiments : `scripts/batisseur.gd` habille `maison.gd` et `boutique.gd` (export `modulaire`) avec le Medieval
  Village MegaKit (murs 2 m, porte au milieu de +Z, toit `Roof_RoundTiles_LxP`, pignons) ; les CSG cachés gardent les collisions.
  Bateaux : tous dessinés en code par `scripts/navire.gd` (`Navire.construire(type)` : joueur, bandits, navires à quai d'Escale),
  shaders `scenes/bateaux/{bordage,voile}.gdshader`. Intérieurs : `scripts/interieur.gd` (`amenager`, table `STYLES`), choisi par
  l'export `ambiance` de `boutique.gd` (taverne, forge, herboristerie, barbier, palais) ; shaders `scenes/world/{etoffe,marbre}.gdshader`.
  Les deux héritent de `scripts/atelier.gd` (formes, matières, tout fondu par matière) ; les CSG cachés gardent les collisions. Éclairage : SSAO, glow, brume légère. Palais : `tours = true` (`Batisseur.tour`). Accessoires : nœud `Decor` de main.tscn.
  Plages = `scripts/plage.gd` (côte découpée : `criques`, `cotes_droites` près du port, pente sous l’eau); pavés `assets/materiaux/paves.tres` (rue, places).
  Kenney (403 aux robots) et Quaternius (Google Drive) : Momo envoie les packs en ZIP complets, Claude les décompresse dans `assets/kenney/<pack>/` ou `assets/quaternius/<pack>/`.

- Mer : `scripts/mer.gd` (`VAGUES`, `hauteur()`, `flotter()` pour les bateaux, `laisser_trace()` = sillage) et
  `scenes/world/ocean.gdshader` utilisent les mêmes formules : changer les deux ensemble. `scenes/world/ocean.gd` = nappe
  qui suit la caméra. Textures faites par `outils/generer_textures.py`.
- Ciel `scenes/world/ciel.gdshader` + `scripts/cycle_jour.gd` (nœud CycleJour) : heure (sauvegardée), soleil/lune, lampadaires,
  climat de chaque mer (`CLIMATS` : brume, cendre, neige, pluie). Une journée = 24 min.
- Sols `scenes/world/sol.gdshader` (sable.tres, sable_vert.tres, herbe.tres) et brins d'herbe `scripts/herbe.gd` (MultiMesh) :
  `verdure()` est la même formule dans les deux. Volcan : `volcan.gdshader`.
- Graphismes Légers/Moyens/Élevés : `scripts/qualite.gd` (écran titre et menu pause, `user://reglages.cfg`).
- Ressenti : `scripts/sensations.gd` (`secouer`, `arret`, `chiffre`, `zone` = avertissement rouge au sol) et `scripts/effets.gd`
  (`bouffee`, `explosion`, `canon`, `taillade`, `onde`…).
- Combat : F = 3 coups (`COUPS` dans player.gd, le 3e est circulaire), roulade au bon moment = esquive parfaite (ralenti +
  contre-attaque), T ou molette = suivre un ennemi. Bandits : `role` bretteur / brute / tireur, `apparence` (squelettes) ;
  frapper un bretteur interrompt son attaque, pas une brute (`stable`).
- Chemins des ennemis : `scripts/chemins.gd` (nœud « Chemins » créé par main.gd) calcule en arrière-plan un maillage de navigation par île
  quand le joueur approche ; `bandit.gd` `_cap(but)` suit la route (tout droit si l'île n'est pas prête), `_voit()` = pas d'attaque à travers un mur (sauf chefs).
- Chefs d'île : `scenes/ennemis/chef.gd` (`CHEFS`, 3 attaques, 2 phases, drapeau `chef_<id>`, signal `chef_change` pour la barre).
  Monstre marin `scenes/ennemis/pieuvre.gd` en (-255, 0, -45). Butin flottant et requins : `scripts/vie_marine.gd`.
- Interface : thème `scenes/ui/theme_pirate.tres` (polices OFL dans `assets/polices/`), barre d'actions `barre_actions.gd`,
  écran titre `ecran_titre.gd` (`GameState.titre_vu = true` pour le sauter dans un test), H ou F1 = commandes.

- Pouvoir (refonte) : `pouvoir.gd` `REGLES` = 9 règles (touches 1 à 9 ; forme, taille, vitesse, rebondit, explose, eventail,
  trajectoire, trace, declencheur affiché « Détente »), chaque valeur a une condition ("" / "niveau:n" / découverte).
  `DECOUVERTES` : 9 valeurs apprises sur les stèles (`drapeaux["regle_<id>"]`). `AFFINITES` (cachée, +25 % par famille de fruit).
  `lanceur.gd` `salve()` fait partir les tirs ; `projectile.gd`, `nappe.gd`, `piege_pouvoir.gd`. Déferlante (X), maîtrise et nom des
  techniques, réactions entre effets (`bandit.gd` `_reaction`, `choc`). Atelier dans l'onglet Pouvoir. Ajouter une règle =
  une entrée dans `REGLES` + l'action `regle_<id>` dans game_state.gd + une icône dans `barre_actions.gd`.
- Stèles : `scenes/world/epreuve.gd` (`EPREUVES` : temps et condition de chaque cristal), `cristal_epreuve.gd`.
- Lieux des îles : `scripts/lieux.gd` (`LIEUX`, `STELES`, `MISSIONS` : hameaux, camps, habitants, coffres, tout en données, posé au
  sol par rayon ; `zones()` = endroits gardés libres par le décor et les bandits). Crabes : `scripts/faune.gd`.
- Costumes des chefs : `scripts/costumes_chefs.gd` (tenues modulaires recolorées + accessoires en code) ; attaque propre à chacun
  dans `chef.gd` `_signature()`. `modele_importe.gd` : mettre `scene` AVANT `add_child` sinon pas de collision ; `patine`, `collision_exacte`.

- Roulade pour tous (Ctrl ou V, 20 de garde, intouchable 0,35 s) : `player.gd` `roulade()`.

- Matières : `scripts/matieres.gd` embellit les modèles importés (personnages : peau, tissu, métal ; végétation : `feuillage.gdshader`,
  vent ; rochers unis : vraie roche). Textures 3D : toujours importer avec `mipmaps/generate=true` (sinon ça grésille de loin).
- Palmiers dessinés en code (`scripts/palmier.gd`) ; `decor.gd` remplace tout modèle « PalmTree » par eux. `scripts/laisse_de_mer.gd` : coquillages,
  algues, bois flotté. `scripts/auvent.gd` : toile rayée. `scenes/missions/decor_arene.gd` : terrain d'entraînement.
- `scripts/mobilier.gd` (sur Quartier et Village) remplace les formes CSG d'après leur nom (Table, Tabouret, Tonneau, Bouteille, Pot,
  Lampadaire, Etagere, Puits, Fontaine…), collisions gardées. `scripts/tourneur.gd` : objets tournés à partir d'un profil.
  Tonneau de bois : `assets/fabrique/fut.scn` (fait par `outils/fabriquer_fut.gd`).
- Nage (`player.gd` `_nager`) : tout le monde nage, la barre de garde sert de souffle ; à zéro, retour à la plage. NE PAS remettre
  « les porteurs de fruit coulent » (idée d'un manga). Pas et empreintes : `_marcher`, `_sol_sous_les_pieds`.
- Réglages du joueur : `scripts/reglages.gd` (sensibilité, volumes, plein écran, secousses…) + `scenes/ui/panneau_reglages.gd`
  (écran titre et pause). Manette : `GameState._creer_manette()`.

- Création du pirate (nouvelle partie) : `scenes/ui/creation_personnage.gd` (Peuple / Visage / Allure, nom, hasard ; le vrai joueur pose
  sur la plage). `GameState.apparence` (dictionnaire sauvegardé), `nom_pirate()`, signal `apparence_change`, `creation_a_faire`.
  `scripts/apparence.gd` : `TETES`, `MARQUES`, `appliquer()` (joueur, après chaque tenue), `peupler(perso, peuple, graine)` (habitants,
  bandits), signes des peuples construits en code (`_traits_*`), pupilles. `scripts/peuples.gd` : 7 peuples originaux (Alizéens,
  Lanternois, Cendreux, Givrins, Mycéliens, Corallins, Aigrettes) avec avantage (`stats`), `HABITANTS` (nom → peuple), `BANDITS` (par thème).
  Silhouette féminine : `Habillage.PARTIES_FEMMES`.

- Animations : `scripts/animations_pirate.gd` = 27 mouvements écrits en code (poses en degrés, jambes posées au sol par calcul du genou),
  ajoutés à chaque modèle Quaternius modulaire : `modele.jouer("Nage_Crawl")`. En ajouter un = une entrée dans `_clips()` (+ `BOUCLES`).
  `scripts/vivant.gd` (`modele.vivant`, null pour KayKit et Pirate Kit) : respiration, penché en course, `regarder(noeud)`, gestes du haut du
  corps en marchant (`jouer_haut`, `tenir_haut`, `torsion`), cape (`cape.gdshader`). Ennemis : `Sabre_Arme`/`Hache_Arme` annoncent le coup.
- Armes : `scripts/armes.gd` `forger(nom)` (sabre, dague, rapière, épée, haches, pistolet faits en code, remplacent les modèles du même nom du
  Pirate Kit). En main : `personnage_modele.gd` `tenir()` / `tenir_objet(objet, longueur, reglage)` ; un objet fait en code a son manche selon +Y et l'origine à la poignée. `vivant.serrer_le_poing()` ferme les doigts.
  Pantalon trop court : `_completer_jambes()` ajoute la peau des mollets (`Nu_Legs`). Bâton et gourdin : `habillage.gd` `_baton`, `_gourdin`.
- Sexe : boutons Homme / Femme en haut de la création (`Apparence.SEXES`), coupes propres à chacun (`TETES`, `ajout` = coiffure en code
  dans `_coiffure`). Ajouter une coupe : toujours à la fin de la liste (les sauvegardes gardent le numéro).
- Port du Départ : `scripts/port_depart.gd` (nœud « Port » d'ile.tscn) dessine quai de pierre (x ±13, z 50 à 61, dessus à y = 1,02), ponton
  (collision « Ponton » d'ile.tscn, z 61 à 71), grue, filets, chantier de Calfat ; `MARCHANDISES` et `LANTERNES` = tables à compléter. Pierre mouillée :
  `scenes/world/quai.gdshader`. Objets scannés : `assets/polyhaven/objets/`, par `Nature.variantes(nom)`. Garder libre le couloir x ±2 vers le ponton.
- Barbier « Au Fil du Rasoir » (quartier, à la place de MaisonJaune) : `scenes/pnj/barbier.gd` → `main.gd` `ouvrir_barbier()` → écran de
  création en mode fauteuil (tête, signe, cheveux et `Apparence.TEINTURES`, 40 or). Décor `scenes/world/decor_barbier.gd`.

- Royaumes (grandes îles) : le premier est Orvelane, `ILES["orvelane"]` en (1150, 0, 60), rayon 440. `scripts/royaume.gd` construit le pays petit à
  petit quand on approche et range les camps de loin ; `scripts/orvelane.gd` = toutes les données (relief, routes, `LIEUX`, `MISSIONS`, repos du nord).
  Un nouveau royaume = un nouveau fichier de données. Sol : `scripts/terrain_royaume.gd` avec Terrain3D 1.1.0 (`addons/terrain_3d`, MIT) appelé par
  `ClassDB.instantiate`, sinon sol de secours en maillage (Terrain3D plante sur les cartes graphiques logicielles).
  `foret_royaume.gd` (arbres proches en modèles, lointains en photos `arbre_loin.gdshader`), `lieux_royaume.gd` (un lieu : bâtiments, habitants, ennemis),
  `batisses_royaume.gd` (château, moulins, abbaye, fanal…, sur `atelier.gd`), `fanal_royaume.gd`. K.O. dans un royaume = réveil au lieu habité le plus proche.
  4 missions : grain volé, miel doré, fanal rallumé, puis le Baron-Ronce (chef « orvelane »). `chemins.gd` cuit un maillage par camp (`zones_chemins`).
- Maisons (`batisseur.gd`) : matières identiques réunies (8 surfaces au lieu de 32), fenêtres éclairées la nuit (`eclairer_vitres`).

- Manette : `scripts/manette.gd` (nœud de GameState) repère l'appareil utilisé, nomme les boutons (Xbox / PlayStation / Nintendo). Tout texte
  qui cite une touche s'écrit avec `Manette.ecrire(label, "E : parler")` (table `TRADUCTIONS`). LB maintenu = les 9 règles (`REGLES`).
  Boutons choisis par Momo : Croix saute, Carré frappe, Rond roule, Triangle (et R2) pouvoir, R1 parler, L2 défense, flèche gauche déferlante.
  Sa manette est une @Play filaire (copie PS4) : manette inconnue de Godot = plan `PLAN_PS4` posé tout seul, puis assistant `scenes/ui/essai_manette.gd`
  (écran titre « Ma manette », réglages) qui demande chaque bouton et garde le plan dans `user://manettes.cfg`. Options = jouer / prendre la mer.
  Une action lancée par une gâchette dans `_unhandled_input` : ignorer `Manette.est_une_repetition(event)`.
- Personnages lisses : `scripts/import_lisse.gd` (script d'import des tenues modulaires : soudure, subdivision, plis en UV2, LOD). Le modifier
  ne relance pas l'import : effacer les `.md5` de ces modèles dans `.godot/imported`. Tissus : `assets/textures/tissus/` (`outils/generer_tissus.py`)
  posés par `matieres.gd`. Visage : `apparence.gd` `_regard()` (yeux, lèvres). Toile à deux faces : endroit vers l'extérieur, sinon l'ombre fait du grain.

- Mini-carte `scenes/ui/mini_carte.gd` (N ou L1+L3 = zoom ; fond photographié d'en haut, royaume peint par `vue_du_ciel.gd`). `scripts/reperes.gd` : où aller
  pour chaque mission annexe (boussole et mini-carte). `scripts/rodeurs.gd` : bandes d'ennemis qui reviennent.
- Voyages : `scripts/voyage.gd` + `scenes/world/drapeau_voyage.gd` (drapeau hissé en débarquant ; depuis un drapeau ou la carte).
- Canons : `scenes/ui/viseur_bateau.gd` ; un artilleur à bord vise et tire seul, G / R3 = reprendre la main (`drapeaux["canons_a_la_main"]`).
- Fluidité : `scripts/prechauffe.gd` (voile « On hisse les voiles… » : prépare matières et effets), `scripts/fluidite.gd` (retire un effet si ça rame).
- Marchands : `main.gd` `ouvrir_comptoir(vendeur)` → `scenes/ui/panneau_boutique.gd`. Le vendeur fournit `nom`, `phrase()`, `rayons()` → `[{nom, articles}]`,
  `acheter/utiliser(article)` → message, `apercu(article)` → `{tenue}` ou `{objet}` ; article = `{id, nom, detail, prix, etat ("", a_toi, porte, ferme), action}`.
  Armures : `scripts/armures.gd` (4 séries taillées dans la forme du corps), chez tous les forgerons. Bijoutières Perle Copeau et Nacre.
- Maisons à vendre : `scripts/logements.gd` (bleue, verte, Port-Orvel), `scenes/world/logis.gd`, lit `lit.gd` (soin, 7 h, vie en plus jusqu'au K.O.) ;
  agent Sidonie Clédor, meubles `scripts/meubles.gd` chez Balthazar Copeau. Drapeaux `logis_<id>`, `meuble_<id>`, `place_<emplacement>`.
- Rendu : tonemap AgX (main.tscn), étalonnage selon l'heure (`cycle_jour.gd`). Maisons du kit : `scenes/world/batisse.gdshader` remplace les textures
  dessinées par des matières scannées Poly Haven (`batisseur.gd` `VRAIES` : enduit, pierre, tuiles, bois ; usure et humidité). Bois du Pirate Kit : `matieres.gd` `planches()`.

- Personnages réalistes : tout ce qui se voit est fabriqué par `outils/personnages/` (Blender 5.2, dossier de travail dans `$TRAVAIL`) :
  `1_corps.py` (corps de Blender Studio, CC0, posé sur le squelette Quaternius), `2_peau.py` (textures), `3_coiffures.py` (cheveux mèche
  par mèche), `4_tenues.py` + `couture.py` (habits), `5_exporter.py -- <hommes|femmes> [noms]` → `assets/corps/<sexe>/<Tenue>.glb`
  (nœuds `<Tenue>_Body/_Legs/_Feet/_Head`) et `Accessoires.glb` (`Chapeau_1..6`, `Gants_1..5`, `Echarpe` : `Habillage.accessoire()`).
  `6_animations.gd` → `animations_<sexe>.res`. La matière d'un tissu vient du préfixe du nom (`Lin_`, `Laine_`, `Cuir_`, `Velours_`…, `matieres.gd`).
  Les maillages sont dessinés bras écartés : pour coudre au millimètre, `Habillage._poser(…, true)` + `liaison()` + `_dessus()` (rayon sur le corps).
  Rayons : toujours `Habillage.toucher()` (les triangles sont trop petits pour `TriangleMesh.intersect_ray` en mètres).
- Bandits et habitants sans tenue précise : tête tirée au sort (`personnage_modele.gd` `VISAGES`), chemise des bandits `bandit.gd` `CHEMISES`.
- Pièces de costume en code : `scripts/parures.gd` (tiges, pointes, fourrure, cristaux, épaulières, rubans, rose, profils tournés), utilisées par `costumes_chefs.gd`.

- Décors réalistes (en cours, île par île ; l'Île du Départ d'abord) : plantes, arbres et rochers scannés de Poly Haven dans `assets/polyhaven/nature/`
  (`outils/nature_textures.py` puis `blender -b -P outils/nature.py -- <sources> <sortie> noms…` ; deux gros travaux Blender à la fois au maximum ;
  feuillages importés avec `meshes/generate_lods=false`, sinon les arbres perdent leurs feuilles de loin).
  `scripts/nature.gd` : `variantes(nom)`, `semer()` (MultiMesh), `arbre()` (près/loin), `rocher()` ; effet `scenes/world/plante.gdshader`, à charger avec
  `load` et non `preload` (sinon le moteur peut se bloquer à la première image). Plan du sol de l'île : `outils/masque_depart.py` → `assets/textures/depart_sol.png`
  (rouge sentiers, vert prés, bleu bosquets), lu par `sol.gdshader` (`plan`, matière `depart.tres`), `herbe.gd` (`suit_le_plan`),
  `scripts/decor_depart.gd` (nœud « Nature » d'ile.tscn : arbres, fleurs, herbes au pied des murs, `BLOCS`) et les bruits de pas. Déplacer un bâtiment = revoir ce plan.
- Décors de l'île dessinés en code : base commune `scripts/decor_code.gd` (dalles, pierres, bois, sacs, lanternes sur poteau `_accrocher` + `_poteau`,
  objets scannés `_garnir(liste, sol)`), héritée par `port_depart.gd` et `scripts/village_depart.gd` (nœud « VillageDecor » d'ile.tscn : place, puits, rue, étals de
  Margot et d'Ophélie, abords des maisons, potager, linge, parvis et bannières du palais). `CHEMINS` et `DALLAGES` y suivent les sentiers de `outils/masque_depart.py` :
  changer les deux ensemble. Portes des maisons et noir derrière les vitres : `batisseur.gd` (`close`, `noircir`).
- Intérieurs réalistes (sombres, bougies chaudes, jour froid par les fenêtres) : `scripts/interieur.gd` pose vieux bois et dalles de
  `scripts/vieilles_matieres.gd` (`usee("plancher" / "lambris" / "poutre" / "dalles", teinte)`, `usure.gdshader`), les objets scannés
  (`_objet`, `_disposer([[nom, x, y, z, angle, échelle, variante]])`), les fenêtres et rais de lumière (`_eclairer_piece`, `_rai`, `_lucarne`, `rayon.gdshader`).
  `scripts/clarte.gd` : jour / nuit de la pièce et sonde de reflets, allumée seulement à moins de 24 m (il lui faut une quinzaine d'images pour se calculer :
  attendre 32 images avant une photo). Sa boîte doit déborder dans les murs, sinon le ciel s'y reflète. `style["clarte"]` = lumière ambiante, `force` = lampes.
- Ressources à ramasser : `scripts/ressources_modeles.gd` dessine un vrai objet par matériau (`modele(id, k)`, 3 variantes partagées ; en ajouter un = une
  fonction `_<id>()`), plus `herbe_lune` et `coquillage` pour `objet_mission.gd`. Matière `scenes/items/glane.gdshader` (deux teintes, grain, nacre, vent),
  repérage par `eclat()` (étoile qui scintille par moments, pas de lueur permanente). `recolte.gd` `suit_le_plan` = seulement dans les prés de l'Île du Départ.

- Récif des Mouettes réaliste : même méthode que l'Île du Départ. Aiguille et arche sculptées par `outils/aiguille.py` → `assets/fabrique/aiguille.glb`
  (nœud `Solide` = collision ; effet `aiguille.gdshader`), plan du sol `outils/masque_recif.py` → `assets/textures/recif_sol.png` (rouge sentiers, vert herbe sèche,
  bleu lande ; matière `recif.tres`, `herbe.gd` `plan_sol` / `cote_plan`). `scripts/decor_recif.gd` (nœud « Nature » : rochers, arbres couchés par le vent, lande),
  `scripts/camp_recif.gd` (nœud « Camp » : feu, tente, vigie, butin, épave, canot), `scripts/mouettes.gd` (en vol, posées, elles s'envolent quand on approche).
  Toile usée et pavillon : `toile_usee.gdshader` ; flammes : `feu.gdshader`.
- Îlot du Naufragé réaliste : `outils/masque_ilot.py` → `ilot_sol.png` (28 m, matière `ilot.tres`), `scripts/decor_ilot.gd` (nœud « Nature » : `PIERRES`, `BUISSONS`),
  `scripts/camp_ilot.gd` (nœud « Camp » : abri en voile, feu et poissons, planche des jours, toile à eau, mât de détresse, bûcher, radeau, épave ; tables `AFFAIRES`, `EPAVES`).
  Outils communs aux campements : `scripts/camp_code.gd` (`_braises`, `_flammes`, `_voile`, `_tendre` = toile tendue par une fonction). Débarquer sans tomber dans un rocher :
  `ile.gd` `_place_libre()` (toutes les îles sans ponton). `mouettes.gd` se règle dans l'inspecteur (nombre, rive).
- Mycélia réaliste : géants, petits et chapeaux de maison sortent de `scripts/champignon.gd` (`FORMES` × `PALETTES`, `creer`, `poser`, `maillage` ; lamelles, jupe, verrues ;
  `champignon.gdshader` ; `regler_nuit()` appelé par `cycle_jour.gd` = lamelles qui luisent la nuit). Plan du sol `outils/masque_mycelia.py` → `mycelia_sol.png`
  (rouge sentiers de boue, vert mousse, bleu terre noire ; la table `GEANTS` y recopie les positions tirées par `_champignons()`), lu par `sous_bois.gdshader`.
  `scripts/decor_mycelia.gd` (nœud « Nature » : rochers, troncs, mousses, fougères, `PETITS`, `MOYENS`), `scripts/hameau_mycelia.gd` (nœud « Hameau » : `MAISONS`, foyer, étal, séchoirs).
  Mission à ramasser avec un modèle de `ressources_modeles.gd` : `"modele": "morille"` dans `lieux.gd` (sans « : »), passé à `objet_mission.gd` `dessin`.
- Escale des Mille Quais réaliste : `ile_thematique.gd` `_pilotis()` place le plancher, les maisons et les collisions (ponts, rampes, garde-corps, cachés), puis
  `scripts/decor_escale.gd` (nœud « Decor », y = 0 au dessus du plancher) dessine tout : pieux, ponts, fût du phare (`phare.gdshader` ; `ouvrages.gd` ne garde que la lanterne),
  port, canal, marché, chantier, terrasse, façades (tables `FANAUX`, `BARQUES`, `AU_PORT`, `AU_MARCHE`, `AU_CHANTIER`, `TABLES`). Plancher : `plancher_quai.gdshader`.
  `scripts/decor_quais.gd` = outillage commun aux ports (grue, bornes, ancre, séchoir, chantier), hérité par `port_depart.gd`, `village_depart.gd` et `decor_escale.gd` ;
  `_dessiner(partie, portee, ou)` redessine une partie ailleurs (tout y passe par `_ou`). Barque sans mât : `Navire.construire("canot")`.
- Marais des Lanternes réaliste : plan du sol `outils/masque_marais.py` → `marais_sol.png`, feuillage et mousse pendante `outils/textures_marais.py`.
  `ile_thematique.gd` `_marais()` avec `ARBRES_MARAIS` (le premier = l'Ancien) et `PASSERELLES` ; `scripts/arbre_marais.gd` (arbres à contreforts, version proche / lointaine,
  `crochets` = où pendre une lanterne, écorce `ecorce_moussue.gdshader`), `scripts/decor_marais.gd` (nœud « Nature » : joncs, massettes, nénuphars),
  `scripts/passerelles_marais.gd` (pontons, lanternes, camp des ossements), `scripts/hameau_marais.gd` (cabane de Firmin). `plante.gdshader` `regonfle` : peu pour un feuillage serré.
- Braisebec réaliste : plan du sol `outils/masque_braisebec.py` → `braisebec_sol.png`, matière `volcan_sol.gdshader` (cendre, scories, soufre, ravines), orgues `scripts/basalte.gd`,
  `scripts/decor_braisebec.gd` (nœud « Nature » : blocs de lave, bosquets calcinés, obsidienne), `scripts/hameau_braisebec.gd` (nœud « Hameau » : forge, maison, étal, porche).
  `decor_code.gd` `_pierre()` partage ses matières : ne jamais modifier une matière rendue (une surface par matière, 256 au plus par maillage).
- Dent-de-Givre réaliste : plan du sol `outils/masque_givre.py` → `givre_sol.png` (rouge neige piétinée, vert sapins, bleu neige maigre), matière `glacier_sol.gdshader`.
  `scripts/glaces.gd` = toute la glace (`bloc`, `serac`, `cascade`, `matiere(lac, neige, coulee)`, et `neige()` : neige posée sur n'importe quel objet par `material_overlay`),
  `scripts/banquise.gd` (glaces à la dérive), `scripts/decor_givre.gd` (nœud « Nature » : sapins `sapin_1..3` montés par `outils/sapins.py`, matières `sapin_branches` / `sapin_neige`),
  `scripts/hameau_givre.gd` (nœud « Hameau » : tentes de peaux, traîneau, claie, mur de neige, trou de pêche, navire de Siv = type « captif » de `navire.gd`).
- Cimetière des Coques réaliste : plan du sol `outils/masque_coques.py` → `coques_sol.png` (rouge sentiers, vert oyats, bleu vase), matière `coques_sol.gdshader`.
  `scripts/epave.gd` dessine les coques éventrées (`EPAVES` d'`ile_thematique.gd` : type, position, cap, gîte, tangage ; recopiée dans `COQUES` du plan ; `espar()` = mât planté) avec
  `epave.gdshader` ; `scripts/decor_coques.gd` (nœud « Nature »), `scripts/hameau_coques.gd` (nœud « Hameau » : abri sous une coque retournée, tombes de marins).
  Marins noyés = `peuple = "noye"` du bandit (`apparence.gd` `noyer()`). `herbe.gd` : `relief` + `plan_sol` ensemble = brins seulement là où le plan est vert.
- Minerais : `scripts/minerais.gd` (`MINERAIS` : 16, dureté et coups ; `LINGOTS` : acier, bronze ; `PIOCHES` 1 à 4 = `drapeaux["pioche"]` ; `CHEFS_D_OEUVRE`), rocher à la
  pioche `scenes/items/filon.gd`, matière `gemme.gdshader`. Les forgerons (`marchand.gd`) fondent, forgent les pioches, rachètent le minerai. `Objets.materiaux()` = tout réuni.
- Récolte : `scripts/recolte.gd` (`materiaux`, `filons`, `bois_flottes`, `libre`), réglée dans `iles.gd` (`materiaux`, `filons`, `nombre_filons`, `bois`) ou dans la scène de l'île ;
  dans un royaume, `scripts/recolte_royaume.gd` sème carré par carré quand on approche, selon le terrain (`PAYS`, `ROCHES`).
- Grottes (8, une par île) : `scripts/grottes.gd` (`GROTTES` : nom, entrée (x, z, cap), minerais du seuil vers le fond, couleurs, lampes, ennemis). Creusées par `outils/grottes.py`
  → `assets/fabrique/grottes/<id>.glb/.json/_plan.png` (le couloir du mineur reste toujours libre). `scripts/grotte.gd` bâtit l'intérieur à 500 m au-dessus de l'île
  (groupe « sous_terre » : lumière dans `cycle_jour.gd`, chemins, mini-carte, sons, réveil et sauvegarde au seuil) ; `scripts/bouche_grotte.gd` = l'entrée sur l'île ;
  `lieux.gd` `zones()` garde la place libre. Rien après `quitter()` ne s'exécute dans la grotte : finir par une fonction statique (`_lever_bientot`).
- Coffres au trésor : `scripts/coffre_modele.gd` dessine tous les coffres (`habiller()`), le couvercle tourne sur le nœud « Couvercle ».

## Enchaînement des quêtes

Fruit (colline) → Maître Gaspard (entraînement) → Capitaine Mérou (barque) → Récif des Mouettes
(navire bandit, camp, coffre) → sloop chez le capitaine → équipage → « à suivre ». Un objet interactif = groupe « interactif »,
`distance_interaction`, `texte_invite()`, `interagir(joueur)`, et `fin_dialogue()` s'il lance un dialogue.

Idées pour la suite (à valider avec Momo) : une troisième île, un deuxième fruit, d'autres règles de pouvoir,
un troisième bateau (frégate), plus de membres d'équipage (voir TACHES.md).

## Conventions

- Pas de `class_name` : utiliser `preload()` (évite les erreurs au premier lancement sans cache).
- Typer les variables quand l'inférence échoue (`var boite: AABB = …`).
- Modèles 3D : uniquement CC0 (KayKit, Kenney, Quaternius, Poly Haven) dans `assets/`, avec leur licence.

## Tester sans écran

`tests/test_combat.gd`, `test_naval.gd`, `test_pouvoir.gd`, `test_iles.gd`, `test_nage.gd`, `test_apparence.gd`, `test_animations.gd`, `test_chemins.gd`, `test_royaume.gd`, `test_silhouette.gd`, `test_manette.gd`, `test_commerces.gd` et `test_grottes.gd` (31, 14, 30, 29, 19, 21, 26, 8, 36, 17, 74, 22 et 67 vérifications ; manette et commerces avec `--fixed-fps 60` ; grottes : `-- depart givre` pour n'en essayer que certaines ; ils effacent la sauvegarde). Pour voir les vraies
couleurs, photographier en Forward+ (`apt install mesa-vulkan-drivers`, xvfb, `--resolution 800x450`), pas en opengl3.

```bash
godot --headless --path . --import            # importer les assets
godot --headless --path . --quit-after 200    # lancer la scène principale et voir les erreurs
godot --headless --path . -s res://_test.gd   # script de test (extends SceneTree), ignoré par git
# capture d'écran (rendu réel) : dans le script, root.get_viewport().get_texture().get_image().save_png(…)
xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path . -s res://_test.gd
```

Le rendu logiciel (xvfb) tourne à ~5 images/s : prévoir de longs délais. Effacer la sauvegarde avant un test :
`rm -f "$HOME/.local/share/godot/app_userdata/Projet Pirates (prototype)/sauvegarde.json"`.

## GodotPrompter

Plugin de skills Godot (`godot-prompter@skillsmith`), à utiliser avec ces règles :

- Les conventions de ce CLAUDE.md passent toujours avant celles du plugin : tout en français,
  pas de `class_name`, `preload()`, effets construits en code.
- Consulter un skill godot-prompter seulement pour créer un nouveau système, pas pour modifier un système existant.
- La version utilisée est Godot 4.7.2, même si `project.godot` indique 4.6. Ne pas utiliser les nouveautés de Godot 4.8.
- GDScript uniquement, jamais de C#.

- Orvelane réaliste : arbres feuillus dessinés en code `scripts/arbre_feuillu.gd` (`FORMES` : chêne, tilleul, bouleau, jeune, mort, buisson… ; feuilles scannées
  `assets/textures/feuillus/bouquets.webp`, `outils/feuillus.py`). `foret_royaume.gd` : `ESPECES` + `ECHELLES` (arbres et rochers), `SOUS_BOIS` (plantes) ; après avoir touché
  aux arbres, refaire leurs photos lointaines : `outils/photographier_arbres.gd` (puis `--import`). Couleur des prés : `teinte_prairie` de `royaume.gdshaderinc`.
  `scripts/accessoires.gd` : `SORTES` (ancien nom de modèle → objet dessiné : feu, lampe, étal, charrette, tonneau, tente, colonne…), posé par `lieux.gd` `_element()`
  sur toutes les îles. Bois des bâtisses du royaume : `_charpente()` (éclairci), jamais `_boiserie()` directement.
- Pixel infiniment brillant (halo blanc) = `pow()` d'un nombre négatif ou `normalize()` d'un vecteur nul dans un shader : borner avec `max(…, 0.0)`.
- Quête principale « Le Chant des Sept Cloches » : `scripts/recit.gd` = toutes les données (`CLOCHES`, `CHAPITRES` (12), `ETAPES` ; genres « parler », « apporter », « cloche »,
  « combat », « ramasser », « suite », « concert », « chef » ; `existant` = habitant déjà sur l'île, `gain` = drapeau de chaque réponse), `scripts/saga.gd` la joue (nœud « Saga » créé par
  `main.gd`, étape en cours dans `drapeaux["saga"]`). Elle commence avec le premier membre d'équipage. Ajouter une étape = une entrée dans `ETAPES`. Carnet : onglet Récit du panneau Personnage.
  `scripts/cloche.gd` (bronze, portique, `habit` propre à chaque île), `scenes/items/objet_recit.gd`, `scenes/world/fanal_recit.gd`. Soldats gris : `Costumes.uniforme()`.
- Aubemer, la cité engloutie : île `cachee` (drapeau) d'`iles.gd`, invisible sur les cartes tant qu'elle n'est pas remontée : toujours passer par `Iles.connues()` et non `ILES` pour montrer les îles.
  `scripts/aubemer.gd` (tables `ETAGES`, `ESCALIERS`, `MAISONS`, `CAMPANILES`, `LAMPES` ; `place(angle, distance)` = repère d'un lieu ; `surgir()`, `briser()`), pierre `engloutie.gdshader`,
  toits `toit_bronze.gdshader`, nuit par le groupe « cite_nuit ». Chef : la Commodore Sourdine. Deux fins : `mer_chante` (bateau +10 %) ou `mer_libre` (combat +8 %).
  Test : `test_recit.gd -- debut` et `-- finale` (`--fixed-fps 60`, 75 et 42 vérifications).
- Île Sablier (Mer d'Ocre, désert) : thème « desert », `ile_thematique.gd` `_desert()` avec `GRES` (arches, cheminées, pierres dressées). Dunes = `dunes` / `haut` de `RELIEFS`
  (`relief.gd` `_dune()`), plan du sol `outils/masque_sablier.py` → `sablier_sol.png` (rouge pistes, vert oasis, bleu reg ; `BUTTES` et `PIERRES` recopient relief et `GRES`),
  matière `sablier_sol.gdshader`. `scripts/gres.gd` (arche, cheminée, borne, colonne ; strates de `gres.gdshaderinc`), `scripts/grand_sablier.gd` (monument du centre, le sable remonte),
  `scripts/decor_sablier.gd` (nœud « Nature » : palmiers, colonnade de l'arène), `scripts/hameau_sablier.gd` (caravansérail : `TENTES`, `TAPIS`, `COUSSINS`). Chef : le Marchand d'Heures
  (`chef.gd` `_cadran()` : coups en cercle dans l'ordre d'un cadran, il remonte le temps deux fois).
- Haut-Perchoir (Mer des Vents Hauts) : thème « pitons », `ile_thematique.gd` `_pitons()`. `scripts/pitons.gd` = tables `PITONS` (les 7 premiers se visitent), `PONTS`, `SOUFFLES`
  et la forme de la roche (`sommet(k, x, z)`, `lisiere(k, angle, retrait)` ; `piton.gdshader`). `scripts/souffle.gd` : colonnes d'air qui portent le joueur (groupe « souffle », lu par `player.gd`).
  `scripts/ponts_perchoir.gd` (ponts de corde), `scripts/decor_perchoir.gd` (nœud « Nature » : éboulis, `PERCHES`, `VALLEE`), `scripts/hameau_perchoir.gd` (nœud « Hameau » : huttes d'osier
  `HUTTES`, manches à air, cerfs-volants), `scripts/harpe_vents.gd` (drapeau `ami_du_vent` : saut plus haut). Plan du sol `outils/masque_perchoir.py`, posé avec `sous_bois.gdshader`.
  Lieu posé en hauteur : `"haut"` et `"places"` dans `lieux.gd`.
- Suite du jeu après la carte : `PLAN.md` (vol et évolution des fruits, barres, Amirauté d'Airain et fiche de recherche, archéologie, Grand Registre, 20 royaumes à gouverner).
- La Vieille Dormeuse (Mer du Long Sommeil, île-tortue) : thème « tortue », `ile_thematique.gd` `_tortue()`. `scripts/carapace.gd` = forme de la carapace, écailles, montées, plaie, et repère de la
  tortue (+X vers la tête ; `ici()` / `dans()` / `repere()`), lu par `relief.gd` et recopié dans `outils/masque_dormeuse.py` → `dormeuse_sol.png` (rouge sentiers, vert verdure, bleu algues,
  alpha plaie) et `dormeuse_ecailles.png`. Bête sculptée par `outils/dormeuse.py` → `assets/fabrique/dormeuse.glb`, animée par `scripts/dormeuse.gd` (souffle, paupières).
  `scripts/ecailles.gd` = toute plaque d'écaille (`forme(k)`, `accrochee()`, `matiere(vive)`), `scripts/decor_dormeuse.gd` (nœud « Nature »), `scripts/hameau_dormeuse.gd` (« Hameau » : huttes, conque),
  `scripts/plaie_dormeuse.gd` (« Plaie » : carrière, arène). Pas de feu sur son dos : seulement des lampes. Chef : Maître Rabot (disques aller-retour). Murmure à l'oreille = `ami_de_la_mer`
  (nage qui fatigue deux fois moins).
- Caillou-du-Phare (Mer des Brumes, la plus petite île) : thème « phare », `ile_thematique.gd` `_phare()`. `scripts/phare_caillou.gd` (tour, escalier extérieur : l'angle va de `PART` à `PART + TOURNE`,
  collision en rampe lisse, galerie ouverte sur `LIBRE`, lentille, faisceaux `faisceau.gdshader`), `scripts/lampe_caillou.gd` (la lampe à rallumer après la mission « eclats_lentille » → drapeau
  `phare_caillou` : climat « Brumes éclairées » de `cycle_jour.gd`), `scripts/maison_caillou.gd` (nœud « Hameau »), `scripts/bouteilles_caillou.gd` (messages à lire), `scripts/decor_caillou.gd` (« Nature »).
  Plan du sol `outils/masque_caillou.py`, posé avec `sous_bois.gdshader` (`gris` = roche sans couleur). Petite île : `"mini": true` dans `RELIEFS` = maillage serré ; `nombre` dans `ILES` = ressources semées.
- Aurore boréale : `voiles()` dans `ciel.gdshader`, réglée par `aurore` de `cycle_jour.gd` (la nuit, sur la Mer de Givre seulement ; les nuages s'écartent pour elle).
- Énergie et évolution des fruits (`scripts/powers/`) : `essence.gd` (nœud « Essence » du joueur : énergie payée par les tirs et le vol, 12 niveaux, 4 stades, points placés, gardés par fruit dans `drapeaux["essences"]`),
  `evolutions.gd` (deux branches par fruit), `caracteres.gd` (les cinq caractères d'une famille), `eveil.gd` (le décor change quelques secondes). Barres : `scenes/ui/jauges.gd`. Menu pause : `scenes/ui/pirate_en_grand.gd`.
- Vol : `vol.gd` (`VOLS` : manière de chaque famille ; paliers `drapeaux["vol"]` 1 à 3) ; épreuves `scenes/world/autel_vent.gd` (`AUTELS` : autel et anneaux de chaque île).
- Le pouvoir dans la main (A enfoncée, R1 à la manette) : `faconnage.gd` (nœud « faconnage » du joueur : gestes, versions, conseil, pantins ; le temps passe à 0,25), `forme_main.gd` (miniature), `pantin.gd`,
  `conseil.gd`, aide à l'écran `scenes/ui/main_pouvoir.gd`. Un tir d'essai (`set_meta("essai", true)`) ne touche que les pantins.
- Le monde répond aux pouvoirs : `reponse_monde.gd` (`GENRES` : durée, nombre, écart ; `SOL` : famille → trace), appelé par `projectile.gd` quand un tir touche le décor (`sur_le_sol`) ou l'eau (`sur_l_eau`) :
  radeau de glace, pilier, souffle, flammes, lueur, nuage, champignon, flaque, liane (`joueur.tracter()`), courant, écho.
- Registre des fruits : `scripts/registre_fruits.gd` (`tirer()`, `prendre()`, `rendre()`, `libres()`, `RESERVES` = fruits des personnages), dans `drapeaux["porteurs"]`. Ne jamais tirer un fruit pour un joueur autrement
  (à plusieurs, seul l'hôte l'appellera). Test : `test_essence.gd -- fruit`, `vol`, `ecran`, `main`, `monde` (`--fixed-fps 60` ; 21, 20, 9, 20 et 19 vérifications).
- Amirauté d'Airain (ennemi direct) : `scripts/renommee.gd` = la prime (`FAITS`, `COMPTES`, `CHEFS`, `SURNOMS`, `PALIERS` ; ne baisse jamais ; ajouter un exploit = une entrée), `scripts/amiraute.gd` (nœud « Amiraute » créé par
  `main.gd`, groupe « amiraute ») : `alerte` 0 à 100 et `signaler()`, navires (`scenes/bateaux/navire_amiraute.gd`, types « garde_cote », « chasseur », « vaisseau » de `navire.gd`), escouades à terre (`Costumes.marine()`), faux pavillon
  (B, Carré à la barre), murmures des habitants, panneaux d'avis des ports (`PANNEAUX`, `scenes/items/panneau_avis.gd`). Fiche de recherche : `scenes/ui/affiche.gd` (dessin) et `fiche_recherche.gd` (elle se déroule, photo gardée dans
  `user://fiches/`) ; onglet « Légende » du panneau Personnage ; ancres d'alerte `scenes/ui/jauge_alerte.gd`. Amirale Séverine Battant : `scenes/ennemis/amirale.gd` (étend `chef.gd` ; ondes à sauter en rythme, `partition()`), 3 rencontres
  (`PRIMES_AMIRALE`), fins `battant_epargnee` / `battant_ralliee` / `battant_vaincue`. Un nouveau son : appeler seulement `enregistrer()` pour lui, sans tout régénérer. Test : `test_amiraute.gd` (`--fixed-fps 60`, 51 vérifications).
- « Les Pages de Pierre » (enquête archéologique, dès que la barque est débloquée) : `scripts/fouilles.gd` = toutes les données (`SITES` : fresque, vestige, signe et piste de chaque île ; portes, traces
  du Registre, fils du mur, vérités, `bonus()` lu par `GameState.stat()`), `scripts/pages_de_pierre.gd` la joue (nœud « Pages » créé par `main.gd`, groupe « fouilles » : Philomène Strate, engagement, révélation,
  décision `drapeaux["verite"]`). Un lieu n'est posé que si le joueur est à moins de `PORTEE`. Sur l'île : `scenes/world/site_fouille.gd`, `porte_ancienne.gd` (trois signes à placer), `scenes/items/trace_registre.gd`.
  Écrans : `scenes/ui/fouille.gd` (pinceau, morceaux, signe, page ; `repondre(0)` = la bonne réponse), `serrure_signes.gd`, `carnet_fouilles.gd` (onglet Fouilles). Images : `outils/fresques.py` →
  `assets/textures/fresques/` (blanc transparent). `lieux.gd` `zones()` et `Fouilles.occupe(point)` (récolte) gardent ces places libres : une position `ou` ([angle, distance]) se choisit loin des autres lieux.
  Test : `test_fouilles.gd -- histoire` et `-- lieux` (`--fixed-fps 60`, 36 et 27 vérifications).
- Couronnes des royaumes (étape 3 de `PLAN.md`) : `scripts/couronne.gd` joue la quête (un nœud « Couronne_<id> » par royaume, créé par `main.gd` depuis sa table `COURONNES`, groupe « couronne » ; actes appel → voix → conseil →
  bataille → duel → jugement → trone → fini, gardés dans `drapeaux["couronnes"]`), `scripts/couronnes/<royaume>.gd` = toutes ses données (voix à gagner de trois façons : genres « ramasser », « combat », « apporter », « course » ;
  trois décisions `prise` / `partagee` / `rendue`, couleurs et habitants de la salle). Un nouveau royaume = un fichier de données + une ligne dans `COURONNES`. `decision_de(id)` dit qui règne (pour l'étape 4).
  Salle du trône : `scripts/porte_trone.gd` (porte du château) → `scripts/salle_trone.gd` (étend `grotte.gd`, bâtie à 500 m, groupe « sous_terre ») et `scripts/decor_trone.gd` (étend `interieur.gd` ; `TABLE` = la table d'où l'on
  gouvernera). Couronnes : `scripts/joyaux.gd` (`dessiner(sorte)`), portées par `habillage.gd` `couronner()` (objets de `serie` « couronne »). Chef : le Comte Vauclair (`chef.gd` `_rature()`).
  Un habitant regarde vers -Z ; une `tenue` qui n'existe pas dans `assets/corps/` bloque le moteur. Test : `test_couronne.gd -- voix`, `duel`, `salle` (`--fixed-fps 60` ; 33, 15 et 27 vérifications).
- Gouverner (étape 4 de `PLAN.md`, essai sur Orvelane) : `scripts/regne.gd` = les règles (un nœud « Regne_<id> » par royaume, groupe « regne », signal `change`, état dans `drapeaux["regnes"]` ; une carte jouée = un ordre, un ordre
  par matin, trois en réserve ; `cartes(lieu)`, `empeche()`, `jouer()`, `decouvrir()`, `audience()` / `repondre()`, `conseil()`, `nouveau_jour()`, `finir_la_journee()`), `scripts/regnes/<royaume>.gd` = toutes les données (`LIEUX` : cinq
  ouvrages par lieu avec place `ou`, `rayon` et `pose` ; `VOISINS`, `ACTIONS`, `DECOUVERTES`, `AUDIENCES`, `RAID`, `BUTS`, `MAQUETTE`). Textes : quinze mots, jamais plus. Écran : `scenes/ui/table_royaume.gd` (`main.gd` `ouvrir_table(id)`, jeu en
  pause ; icônes `icone_regne.gd`), ouvert par `scripts/table_regne.gd` dans la salle du trône, ou depuis la carte du monde (G / Triangle) quand la volière est bâtie.
  Ce qui est bâti se voit dans le pays : `royaume.gd` `suivre_le_regne()` → `chantier_regne.gd` (échafaudage le jour même, bâtiment le lendemain) → `ouvrages_regne.gd` (un dessin par genre ; `statue_regne.gd` = le pirate du joueur en pierre).
  Places gardées libres et décalées si besoin : `_garder_les_places()`. Attaque menée en personne : `scripts/bataille_regne.gd` (cour du château). Images des cartes : `outils/photographier_ouvrages.gd` → `assets/textures/regne/<royaume>/`.
  Maquette : `outils/maquette_royaume.gd` → `assets/fabrique/maquettes/` (à refaire si le relief ou les routes changent), posée par `scripts/maquette_royaume.gd`. Test : `test_regne.gd -- regles` et `-- terrain` (`--fixed-fps 60`, 47 et 14 vérifications).
- Valcendre, royaume n° 2 (Mer des Forges ; modèle pour les suivants). Tout royaume passe par `scripts/royaumes.gd` (`DONNEES` : id → fichier de données ; `option(donnees, nom, sinon)` = réglage facultatif) : ajouter un royaume = une ligne
  ici, une dans `iles.gd`, `couronne.gd` `COURONNES` et `regne.gd`. Relief : `outils/pays.py` (boîte à outils commune : terrasses, routes, côtes, masques) + `outils/sculpter_valcendre.py` (`PLATS` = endroits aplanis, dont la place des ouvrages
  du règne) → `python3 outils/sculpter_valcendre.py <dossier>` puis `godot --headless --path . -s res://outils/ranger_royaume.gd -- <dossier> valcendre` → `assets/royaume/valcendre_{hauteurs,masques}.res`. Un endroit changé = refaire la maquette
  (`COULEURS_MAQUETTE`, `COULEE`, `VOLCAN` dans les données).
  Dessins : `scripts/batisses_valcendre.gd` (palais-forge, viaduc, thermes, `lave()` avec `coulee.gdshader` : `croute` 0 = en fusion, 1 = figée), `decor_valcendre.gd`, `jacquemart.gd` (la tour dont les automates sonnent), `event_vapeur.gd`.
  Couleurs d'un royaume = sa palette (`batisses_royaume.gd` `_habit`, `reglages["palette"]`).
- Un royaume peut avoir les siens : couronne (`scripts/couronnes/valcendre.gd` : `PREUVE`, `DECOR` → `decor_trone_valcendre.gd`, `JOYAU`), chef (`chef.gd` `_enclume` le Marteleur, `_sceller` Maître Cachet et `flaque_de_cire.gd` qui englue : `player.gd`
  `englue`), ouvrages (`scripts/regnes/valcendre.gd` `IMAGES`, dessins de `ouvrages_valcendre.gd` inscrits dans `DESSINATEURS` d'`ouvrages_regne.gd`). Photos des cartes et maquette prennent le royaume en argument.
  Tests : `test_couronne.gd -- voix|duel|salle valcendre` et `test_regne.gd -- regles|terrain valcendre` (33, 15, 27, 47 et 14 vérifications).
- Démarrage : la scène lancée est `scenes/chargement.tscn` (`chargement.gd`, léger : aucun gros `preload`). Elle affiche la barre tout de suite, ajoute les nœuds de `main.tscn` un par un, puis `main.gd` `construire()` bâtit les îles une par une
  (`par_etapes` = vrai, `_annoncer(nom)` avant chaque gros morceau). Ne jamais remettre de longue construction avant la première image : Windows croit le jeu planté. Les tests et les photos ouvrent `main.tscn` directement : tout y est bâti d'un coup.
  Un `_ready` d'un nœud de `main.tscn` ne doit pas chercher un nœud placé après lui. Test : `test_demarrage.gd` (`--fixed-fps 60`).
- Lancement sûr : `scripts/demarrage.gd` note chaque étape dans le journal (« [lancement] … », `user://logs/godot.log`) et garde un témoin `user://lancement_en_cours.txt` : si le jeu s'est bloqué avant la partie,
  le lancement suivant passe en graphismes Légers. Ce qui fige une carte graphique = lui faire re-préparer tous les objets d'un coup : ne jamais changer `msaa_3d` ni la douceur des ombres en cours de partie (sauf si le joueur
  change les graphismes), pas de diffusion de peau hors « Élevés », pas de `SubViewport` au réglage différent qui montre tout un décor. D'où les photos de la mini-carte faites d'avance :
  `outils/photographier_iles.gd -- <id>` → `assets/textures/vues_iles/` (à refaire quand une île change beaucoup ou qu'une île s'ajoute). Textures 3D : toujours `compress/mode=2`.
