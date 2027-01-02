extends RefCounted
## Le Royaume de Valcendre, pays des maîtres forgerons, en gradins au pied de ses volcans. Tout en données, lu par scripts/royaume.gd
## (mêmes règles que scripts/orvelane.gd). Sol sculpté par outils/sculpter_valcendre.py : PLATS et ROUTES y sont recopiés.
## Ce qui n'existe qu'ici (lave, viaduc de feu, évents, aqueduc) est dans scripts/decor_valcendre.gd, les bâtisses dans batisses_valcendre.gd.

const NOM := "Valcendre"
const PONTON := {"zone": Rect2(-413, -80, 46, 12), "bout": Vector3(-409, 3.9, -69.2)}
const QUAI := Vector2(-343, -64)
const EXPLOITS := [["marteleur", "chef_valcendre"]]
const LIEUX_DES_MISSIONS := {"events_valcendre": "events", "marteleur": "repaire"}
const SANS_NOM := ["place", "carrefour", "clos", "events"]
const DECOR := "res://scripts/decor_valcendre.gd"
## Là où ni arbre ni rocher ne pousse : cratère, cônes, et la coulée.
const ZONES_NUES := [Vector3(150, -40, 62), Vector3(28, -262, 20), Vector3(292, 142, 18), Vector3(190, -76, 18), Vector3(208, -94, 18), Vector3(228, -114, 18),
	Vector3(250, -138, 18), Vector3(273, -155, 18), Vector3(296, -172, 18), Vector3(319, -189, 18), Vector3(342, -206, 18), Vector3(371, -226, 18)]
const TERRAIN := {"roche_teinte": Color(0.5, 0.46, 0.45), "sable_teinte": Color(0.3, 0.28, 0.28), "pre_teinte": Color(0.86, 0.9, 0.68),
	"altitude_cendre": 80.0, "altitude_neige": 400.0, "terrasses": 1.0}
const FORET := {"bas": [12, 14, 13, 4, 12, 2], "haut": [5, 6, 12, 7], "morts": [9, 10], "graine": 41, "vignes": true}
const COULEURS_CARTE := {"pre": Color(0.62, 0.55, 0.31), "haut": Color(0.36, 0.31, 0.29), "sommet": Color(0.2, 0.18, 0.18), "plage": Color(0.33, 0.3, 0.3), "champ": Color(0.45, 0.58, 0.34)}
const COULEURS_MAQUETTE := {"fond": Color(0.13, 0.27, 0.27), "pre": Color(0.34, 0.33, 0.13), "pre_sec": Color(0.46, 0.38, 0.17), "champ": Color(0.27, 0.42, 0.14), "roche": Color(0.24, 0.21, 0.2),
	"sommet": Color(0.12, 0.105, 0.11), "plage": Color(0.25, 0.235, 0.23)}
const PALETTE := {"batisses": "res://scripts/batisses_valcendre.gd", "pierre": Color(0.47, 0.44, 0.44), "claire": Color(0.86, 0.72, 0.56), "crepi": Color(1.0, 0.86, 0.7),
	"toit": Color(0.62, 0.4, 0.3), "tuiles": Color(0.5, 0.42, 0.37), "drap": Color(0.42, 0.07, 0.05), "metal": Color(0.72, 0.4, 0.2),
	"drapeau": [Color(0.38, 0.05, 0.03), Color(0.9, 0.5, 0.14)], "motif": "marteau"}
const MAISONS := [[6.4, 6.0, 3.2, true, Color(0.8, 0.5, 0.38)], [6.0, 6.0, 5.8, true, Color(0.72, 0.44, 0.34)], [6.2, 6.0, 5.8, true, Color(0.9, 0.56, 0.4)],
	[6.0, 6.0, 5.8, true, Color(0.62, 0.42, 0.36)], [6.4, 6.0, 3.2, true, Color(0.86, 0.48, 0.34)], [6.2, 6.0, 5.8, false, Color(0.74, 0.5, 0.42)]]

const VOLCAN := Vector2(150, -40)
const CRATERE := 33.0
const COULEE := [Vector2(168, -56), Vector2(206, -92), Vector2(250, -138), Vector2(296, -172), Vector2(342, -206), Vector2(400, -246)]
## Le Chéneau de feu : du flanc du cratère au palais-forge (x, hauteur de la lave, z).
const CHENEAU := [Vector3(40, 86.0, -34), Vector3(-95, 57.0, -30)]
## L'aqueduc des Cent-Marches (eau de la montagne vers les norias).
const AQUEDUC := [Vector3(44, 31.0, 176), Vector3(22, 26.5, 206)]
## Évents de vapeur bouchés (mission « events_valcendre »).
const EVENTS := [Vector3(70, 0, 76), Vector3(36, 0, 40), Vector3(74, 0, 48)]

