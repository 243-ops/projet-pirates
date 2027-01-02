extends RefCounted
## Matériaux, tenues et armes du joueur.
## Les tenues sont générées : 8 emplacements × 6 niveaux, plus des variantes de couleur.
## Une tenue se coud (compétence couture + matériaux) ou s'achète (tailleur, forge).
## Stats possibles : vie, defense, vitesse, degats_pouvoir, garde, degats_arme.

const Armures := preload("res://scripts/armures.gd")

const Minerais := preload("res://scripts/minerais.gd")

## Les minerais et les lingots viennent de scripts/minerais.gd : passer par `materiaux()`.
const MATERIAUX := {
	"lin": {"nom": "Fibre de lin", "couleur": Color(0.85, 0.8, 0.6), "ou": "Île du Départ"},
	"coton": {"nom": "Coton sauvage", "couleur": Color(0.97, 0.97, 0.95), "ou": "Île du Départ"},
	"plume": {"nom": "Plume de mouette", "couleur": Color(0.95, 0.95, 1.0), "ou": "Récif des Mouettes"},
	"ecaille": {"nom": "Écaille de poisson", "couleur": Color(0.55, 0.8, 0.85), "ou": "Récif des Mouettes"},
	"cuir": {"nom": "Cuir", "couleur": Color(0.55, 0.35, 0.2), "ou": "sur les bandits"},
	"soie": {"nom": "Soie marine", "couleur": Color(0.85, 0.95, 1.0), "ou": "Îlot du Naufragé"},
	"nacre": {"nom": "Nacre", "couleur": Color(0.95, 0.9, 1.0), "ou": "Îlot du Naufragé"},
	"corail": {"nom": "Corail rouge", "couleur": Color(1.0, 0.45, 0.45), "ou": "Îlot du Naufragé"},
	"perle": {"nom": "Perle", "couleur": Color(1.0, 1.0, 0.95), "ou": "Îlot du Naufragé (rare)"},
	"bois_flotte": {"nom": "Bois flotté", "couleur": Color(0.6, 0.55, 0.47), "ou": "toutes les plages"},
	"teinture": {"nom": "Teinture", "couleur": Color(0.3, 0.35, 0.8), "ou": "chez la couturière"},
	"fil_or": {"nom": "Fil d'or", "couleur": Color(1.0, 0.8, 0.3), "ou": "chez la couturière"},
}

const EMPLACEMENTS := ["tete", "torse", "jambes", "pieds", "mains", "cape", "arme", "bijou"]
const NOMS_EMPLACEMENTS := {
	"tete": "Tête", "torse": "Torse", "jambes": "Jambes", "pieds": "Pieds",
	"mains": "Mains", "cape": "Cape", "arme": "Arme", "bijou": "Bijou",
}

