extends Node3D
## Les lieux de chaque île : hameaux, camps, forts, épaves, habitants, coffres et stèles.
## Chaque lieu est placé par un angle (en degrés, 0 = côté où l'on accoste, vers le centre du
## monde) et une distance au centre de l'île. Dans un lieu, +Z regarde le centre de l'île.
## Un élément = [modèle ou genre, x, z, taille, rotation en degrés] :
## - modèle : « q: » Quaternius pirate, « k: » Kenney pirate, « n: » Kenney nature, « m: » MegaKit ;
##   taille > 0 = hauteur, < 0 = longueur au sol ;
## - genre : « feu », « lampe » (la taille est la hauteur), « etal », « lave ».
## Tout est posé sur le sol par un rayon, une fois les collisions prêtes.

const Accessoires := preload("res://scripts/accessoires.gd")
const ModeleImporte = preload("res://scripts/modele_importe.gd")
const Epreuve = preload("res://scenes/world/epreuve.gd")
const Nature = preload("res://scripts/nature.gd")
const PNJ_SCENE = "res://scenes/pnj/pnj.tscn"
const COFFRE_SCENE = "res://scenes/items/coffre.tscn"
const DOSSIERS := {"q": ["res://assets/quaternius/pirate-kit/", ".gltf"], "k": ["res://assets/kenney/pirate-kit/", ".glb"],
	"n": ["res://assets/kenney/nature-kit/", ".glb"], "m": ["res://assets/quaternius/nature-megakit/", ".gltf"],
	"v": ["res://assets/quaternius/village-megakit/", ".gltf"]}
## Modèles que l'on traverse (petits ou plats).
const SANS_COLLISION := ["m:Mushroom_Common", "n:lily_large", "n:lily_small", "n:path_wood", "m:RockPath_Round_Wide", "q:Prop_Coins",
	"q:Prop_Skull", "n:mushroom_redGroup", "n:mushroom_tanGroup", "q:Prop_Bucket_Fishes", "q:Prop_CannonBall", "k:flag-pirate-high", "k:flag-pirate"]

