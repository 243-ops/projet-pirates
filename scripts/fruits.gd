extends RefCounted
## Les 100 fruits du jeu : 20 familles d'éléments, 5 fruits par famille.
## Chaque fruit a :
## - l'effet principal de sa famille (à chaque coup de pouvoir),
## - un effet secondaire (sauf le premier fruit de la famille, plus puissant),
## - une défense (clic droit), propre à la famille,
## - une puissance (multiplie les dégâts) et une couleur.
## Pour ajouter un fruit : un nom dans la liste « noms » d'une famille.
## Pour ajouter un effet : une entrée dans EFFETS, et son traitement dans bandit.gd (subir_attaque).

const EFFETS := {
	"lenteur": "ralentit",
	"brulure": "brûle",
	"foudre": "la foudre saute sur un voisin",
	"immobile": "immobilise",
	"gel": "gèle sur place",
	"poison": "empoisonne longtemps",
	"recul": "repousse loin",
	"fragilite": "rend la cible fragile (+35 % de dégâts)",
	"aveugle": "aveugle (la cible perd ta trace)",
	"vol_vie": "te soigne d'une partie des dégâts",
	"attire": "attire la cible vers toi",
	"perce": "perce les armures",
}

const DEFENSES := {
	"bouclier": "Bouclier : tu encaisses beaucoup moins de dégâts tant que tu le tiens.",
	"soin": "Régénération : tu te soignes tant que tu te concentres.",
	"renvoi": "Riposte : la moitié des coups reçus est renvoyée à l'attaquant.",
	"esquive": "Esquive : un bond rapide pendant lequel rien ne te touche.",
	"voile": "Voile : tu disparais quelques secondes aux yeux des ennemis.",
	"aura": "Aura : tu blesses les ennemis tout autour de toi.",
}

## id de famille : effet principal, défense, couleur, et ses 5 fruits (« Fruit » + nom).
const FAMILLES := {
	"eau": {"effet": "lenteur", "defense": "soin", "couleur": Color(0.35, 0.85, 1.0),
		"noms": ["de l'Écume", "de la Marée", "du Ressac", "de la Bruine", "des Abysses"]},
	"feu": {"effet": "brulure", "defense": "aura", "couleur": Color(1.0, 0.45, 0.15),
		"noms": ["de la Braise", "de la Cendre", "du Brasier", "de l'Étincelle", "de la Fournaise"]},
	"foudre": {"effet": "foudre", "defense": "renvoi", "couleur": Color(1.0, 0.95, 0.35),
		"noms": ["de l'Orage", "de l'Éclair", "du Tonnerre", "de la Tempête", "de la Nuée"]},
	"ronce": {"effet": "immobile", "defense": "renvoi", "couleur": Color(0.45, 0.9, 0.35),
		"noms": ["de la Ronce", "de l'Épine", "de la Liane", "du Chardon", "de la Racine"]},
	"glace": {"effet": "gel", "defense": "bouclier", "couleur": Color(0.75, 0.95, 1.0),
		"noms": ["du Givre", "de la Banquise", "du Frimas", "du Glacier", "du Grésil"]},
	"venin": {"effet": "poison", "defense": "voile", "couleur": Color(0.6, 0.95, 0.2),
		"noms": ["du Venin", "de la Ciguë", "de la Belladone", "de l'Aconit", "du Miasme"]},
	"vent": {"effet": "recul", "defense": "esquive", "couleur": Color(0.85, 1.0, 0.95),
		"noms": ["de la Bourrasque", "du Zéphyr", "du Mistral", "de la Rafale", "de l'Alizé"]},
	"roche": {"effet": "perce", "defense": "bouclier", "couleur": Color(0.65, 0.55, 0.45),
		"noms": ["du Granit", "du Basalte", "du Silex", "de la Falaise", "du Galet"]},
	"ombre": {"effet": "aveugle", "defense": "voile", "couleur": Color(0.45, 0.3, 0.65),
		"noms": ["de l'Ombre", "de la Pénombre", "du Crépuscule", "de la Nuit", "de l'Éclipse"]},
	"lumiere": {"effet": "aveugle", "defense": "soin", "couleur": Color(1.0, 0.95, 0.75),
		"noms": ["de l'Aurore", "de la Lueur", "du Zénith", "du Prisme", "du Halo"]},
	"corail": {"effet": "vol_vie", "defense": "soin", "couleur": Color(1.0, 0.5, 0.55),
		"noms": ["du Corail", "de la Nacre", "de l'Anémone", "du Récif", "de la Perle"]},
	"sable": {"effet": "lenteur", "defense": "esquive", "couleur": Color(0.95, 0.8, 0.5),
		"noms": ["de la Dune", "du Sable", "du Mirage", "du Sirocco", "du Simoun"]},
	"metal": {"effet": "perce", "defense": "bouclier", "couleur": Color(0.75, 0.78, 0.82),
		"noms": ["du Fer", "de l'Acier", "du Cuivre", "de l'Étain", "du Bronze"]},
	"echo": {"effet": "immobile", "defense": "renvoi", "couleur": Color(0.8, 0.7, 1.0),
		"noms": ["de l'Écho", "de la Cloche", "du Murmure", "du Tambour", "du Carillon"]},
	"gravite": {"effet": "attire", "defense": "bouclier", "couleur": Color(0.4, 0.35, 0.9),
		"noms": ["de l'Abîme", "de la Pesanteur", "du Gouffre", "du Vortex", "de l'Orbite"]},
	"brume": {"effet": "aveugle", "defense": "esquive", "couleur": Color(0.8, 0.85, 0.9),
		"noms": ["de la Brume", "du Brouillard", "de la Vapeur", "du Nuage", "de l'Embrun"]},
	"lave": {"effet": "brulure", "defense": "aura", "couleur": Color(1.0, 0.3, 0.1),
		"noms": ["de la Lave", "du Magma", "de l'Obsidienne", "du Volcan", "du Soufre"]},
	"cristal": {"effet": "fragilite", "defense": "renvoi", "couleur": Color(0.7, 0.5, 1.0),
		"noms": ["du Cristal", "du Quartz", "de l'Améthyste", "de l'Opale", "du Saphir"]},
	"spore": {"effet": "poison", "defense": "soin", "couleur": Color(0.7, 0.6, 0.35),
		"noms": ["de la Spore", "de la Mousse", "du Lichen", "de la Morille", "du Mycélium"]},
	"astre": {"effet": "fragilite", "defense": "aura", "couleur": Color(0.95, 0.85, 1.0),
		"noms": ["de la Comète", "de l'Étoile", "du Météore", "de l'Astre", "de la Nébuleuse"]},
}

