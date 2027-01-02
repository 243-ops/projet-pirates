extends RefCounted
## Le Royaume d'Orvelane, tout en données : lieux, bâtisses, habitants, camps et missions.
## Lu par scripts/royaume.gd. Un autre royaume = un autre fichier comme celui-ci + un sol sculpté.
##
## Un lieu : "centre" (x, z), "rayon", "rot" (degrés, facultatif : tourne tout le lieu).
##  "batisses" : [genre, x, z, degrés, réglages] — visibles de loin (façade vers +Z avant rotation).
##  "elements" : [modèle, x, z, taille, degrés] comme dans scripts/lieux.gd — construits quand on approche.
##  "pnj" (clé "vers" = point regardé), "coffre" [x, z, or], "objets" {mission: [[x, z]…]},
##  "ennemis" [[x, z, rôle]…], "chef" [x, z], "refuge" [x, z] = où l'on se réveille.

const NOM := "Orvelane"
const LAC := {"centre": Vector2(70, 92), "rayon": 46.0, "eau": 15.5}

## Le ponton du port : là où les bateaux accostent. QUAI : où l'on arrive en voyage.
const PONTON := {"zone": Rect2(-435, 30, 46, 12), "bout": Vector3(-431, 3.9, 40.8)}
const QUAI := Vector2(-366, 46)
## La tour du Mont Veilleur (scripts/fanal_royaume.gd).
const FANAL := Vector2(104, -121)
## Mission → drapeau qui la réussit, et lieu où aller.
const EXPLOITS := [["baron_ronce", "chef_orvelane"], ["fanal_rallume", "fanal_orvelane"]]
const LIEUX_DES_MISSIONS := {"fanal_rallume": "fanal", "baron_ronce": "abbaye"}
## Lieux sans nom sur la carte du monde (trop près d'un autre).
const SANS_NOM := ["place", "carrefour", "bergerie"]

