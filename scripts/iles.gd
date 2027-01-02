extends RefCounted
## Toutes les îles du monde : pour la carte (touche M) et pour construire les îles à thème
## (scripts/ile_thematique.gd). Positions en mètres dans le monde (nord = -Z).

## Le monde connu (x, z) : les bateaux n'en sortent pas, la carte le montre en entier.
const MONDE := Rect2(-720, -660, 2340, 2170)

const MERS := [
	{"nom": "Mer des Alizés", "centre": Vector2(0, 60), "couleur": Color(0.55, 0.8, 0.95)},
	{"nom": "Mer des Brumes", "centre": Vector2(-400, -60), "couleur": Color(0.6, 0.7, 0.7)},
	{"nom": "Mer de Cendre", "centre": Vector2(380, -330), "couleur": Color(0.9, 0.55, 0.4)},
	{"nom": "Mer de Givre", "centre": Vector2(-120, -420), "couleur": Color(0.85, 0.95, 1.0)},
	{"nom": "Mer des Naufrages", "centre": Vector2(-360, 330), "couleur": Color(0.55, 0.6, 0.75)},
	{"nom": "Mer des Forges", "centre": Vector2(640, 1040), "couleur": Color(0.95, 0.6, 0.42), "rayon": 500.0},
	{"nom": "Mer d'Orvelane", "centre": Vector2(1080, 60), "couleur": Color(0.6, 0.85, 0.8), "rayon": 520.0},
	{"nom": "Mer d'Ocre", "centre": Vector2(530, 410), "couleur": Color(0.95, 0.72, 0.42)},
	{"nom": "Mer des Vents Hauts", "centre": Vector2(-660, 130), "couleur": Color(0.75, 0.88, 0.95)},
	{"nom": "Mer du Long Sommeil", "centre": Vector2(700, -440), "couleur": Color(0.95, 0.76, 0.72)},
]