const LIEUX := {
	"port": {"nom": "Port-Tison", "court": "Port-Tison", "centre": Vector2(-345, -70), "rayon": 24.0, "refuge": [2, 6],
		"batisses": [
			["brasero", -17.5, 3.4, 0, {"r": 0.8}], ["brasero", -17.5, -3.4, 0, {"r": 0.8}], ["brasero", 7, 4.5, 0, {"r": 0.8}], ["brasero", 7, -4.5, 0, {"r": 0.8}],
			["quai", -22, 0, -90, {"longueur": 40.0, "profondeur": 5.0}],
			["ponton", -24.5, 0, -90, {"longueur": 42.0, "largeur": 4.0, "fond": 12.0}],
			["grue", -19, -12, -60, {}],
			["navire", -44.5, -5.2, 90, {"type": "brick"}],
			["fournaise", 1, -19, 20, {"r": 6.0}],
			["maison", 2, 20, 180, {"v": 1}], ["maison", 13, 19, 190, {"v": 3}], ["maison", 15, -18, 0, {"v": 5}],
		],
		"elements": [
			["q:Prop_Barrel", -16, -7, 1.1, 0], ["q:Prop_Barrel", -15, -8.4, 1.1, 40], ["v:Prop_Crate", -14, -6, 1.0, 12], ["v:Prop_Crate", -13.4, -7.2, 0.9, 50],
			["v:Prop_Crate", -16, 9, 1.0, 20], ["v:Prop_Crate", -15, 10.6, 1.1, -15], ["q:Prop_Anchor", -9, -11, 1.7, 30], ["q:Prop_Anchor", -11, 14, 1.5, 200],
			["v:Prop_Wagon", -5, -8, 1.7, 80], ["v:Prop_Wagon", -7, 10, 1.7, 20]],
		"pnj": [
			{"nom": "Casimir, maître du port", "tenue": "hommes/Suit", "x": -13, "z": 2.6, "vers": [-26, 0], "objectif": [-262, -40],
				"lignes": ["Bienvenue à Port-Tison ! Ici, même la marée rentre chaude.", "La cité monte devant toi, gradin par gradin. Tout en haut, le palais-forge des Maîtres.",
					"Au nord, la carrière, tenue par les Scorieux. Au sud, les rizières des Cent-Marches et les bains.", "Et ce fil rouge dans le ciel ? C'est le Chéneau de feu. Il amène la lave jusqu'aux fours. Ne te penche pas."]},
			{"nom": "Bertille, la pesandière", "tenue": "femmes/Worker", "x": -8, "z": 7.4, "vers": [-8, 0],
				"lignes": ["Une ancre de Valcendre pèse une fois et demie les autres. Et elle dure trois vies.", "Avant, dix navires par jour. Depuis que nos marteaux ont disparu, on compte les mouettes."]},
			{"nom": "Débardeur", "tenue": "hommes/Worker", "x": -14, "z": -3, "marche": [[0, 0], [16, 1], [16, 5], [0, 6]], "lignes": ["Attention, c'est du lingot !"]},
		]},

	"place": {"nom": "Enclumont", "centre": Vector2(-270, -40), "rayon": 38.0, "refuge": [0, 8],
		"batisses": [
			["brasero", 6, 6, 0, {"r": 0.8}], ["brasero", -6, 6, 0, {"r": 0.8}], ["brasero", 6, -6, 0, {"r": 0.8}], ["brasero", -6, -6, 0, {"r": 0.8}], ["brasero", 20, 4.6, 0, {"r": 0.8}], ["brasero", 20, -4.6, 0, {"r": 0.8}],
			["fontaine", 0, 0, 0, {}],
			["jacquemart", 25, 0, -90, {"r": 4.5}],
			["boutique", 20, -20, -48, {"nom": "Aux Trois Enclumes", "l": 9.0, "p": 7.0, "ambiance": "forge", "r": 7.0}],
			["boutique", -11, 24, 155, {"nom": "La Taverne du Soufflet", "l": 11.0, "p": 8.0, "ambiance": "taverne", "r": 8.0}],
			["fournaise", -21, 3, 98, {"r": 6.0}],
			["fournaise", -8, -25, 18, {"r": 6.0}],
			["halle", 24, 18, 232, {"r": 7.0}],
		],
		"elements": [
			
			["etal", 17, 12, 2.6, 232], ["etal", -13, -14, 2.6, 45], ["etal", 14, -8, 2.6, -60], ["v:Prop_Crate", 19, 19, 1.0, 20], ["q:Prop_Barrel", 21, 14, 1.1, 0], ["q:Prop_Barrel", -4, 20, 1.1, 0],
			["v:Prop_Wagon", -14, 12, 1.7, 30], ["v:Prop_Wagon", -2, -19, 1.7, 110], ["n:log_stack", -14, -23, 1.0, 20], ["v:Prop_Crate", -15, -3, 1.0, 5], ["v:Prop_Crate", -15.4, -4.3, 0.9, 40],
			["n:pot_large", 13, -14, 0.8, 0], ["n:statue_column", 19, 8, 3.2, 0], ["n:statue_column", 19, -8, 3.2, 0]],
		"pnj": [
			{"nom": "Ferréol, le maître-fondeur", "tenue": "hommes/Worker", "x": -18.6, "z": 5.6, "h": 0.25, "vers": [0, 3], "mission": "marteaux_voles"},
			{"nom": "Ermeline, l'armurière", "tenue": "femmes/Worker", "x": 21.8, "z": -22.0, "h": 0.12, "vers": [16, -16], "boutique": "forge",
				"accueil": ["Trempe à l'eau de brume, deux fois. Après ça, c'est le rocher qui s'ébrèche."]},
			{"nom": "Gaspardine, l'aubergiste", "tenue": "femmes/Casual", "x": -12.2, "z": 26.4, "h": 0.12, "vers": [-9, 19],
				"lignes": ["Soupe de pois au piment, servie dans le casque du client. C'est la coutume.", "Ceux de la carrière, les Scorieux ? Des apprentis renvoyés. Ils ont pris nos marteaux pour qu'on sache ce que c'est, de ne plus forger."]},
			{"nom": "Aubertin, le tailleur de cuir", "tenue": "hommes/Suit_catogan", "x": 15.6, "z": 10.6, "vers": [6, 2], "boutique": "tailleur",
				"accueil": ["Tabliers, gants, capes à l'épreuve des étincelles. Le reste, je le couds aussi."]},
			{"nom": "Nuée, l'apprentie", "tenue": "femmes/Punk", "x": 4, "z": 4, "vers": [0, 14],
				"lignes": ["Tu entends le bonhomme de cuivre ? Trois coups, et toute la ville lève la tête.", "Un jour, mon poinçon sera gravé là-haut, sous la rosace. Promis."]},
			{"nom": "Forgeron", "tenue": "hommes/Farmer", "x": -9, "z": 9, "marche": [[0, 0], [18, 1], [20, -14], [6, -17]], "lignes": ["Sans mon marteau, mes mains s'ennuient."]},
			{"nom": "Porteuse de charbon", "tenue": "femmes/Adventurer", "x": 8, "z": 12, "marche": [[0, 0], [-16, -2], [-18, -18], [-2, -20]], "lignes": ["Noir dessus, rouge dedans. Le charbon, pas moi !"]},
		]},

	"chateau": {"nom": "Le palais-forge des Maîtres", "centre": Vector2(-116, -30), "rayon": 40.0, "rot": -90.0, "refuge": [0, 16],
		"batisses": [
			["brasero", -5, 8, 0, {"r": 0.8}], ["brasero", 5, 8, 0, {"r": 0.8}], ["brasero", -5, 18, 0, {"r": 0.8}], ["brasero", 5, 18, 0, {"r": 0.8}],
			["chatelet", 0, 26, 0, {"haut": 9.0}],
			["forge_royale", 0, -11, 0, {}],
			["tour_ronde", -26, 26, 0, {"haut": 12.0}], ["tour_ronde", 26, 26, 0, {"haut": 12.0}],
			["tour_ronde", -26, -26, 0, {"haut": 15.0}], ["tour_ronde", 26, -26, 0, {"haut": 15.0}],
			["courtine", -26, 26, 0, {"vers": [-7.5, 26]}], ["courtine", 7.5, 26, 0, {"vers": [26, 26]}],
			["courtine", 26, 26, 0, {"vers": [26, -26]}], ["courtine", 26, -26, 0, {"vers": [-26, -26]}], ["courtine", -26, -26, 0, {"vers": [-26, 26]}],
		],
		"elements": [
			
			["n:statue_column", -10, 12, 3.6, 0], ["n:statue_column", 10, 12, 3.6, 0], ["v:Prop_Crate", -20, 18, 1.1, 10], ["v:Prop_Crate", -18.6, 19, 1.0, 40],
			["q:Prop_Cannon", 19, 19, 1.2, 180], ["q:Prop_Cannon", 15, 20, 1.2, 180], ["v:Prop_Wagon", -19, 8, 1.7, 100], ["q:Prop_Barrel", 21, 8, 1.1, 0], ["q:Prop_Barrel", 20, 9.2, 1.1, 0]],
		"coffre": [21, -19, 240],
		"pnj": [
			{"nom": "Honorine Braseval, la doyenne des Maîtres", "tenue": "femmes/Medieval", "x": 0, "z": 4.5, "vers": [0, 20], "mission": "marteleur"},
			{"nom": "Gardienne du feu", "tenue": "femmes/Soldier", "x": -3.6, "z": 30, "vers": [-3.6, 40],
				"lignes": ["La cour est ouverte à tous. Les fours, à ceux qui gardent leurs sourcils."]},
			{"nom": "Gardien du feu", "tenue": "hommes/Swat", "x": 3.6, "z": 30, "vers": [3.6, 40],
				"lignes": ["Ici, pas de roi depuis vingt ans. Les Maîtres votent. Enfin… ils crient, et on compte."]},
			{"nom": "Petit-Louis, le souffleur", "tenue": "hommes/Casual_2", "x": -10, "z": 8, "marche": [[0, 0], [2, 11], [19, 11], [20, 2]],
				"lignes": ["À chaque règne, on fond l'ancienne couronne pour couler la nouvelle. C'est toujours le même or."]},
		]},

	"marches": {"nom": "Les Cent-Marches", "centre": Vector2(10, 218), "rayon": 40.0, "refuge": [0, 6],
		"batisses": [
			["noria", 22, -12, 200, {"r": 7.0}], ["noria", -24, 12, 80, {"r": 7.0}],
			["halle", -16, -16, 45, {"r": 7.0}],
			["maison", 10, 21, 200, {"v": 2}], ["maison", -4, 24, 170, {"v": 0}], ["maison", 24, 10, 245, {"v": 4}], ["maison", 2, -25, 5, {"v": 1}], ["maison", -24, -6, 75, {"v": 0}],
			["bottes", 15, -21, 20, {"nombre": 3, "r": 3.0}],
		],
		"elements": [
			["lampe", -4, 4, 3.2, 0], ["lampe", 5, -5, 3.2, 0], ["v:Prop_Wagon", -11, -8, 1.7, 40], ["q:Prop_Barrel", -19, -9, 1.1, 0], ["v:Prop_Crate", -10, -19, 1.0, 20], ["n:pot_large", 7, 15, 0.9, 0],
			["n:pot_large", 15, 16, 0.8, 0], ["feu", 3, 11, 0.9, 0], ["n:log_large", 5.4, 12.6, 0.6, 30], ["etal", 13, 2, 2.4, 260]],
		"coffre": [27, 18, 130],
		"pnj": [
			{"nom": "Clotaire, le fontainier", "tenue": "hommes/Farmer", "x": 16, "z": -7, "vers": [6, 0], "mission": "sels_de_brume"},
			{"nom": "Basilia, la planteuse", "tenue": "femmes/Witch", "x": 11.6, "z": 4.6, "vers": [0, 4],
				"lignes": ["Cent marches, et l'eau descend chacune sans se presser. Fais pareil.", "La cendre du volcan, on la maudit le matin et on la récolte le soir. Rien ne pousse mieux."]},
			{"nom": "Enfant des rizières", "tenue": "hommes/Casual_Hoodie", "x": -4, "z": 8, "marche": [[0, 0], [9, 3], [14, -6], [3, -12]], "lignes": ["J'ai sauté les cent marches d'un coup ! Enfin… les deux premières."]},
		]},

	"bains": {"nom": "Les Bains de Brume", "centre": Vector2(248, 246), "rayon": 38.0, "refuge": [0, 16],
		"batisses": [
			["thermes", 0, -12, 0, {"r": 15.0}],
			["bassin_chaud", -20, 8, 0, {"rayon": 4.4, "r": 6.0}], ["bassin_chaud", 21, 4, 0, {"rayon": 3.6, "r": 5.0}], ["bassin_chaud", 9, 21, 0, {"rayon": 5.0, "r": 7.0}],
			["maison", -12, 24, 170, {"v": 1}], ["maison", 24, 18, 235, {"v": 3}],
		],
		"elements": [
			["lampe", -4, 4, 3.2, 0], ["lampe", 4, 4, 3.2, 0], ["lampe", -13, 11, 3.2, 0], ["lampe", 14, 10, 3.2, 0], ["n:pot_large", -4, -2.6, 0.9, 0], ["n:pot_large", 4, -2.6, 0.9, 0],
			["etal", -9, 9, 2.4, 120], ["n:statue_column", -7, 14, 3.2, 0], ["n:statue_column", 1, 14, 3.2, 0], ["v:Prop_Wagon", -19, 17, 1.7, 60]],
		"coffre": [-22, -14, 150],
		"objets": {"sels_de_brume": [[-25.6, 11], [-15.5, 2.6], [26, 0.6], [15.5, 23.6], [3.4, 24.6], [14, -16]]},
		"pnj": [
			{"nom": "Dame Ondéline, la baigneuse", "tenue": "femmes/Formal", "x": -5, "z": 8, "vers": [4, 14],
				"lignes": ["Entre fatigué, sors neuf. C'est gravé sur la coupole, en plus joli.", "L'eau vient du ventre du volcan. Quand elle se trouble, c'est qu'il rêve mal."]},
			{"nom": "Baigneur", "tenue": "hommes/Beach", "x": -14.4, "z": 5, "vers": [-20, 8], "lignes": ["Chut… Je cuis."]},
			{"nom": "Curiste", "tenue": "femmes/Casual_cascade", "x": 8, "z": 12, "marche": [[0, 0], [-14, 0], [-16, -6], [4, -8]], "lignes": ["Trois bassins le matin, trois le soir. J'étais venue pour deux jours. C'était au printemps."]},
		]},

	"clos": {"court": "", "nom": "Le Clos du Vieux Sarment", "centre": Vector2(-132, 168), "rayon": 30.0, "refuge": [2, 4],
		"batisses": [["pressoir", 13, -6, 250, {"r": 7.0}], ["maison", -9, 9, 140, {"v": 0}], ["maison", 1, 18, 180, {"v": 2}]],
		"elements": [["q:Prop_Barrel", 7, 2, 1.1, 0], ["q:Prop_Barrel", 8, 3.3, 1.1, 30], ["q:Prop_Barrel", 6.6, 3.6, 1.1, 70], ["v:Prop_Wagon", -4, -7, 1.7, 110], ["lampe", 3, -3, 3.2, 0], ["v:Prop_Crate", -5, 5, 1.0, 20], ["v:Prop_Crate", -14, 14, 1.0, 60]],
		"coffre": [-13, 15, 120],
		"pnj": [
			{"nom": "Anthelme, le vigneron", "tenue": "hommes/Adventurer_barbe_tressee", "x": 4.6, "z": 0.6, "vers": [-4, 0],
				"lignes": ["Goûte ce noir de cendre ! … Non ? Plus pour moi.", "Mes vignes boivent le volcan. Un jour de colère par an, dix ans de bon vin.", "Les rizières sont à l'est, la cité au nord. Moi, je reste au milieu, à l'ombre."]},
		]},

	"scorieux": {"nom": "La carrière des Scorieux", "centre": Vector2(-78, -222), "rayon": 27.0,
		"batisses": [["palissade", 0, 0, 0, {"rayon": 21.0, "ouvertures": [1.1, -1.05], "r": 0.0}], ["haut_fourneau", 9, -9, -40, {"r": 6.0}]],
		"elements": [
			["feu", 0, 0, 1.2, 0], ["n:tent_detailedOpen", -9, -9, 2.6, 135], ["n:tent_detailedClosed", -13, 2, 2.6, 90], ["n:tent_smallOpen", -2, -14, 2.1, 170], ["n:tent_smallOpen", 9, 11, 2.1, 320],
			["v:Prop_Crate", -13, -5, 1.1, 10], ["v:Prop_Crate", -12, -6.5, 1.0, 50], ["q:Prop_Barrel", 15, 2, 1.1, 0], ["n:log_stack", -7, 12, 1.1, 40], ["n:stump_round", 2.6, 2, 0.6, 0],
			["n:stump_round", -2.4, 2.2, 0.6, 0], ["v:Prop_Wagon", 13, 5, 1.7, 30], ["v:Prop_Wagon", 3, 14, 1.7, 100]],
		"coffre": [-15, -9, 180],
		"objets": {"marteaux_voles": [[-11.4, -3.2], [-15.5, 3.6], [-3.6, -11], [13.4, 9], [3.6, 11.6]]},
		"ennemis": [[-4, 6, "bretteur"], [5, 5, "brute"], [-7, -4, "tireur"], [4, -6, "bretteur"], [9, 2, "tireur"], [-3, -8, "brute"]]},

	"repaire": {"nom": "L'Enclume du Marteleur", "centre": Vector2(100, -106), "rayon": 24.0, "rot": 200.0,
		"batisses": [["brasero", -9, 8, 0, {"r": 0.8}], ["brasero", 9, 9, 0, {"r": 0.8}], ["enclume_geante", 0, -12, 0, {"r": 6.0}], ["haut_fourneau", 13, -9, -50, {"r": 5.0}]],
		"elements": [["n:statue_columnDamaged", -13, 4, 3.4, 20], ["n:statue_columnDamaged", 14, 5, 2.6, 80], ["q:Prop_Chest_Gold", 4.4, -14, 1.0, 0], ["v:Prop_Wagon", -12, -8, 1.7, 30]],
		"coffre": [-5, -15, 380],
		"ennemis": [[-10, 12, "bretteur"], [10, 12, "brute"]],
		"chef": [0, 4]},

	"events": {"nom": "La Veille", "centre": Vector2(52, 62), "rayon": 16.0, "refuge": [-3, 4],
		"batisses": [["maison", 7, -1, -80, {"v": 0}]],
		"elements": [["n:sign", -6, 3, 1.7, 45], ["feu", -1, -4, 0.9, 0], ["n:log_large", 1.4, -5.4, 0.6, 60], ["lampe", 2, 3, 3.2, 0], ["q:Prop_Barrel", 3, -6, 1.1, 0], ["v:Prop_Crate", 4.4, -6.6, 1.0, 20]],
		"coffre": [8, 8, 150],
		"pnj": [{"nom": "Isaure, la veilleuse du volcan", "tenue": "femmes/Adventurer_queue", "x": 0.6, "z": 1.0, "vers": [-8, 3], "mission": "events_valcendre"}]},

	"carrefour": {"court": "", "nom": "Le Col des Étincelles", "centre": Vector2(-62, 62), "rayon": 14.0, "refuge": [-2, -4],
		"batisses": [["brasero", 3, 4, 0, {"r": 0.8}], ["fournaise", 8, -6, 230, {"r": 5.0}]],
		"elements": [["n:sign", -3, -3, 1.7, 45], ["v:Prop_Wagon", 2, -8, 1.7, 110], ["v:Prop_Crate", 4, -9, 1.0, 20]],
		"pnj": [{"nom": "Lazare, le rétameur", "tenue": "hommes/Casual_2_nattes", "x": 3.4, "z": -2.4, "vers": [-4, 0], "objectif": [52, 62],
			"lignes": ["Casseroles, chaudrons, jambes de bois ! Je répare tout ce qui fuit.", "Au nord, la carrière et ses voleurs. Au sud, les rizières. À l'est, ça grimpe vers le volcan.",
				"Isaure veille là-haut. Dis-lui que son réchaud est prêt. Je te la marque sur la boussole."]}]},
}