const LIEUX := {
	"port": {"nom": "Port-Orvel, les quais", "court": "Port-Orvel", "centre": Vector2(-368, 40), "rayon": 24.0, "refuge": [2, 5],
		"batisses": [
			["quai", -21.5, 0, -90, {"longueur": 36.0, "profondeur": 5.0}],
			["ponton", -24, 0, -90, {"longueur": 42.0, "largeur": 4.0, "fond": 12.0}],
			["grue", -18.5, -11, -60, {}],
			["navire", -44, -5.2, 90, {"type": "brick"}],
			["maison", 2, -13, 15, {"v": 5}],
			["maison", 3, 15, 165, {"v": 1}],
		],
		"elements": [
			["q:Prop_Barrel", -16, -7, 1.1, 0], ["q:Prop_Barrel", -15, -8, 1.1, 40], ["v:Prop_Crate", -14, -6, 1.0, 12],
			["k:crate", -16, 9, 1.0, 20], ["k:crate-bottles", -15, 10.5, 1.0, -15], ["q:Prop_Bucket_Fishes", -17, 6, 0.6, 0],
			["q:Prop_Bucket_Fishes", -16.2, 5.2, 0.6, 70], ["q:Prop_Anchor", -9, -10, 1.7, 30], ["k:boat-row-small", -11, 12.5, -3.2, 60],
			["v:Prop_Wagon", -5, -7.5, 1.7, 80], ["etal", -7, 7.5, 2.6, 180], ["lampe", -17.5, 3.4, 3.2, 0], ["lampe", -17.5, -3.4, 3.2, 0],
			["lampe", 6, 4.5, 3.2, 0]],
		"pnj": [
			{"nom": "Eudes, maître du port", "tenue": "hommes/Suit", "x": -13, "z": 2.6, "vers": [-26, 0], "objectif": [-194, 6],
				"lignes": ["Halte, pavillon inconnu ! … Ah, tu paies ton amarrage en histoires ? Alors bienvenue en Orvelane.",
					"La route pavée mène à la place, puis au château. La régente, Maëlle, cherche des bras solides.",
					"Au sud, les moulins des Meules. À l'est, les ruches de Combe. Au nord, le Bois-Chuchotant… n'y va pas sans arme.",
					"J'ai marqué le château sur ta boussole. M pour ouvrir ta carte."]},
			{"nom": "Sidonie, la poissonnière", "tenue": "femmes/Worker", "x": -7, "z": 9.3, "vers": [-7, 2],
				"lignes": ["Maquereau du matin ! Il gigotait encore quand je me suis levée.", "Le grand feu du Mont Veilleur ? Éteint depuis trois hivers. Mon mari rentre à l'aveugle, les nuits de brume."]},
			{"nom": "Débardeur", "tenue": "hommes/Worker", "x": -14, "z": -3, "marche": [[0, 0], [16, 1], [16, 5], [0, 6]],
				"lignes": ["Pousse-toi, c'est lourd !"]},
		]},

	"place": {"nom": "Port-Orvel, la place", "centre": Vector2(-292, 36), "rayon": 38.0, "refuge": [0, 7],
		"ronde": {"rayon": 29.0, "nombre": 15, "graine": 7},
		"batisses": [
			["fontaine", 0, 0, 0, {}],
			["halle", 15, 13, 130, {"r": 8.0}],
			["boutique", -17, -16, 45, {"nom": "La Taverne du Grain Doré", "l": 11.0, "p": 8.0, "ambiance": "taverne", "r": 8.0}],
			["boutique", 13, -20, -30, {"nom": "Forge d'Orvel", "l": 9.0, "p": 7.0, "ambiance": "forge", "r": 7.0}],
			["logis", -21, 10, 115, {"id": "orvel", "nom": "La Demeure d'Orvel", "l": 10.0, "p": 8.0, "r": 7.5}],
		],
		"elements": [
			["etal", 14, 9, 2.6, 130], ["etal", 17, 15, 2.6, 130], ["v:Prop_Crate", 19, 11, 1.0, 20], ["q:Prop_Barrel", 12, 17, 1.1, 0],
			["v:Prop_Wagon", -13, 14, 1.7, 30], ["lampe", 5, 5, 3.4, 0], ["lampe", -5, 5, 3.4, 0], ["lampe", 5, -5, 3.4, 0], ["lampe", -5, -5, 3.4, 0],
			["q:Prop_Barrel", -10, -18, 1.1, 0], ["n:log_stack", 19, -14, 1.0, 40], ["n:pot_large", -9.5, -10, 0.8, 0], ["n:pot_large", -11.5, -8, 0.8, 0]],
		"pnj": [
			{"nom": "Hermance, l'aubergiste", "tenue": "femmes/Casual", "x": -19.3, "z": -18.3, "h": 0.12, "vers": [-14, -13],
				"lignes": ["Le Grain Doré ne sert plus que de la soupe claire : la bande des Ronces a volé la farine des Meules !", "Demande Perrine, au grand moulin. Elle ne décolère pas."]},
			{"nom": "Aldric, le forgeron d'Orvel", "tenue": "hommes/Worker", "x": 14.6, "z": -22.8, "h": 0.12, "vers": [12, -18], "boutique": "forge",
				"accueil": ["L'acier d'Orvelane, trempé dans l'eau du lac. Regarde, touche, achète."]},
			{"nom": "Philiberte, la drapière", "tenue": "femmes/Medieval", "x": 15.4, "z": 10.4, "vers": [6, 2], "boutique": "tailleur",
				"accueil": ["Lin des Meules, soie de Combe ! De quoi ne plus ressembler à un naufragé."]},
			{"nom": "Le crieur", "tenue": "hommes/Punk", "x": 4, "z": 3, "vers": [0, 12],
				"lignes": ["Oyez ! La régente offre une prime pour la tête du Baron Ronce !", "Oyez ! On cherche des nouvelles du fanal ! Oyez ! J'ai soif !"]},
			{"nom": "Badaude", "tenue": "femmes/Adventurer", "x": -8, "z": 3, "marche": [[0, 0], [2, 9], [14, 8], [13, -8], [3, -9]],
				"lignes": ["Tu as vu les vergers, derrière les Meules ? Au soleil couchant, on dirait de l'or."]},
			{"nom": "Portefaix", "tenue": "hommes/Farmer", "x": -9, "z": 9, "marche": [[0, 0], [18, 1], [22, -10], [8, -16]],
				"lignes": ["Trois sacs par jour, avant. Maintenant, je porte surtout ma fatigue."]},
		]},

	"chateau": {"nom": "Château d'Orvel", "centre": Vector2(-196, 0), "rayon": 40.0, "rot": -69.4, "refuge": [0, 16],
		"batisses": [
			["chatelet", 0, 26, 0, {"haut": 9.0}],
			["donjon", 0, -13, 0, {}],
			["tour_ronde", -26, 26, 0, {"haut": 13.0}], ["tour_ronde", 26, 26, 0, {"haut": 13.0}],
			["tour_ronde", -26, -26, 0, {"haut": 15.0}], ["tour_ronde", 26, -26, 0, {"haut": 15.0}],
			["courtine", -26, 26, 0, {"vers": [-7.5, 26]}], ["courtine", 7.5, 26, 0, {"vers": [26, 26]}],
			["courtine", 26, 26, 0, {"vers": [26, -26]}], ["courtine", 26, -26, 0, {"vers": [-26, -26]}], ["courtine", -26, -26, 0, {"vers": [-26, 26]}],
		],
		"elements": [
			["lampe", -5, 6, 3.4, 0], ["lampe", 5, 6, 3.4, 0], ["lampe", -5, 17, 3.4, 0], ["lampe", 5, 17, 3.4, 0],
			["n:statue_column", -9, 11, 3.6, 0], ["n:statue_column", 9, 11, 3.6, 0], ["v:Prop_Crate", -20, 18, 1.1, 10], ["v:Prop_Crate", -18.6, 19, 1.0, 40],
			["q:Prop_Cannon", 19, 19, 1.2, 180], ["q:Prop_Cannon", 15, 20, 1.2, 180], ["v:Prop_Wagon", -19, 8, 1.7, 100], ["q:Prop_Barrel", 21, 8, 1.1, 0],
			["q:Prop_Barrel", 20, 9.2, 1.1, 0], ["n:pot_large", -3.6, -1.6, 0.9, 0], ["n:pot_large", 3.6, -1.6, 0.9, 0]],
		"coffre": [20, -18, 220],
		"pnj": [
			{"nom": "Maëlle d'Orvel, la régente", "tenue": "femmes/Medieval", "x": 0, "z": 2.5, "vers": [0, 20], "mission": "baron_ronce"},
			{"nom": "Garde du château", "tenue": "femmes/Soldier", "x": -3.6, "z": 30, "vers": [-3.6, 40],
				"lignes": ["Garde ton arme au fourreau dans la cour, et tout ira bien."]},
			{"nom": "Garde de la porte", "tenue": "hommes/Swat", "x": 3.6, "z": 30, "vers": [3.6, 40],
				"lignes": ["Les Ronces ? Ils sont dans le bois, au nord. On manque de bras pour les déloger."]},
			{"nom": "Écuyère", "tenue": "femmes/Adventurer", "x": -10, "z": 6, "marche": [[0, 0], [2, 13], [19, 13], [20, 2]],
				"lignes": ["De la tour, par temps clair, on voit jusqu'à la mer des Sept Épaves. Enfin… c'est ce que dit la garde."]},
		]},

	"meules": {"nom": "Les Meules", "centre": Vector2(-60, 232), "rayon": 48.0, "refuge": [0, 6],
		"ronde": {"rayon": 21.0, "nombre": 8, "graine": 3},
		"batisses": [
			["moulin", -34, -16, 200, {"r": 11.0}], ["moulin", 6, -38, 200, {"r": 11.0}], ["moulin", 34, 20, 230, {"r": 11.0}],
			["halle", -30, 20, 60, {"r": 8.0}],
			["bottes", -10, 33, 20, {"nombre": 4, "r": 4.0}], ["bottes", -2, 36, -10, {"nombre": 3, "r": 4.0}], ["bottes", 26, -20, 70, {"nombre": 3, "r": 4.0}],
		],
		"elements": [
			["v:Prop_Wagon", -5, 5, 1.7, 45], ["puits", 0, 0, 1.0, 0], ["lampe", 7, 7, 3.2, 0], ["lampe", -8, -6, 3.2, 0], ["v:Prop_Crate", -28, 17, 1.0, 5],
			["v:Prop_Crate", -31, 23, 1.0, 30], ["n:crop_pumpkin", 9, 3, 0.6, 0], ["n:crop_pumpkin", 10, 4.4, 0.5, 50], ["n:log_stack", -14, -9, 1.0, 20], ["q:Prop_Barrel", 5, -28, 1.1, 0]],
		"coffre": [36, 30, 90],
		"pnj": [
			{"nom": "Perrine, la meunière", "tenue": "femmes/Worker", "x": 3, "z": -30, "vers": [-4, -14], "mission": "grain_vole"},
			{"nom": "Gaston, le faucheur", "tenue": "hommes/Farmer", "x": -8, "z": 28, "vers": [0, 0],
				"lignes": ["Les blés sont hauts, cette année. Encore faut-il quelqu'un pour garder les sacs.", "Le vent tourne au nord quand la bande des Ronces descend. Ça ne rate jamais."]},
			{"nom": "Lisette", "tenue": "femmes/Casual", "x": 4, "z": 4, "marche": [[0, 0], [-10, 3], [-14, -6], [-3, -12]],
				"lignes": ["Tu sais compter les tours d'un moulin ? Moi, j'arrive jusqu'à cent."]},
		]},

	"combe": {"nom": "Combe-aux-Ruches", "centre": Vector2(262, 118), "rayon": 42.0, "refuge": [0, 5],
		"ronde": {"rayon": 19.0, "nombre": 7, "graine": 11},
		"batisses": [
			["ruche", -30, -8, 80, {"nombre": 4, "r": 4.0}], ["ruche", -28, 8, 100, {"nombre": 4, "r": 4.0}], ["ruche", -8, 32, 170, {"nombre": 5, "r": 4.0}],
			["ruche", 8, 33, 190, {"nombre": 4, "r": 4.0}], ["ruche", 30, 14, 250, {"nombre": 4, "r": 4.0}], ["ruche", 31, -4, 270, {"nombre": 3, "r": 4.0}],
		],
		"elements": [
			["puits", 0, 0, 1.0, 0], ["etal", 6, 6, 2.6, 220], ["lampe", -6, 5, 3.2, 0], ["lampe", 5, -7, 3.2, 0], ["n:pot_large", 4, 8, 0.8, 0], ["n:pot_small", 5, 8.6, 0.5, 0],
			["v:Prop_Crate", 9, 6, 1.0, 10], ["n:log_stack", -12, -8, 1.0, 60], ["m:Flower_3_Group", -20, -3, 1.0, 0], ["m:Flower_4_Group", -21, 2, 1.0, 0], ["m:Flower_3_Group", -3, 25, 1.0, 0],
			["m:Flower_4_Group", 2, 26, 1.0, 0], ["m:Flower_3_Group", 23, 6, 1.0, 0]],
		"coffre": [-34, 16, 90],
		"objets": {"miel_dore": [[-33, -2], [-24, 21], [1, 37], [22, 27], [35, 5], [25, -20]]},
		"pnj": [
			{"nom": "Tobias, l'apiculteur", "tenue": "hommes/Farmer", "x": -21, "z": 0, "vers": [-8, 0], "mission": "miel_dore"},
			{"nom": "Mère Capucine", "tenue": "femmes/Medieval", "x": 6.4, "z": 8, "vers": [0, 0], "boutique": "tailleur", "accueil": ["Cire, soie, fil de lin. Et un conseil gratuit : ne cours pas près des ruches."]},
			{"nom": "Colas", "tenue": "hommes/Casual_2", "x": -4, "z": -4, "marche": [[0, 0], [9, 1], [9, 9], [-1, 10]], "lignes": ["Bzz ! … Je t'ai eu."]},
		]},

	"ronces": {"nom": "Le camp des Ronces", "centre": Vector2(-88, -205), "rayon": 27.0,
		"batisses": [["palissade", 0, 0, 0, {"rayon": 21.0, "ouvertures": [-1.01, 0.155, -2.64], "r": 0.0}]],
		"elements": [
			["feu", 0, 0, 1.2, 0], ["n:tent_detailedOpen", 9, -9, 2.6, 225], ["n:tent_detailedClosed", 13, 1, 2.6, 270], ["n:tent_smallOpen", 3, -14, 2.1, 190], ["n:tent_smallOpen", 9, 10, 2.1, 320],
			["v:Prop_Crate", 13, -5, 1.1, 10], ["v:Prop_Crate", 12, -6.5, 1.0, 50], ["q:Prop_Barrel", 14.5, -3.6, 1.1, 0], ["n:log_stack", -8, 12, 1.1, 40], ["n:stump_round", 2.6, 2, 0.6, 0],
			["n:stump_round", -2.4, 2.2, 0.6, 0], ["k:flag-pirate-high", -12, 4, 5.0, 0], ["v:Prop_Wagon", -13, -6, 1.7, 30]],
		"coffre": [15, -9, 160],
		"objets": {"grain_vole": [[11.4, -3.4], [15.5, 2.8], [4.5, -10.5], [-13, -9.5], [6.5, 12.5]]},
		"ennemis": [[-4, 6, "bretteur"], [5, 5, "bretteur"], [7, -4, "tireur"], [-5, -7, "brute"], [-9, 0, "tireur"], [3, -8, "bretteur"]]},

	"abbaye": {"nom": "L'abbaye aux Ronces", "centre": Vector2(-150, -318), "rayon": 27.0, "rot": 28.0,
		"batisses": [["abbaye", 0, -9, 0, {}], ["ronces", 0, 2, 0, {"rayon": 21.0, "nombre": 40}]],
		"elements": [["feu", -5, 9, 1.0, 0], ["feu", 6, 10, 1.0, 0], ["n:statue_columnDamaged", -11, 7, 3.4, 20], ["n:statue_head", 12, 8, 2.0, 200], ["q:Prop_Chest_Gold", 1.4, -19.6, 1.0, 0], ["q:Prop_GoldBag", -1.6, -17, 0.7, 0]],
		"coffre": [0, -15, 350],
		"ennemis": [[-9, 14, "bretteur"], [9, 14, "tireur"]],
		"chef": [0, 10]},

	"fanal": {"nom": "Le Mont Veilleur", "centre": Vector2(104, -118), "rayon": 17.0, "refuge": [4, 9],
		"batisses": [["fanal", 0, -3, 0, {}]],
		"elements": [["n:log_stackLarge", -8, 4, 1.6, 30], ["q:Prop_Barrel", 6, 3, 1.1, 0], ["q:Prop_Barrel", 7, 4, 1.1, 0], ["n:tent_smallClosed", 9, 8, 2.0, 240], ["lampe", 3, 6, 3.2, 0]],
		"coffre": [-9, -7, 140],
		"pnj": [{"nom": "Solène, la veilleuse", "tenue": "femmes/Witch", "x": 4.5, "z": 6.5, "vers": [0, 14], "mission": "fanal_rallume"}]},

	"carrefour": {"court": "", "nom": "La Croisée des Quatre-Vents", "centre": Vector2(22, -30), "rayon": 14.0, "refuge": [3, 3],
		"batisses": [["maison", -9, 9, 140, {"v": 2}]],
		"elements": [["n:sign", 3, 3, 1.7, 45], ["v:Prop_Wagon", 6, 8, 1.7, 110], ["lampe", -3, 3, 3.2, 0], ["feu", 8, 4, 0.8, 0], ["n:log_large", 9.4, 6, 0.6, 30]],
		"pnj": [{"nom": "Octave, le colporteur", "tenue": "hommes/Adventurer", "x": 6, "z": 4.6, "vers": [0, 0], "objectif": [104, -110],
			"lignes": ["Port-Orvel à l'ouest, les ruches à l'est, le grain au sud, les ennuis au nord. Facile.", "Et la montagne, partout où tu regardes. Le chemin du fanal part derrière la crête, je te le marque.",
				"Solène vit seule là-haut. Elle ne parle qu'à ceux qui aident les villages."]}]},

	"bergerie": {"nom": "La bergerie du bout du pré", "centre": Vector2(150, 260), "rayon": 14.0,
		"batisses": [["maison", 0, -6, 0, {"v": 4}], ["bottes", 8, -3, 60, {"nombre": 2, "r": 3.0}]],
		"elements": [["n:fence_simple", -6, 6, 1.0, 0], ["n:fence_simple", -4, 6, 1.0, 0], ["n:fence_simple", 4, 6, 1.0, 0], ["n:log_stack", -7, -3, 1.0, 80], ["feu", 3, 3, 0.8, 0]],
		"coffre": [-8, -9, 120],
		"ennemis": [[-3, 3, "bretteur"], [4, 5, "tireur"], [0, 8, "bretteur"]]},
}