## theme vide = île déjà construite à la main dans une scène.
const ILES := {
	"depart": {"nom": "Île du Départ", "position": Vector2(0, 0), "rayon": 60.0, "niveau": 1,
		"mer": "Mer des Alizés", "theme": "", "couleur": Color(0.45, 0.75, 0.35),
		"description": "Ton île natale. Un village de pêcheurs, une rue commerçante, le palais de la reine Ysaline et le port du capitaine Mérou.",
		"dangers": "Quelques naufrageurs sur les plages du nord et de l'est."},
	"recif": {"nom": "Récif des Mouettes", "position": Vector2(170, -230), "rayon": 35.0, "niveau": 2,
		"mer": "Mer des Alizés", "theme": "", "couleur": Color(0.7, 0.7, 0.6),
		"description": "Un rocher hérissé d'une aiguille de pierre. Des bandits y ont installé leur camp et gardent un coffre.",
		"dangers": "Camp de bandits, la Murène Noire en patrouille."},
	"ilot": {"nom": "Îlot du Naufragé", "position": Vector2(-240, 170), "rayon": 11.0, "niveau": 1,
		"mer": "Mer des Alizés", "theme": "", "couleur": Color(0.9, 0.85, 0.6),
		"description": "Un minuscule banc de sable avec un palmier. On dit qu'un marin y attend des secours depuis des semaines.",
		"dangers": "Aucun."},
	"mycelia": {"nom": "Mycélia", "position": Vector2(380, 60), "rayon": 42.0, "niveau": 2,
		"mer": "Mer des Alizés", "theme": "champignons", "couleur": Color(0.65, 0.45, 0.8),
		"description": "Une forêt de champignons géants qui luisent la nuit. Au centre, le Grand Chapeau, plus haut qu'un mât, répand des spores dorées.",
		"dangers": "Bandits égarés dans les sous-bois.",
		"materiaux": ["lin", "coton", "plume", "lin", "ambre"], "filons": ["cuivre", "charbon", "ambre"], "nombre_filons": 4, "bois": 3, "bandits": 4},
	"escale": {"nom": "Escale des Mille Quais", "position": Vector2(60, 410), "rayon": 40.0, "niveau": 2,
		"mer": "Mer des Alizés", "theme": "pilotis", "couleur": Color(0.85, 0.6, 0.35),
		"description": "Une cité marchande bâtie sur pilotis. Les quais s'emmêlent autour d'une tour de guet où flottent les pavillons de tous les ports.",
		"dangers": "Aucun : les armes restent au fourreau sur les quais.",
		"materiaux": ["soie", "nacre", "coton"], "filons": [], "nombre_filons": 0, "bois": 0, "bandits": 0},
	"marais": {"nom": "Marais des Lanternes", "position": Vector2(-420, -110), "rayon": 40.0, "niveau": 3,
		"mer": "Mer des Brumes", "theme": "marais", "couleur": Color(0.35, 0.45, 0.3),
		"description": "Une île noyée de brume où des lanternes s'allument toutes seules entre les arbres morts. Personne ne sait qui les entretient.",
		"dangers": "Contrebandiers armés, terrain glissant.",
		"materiaux": ["ecaille", "cuir", "lin", "perle", "ambre"], "filons": ["etain", "charbon", "ambre"], "nombre_filons": 4, "bois": 4, "bandits": 5},
	"caillou": {"nom": "Caillou-du-Phare", "position": Vector2(-285, -300), "rayon": 18.0, "niveau": 2,
		"mer": "Mer des Brumes", "theme": "phare", "couleur": Color(0.62, 0.66, 0.68),
		"description": "Un rocher, un phare, une gardienne. La lampe est morte depuis neuf hivers et la brume en a profité pour s'installer.",
		"dangers": "Aucun, sauf les marches mouillées.",
		"materiaux": ["nacre", "ecaille", "plume"], "nombre": 5, "filons": ["sel"], "nombre_filons": 1, "bois": 3, "bandits": 0},
	"braisebec": {"nom": "Braisebec", "position": Vector2(430, -390), "rayon": 45.0, "niveau": 4,
		"mer": "Mer de Cendre", "theme": "volcan", "couleur": Color(0.45, 0.25, 0.2),
		"description": "Un volcan qui fume jour et nuit. Sa roche noire regorge de fer, et sa lave éclaire la mer à des lieues.",
		"dangers": "Forgerons-pirates très bien armés.",
		"materiaux": ["fer", "obsidienne", "soufre", "charbon", "perle"], "filons": ["fer", "obsidienne", "soufre", "fer"], "nombre_filons": 7, "bois": 2, "bandits": 6},
	"givre": {"nom": "Dent-de-Givre", "position": Vector2(-150, -480), "rayon": 40.0, "niveau": 4,
		"mer": "Mer de Givre", "theme": "glacier", "couleur": Color(0.85, 0.92, 1.0),
		"description": "Un glacier perdu dans une mer froide. Des pics de glace bleue y poussent comme des crocs, entre des pins couverts de neige.",
		"dangers": "Chasseurs de primes réfugiés dans le froid.",
		"materiaux": ["plume", "nacre", "perle", "soie"], "filons": ["argent", "fer", "sel", "charbon"], "nombre_filons": 5, "bois": 3, "bandits": 6},
	"coques": {"nom": "Cimetière des Coques", "position": Vector2(-420, 400), "rayon": 36.0, "niveau": 5,
		"mer": "Mer des Naufrages", "theme": "epaves", "couleur": Color(0.5, 0.48, 0.45),
		"description": "Le courant y pousse tous les navires perdus. Des dizaines d'épaves s'entassent sur le sable gris, et leurs cales cachent encore des trésors.",
		"dangers": "Pilleurs d'épaves redoutables.",
		"materiaux": ["fer", "soie", "perle", "fil_or"], "filons": ["sel", "fer"], "nombre_filons": 3, "bois": 7, "bandits": 7},
	"perchoir": {"nom": "Haut-Perchoir", "position": Vector2(-640, 150), "rayon": 55.0, "niveau": 6,
		"mer": "Mer des Vents Hauts", "theme": "pitons", "couleur": Color(0.55, 0.66, 0.6),
		"description": "Des pitons de pierre plantés dans la brume, un village tout en haut, et des ponts de corde entre les deux. Ici, on ne grimpe pas : on demande au vent.",
		"dangers": "Dénicheurs armés dans la vallée, et celle qui met les vents en bouteille.",
		"materiaux": ["plume", "lin", "soie", "fil_or"], "filons": ["argent", "etain", "fer", "or"], "nombre_filons": 6, "bois": 4, "bandits": 7},
	"sablier": {"nom": "Île Sablier", "position": Vector2(470, 330), "rayon": 72.0, "niveau": 5,
		"mer": "Mer d'Ocre", "theme": "desert", "couleur": Color(0.87, 0.62, 0.34),
		"description": "Un désert posé sur l'eau. En son milieu, un sablier haut comme un phare, fêlé depuis mille ans… et dont le sable coule vers le haut.",
		"dangers": "Pillards des dunes, et celui qui rachète les heures des autres.",
		"materiaux": ["soie", "fil_or", "cuir", "fer"], "filons": ["cuivre", "or", "sel", "argent"], "nombre_filons": 9, "bois": 5, "bandits": 9},
	"dormeuse": {"nom": "La Vieille Dormeuse", "position": Vector2(680, -450), "rayon": 66.0, "niveau": 6,
		"mer": "Mer du Long Sommeil", "theme": "tortue", "couleur": Color(0.62, 0.5, 0.3),
		"description": "Une île ronde comme un dos. Le soir, on entend le sol respirer. Ceux qui vivent là-haut lui chantent des berceuses, et ils ont une très bonne raison.",
		"dangers": "Des écailleurs, avec des scies. Et leur maître, qui trouve qu'une île pareille se vend au poids.",
		"materiaux": ["ecaille", "nacre", "corail", "perle"], "filons": ["ambre", "sel", "argent", "saphir"], "nombre_filons": 6, "bois": 8, "bandits": 7},
	# L'île engloutie de la quête principale : elle n'apparaît (monde, carte) qu'une fois le drapeau « cachee » levé (scripts/saga.gd).
	"aubemer": {"nom": "Aubemer", "position": Vector2(175, 185), "rayon": 62.0, "niveau": 5, "cachee": "aubemer_remontee",
		"mer": "Mer des Alizés", "theme": "aubemer", "couleur": Color(0.55, 0.78, 0.72),
		"description": "La cité des Fondeurs, remontée du fond après soixante ans. Ses toits de bronze ruissellent encore, et ses lampes ne se sont jamais éteintes.",
		"dangers": "La Compagnie du Silence.",
		"materiaux": ["corail", "nacre", "perle"], "bandits": 0},
	# Un royaume : bien plus grand, construit par scripts/royaume.gd à partir de scripts/orvelane.gd.
	"valcendre": {"nom": "Royaume de Valcendre", "position": Vector2(640, 1040), "rayon": 430.0, "niveau": 4,
		"mer": "Mer des Forges", "theme": "royaume", "couleur": Color(0.72, 0.36, 0.22),
		"description": "Le pays des maîtres forgerons. Enclumont grimpe en gradins jusqu'au palais-forge, où un viaduc amène la lave du volcan. Au sud, les rizières des Cent-Marches et les Bains de Brume.",
		"dangers": "Les Scorieux tiennent la carrière. Le volcan dort mal.",
		"materiaux": ["fer", "cuir", "teinture", "coton", "fil_or"], "bandits": 0},
	"orvelane": {"nom": "Royaume d'Orvelane", "position": Vector2(1150, 60), "rayon": 440.0, "niveau": 3,
		"mer": "Mer d'Orvelane", "theme": "royaume", "couleur": Color(0.45, 0.62, 0.32),
		"description": "Un vrai royaume : la capitale Port-Orvel et son château, les moulins des Meules, les ruches de Combe-aux-Ruches, le Bois-Chuchotant et, au-dessus de tout, le Mont Veilleur et son feu éteint.",
		"dangers": "La bande des Ronces tient la forêt.",
		"materiaux": ["lin", "coton", "cuir", "fer", "soie"], "bandits": 0},
}


## Les îles que le joueur peut connaître (Aubemer reste cachée tant qu'elle est au fond).
static func connues() -> Array[String]:
	var etat := (Engine.get_main_loop() as SceneTree).root.get_node_or_null("GameState")
	var liste: Array[String] = []
	for id: String in ILES:
		if not ILES[id].has("cachee") or (etat and etat.drapeaux.get(ILES[id]["cachee"], false)):
			liste.append(id)
	return liste