## Puissance selon la place du fruit dans sa famille (le premier est le plus pur).
const PUISSANCES := [1.15, 1.0, 1.05, 0.95, 1.0]

static var _tous: Dictionary = {}


## Tous les fruits : nom -> { famille, element, effets, defense, couleur, puissance, effet (texte), rare }.
static func tous() -> Dictionary:
	if not _tous.is_empty():
		return _tous
	var ids_effets := EFFETS.keys()
	var i := 0
	for famille in FAMILLES:
		var f: Dictionary = FAMILLES[famille]
		for j in f["noms"].size():
			var effets: Array = [f["effet"]]
			if j > 0:
				var second: String = ids_effets[(i * 3 + j * 5) % ids_effets.size()]
				if second == f["effet"]:
					second = ids_effets[(i * 3 + j * 5 + 1) % ids_effets.size()]
				effets.append(second)
			var couleur: Color = f["couleur"]
			couleur = couleur.from_hsv(fposmod(couleur.h + 0.025 * (j - 2), 1.0), couleur.s, couleur.v)
			var nom := "Fruit " + String(f["noms"][j])
			_tous[nom] = {
				"famille": famille,
				"element": famille,
				"effets": effets,
				"defense": f["defense"],
				"couleur": couleur,
				"puissance": PUISSANCES[j],
				"rare": j == 0,
				"effet": ", ".join(effets.map(func(e): return EFFETS[e])),
			}
		i += 1
	return _tous


static func au_hasard() -> String:
	return tous().keys().pick_random()


static func infos(nom: String) -> Dictionary:
	return tous().get(nom, tous()["Fruit de l'Écume"])


## Texte complet d'un fruit, pour le menu.
static func decrire(nom: String) -> String:
	var d := infos(nom)
	return "%s (%s)\nCoups : %s.\n%s\nPuissance : ×%.2f" % [
		nom, "rare" if d["rare"] else "commun", d["effet"], DEFENSES[d["defense"]], d["puissance"]]