## Rues bordées de maisons : points (repère du royaume), espacement, écart à la route.
const RUES := [
	{"points": [[-352, 40], [-318, 38]], "pas": 11.0, "ecart": 9.0, "graine": 1},
	{"points": [[-262, 26], [-238, 16]], "pas": 11.0, "ecart": 9.5, "graine": 2},
	{"points": [[-297, 66], [-286, 104]], "pas": 11.5, "ecart": 9.0, "graine": 3},
	{"points": [[-296, 2], [-296, -4], [-280, -40]], "pas": 11.5, "ecart": 9.0, "graine": 4},
	{"points": [[-262, 60], [-215, 72]], "pas": 13.0, "ecart": 9.0, "graine": 5},
]

## Tracé des routes, identique à celui de outils/sculpter_royaume.py (sert à la carte et à placer les maisons).
const ROUTES := [
	[[-384, 40], [-350, 40], [-322, 38], [-292, 36]],
	[[-292, 36], [-262, 60], [-232, 54], [-222, 26], [-196, 0]],
	[[-292, 36], [-300, 70], [-286, 104]],
	[[-292, 36], [-296, -4], [-280, -40]],
	[[-286, 104], [-230, 160], [-150, 205], [-60, 232]],
	[[-262, 60], [-190, 78], [-110, 30], [-40, -8], [22, -30]],
	[[-60, 232], [-30, 160], [-32, 80], [-40, -8]],
	[[22, -30], [90, 0], [150, 62], [210, 92], [262, 118]],
	[[-60, 232], [40, 250], [150, 260], [220, 200], [262, 118]],
	[[-280, -40], [-240, -110], [-160, -160], [-88, -205]],
	[[-88, -205], [-110, -262], [-150, -318]],
	[[-40, -8], [-70, -90], [-88, -205]],
	[[22, -30], [60, -62], [130, -44], [205, -52], [262, -92], [276, -160], [238, -216], [176, -236], [112, -214], [74, -166], [104, -118]],
]

