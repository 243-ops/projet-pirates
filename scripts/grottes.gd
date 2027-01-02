extends RefCounted
## Les grottes de l'archipel : où est l'entrée, ce qu'on y extrait, l'ambiance. L'intérieur est bâti par scripts/grotte.gd à partir
## des volumes de outils/grottes.py (assets/fabrique/grottes/<id>.glb et .json) ; la bouche par scripts/bouche_grotte.gd.
## entree = x, z (repère de l'île) et cap de l'ouverture en degrés (0 = vers +Z) ; bouche = modèle de rocher (0 à 2).
## minerais = répartition des filons (un nom répété sort plus souvent ; le premier est le plus proche de l'entrée).
## lampes : « lanterne », « champignon », « cristal » ou « torche ». brume = couleur et portée de la vue.

const GROTTES := {
	"depart": {"nom": "Grotte du Ressac", "entree": Vector3(10, -30, 180), "bouche": 0,
		"devise": "Les anciens y ont creusé le cuivre des premiers canons du village.",
		"minerais": ["cuivre", "charbon", "etain", "cuivre", "fer", "charbon", "etain"], "sols": ["nacre", "charbon", "bois_flotte"],
		"roche": Color(0.62, 0.57, 0.5), "banc": Color(1.15, 1.0, 0.82), "sol": Color(0.62, 0.52, 0.4), "humide": 0.7, "veine": Color(0.55, 0.3, 0.12),
		"lampes": "lanterne", "etais": true, "cristal": Color(0.3, 0.75, 0.6), "part_cristaux": 0.25,
		"brume": [Color(0.035, 0.04, 0.045), 46.0], "ambiance": Color(0.34, 0.4, 0.46),
		"ennemis": [], "or": 90},
	"recif": {"nom": "Gueule du Vent", "entree": Vector3(-15, 5, 140), "bouche": 1,
		"devise": "Le vent y chante si fort que les mouettes n'osent pas y nicher.",
		"minerais": ["sel", "cuivre", "charbon", "sel", "fer"], "sols": ["plume", "nacre", "charbon"],
		"roche": Color(0.7, 0.67, 0.62), "banc": Color(1.1, 1.02, 0.9), "sol": Color(0.75, 0.68, 0.56), "humide": 0.45, "veine": Color(0.8, 0.8, 0.76),
		"lampes": "lanterne", "etais": true, "cristal": Color(0.85, 0.9, 0.95), "part_cristaux": 0.6,
		"brume": [Color(0.05, 0.055, 0.06), 44.0], "ambiance": Color(0.42, 0.46, 0.5),
		"ennemis": ["bretteur", "tireur"], "peuple": "pirates", "vie": 60, "degats": 9, "or": 160},
	"mycelia": {"nom": "Les Racines creuses", "entree": Vector3(-32, 4, 180), "bouche": 2,
		"devise": "Le Grand Chapeau plonge ses racines jusqu'ici. Tout respire.",
		"minerais": ["cuivre", "argent", "ambre", "charbon", "emeraude", "cuivre", "argent"], "sols": ["lin", "ambre", "charbon"],
		"roche": Color(0.5, 0.46, 0.44), "banc": Color(0.95, 0.9, 1.05), "sol": Color(0.42, 0.36, 0.3), "humide": 0.85, "veine": Color(0.7, 0.7, 0.72), "mousse": 0.55,
		"lampes": "champignon", "etais": false, "cristal": Color(0.1, 0.8, 0.35), "part_cristaux": 0.3,
		"brume": [Color(0.03, 0.05, 0.055), 48.0], "ambiance": Color(0.3, 0.42, 0.46),
		"ennemis": ["bretteur", "bretteur", "brute"], "peuple": "pirates", "vie": 75, "degats": 11, "or": 220},
	"marais": {"nom": "Ventre du Marais", "entree": Vector3(12, -15, 120), "bouche": 0,
		"devise": "Les lanternes y descendent toutes seules, et ne remontent jamais.",
		"minerais": ["charbon", "ambre", "etain", "fer", "ambre", "argent"], "sols": ["ecaille", "charbon", "ambre"],
		"roche": Color(0.44, 0.45, 0.38), "banc": Color(0.98, 1.0, 0.82), "sol": Color(0.34, 0.31, 0.24), "humide": 1.0, "veine": Color(0.65, 0.35, 0.06), "mousse": 0.4,
		"lampes": "lanterne", "etais": true, "cristal": Color(0.95, 0.55, 0.12), "part_cristaux": 0.3,
		"brume": [Color(0.045, 0.055, 0.04), 36.0], "ambiance": Color(0.36, 0.42, 0.34),
		"ennemis": ["bretteur", "tireur", "bretteur", "brute"], "peuple": "pirates", "vie": 95, "degats": 13, "or": 300},
	"braisebec": {"nom": "Forge du Dessous", "entree": Vector3(-18, -13, 220), "bouche": 1,
		"devise": "On entend battre un marteau, tout au fond. Personne ne tient le manche.",
		"minerais": ["fer", "soufre", "obsidienne", "or", "fer", "rubis", "obsidienne", "orichalque"], "sols": ["soufre", "charbon", "obsidienne"],
		"roche": Color(0.42, 0.37, 0.35), "banc": Color(1.1, 0.88, 0.8), "sol": Color(0.34, 0.29, 0.27), "humide": 0.12, "veine": Color(1.0, 0.62, 0.15),
		"lampes": "torche", "etais": true, "cristal": Color(1.0, 0.12, 0.08), "part_cristaux": 0.25, "lave": true,
		"clarte": 1.9, "brume": [Color(0.13, 0.065, 0.04), 60.0], "ambiance": Color(1.0, 0.66, 0.5),
		"ennemis": ["bretteur", "brute", "tireur", "brute", "bretteur"], "peuple": "pirates", "vie": 130, "degats": 16, "or": 450},
	"givre": {"nom": "Cœur bleu", "entree": Vector3(3, 7, 20), "bouche": 2,
		"devise": "La glace y est si vieille qu'elle a gardé la lumière d'un autre ciel.",
		"minerais": ["argent", "saphir", "argent", "diamant", "fer", "saphir", "mythril"], "sols": ["perle", "argent", "plume"],
		"roche": Color(0.55, 0.62, 0.7), "banc": Color(0.95, 1.02, 1.1), "sol": Color(0.75, 0.82, 0.9), "humide": 0.5, "veine": Color(0.75, 0.85, 0.95), "glace": 0.85,
		"lampes": "cristal", "etais": false, "cristal": Color(0.25, 0.6, 1.0), "part_cristaux": 0.8,
		"brume": [Color(0.05, 0.1, 0.15), 60.0], "ambiance": Color(0.42, 0.62, 0.82),
		"ennemis": ["bretteur", "tireur", "brute", "bretteur", "tireur"], "peuple": "pirates", "vie": 130, "degats": 16, "or": 450},
	"coques": {"nom": "Cale engloutie", "entree": Vector3(-10, -20, 20), "bouche": 0,
		"devise": "Un navire entier s'est couché ici, sous le sable. Son équipage aussi.",
		"minerais": ["sel", "fer", "argent", "sel", "or", "mythril"], "sols": ["perle", "bois_flotte", "fil_or", "nacre"],
		"roche": Color(0.5, 0.5, 0.48), "banc": Color(0.95, 1.0, 1.0), "sol": Color(0.55, 0.52, 0.45), "humide": 0.95, "veine": Color(0.65, 0.8, 0.8), "mousse": 0.2,
		"lampes": "lanterne", "etais": true, "cristal": Color(0.45, 0.85, 0.85), "part_cristaux": 0.45,
		"brume": [Color(0.03, 0.05, 0.055), 42.0], "ambiance": Color(0.32, 0.44, 0.48),
		"ennemis": ["bretteur", "bretteur", "tireur", "brute", "tireur"], "peuple": "os", "vie": 150, "degats": 18, "or": 520},
	"valcendre": {"nom": "Les Veines de Cuivre", "entree": Vector3(-152, -148, 180), "bouche": 2,
		"devise": "Les premiers Maîtres ont creusé ici à mains nues. Leurs poinçons sont encore au mur.",
		"minerais": ["cuivre", "fer", "charbon", "cuivre", "etain", "fer", "or", "rubis", "orichalque"], "sols": ["charbon", "fer", "teinture"],
		"roche": Color(0.36, 0.32, 0.31), "banc": Color(1.1, 0.82, 0.66), "sol": Color(0.3, 0.26, 0.24), "humide": 0.25, "veine": Color(0.95, 0.5, 0.25),
		"lampes": "lanterne", "etais": true, "cristal": Color(1.0, 0.45, 0.22), "part_cristaux": 0.3,
		"brume": [Color(0.05, 0.03, 0.022), 54.0], "ambiance": Color(0.46, 0.37, 0.32),
		"ennemis": ["bretteur", "brute", "tireur", "brute", "bretteur", "brute"], "peuple": "pirates", "vie": 130, "degats": 16, "or": 560},
	"orvelane": {"nom": "Mines du Veilleur", "entree": Vector3(94, -168, 30), "bouche": 1,
		"devise": "Tout l'or de la couronne d'Orvelane est sorti d'ici, et il en reste.",
		"minerais": ["fer", "charbon", "argent", "fer", "or", "argent", "diamant", "or", "orichalque"], "sols": ["charbon", "fer", "cuir"],
		"roche": Color(0.52, 0.5, 0.48), "banc": Color(1.08, 1.0, 0.88), "sol": Color(0.46, 0.41, 0.36), "humide": 0.4, "veine": Color(0.95, 0.7, 0.25),
		"lampes": "lanterne", "etais": true, "cristal": Color(0.85, 0.92, 1.0), "part_cristaux": 0.3,
		"brume": [Color(0.04, 0.038, 0.035), 54.0], "ambiance": Color(0.42, 0.4, 0.38),
		"ennemis": ["bretteur", "tireur", "brute", "bretteur", "tireur", "brute"], "peuple": "pirates", "vie": 120, "degats": 15, "or": 480},
}