## Noms par emplacement et par niveau (0 = tenue de départ, "" = rien à ce niveau).
const NOMS := {
	"tete": ["", "Bandeau de lin", "Bonnet de cuir", "Bonnet de marin", "Tricorne de corsaire", "Chapeau de capitaine"],
	"torse": ["Chemise déchirée", "Tunique de lin", "Veste de cuir", "Vareuse de marin", "Pourpoint de corsaire", "Manteau de capitaine"],
	"jambes": ["Pantalon rapiécé", "Braies de lin", "Pantalon de cuir", "Pantalon de marin", "Culotte de corsaire", "Culotte brodée d'or"],
	"pieds": ["", "Sandales de lin", "Bottes de cuir", "Bottes de pont", "Bottes de corsaire", "Bottes de capitaine"],
	"mains": ["", "Bandages de lin", "Gants de cuir", "Mitaines de marin", "Gants d'escrime", "Gantelets dorés"],
	"cape": ["", "Châle de lin", "Cape de cuir", "Ciré de marin", "Cape de soie", "Cape de capitaine"],
	"arme": ["Bâton de bois flotté", "Gourdin", "Coutelas", "Sabre d'abordage", "Rapière de corsaire", "Sabre de capitaine"],
	"bijou": ["", "Collier de coquillages", "Bracelet de corail", "Amulette de nacre", "Anneau de perle", "Médaillon d'or"],
}
## Matériaux par niveau (vêtements) ; les bijoux et les armes ont leurs propres recettes.
const RECETTES := [
	{},
	{"lin": 3},
	{"cuir": 3, "lin": 1},
	{"coton": 3, "teinture": 1, "ecaille": 2},
	{"soie": 3, "nacre": 1, "plume": 2},
	{"soie": 2, "fil_or": 2, "perle": 1},
]
const RECETTES_BIJOUX := [{}, {"ecaille": 2}, {"corail": 2}, {"nacre": 2}, {"perle": 1, "nacre": 2}, {"perle": 2, "fil_or": 1}]
const RECETTES_ARMES := [{}, {"bois_flotte": 2, "lin": 1}, {"fer": 2}, {"acier": 2, "cuir": 1}, {"acier": 3, "nacre": 1}, {"acier": 4, "fil_or": 2}]
## Niveau de couture demandé selon le niveau de la tenue.
const COUTURE_REQUISE := [0, 1, 2, 4, 6, 8]
const PRIX := [0, 40, 90, 180, 380, 750]
## Couleurs de teinture des variantes (torse, jambes, cape, à partir du niveau 1).
const TEINTES := {
	"": Color(0, 0, 0, 0),
	"rouge garance": Color(0.85, 0.35, 0.3),
	"bleu indigo": Color(0.35, 0.45, 0.9),
	"vert algue": Color(0.4, 0.75, 0.45),
	"noir seiche": Color(0.3, 0.3, 0.35),
}
## Couleur de base de chaque niveau (pour la teinte du personnage).
const COULEURS_NIVEAU := [
	Color(0.72, 0.68, 0.6), Color(0.9, 0.86, 0.72), Color(0.75, 0.6, 0.45),
	Color(0.7, 0.8, 0.95), Color(0.85, 0.75, 0.9), Color(1.0, 0.92, 0.7),
]
## Tenue de départ : presque rien.
const DEPART := ["torse_0", "jambes_0", "arme_0"]

static var _tous: Dictionary = {}


## Tous les objets : id -> { nom, emplacement, niveau, stats, recette, couture, prix, vente, couleur }.
## vente : "tailleur", "forge", "bijouterie" ou "" (à coudre seulement).
static func tous() -> Dictionary:
	if not _tous.is_empty():
		return _tous
	for emplacement in EMPLACEMENTS:
		for n in 6:
			var nom: String = NOMS[emplacement][n]
			if nom == "":
				continue
			var teintes: Array = [""]
			if n >= 1 and emplacement in ["torse", "jambes", "cape"]:
				teintes = TEINTES.keys()
			for teinte in teintes:
				var id := "%s_%d" % [emplacement, n] + ("" if teinte == "" else "_" + String(teinte).split(" ")[0])
				var recette: Dictionary = (RECETTES_BIJOUX if emplacement == "bijou" else
					RECETTES_ARMES if emplacement == "arme" else RECETTES)[n].duplicate()
				if teinte != "":
					recette["teinture"] = int(recette.get("teinture", 0)) + 1
				var couleur: Color = COULEURS_NIVEAU[n] if teinte == "" else TEINTES[teinte]
				_tous[id] = {
					"nom": nom + ("" if teinte == "" else " (" + teinte + ")"),
					"emplacement": emplacement,
					"niveau": n,
					"stats": _stats(emplacement, n),
					"recette": recette,
					"couture": COUTURE_REQUISE[n],
					"prix": int(PRIX[n] * (1.3 if teinte != "" else 1.0) * (1.4 if emplacement == "arme" else 1.0)),
					"vente": "forge" if emplacement == "arme" else "bijouterie" if emplacement == "bijou" else ("tailleur" if n <= 3 and teinte == "" else ""),
					"couleur": couleur,
				}
	# Les armures des forgerons (scripts/armures.gd) : « torse_4_plate ».
	for serie in Armures.SERIES:
		var a: Dictionary = Armures.SERIES[serie]
		var n: int = a["niveau"]
		for emplacement in Armures.EMPLACEMENTS:
			_tous["%s_%d_%s" % [emplacement, n, serie]] = {
				"nom": a["noms"][emplacement], "emplacement": emplacement, "niveau": n, "stats": Armures.stats(emplacement, n),
				"recette": {}, "couture": 0, "prix": int(a["prix"] * (1.5 if emplacement == "torse" else 1.0)), "vente": "" if a.get("sur_commande", false) else "forge",
				"couleur": a["habit"], "serie": serie,
			}
	for a in [["mythril", 6, "Sabre de mythril", 500], ["orichalque", 7, "Lame d'orichalque", 900]]:
		_tous["arme_%d_%s" % [a[1], a[0]]] = {"nom": a[2], "emplacement": "arme", "niveau": a[1], "stats": _stats("arme", a[1]),
			"recette": {}, "couture": 0, "prix": a[3], "vente": "", "couleur": Color.WHITE, "serie": a[0]}
	# Les trésors de couronne (scripts/couronne.gd) : ni vendus, ni cousus.
	for t in [["tete_6_orvelane", "Couronne d'Orvelane", "tete", {"defense": 14, "garde": 40, "vie": 40}], ["tete_6_partagee", "Demi-couronne d'Orvelane", "tete", {"defense": 12, "garde": 45, "vitesse": 0.06}],
			["tete_6_valcendre", "Couronne refondue de Valcendre", "tete", {"defense": 18, "garde": 30, "degats_arme": 0.12}], ["tete_6_valcendre_moitie", "Demi-couronne de Valcendre", "tete", {"defense": 16, "garde": 35, "degats_arme": 0.1}],
			["bijou_6_maitres", "Poinçon des Maîtres", "bijou", {"defense": 12, "degats_arme": 0.15}],
			["bijou_6_conseil", "Anneau du Conseil", "bijou", {"vie": 60, "degats_pouvoir": 0.15}]]:
		_tous[t[0]] = {"nom": t[1], "emplacement": t[2], "niveau": 6, "stats": t[3], "recette": {}, "couture": 0, "prix": 0, "vente": "", "couleur": Color.WHITE, "serie": "couronne" if t[2] == "tete" else ""}
	return _tous