const MISSIONS := {
	"grain_vole": {"titre": "Le grain volé", "nombre": 5, "or": 240, "condition": "", "modele": "q:Prop_GoldBag", "taille": 0.85, "objet": "sac de grain",
		"description": "Un sac marqué d'une aile de moulin. Il vient des Meules.",
		"proposition": ["Tu vois mes trois moulins ? Ils tournent à vide !", "La bande des Ronces m'a pris %d sacs de grain. Leur camp est dans le Bois-Chuchotant, au nord.", "Rapporte-les, et je te paie mieux que la régente."],
		"en_cours": ["Il me faut les %d sacs. Suis la route du nord depuis le grand carrefour, jusqu'à la palissade."],
		"reussite": ["Mes sacs ! Et même pas percés !", "Tiens, tu l'as gagné. Ce soir, tout Port-Orvel mangera du pain."],
		"apres": ["Entends-tu ? Les meules chantent de nouveau.", "Si tu montes au Mont Veilleur, dis à Solène que je lui garde une miche."]},
	"miel_dore": {"titre": "Le miel doré", "nombre": 6, "or": 220, "condition": "", "modele": "n:pot_small", "taille": 0.55, "objet": "pot de miel doré",
		"description": "Un pot encore tiède. Le miel d'Orvelane brille un peu, dans le noir.",
		"proposition": ["Doucement… elles n'aiment pas les gens pressés.", "J'ai laissé %d pots se remplir près des ruches, et mes genoux ne veulent plus se plier.", "Fais le tour du village et ramasse-les, tu veux bien ?"],
		"en_cours": ["%d pots, autour du village, chacun près d'un groupe de ruches."],
		"reussite": ["Quelle couleur ! Les abeilles ont travaillé tout l'été pour ça.", "Voici ta part. Et un secret : la cire de Combe brûle même sous la pluie."],
		"apres": ["Solène, là-haut, aurait bien besoin de notre cire pour son feu."]},
	"fanal_rallume": {"titre": "Rallumer le fanal", "nombre": 1, "or": 300, "condition": "mission:grain_vole,mission:miel_dore",
		"condition_lignes": ["Le fanal ? Il lui faut de la cire et des bras. Et moi, il me faut des nouvelles d'en bas.", "Aide d'abord Perrine aux Meules et Tobias à Combe-aux-Ruches. S'ils te font confiance, moi aussi."],
		"proposition": ["Perrine et Tobias m'ont parlé de toi. La cire est arrivée, le bois est sec.", "Il ne manque qu'une main pour jeter la torche. Les miennes tremblent trop.", "Va à la porte du fanal et allume-le. Que toute la mer le voie !"],
		"en_cours": ["La porte est juste derrière moi. Vas-y, allume-le !"],
		"reussite": ["Regarde ! Regarde comme il est beau…", "Trois hivers que j'attendais ça. Prends ceci, et reviens la nuit : c'est là qu'il parle le mieux."],
		"apres": ["Cette nuit, trois voiles sont rentrées sans se perdre. Trois !"]},
	"baron_ronce": {"titre": "Le Baron Ronce", "nombre": 1, "or": 500, "condition": "mission:grain_vole",
		"condition_lignes": ["Bienvenue au château d'Orvel. Je veille sur ce trône vide en attendant mieux.", "Une bande tient la forêt et affame les villages. Je ne peux confier leur chef qu'à quelqu'un d'éprouvé.", "Commence par Perrine, la meunière, au sud. Si tu lui rends son grain, reviens me voir."],
		"proposition": ["Perrine ne tarit pas d'éloges. Alors voici la vraie besogne.", "Le chef des Ronces se fait appeler Baron. Il campe dans la vieille abbaye, au fond du Bois-Chuchotant.", "Ses ronces obéissent à sa voix. Bats-le, et le royaume te devra une fière chandelle."],
		"en_cours": ["L'abbaye est au nord, plus loin que le camp des Ronces. Quand la terre rougit sous tes pieds, bouge !"],
		"reussite": ["Le Baron est tombé ? Alors la forêt respire enfin.", "Au nom d'Orvelane, reçois cette bourse. Tu seras toujours chez toi à cette table."],
		"apres": ["Le royaume est grand, et le trône toujours vide. Mais ça, c'est une autre histoire."]},
}