const LIEUX := {
	"mycelia": [
		{"angle": 55.0, "r": 28.0, "rayon": 10.0, "elements": [],  # dessiné par hameau_mycelia.gd
		 "pnj": [{"nom": "Oriane la cueilleuse", "tenue": "femmes/Medieval", "x": 1.4, "z": -0.8, "mission": "morilles_bleues"},
			{"nom": "Tobie", "tenue": "hommes/Farmer", "x": -4.4, "z": 5.0, "rot": 40, "lignes": ["On vit dans les vieux chapeaux creux. L'hiver, ça sent un peu la soupe.", "Ne respire pas trop près de Dame Amanite : ses spores restent par terre, et elles piquent."]}]},
	],
	"escale": [
		{"angle": 0.0, "r": 31.0, "rayon": 6.5, "elements": [],
		 "pnj": [{"nom": "Isaure la drapière", "tenue": "femmes/Formal", "x": -3.6, "z": -1.3, "rot": 200, "boutique": "tailleur", "accueil": ["Des étoffes de trois mers, et pas un accroc !"]},
			{"nom": "Gontran l'affûteur", "tenue": "hommes/Worker", "x": 3.6, "z": -1.3, "rot": 160, "boutique": "forge", "accueil": ["Lame émoussée, pirate enterré. Regarde-moi ça."]},
			{"nom": "Nacre la bijoutière", "tenue": "femmes/Suit", "x": 0.0, "z": -4.2, "rot": 180, "boutique": "bijouterie", "accueil": ["Perles du large, or des trois mers. Approche, ça ne mord pas."]},
			{"nom": "Une voyageuse", "tenue": "femmes/Adventurer", "x": 0, "z": 4.0, "marche": [[0, 0], [9, 2], [3, 9]], "lignes": ["J'ai vu une stèle au bord du quai, avec des cristaux éteints. Les anciens y gravaient leurs secrets."]}]},
		{"angle": 180.0, "r": 31.0, "rayon": 6.5, "elements": [],
		 "pnj": [{"nom": "Maël le calfat", "tenue": "hommes/Casual_2", "x": 1.9, "z": 1.2, "rot": 140, "lignes": ["Une coque, ça se soigne avant de prendre l'eau. Après, c'est du bois flotté.", "Dans la Mer de Givre, la glace serre les navires comme une noix."]},
			{"nom": "Un matelot", "tenue": "hommes/Beach", "x": -3.0, "z": 4.0, "marche": [[0, 0], [8, 3], [-4, 8]], "lignes": ["Trois mers en deux mois. J'ai les jambes qui tanguent encore."]}]},
	],
	"marais": [
		{"angle": 60.0, "r": 27.0, "rayon": 9.0, "elements": [],
		 "pnj": [{"nom": "Firmin l'allumeur", "tenue": "hommes/Casual_Hoodie", "x": -2.4, "z": 2.6, "rot": 150, "mission": "fioles_huile"}]},
		{"angle": 210.0, "r": 27.0, "rayon": 7.5, "elements": [],
		 "coffre": [0.0, 3.0, 220]},
	],
	"caillou": [
		{"angle": 62.0, "r": 10.6, "rayon": 2.6, "elements": [],
		 "pnj": [{"nom": "Rosmonde Guette", "tenue": "femmes/Worker,Worker,Worker,Medieval", "x": -0.6, "z": 2.7, "rot": 20, "mission": "eclats_lentille"}]},
		{"angle": 180.0, "r": 3.0, "rayon": 5.4, "elements": [], "pnj": []},  # le phare (scripts/phare_caillou.gd)
	],
	"braisebec": [
		{"angle": 48.0, "r": 36.5, "rayon": 8.5, "elements": [],
		 "pnj": [{"nom": "Brunehaut l'enclume", "tenue": "femmes/Worker", "x": 0.6, "z": -1.2, "rot": 160, "mission": "lingots_braise"},
			{"nom": "Aldric", "tenue": "hommes/Punk", "x": -3.6, "z": 0.8, "rot": 200, "boutique": "forge", "accueil": ["Trempé dans la lave, refroidi dans la mer. Ça coupe tout."]}]},
		{"angle": 200.0, "r": 36.5, "rayon": 7.0, "elements": [
			["lave", 0, 0, 3.0, 0], ["lave", 4.2, 1.8, 1.6, 0], ["lave", -3.6, 2.2, 1.4, 0]],
		 "coffre": [0.0, -3.6, 300]},
	],
	"givre": [
		{"angle": 50.0, "r": 28.0, "rayon": 8.5, "elements": [],
		 "pnj": [{"nom": "Siv la trappeuse", "tenue": "femmes/Soldier", "x": 1.8, "z": 0.2, "rot": 210, "mission": "vivres_glace"},
			{"nom": "Vieux Torv", "tenue": "hommes/King,Farmer,Farmer,King", "x": -1.8, "z": 0.0, "rot": 140, "lignes": ["Mordgel était un roi, avant. Il a demandé à l'hiver de ne jamais finir. L'hiver a dit oui.", "Quand il lève sa hache, ne reste pas dans l'axe : la glace sort en ligne droite."]}]},
		{"angle": 205.0, "r": 31.0, "rayon": 10.0, "elements": [],
		 "coffre": [2.6, 5.6, 320]},
	],
	"aubemer": [
		{"angle": 304.0, "r": 51.0, "rayon": 6.0, "elements": [], "pnj": [
			{"nom": "Perrette Bourdon, marchande de clochettes", "tenue": "femmes/Medieval", "x": 2.0, "z": 0.5, "lignes": ["Clochettes ! Clochettes toutes fraîches ! … Enfin, d'il y a soixante ans.", "Le poisson, par contre, je l'ai jeté."]},
			{"nom": "Tibert le veilleur", "tenue": "hommes/Worker", "x": -4.0, "z": 1.0, "marche": [[-4, 1], [6, 2], [8, -3], [-3, -3]],
				"lignes": ["J'ai fermé un œil cinq minutes. Cinq minutes ! Et maintenant il y a une étoile de mer sur ma lanterne."]}]},
		{"angle": 150.0, "r": 50.0, "rayon": 6.0, "elements": [], "coffre": [0.0, -4.5, 500], "pnj": [
			{"nom": "Ombeline la tisserande", "tenue": "femmes/Casual", "x": 1.0, "z": 2.0, "lignes": ["Tout est encore mouillé. Mes draps, mes rideaux, mon mari.",
				"On dit qu'en rêvant, la ville entière chantait la même note. Moi, je rêvais de tartines."]}]},
		{"angle": 214.0, "r": 33.0, "rayon": 6.0, "elements": [], "pnj": [
			{"nom": "Le petit Colas", "tenue": "hommes/Casual_Hoodie", "x": 0.0, "z": 0.0, "lignes": ["Mon grand frère est parti pêcher juste avant la nuit.", "Il doit être drôlement vieux, maintenant. Je vais enfin pouvoir le battre à la course."]}]},
	],
	"coques": [
		{"angle": 60.0, "r": 24.0, "rayon": 8.0, "elements": [],
		 "pnj": [{"nom": "Octave le récupérateur", "tenue": "hommes/Worker,Adventurer,Adventurer,Farmer", "x": -1.6, "z": 0.4, "rot": 150, "mission": "medaillons_marins"}]},
		{"angle": 205.0, "r": 24.0, "rayon": 8.0, "elements": [],
		 "coffre": [0.0, 2.6, 260]},
	],
	"perchoir": [
		{"angle": 181.9, "r": 20.4, "rayon": 10.0, "haut": 17.0, "elements": [],
		 "pnj": [{"nom": "Fauvine la vannière", "tenue": "femmes/Casual,Casual,Casual,Adventurer_couettes", "x": 1.6, "z": 4.6, "rot": -15, "mission": "cerfs_volants"},
			{"nom": "Vieux Tramontan", "tenue": "hommes/Farmer,Farmer,Farmer,Adventurer_barbe_tressee", "x": -3.4, "z": 1.6, "rot": 40,
			 "lignes": ["Avant, il y avait douze vents ici. On les connaissait par leur petit nom. Bise-Noire en a mis neuf en bouteille.",
				"Les trois qui restent soulèvent encore : place-toi dans la colonne, au pied d'un piton, et laisse-toi faire. Ne te débats pas, ça les vexe.",
				"Tout là-haut, il y a la Harpe. Elle joue seule quand il fait beau. Va lui dire bonjour de ma part."]},
			{"nom": "Milo Courant-d'Air", "tenue": "hommes/Casual_Hoodie", "x": 4.4, "z": -0.6, "rot": -50,
			 "lignes": ["Le piton du sud, celui sans pont ? Mon frère a sauté dessus une fois.", "Il est monté dans la grande colonne, tout au bout du souffle, et il a couru dans le vide. Il dit qu'il y a un coffre. Il dit aussi qu'il n'a pas crié."]}]},
		{"angle": 36.2, "r": 35.8, "rayon": 6.5, "elements": [["n:tent_smallOpen", 0.0, -2.8, 1.0, 0.0], ["feu", 0.0, 1.6, 1.0, 0.0], ["v:Prop_Crate", -3.0, -0.6, 1.0, 30.0]],
		 "coffre": [2.6, -1.6, 340]},
	],
	"dormeuse": [
		{"angle": 0.0, "r": 0.01, "rayon": 10.0, "haut": 12.6, "elements": [],
		 "pnj": [{"nom": "Grand-mère Sénée", "tenue": "femmes/Medieval,Medieval,Medieval,Witch", "x": 2.0, "z": -1.9, "rot": 150, "mission": "bernacles"},
			{"nom": "Olmo le gratteur", "tenue": "hommes/Farmer,Farmer,Farmer,Adventurer_barbe_tressee", "x": -4.0, "z": 3.4, "rot": 60,
			 "lignes": ["Non, ce n'est pas une colline. Et non, je ne crie pas quand je le dis. Elle dort.",
				"On ne fait pas de feu sur son dos. On ne plante pas de clous. On s'essuie les pieds. C'est la moindre des politesses.",
				"Rabot, lui, la débite en plaques, au flanc droit. Il en fait des peignes. Des PEIGNES. Elle a onze cents ans."]},
			{"nom": "Tibelle", "tenue": "femmes/Casual_cascade", "x": 5.0, "z": -3.0, "rot": -70,
			 "lignes": ["Tu sens ? Là. Ça monte. Maintenant ça redescend. Quand j'étais petite, je croyais que toutes les îles faisaient ça.",
				"La nuit, on chante. Pas pour nous : pour elle. Si elle se réveille, elle partira. Et elle plonge, tu sais.",
				"Va lui parler, au bout de la plage. Tout près de l'œil. Tout bas."]}]},
		{"angle": 187.5, "r": 46.0, "rayon": 6.0, "elements": [["n:tent_smallOpen", 0.0, -2.8, 1.0, 0.0], ["feu", 0.0, 1.6, 1.0, 0.0], ["v:Prop_Crate", -3.0, -0.6, 1.0, 30.0]],
		 "coffre": [2.6, -1.6, 340]},
	],
	"sablier": [
		{"angle": 206.9, "r": 47.0, "rayon": 11.0, "elements": [],
		 "pnj": [{"nom": "Isarine la veilleuse", "tenue": "femmes/Medieval", "x": 1.7, "z": 0.2, "rot": -20, "mission": "fioles_sable"},
			{"nom": "Tamarek le puisatier", "tenue": "hommes/Farmer,Adventurer,Adventurer,Farmer", "x": -4.6, "z": 3.4, "rot": 60},
			{"nom": "Grand-mère Soufa", "tenue": "femmes/Witch", "x": -2.4, "z": -3.6, "rot": 10}]},
		{"angle": 124.9, "r": 38.0, "rayon": 7.0, "elements": [["n:tent_smallOpen", 0.0, -2.8, 1.0, 0.0], ["feu", 0.0, 1.6, 1.0, 0.0], ["v:Prop_Crate", -3.2, -0.6, 1.0, 30.0]],
		 "coffre": [2.6, -1.8, 320]},
	],
	"recif": [
		{"angle": 130.0, "r": 25.0, "rayon": 5.5, "elements": []},  # le canot tiré à terre : scripts/camp_recif.gd
	],
}