## Hauteur où sont bâties les grottes, loin au-dessus de leur île (la caméra ne voit pas jusque-là).
const ALTITUDE := 500.0


static func matiere(id: String, dehors := false) -> ShaderMaterial:
	const TEXTURES := "res://assets/polyhaven/textures/"
	var f: Dictionary = GROTTES[id]
	var m := ShaderMaterial.new()
	m.shader = load("res://scenes/world/grotte.gdshader")
	var volcan: bool = f.get("lave", false)
	m.set_shader_parameter("couleur", load(TEXTURES + ("falaise" if dehors or not volcan else "roche") + "_couleur.jpg"))
	m.set_shader_parameter("relief", load(TEXTURES + ("falaise" if dehors or not volcan else "roche") + "_normale.jpg"))
	m.set_shader_parameter("terre", load(TEXTURES + "terre_couleur.jpg"))
	m.set_shader_parameter("terre_relief", load(TEXTURES + "terre_normale.jpg"))
	m.set_shader_parameter("bruit", preload("res://scripts/atelier.gd")._nuages())
	for c in {"teinte": "roche", "banc_teinte": "banc", "sol_teinte": "sol"}.keys():
		var t: Color = f[{"teinte": "roche", "banc_teinte": "banc", "sol_teinte": "sol"}[c]]
		m.set_shader_parameter(c, Vector3(t.r, t.g, t.b))
	m.set_shader_parameter("veine", f["veine"])
	m.set_shader_parameter("humide", f["humide"] * (0.35 if dehors else 1.0))
	m.set_shader_parameter("part_veine", 0.0 if dehors else 0.8)
	m.set_shader_parameter("part_mousse", 0.6 if dehors and not volcan and not f.has("glace") else (0.0 if dehors else f.get("mousse", 0.0)))
	m.set_shader_parameter("glace", f.get("glace", 0.0) * (0.55 if dehors else 1.0))
	return m