const RUES := []

## La cité d'Enclumont, maison par maison, sur ses gradins : x, z, degrés, modèle.
const CITE := [
	[-252, -107, -90, 3], [-129, 27, -90, 0], [-236, 9, -92, 3], [-272, -77, -90, 2], [-187, -39, -90, 4], [-261, 0, -90, 5], [-257, 26, -90, 2], [-240, -95, -90, 0],
	[-248, -87, -90, 5], [-243, -118, -90, 4], [-134, 8, -90, 1], [-239, 41, -79, 5], [-256, 40, -90, 1], [-143, 38, -90, 3], [-266, -93, -90, 2], [-245, -5, -90, 5],
	[-195, -15, -90, 2], [-193, -28, -90, 0], [-117, 33, -90, 4], [-62, 53, 55, 0], [-240, 85, -90, 3], [-217, 4, -90, 5], [-182, -72, -68, 3], [-169, -58, -94, 5],
	[-132, 45, -90, 2], [-259, 14, -90, 0], [-196, 0, -90, 3], [-215, -13, -90, 2], [-254, -73, -90, 0], [-227, 42, -107, 2], [-199, 16, -90, 3], [-171, -30, -89, 1],
	[-224, 14, -90, 5], [-217, 33, -82, 4], [-230, -128, -15, 4], [-214, -30, -90, 2], [-255, 53, -93, 4], [-248, 72, -73, 1], [-198, -57, -91, 4], [-210, -41, -90, 3],
	[-156, -49, -90, 5], [-227, 64, -75, 1], [-293, -68, -77, 0], [-193, -69, -102, 0], [-220, -109, -99, 3], [-158, -10, -90, 5], [-205, 29, -93, 2], [-156, 8, -90, 1],
	[-204, -114, -96, 3], [-242, -16, -90, 1], [-277, -88, -90, 1], [-227, -100, -106, 1], [-263, -104, -90, 1], [-166, -18, -90, 1], [-60, 70, 11, 4], [-158, 23, -90, 1],
	[-126, 16, -90, 2], [-272, -3, -90, 2], [-233, -2, -90, 1], [-260, 64, -166, 1], [-218, 72, -74, 0], [-209, -53, -90, 3], [-190, -123, -114, 4], [-170, -72, -90, 0],
	[-105, 29, -90, 1], [-242, -77, -90, 1], [-268, 23, -90, 0], [-245, -130, -90, 2], [-157, -61, -90, 2], [-269, 8, -90, 1], [-283, -74, -90, 4], [-227, -139, -110, 4],
	[-143, 51, -90, 5], [-230, 53, -90, 5], [-159, 39, -90, 4], [-252, 85, -90, 1], [-234, -85, -90, 2], [-194, -81, -90, 3], [-179, -83, -90, 3], [-208, 40, -90, 1],
	[-300, 4, -90, 3], [-157, -89, -90, 1], [-89, -73, -90, 5], [-145, -102, -90, 4], [-186, 15, -90, 0], [-187, -103, -90, 5], [-128, -82, -90, 5], [-191, 59, -90, 4],
	[-111, -73, -90, 3], [-189, 29, -90, 5], [-232, -47, -90, 1], [-233, -29, -90, 3], [-206, -87, -90, 1], [-172, 58, -90, 2], [-120, -96, -90, 4], [-139, -87, -90, 4],
	[-178, 24, -90, 1], [-155, -76, -90, 3], [-151, -116, -113, 3], [-105, 11, -90, 2], [-97, -92, -90, 1], [-281, -110, -90, 2], [-176, -9, -90, 0], [-209, 56, -90, 3],
	[-88, -61, -90, 1], [-167, -119, -107, 1], [-88, 9, -90, 3], [-216, -75, -90, 2], [-132, -70, -90, 3], [-107, -100, -90, 1], [-174, 13, -90, 4], [-171, 44, -90, 2],
	[-291, -95, -110, 5], [-79, -13, 90, 4], [-134, -99, -90, 3], [-62, -14, 86, 2], [-62, -28, 88, 1], [-169, -100, -90, 3], [-138, -114, -180, 2], [-91, 26, 57, 3],
]