## Stèles : île → règle apprise, angle et distance.
const STELES := {
	"depart": ["charge", 180.0, 47.0], "recif": ["chercheuse", 215.0, 22.0], "ilot": ["couronne", 170.0, 5.5],
	"mycelia": ["nappe", 140.0, 29.0], "escale": ["retour", 90.0, 32.0], "marais": ["piege", 135.0, 28.0],
	"braisebec": ["pluie", 125.0, 36.5], "givre": ["eclats", 128.0, 29.0], "coques": ["orbite", 130.0, 24.0],
}

const MISSIONS := {
	"morilles_bleues": {"titre": "Morilles bleues", "nombre": 5, "or": 180, "modele": "morille", "objet": "morille bleue", "taille": 0.7,
		"description": "Une morille au pied bleuté. Quelqu'un la cuisine sûrement.",
		"proposition": ["Oh, un visage neuf ! Tu tombes bien.", "Il me faut %d morilles bleues pour l'antidote du hameau, mais les bandits rôdent.", "Rapporte-les-moi, et tu ne le regretteras pas."],
		"en_cours": ["Il en faut %d. Cherche autour de la colline, elles aiment l'ombre du grand chapeau."], "reussite": ["Quel parfum ! L'antidote sera prêt ce soir."],
		"apres": ["Grâce à toi, plus personne ne tousse ici.", "La stèle, sur la plage, réagit aux pouvoirs lents et larges… enfin, c'est ce que disait ma grand-mère."]},
	"eclats_lentille": {"titre": "La lentille brisée", "nombre": 3, "or": 160, "modele": "eclat_lentille", "objet": "éclat de lentille", "taille": 0.75,
		"description": "Un morceau de verre épais, taillé en vagues. Il plie la lumière.",
		"proposition": ["Doucement sur les marches. Et bonjour. Je dis toujours les marches d'abord : le bonjour, on peut le rattraper.",
			"On croit que le phare, c'est pour prévenir les bateaux. Non. C'est pour ceux qui rentrent. Il leur dit que quelqu'un veille.",
			"Une tempête a brisé la lentille il y a neuf hivers. Il m'en manque %d éclats, tombés entre les rochers. Mes genoux n'y vont plus. Les tiens ?"],
		"en_cours": ["%d éclats, au bord de l'eau. Quand le soleil tape, ils font des arcs-en-ciel sur la pierre."],
		"reussite": ["Ils y sont tous… Regarde comme ça s'emboîte.", "À toi l'honneur. Monte l'escalier, tout en haut, et allume. Moi, je regarderai d'ici : je veux la voir comme la voient ceux qui rentrent."],
		"apres": ["Neuf hivers. J'avais oublié la couleur que ça donne à la mer.", "Si tu lis mes bouteilles, remets-les dans l'ordre. L'ordre, c'est celui où elles sont arrivées."]},
	"fioles_huile": {"titre": "L'huile des lanternes", "nombre": 4, "or": 220, "modele": "fiole_huile", "objet": "fiole d'huile", "taille": 0.6,
		"description": "Une fiole d'huile de lampe, encore pleine.",
		"proposition": ["Chut… Tu entends ? C'est lui. Le Veilleur.", "Tant que mes lanternes brûlent, il n'approche pas. Mais j'ai perdu %d fioles d'huile dans la vase.", "Tu irais les chercher ? Moi, je garde le feu."],
		"en_cours": ["Encore de l'huile… il m'en faut %d. Vite, la mèche fume."], "reussite": ["De la lumière pour tout l'hiver ! Tiens, c'est mérité."],
		"apres": ["Ses lanternes à lui te suivent. Fais-les passer derrière un arbre, elles s'y écrasent."]},
	"lingots_braise": {"titre": "Lingots de braise", "nombre": 4, "or": 260, "modele": "sac_minerai", "objet": "sac de minerai", "taille": 0.6,
		"description": "Un sac de minerai encore tiède.",
		"proposition": ["Henrik était mon maître. Le volcan lui a pris le cœur, et il en a mis un autre à la place.", "J'ai fui avec le minerai, mais j'ai lâché %d sacs dans la pente.", "Ramène-les et je te paie au prix du métal."],
		"en_cours": ["%d sacs, tout autour du cône. Ne traîne pas près de la lave."], "reussite": ["Tout y est. Avec ça, je rallume ma propre forge."],
		"apres": ["Quand Henrik frappe le sol, regarde en l'air : ce qui monte redescend."]},
	"vivres_glace": {"titre": "Vivres sous la neige", "nombre": 4, "or": 260, "modele": "vivres", "objet": "caisse de vivres", "taille": 0.8,
		"description": "Une caisse de vivres prise dans le givre.",
		"proposition": ["Notre navire est pris dans la glace depuis deux lunes.", "La tempête a dispersé %d caisses de vivres. Sans elles, on ne passera pas la semaine.", "Tu nous aides ?"],
		"en_cours": ["Il manque des caisses : %d en tout, éparpillées dans la neige."], "reussite": ["Du lard ! Des biscuits ! Tu nous sauves la vie."],
		"apres": ["Au printemps, on repart. S'il y a un printemps."]},
	"cerfs_volants": {"titre": "Les cerfs-volants perdus", "nombre": 5, "or": 380, "modele": "cerf_volant", "objet": "cerf-volant", "taille": 0.75,
		"places": [[-4.8, 20.0, -28.6], [-8.6, 21.0, 26.4], [-43.6, 23.0, -20.8], [-41.4, 15.0, 25.6], [2.4, 14.0, 3.2]],
		"description": "Un cerf-volant d'enfant, la queue prise dans l'herbe.",
		"proposition": ["Chaque enfant du Perchoir tresse son cerf-volant. On y écrit son nom, et le vent apprend à le dire.", "Mais Bise-Noire est venue avec ses flacons. Elle a pris le vent d'un coup, et les fils ont cassé.",
			"Il en manque %d. Ils sont retombés sur les pitons, là où nos ponts mènent. Tu nous les rapportes ?"],
		"en_cours": ["%d cerfs-volants. Regarde en haut, jamais en bas. C'est un conseil valable pour tout, ici."],
		"reussite": ["Celui-là, c'est à la petite Aure. Elle va pleurer, puis elle va courir. Merci, pied léger."],
		"apres": ["Bise-Noire annonce ses trombes au sol. Et si elle débouche un flacon près d'elle, cours à l'opposé, tout de suite."]},
	"bernacles": {"titre": "Ça la démange", "nombre": 5, "or": 360, "modele": "bernacle", "objet": "bernacle géante", "taille": 1.0,
		"places": [[-0.6, 11.3, -22.6], [-0.5, 11.6, 21.5], [22.1, 9.7, 14.4], [20.9, 9.3, -13.4], [-25.7, 8.9, -9.0]],
		"description": "Une bernacle grosse comme un tonneau, vissée dans la carapace.",
		"proposition": ["Parle doucement. Sous tes bottes, il y a quelqu'un. Elle s'appelle la Vieille Dormeuse, et elle dort depuis avant les cartes.", "Mais depuis la dernière lune, elle s'agite. Des bernacles géantes lui ont poussé sur le dos, là où elle ne peut pas se gratter.",
			"J'en ai compté %d. Arrache-les. Avec douceur : si elle éternue, on finit tous à la mer."],
		"en_cours": ["%d bernacles, sur les flancs de la carapace. Tu verras, elles te regardent un peu."],
		"reussite": ["Écoute… Tu entends ? Elle ronfle. C'est la plus belle chose que j'aie entendue depuis des semaines."],
		"apres": ["Maître Rabot lance ses disques d'écaille, et ils reviennent. Tout le monde regarde l'aller. Personne ne regarde le retour."]},
	"fioles_sable": {"titre": "Une heure de sable", "nombre": 5, "or": 340, "modele": "fiole_sable", "objet": "fiole de sable", "taille": 0.75,
		"description": "Une fiole où le sable s'entasse contre le bouchon.",
		"proposition": ["Avant, le sable tombait. Puis une cloche a sonné, loin au large, et il s'est mis à remonter.", "Depuis, le Marchand d'Heures passe chez nous. Il achète une heure de ta vie, il la met en fiole, et toi, tu ne sais plus laquelle.",
			"Le vent lui en a pris %d. Elles sont tombées dans les dunes. Rapporte-les : ce sont les nôtres."],
		"en_cours": ["%d fioles. Le sable y colle au bouchon, tu ne peux pas te tromper."],
		"reussite": ["Attends… oui. Celle-ci, c'est le matin où j'ai appris à nager. Merci. Merci !"],
		"apres": ["Le Marchand frappe comme une horloge : une heure après l'autre, en tournant. Compte, et tu passeras entre les coups."]},
	"medaillons_marins": {"titre": "Les médaillons des marins", "nombre": 5, "or": 320, "modele": "medaillon", "objet": "médaillon de marin", "taille": 1.0,
		"description": "Un médaillon gravé d'un prénom, à moitié effacé.",
		"proposition": ["Je ne pille pas les morts, moi. Je rends leurs affaires aux familles.", "Il reste %d médaillons quelque part entre les coques.", "Trouve-les, et ces marins-là rentreront un peu chez eux."],
		"en_cours": ["%d médaillons. Ils brillent faiblement, la nuit."], "reussite": ["Merci. Vraiment. Je connais cinq portes où l'on attendait ça."],
		"apres": ["L'Amiral, lui, ne veut pas rentrer. Il rejoue sa dernière bordée, encore et encore."]},
}