static func _stats(emplacement: String, n: int) -> Dictionary:
	match emplacement:
		"tete": return {"defense": 2 * n, "garde": 5 * n}
		"torse": return {"vie": 10 * n, "defense": 3 * n + 1}
		"jambes": return {"defense": 2 * n + 1, "vitesse": 0.02 * n}
		"pieds": return {"vitesse": 0.04 * n, "defense": n}
		"mains": return {"degats_pouvoir": 0.05 * n, "defense": n}
		"cape": return {"defense": n, "garde": 10 * n}
		"arme": return {"degats_arme": 8 + 7 * n}
		"bijou": return {"degats_pouvoir": 0.04 * n, "vie": 5 * n}
	return {}


static var _materiaux := {}


## Tous les matériaux : ce qui se ramasse, les minerais, les lingots → { nom, couleur, ou }.
static func materiaux() -> Dictionary:
	if _materiaux.is_empty():
		_materiaux = MATERIAUX.duplicate()
		for table in [Minerais.MINERAIS, Minerais.LINGOTS]:
			for id in table:
				var m: Dictionary = table[id]
				_materiaux[id] = {"nom": m["nom"], "couleur": (m["teinte"] as Color).lightened(0.15), "ou": m["ou"]}
	return _materiaux


static func infos(id: String) -> Dictionary:
	return tous().get(id, {})


static func nom_materiau(id: String) -> String:
	return materiaux().get(id, {"nom": id})["nom"]


## « 3 Fibre de lin, 1 Cuir »
static func texte_recette(recette: Dictionary) -> String:
	var morceaux := []
	for m in recette:
		morceaux.append("%d %s" % [recette[m], nom_materiau(m)])
	return ", ".join(morceaux)


static func texte_stats(stats: Dictionary) -> String:
	var morceaux := []
	for s in stats:
		var v = stats[s]
		match s:
			"vie": morceaux.append("+%d vie" % v)
			"defense": morceaux.append("+%d défense" % v)
			"vitesse": morceaux.append("%+d %% vitesse" % roundi(v * 100))
			"degats_pouvoir": morceaux.append("+%d %% pouvoir" % roundi(v * 100))
			"garde": morceaux.append("+%d garde" % v)
			"degats_arme": morceaux.append("%s%d dégâts" % ["+" if stats.size() > 1 else "", v])
	return ", ".join(morceaux)