## Tracé des routes, identique à celui de outils/sculpter_valcendre.py.
const ROUTES := [
	[[-362, -70], [-328, -70], [-298, -58], [-270, -40]],
	[[-270, -40], [-250, 4], [-230, 32], [-208, 12], [-202, -30], [-184, -62], [-164, -40], [-146, -18], [-116, -30]],
	[[-270, -40], [-262, -84], [-236, -112]],
	[[-250, 4], [-246, 60], [-206, 118], [-132, 168]],
	[[-146, -18], [-140, 30], [-104, 52], [-62, 62]],
	[[-132, 168], [-104, 116], [-62, 62]],
	[[-132, 168], [-76, 214], [10, 218]],
	[[10, 218], [92, 246], [170, 226], [248, 246]],
	[[10, 218], [-8, 160], [-38, 112], [-62, 62]],
	[[-62, 62], [-24, 102], [26, 104], [52, 62]],
	[[52, 62], [24, 26], [18, -22], [36, -66], [66, -96], [100, -106]],
	[[-236, -112], [-176, -150], [-126, -196], [-78, -222]],
	[[-78, -222], [-70, -150], [-64, -70], [-62, 0], [-62, 62]],
]

const MISSIONS := {
	"marteaux_voles": {"titre": "Les marteaux volés", "nombre": 5, "or": 320, "condition": "", "modele": "marteau", "taille": 1.0, "objet": "marteau de maître",
		"description": "Un poinçon sous le manche : chaque maître a le sien.",
		"proposition": ["Écoute. … Rien ! Une ville de forgerons, et pas un coup d'enclume.", "Les Scorieux nous ont pris %d marteaux de maître. Ils campent dans la carrière, au nord.", "Un marteau de maître, ça ne se remplace pas : ça se transmet. Rapporte-les."],
		"en_cours": ["Il me faut les %d marteaux. La route du nord, puis la palissade avec un four qui fume."],
		"reussite": ["Celui-là était à ma mère. Attends… Écoute, maintenant !", "Voilà le bruit d'une ville vivante. Prends ça, c'est encore tiède."],
		"apres": ["La doyenne Honorine veut te voir, au palais-forge. Elle n'invite jamais personne."]},
	"sels_de_brume": {"titre": "Les sels de brume", "nombre": 6, "or": 300, "condition": "", "modele": "fiole_huile", "taille": 1.0, "objet": "fiole de sels",
		"description": "Des cristaux bleus, tièdes. Ils nettoient les conduites de toute la vallée.",
		"proposition": ["Mes norias grincent, et mes tuyaux s'entartrent comme de vieux genoux.", "Aux Bains de Brume, %d fioles de sels attendent au bord des bassins. Elles sont à moi, mais mes jambes non plus.", "Suis la route de l'est et rapporte-les. L'eau de tout le royaume en dépend."],
		"en_cours": ["%d fioles, au bord des bassins chauds et derrière la coupole."],
		"reussite": ["Regarde : l'eau redescend, marche après marche !", "Tiens. Et passe voir Isaure, la veilleuse. Elle dit que le volcan respire mal."],
		"apres": ["Cent marches, cent filets d'eau. Je les compte pour m'endormir."]},
	"events_valcendre": {"titre": "Le souffle du volcan", "nombre": 3, "or": 380, "condition": "mission:sels_de_brume",
		"condition_lignes": ["Chut. Pose ta main par terre. Tu sens ? Il retient son souffle.", "Si tu veux l'aider, commence par l'eau : Clotaire, aux Cent-Marches, a besoin de quelqu'un."],
		"proposition": ["Clotaire m'a parlé de toi. Alors écoute : trois évents sont bouchés, tout près d'ici.", "La vapeur ne sort plus. Et quand un volcan garde tout pour lui…", "Fais sauter les %d bouchons de roche. Recule dès que ça siffle !"],
		"en_cours": ["Trois évents, autour de ma cabane. Cherche la roche qui tremble."],
		"reussite": ["Tu entends ? Il soupire. C'est le plus beau bruit du monde.", "Prends ceci. Et si tu as besoin de monter, laisse-toi porter par la vapeur."],
		"apres": ["Il dort mieux. Moi aussi."]},
	"marteleur": {"titre": "Le Marteleur", "nombre": 1, "or": 650, "condition": "mission:marteaux_voles",
		"condition_lignes": ["Je suis Honorine, la plus vieille des Maîtres. Ce trône est vide, et je suis trop occupée pour m'asseoir.", "On m'a volé le son de ma ville. Va voir Ferréol, sur la grand-place. Ensuite, nous parlerons."],
		"proposition": ["J'entends de nouveau mes enclumes. Je te dois déjà beaucoup.", "Celui qui commande aux Scorieux fut mon meilleur élève. Il voulait forger avec le volcan lui-même.", "Il tient le vieil atelier, au bord du cratère. Arrête-le avant qu'il ne réveille tout."],
		"en_cours": ["Après la Veille, la route monte au cratère. Quand le sol se fend, ne reste pas sur la fissure."],
		"reussite": ["Il est vivant ? Bien. On ne jette pas un bon acier, on le refond.", "Valcendre te remercie. Le trône est vide, tu sais… mais c'est une autre histoire."],
		"apres": ["Reviens quand tu veux. Et touche à tout, sauf à ce qui rougit."]},
}