@export var id := "mycelia"


## Direction (dans l'île) d'un angle donné ; 0 = vers le centre du monde.
static func _direction(ile: String, angle: float) -> Vector2:
	var p: Vector2 = preload("res://scripts/iles.gd").ILES[ile]["position"]
	var base := Vector2(0, 1) if p.length() < 1.0 else -p.normalized()
	return base.rotated(deg_to_rad(angle))


## Place libre autour des autels du vent (positions dans scenes/world/autel_vent.gd, à changer ensemble).
const AUTELS_DU_VENT := {"depart": Vector3(19.5, -7, 4), "recif": Vector3(10, 14, 4), "perchoir": Vector3(-3, -26, 3.5)}


## Zones à laisser libres : Vector3(x, z, rayon) dans le repère de l'île.
## `grotte` : compter aussi l'entrée de la grotte (scripts/grottes.gd), laissée dans sa pente par le relief.
static func zones(ile: String, grotte := true) -> Array[Vector3]:
	var resultat: Array[Vector3] = []
	for lieu in LIEUX.get(ile, []):
		var p: Vector2 = _direction(ile, lieu["angle"]) * lieu["r"]
		resultat.append(Vector3(p.x, p.y, lieu["rayon"]))
	if STELES.has(ile):
		var s: Array = STELES[ile]
		var p := _direction(ile, s[1]) * float(s[2])
		resultat.append(Vector3(p.x, p.y, 9.0))
	if AUTELS_DU_VENT.has(ile):
		resultat.append(AUTELS_DU_VENT[ile])
	var fiche: Dictionary = preload("res://scripts/grottes.gd").GROTTES.get(ile, {})
	if grotte and fiche and not preload("res://scripts/royaumes.gd").DONNEES.has(ile):
		resultat.append(Vector3(fiche["entree"].x, fiche["entree"].y, 7.0))
	# Les pierres gravées et les portes anciennes (scripts/fouilles.gd).
	for chose: Array in preload("res://scripts/fouilles.gd").places(ile):
		var q: Vector2 = chose[0] if chose[0] is Vector2 else _direction(ile, chose[0][0]) * float(chose[0][1])
		resultat.append(Vector3(q.x, q.y, chose[1]))
	return resultat


func _ready() -> void:
	if STELES.has(id):
		var s: Array = STELES[id]
		var p := _direction(id, s[1]) * float(s[2])
		var stele := Epreuve.new()
		stele.name = "Stele"
		stele.id_regle = s[0]
		stele.rayon_cristaux = 2.8 if id == "ilot" else 7.5
		stele.position = Vector3(p.x, 0, p.y)
		stele.rotation.y = atan2(-p.x, -p.y)
		add_child(stele)
	for i in 3:
		await get_tree().physics_frame
	# On mesure tous les sols avant de poser quoi que ce soit.
	var a_poser := []
	for lieu in LIEUX.get(id, []):
		var c := _direction(id, lieu["angle"]) * float(lieu["r"])
		var repere := Transform3D(Basis(Vector3.UP, atan2(-c.x, -c.y)), Vector3(c.x, lieu.get("haut", 0.0), c.y))
		for e in lieu["elements"]:
			a_poser.append([e, _au_sol(repere * Vector3(e[1], 0, e[2])), repere])
		for p in lieu.get("pnj", []):
			a_poser.append([p, _au_sol(repere * Vector3(p["x"], 0, p["z"])), repere])
		if lieu.has("coffre"):
			var k: Array = lieu["coffre"]
			var ou := _au_sol(repere * Vector3(k[0], 0, k[1]))
			# Pas les pieds dans l'eau : on remonte vers le milieu de l'île.
			for i in 8:
				if ou.y > 0.6:
					break
				ou = _au_sol(Vector3(ou.x, 0, ou.z) * 0.96)
			a_poser.append([k, ou, repere])
	for quoi in a_poser:
		var lacet: float = quoi[2].basis.get_euler().y
		if quoi[0] is Dictionary:
			_habitant(quoi[0], quoi[1], lacet, quoi[2])
		elif quoi[0].size() == 3:
			var coffre: Node3D = load(COFFRE_SCENE).instantiate()
			coffre.recompense_or = quoi[0][2]
			coffre.drapeau = "coffre_lieu_" + id
			coffre.position = quoi[1]
			coffre.rotation.y = lacet
			add_child(coffre)
		else:
			_element(quoi[0], quoi[1], lacet)


## Le sol (en repère de l'île) sous un point.
func _au_sol(p: Vector3) -> Vector3:
	var g := to_global(p)
	var requete := PhysicsRayQueryParameters3D.create(g + Vector3.UP * 14.0, g + Vector3.DOWN * 10.0)
	var ignores: Array[RID] = []
	for n in get_tree().get_nodes_in_group("ennemi"):
		if n is CollisionObject3D:
			ignores.append(n.get_rid())
	requete.exclude = ignores
	var touche := get_world_3d().direct_space_state.intersect_ray(requete)
	return to_local(touche["position"]) if not touche.is_empty() else p


func _element(e: Array, lieu: Vector3, lacet: float) -> void:
	var tourne: float = lacet + deg_to_rad(e[4])
	if Accessoires.SORTES.has(e[0]):
		var objet := Accessoires.new()
		objet.sorte = e[0]
		objet.taille = e[3]
		objet.position = lieu
		objet.rotation.y = tourne
		add_child(objet)
		return
	match e[0]:
		"lave": _lave(lieu, e[3])
		_: _modele(e[0], lieu, e[3], tourne, not SANS_COLLISION.has(e[0]))


static func _chemin(court: String) -> String:
	var d: Array = DOSSIERS[court.get_slice(":", 0)]
	return d[0] + court.get_slice(":", 1) + d[1]


func _modele(court: String, lieu: Vector3, taille: float, tourne: float, collision: bool) -> void:
	var n := Node3D.new()
	n.set_script(ModeleImporte)
	n.par_hauteur = taille > 0.0
	n.longueur = absf(taille)
	n.collision = collision
	n.collision_exacte = true
	n.patine = Color(0.75, 0.68, 0.65) if id == "braisebec" else Color(0.64, 0.7, 0.7)
	n.gris = 0.7
	n.position = lieu
	n.rotation.y = tourne
	n.scene = load(_chemin(court))
	add_child(n)


func _lumiere(lieu: Vector3, couleur: Color, energie: float, portee: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = couleur
	l.light_energy = energie
	l.omni_range = portee
	l.position = lieu
	l.distance_fade_enabled = true
	l.distance_fade_begin = 60.0
	l.distance_fade_length = 20.0
	add_child(l)


func _maille(forme: Mesh, matiere: Material, t: Transform3D, solide := false) -> void:
	var m := MeshInstance3D.new()
	m.mesh = forme
	m.material_override = matiere
	m.transform = t
	add_child(m)
	if solide:
		m.create_convex_collision()


func _couleur(c: Color, lumiere := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	if lumiere > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = lumiere
	return m


func _lave(lieu: Vector3, rayon: float) -> void:
	var disque := CylinderMesh.new()
	disque.top_radius = rayon
	disque.bottom_radius = rayon * 1.05
	disque.height = 0.16
	disque.radial_segments = 28
	var m := ShaderMaterial.new()
	m.shader = load("res://scenes/world/lave.gdshader")
	m.set_shader_parameter("bruit", load("res://assets/textures/ecume.png"))
	_maille(disque, m, Transform3D(Basis(), lieu + Vector3.UP * 0.05))
	# Bourrelet de croûte refroidie : blocs scannés, noircis.
	var croute := {}
	for i in int(rayon * 11.0):
		var a := TAU * i / int(rayon * 11.0)
		var large := (0.34 + 0.2 * (i % 3)) * clampf(rayon * 0.5, 0.8, 1.2)
		var b := Nature.poser(self, "rock_moss_set_02", lieu + Vector3(cos(a), 0, sin(a)) * rayon * (1.0 + 0.06 * sin(i * 2.7)) + Vector3.DOWN * 0.08, a * 290.0, large, i * 5)
		b.visibility_range_end = 120.0
		for k in b.mesh.get_surface_count():
			var sien := b.mesh.surface_get_material(k) as BaseMaterial3D
			if sien:
				if not croute.has(sien):
					croute[sien] = sien.duplicate()
					croute[sien].albedo_color = Color(0.24, 0.21, 0.2)
				b.set_surface_override_material(k, croute[sien])
	_lumiere(lieu + Vector3.UP * 1.2, Color(1.0, 0.4, 0.12), 1.6, rayon * 4.0)
	# On se brûle si l'on y marche.
	var zone := Area3D.new()
	var forme := CollisionShape3D.new()
	var cylindre := CylinderShape3D.new()
	cylindre.radius = rayon * 0.95
	cylindre.height = 1.0
	forme.shape = cylindre
	zone.add_child(forme)
	zone.position = lieu + Vector3.UP * 0.4
	add_child(zone)
	var minuteur := Timer.new()
	minuteur.wait_time = 0.8
	minuteur.autostart = true
	zone.add_child(minuteur)
	minuteur.timeout.connect(func():
		for corps in zone.get_overlapping_bodies():
			if corps.is_in_group("joueur"):
				corps.subir_degats(8, zone.global_position))


## Un étal : comptoir, quatre poteaux, toile rayée et marchandises.
func _habitant(p: Dictionary, lieu: Vector3, lacet: float, repere: Transform3D) -> void:
	var pnj: Node3D = load(PNJ_SCENE).instantiate()
	if p.has("mission"):
		var m := _mission(p["mission"])
		pnj.set_script(load("res://scenes/pnj/donneur_mission.gd"))
		pnj.id_mission = p["mission"]
		pnj.titre_mission = m["titre"]
		pnj.compteur = p["mission"]
		pnj.nombre = m["nombre"]
		pnj.recompense = m["or"]
		pnj.lignes_proposition = PackedStringArray(m["proposition"])
		pnj.lignes_en_cours = PackedStringArray(m["en_cours"])
		pnj.lignes_reussite = PackedStringArray(m["reussite"])
		pnj.lignes_apres = PackedStringArray(m["apres"])
		pnj.condition = m.get("condition", "")
		pnj.lignes_condition = PackedStringArray(m.get("condition_lignes", []))
		_objets(p["mission"], m)
	elif p.has("boutique"):
		pnj.set_script(load("res://scenes/pnj/marchand.gd"))
		pnj.boutique = p["boutique"]
		pnj.accueil = PackedStringArray(p["accueil"])
	elif p.has("marche"):
		pnj.set_script(load("res://scenes/pnj/promeneur.gd"))
		var points := PackedVector3Array()
		for m in p["marche"]:
			points.append(repere.basis * Vector3(m[0], 0, m[1]))
		pnj.points = points
	pnj.name = "PNJ_" + String(p["nom"]).validate_node_name()
	pnj.nom = p["nom"]
	pnj.tenue = p["tenue"]
	pnj.lignes = PackedStringArray(p.get("lignes", []))
	pnj.position = lieu
	# Un personnage regarde vers -Z : on le tourne vers le centre de l'île.
	pnj.rotation.y = lacet + PI + deg_to_rad(p.get("rot", 180.0) - 180.0)
	add_child(pnj)


func _mission(cle: String) -> Dictionary:
	return MISSIONS[cle]


## Les objets d'une mission, éparpillés sur l'île à l'écart des lieux.
func _objets(mission: String, m: Dictionary) -> void:
	var rayon: float = preload("res://scripts/iles.gd").ILES[id]["rayon"]
	var libres := zones(id)
	# Sur une île sculptée : jamais sur un pic, une falaise ou dans une mare.
	var sol := get_parent().get_node_or_null("Plage")
	if sol and not sol.has_method("accessible"):
		sol = null
	var pas := 0
	for lieu: Array in m.get("places", []):
		_objet(mission, m, pas, _au_sol(Vector3(lieu[0], lieu[1], lieu[2])))
		pas += 1
	if pas > 0:
		return
	for i in m["nombre"]:
		var p := Vector2.ZERO
		while true:
			pas += 1
			p = Vector2.from_angle(pas * 2.4) * rayon * (0.68 + 0.12 * (pas % 2))
			if pas < 60 and sol and not sol.accessible(p.x, p.y):
				continue
			if pas > 60 or libres.all(func(z): return Vector2(z.x, z.y).distance_to(p) > z.z):
				break
		_objet(mission, m, i, Vector3(p.x, 1.0, p.y))


func _objet(mission: String, m: Dictionary, i: int, lieu: Vector3) -> void:
	var o := Node3D.new()
	o.set_script(preload("res://scenes/items/objet_mission.gd"))
	o.name = "Objet_%s_%d" % [mission, i]
	o.compteur = mission
	if String(m["modele"]).contains(":"):
		o.apparence = 3
		o.modele = load(_chemin(m["modele"]))
	else:
		o.dessin = m["modele"]
	o.hauteur_modele = m["taille"]
	o.nom_objet = m["objet"]
	o.description = m["description"]
	o.position = lieu
	o.coller_au_sol = not m.has("places")
	add_child(o)
