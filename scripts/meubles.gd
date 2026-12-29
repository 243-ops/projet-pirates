extends "res://scripts/interieur.gd"
## Les meubles que le joueur achète pour sa maison, dessinés en code.
## Un emplacement ne montre qu'un meuble à la fois ; tous ceux qu'on a achetés restent au choix.
## Chaque meuble est dessiné dos au mur (vers -Z), posé à y = 0.

## Emplacement → [nom du rayon, place dans la pièce (parts de X et de Z), rotation en degrés].
const PLACES := {
	"lit": ["Lits", Vector2(-1, -1), 90.0],
	"table": ["Tables", Vector2(0.12, 0.18), 0.0],
	"rangement": ["Rangements", Vector2(0.45, -1), 0.0],
	"tapis": ["Tapis", Vector2(0.12, 0.18), 0.0],
	"mur": ["Murs", Vector2(-0.18, -1), 0.0],
	"coin": ["Coins", Vector2(-1, 0.62), 90.0],
	"lumiere": ["Lustres", Vector2(0.12, 0.18), 0.0],
}
## repos : points de vie gagnés jusqu'au K.O. suivant quand on a dormi dans ce lit.
const MEUBLES := {
	"paillasse": {"nom": "Lit de planches", "place": "lit", "prix": 60, "repos": 5, "texte": "Quatre planches, de la paille propre et une couverture qui gratte."},
	"lit_marin": {"nom": "Lit de marin", "place": "lit", "prix": 180, "repos": 15, "texte": "Une vraie tête de lit, un vrai matelas, et un coffre au pied."},
	"lit_amiral": {"nom": "Lit à baldaquin", "place": "lit", "prix": 520, "repos": 30, "texte": "Quatre colonnes tournées, des rideaux de velours. On y dort comme un amiral."},
	"table_ronde": {"nom": "Table et tabourets", "place": "table", "prix": 70, "texte": "Pour poser sa chope, puis ses coudes."},
	"grande_table": {"nom": "Table de banquet", "place": "table", "prix": 240, "texte": "Deux bancs, un repas servi : tout l'équipage y tient."},
	"table_cartes": {"nom": "Table à cartes", "place": "table", "prix": 380, "texte": "Une carte de l'archipel, un compas, un globe. L'aventure commence ici."},
	"etagere": {"nom": "Étagère garnie", "place": "rangement", "prix": 80, "texte": "Des bocaux, des livres, une bouteille ou deux."},
	"bibliotheque": {"nom": "Bibliothèque", "place": "rangement", "prix": 260, "texte": "Des récits de mer, des atlas, et quelques romans qu'on cache derrière."},
	"tapis_corde": {"nom": "Tapis de voile", "place": "tapis", "prix": 45, "texte": "Taillé dans une vieille voile bleue."},
	"tapis_rouge": {"nom": "Grand tapis d'Orvelane", "place": "tapis", "prix": 210, "texte": "Laine épaisse, teinture de garance, franges nouées à la main."},
	"marine": {"nom": "Tableau de mer", "place": "mur", "prix": 90, "texte": "Une voile au couchant. Le peintre avait le pied marin."},
	"carte_murale": {"nom": "Carte des mers", "place": "mur", "prix": 130, "texte": "Toutes les îles connues, et de la place pour les autres."},
	"trophee": {"nom": "Trophée de capitaine", "place": "mur", "prix": 450, "texte": "Deux sabres croisés derrière un bouclier : on sait chez qui on entre."},
	"plante": {"nom": "Palmier en pot", "place": "coin", "prix": 55, "texte": "Il ne demande que de l'eau et un peu de conversation."},
	"tonnelets": {"nom": "Coin du tonnelier", "place": "coin", "prix": 120, "texte": "Un fût couché et ses chopes. Le bonheur, simplement."},
	"armure": {"nom": "Râtelier d'armes", "place": "coin", "prix": 300, "texte": "Lances, sabres et bouclier, prêts à servir."},
	"lustre_bois": {"nom": "Roue de charrette", "place": "lumiere", "prix": 85, "texte": "Huit bougies, et une seule roue en moins sur la charrette."},
	"lustre_dore": {"nom": "Lustre doré", "place": "lumiere", "prix": 340, "texte": "Deux étages de bougies : même la nuit n'ose pas entrer."},
}

const FABRIQUE := "res://scripts/meubles.gd"


## plafond : hauteur du plafond, pour les lustres. 0 = le meuble seul, pour la vitrine.
static func construire(id: String, plafond := 0.0) -> Node3D:
	var m = load(FABRIQUE).new()
	return m._construire_meuble(id, plafond)


## Le meuble choisi pour un emplacement, "" si aucun.
static func choisi(place: String) -> String:
	return String(GameState.drapeaux.get("place_" + place, ""))


static func possede(id: String) -> bool:
	return GameState.drapeaux.get("meuble_" + id, false)


func _construire_meuble(id: String, plafond: float) -> Node3D:
	_preparer("maison")
	racine.name = "Meuble_" + id
	_g.seed = hash(id)
	H = plafond if plafond > 0.0 else 1.5
	call("_" + id)
	_achever(45.0)
	return racine


func _linge(c: Color) -> StandardMaterial3D:
	return _unie(c, 0.95, 0.0)


## Matelas bombé, drap rabattu, oreillers ; lit de w × l, tête contre le mur.
func _literie(w: float, l: float, y: float, couverture: Color, galon: Color, oreillers: int) -> void:
	var drap := _linge(Color(0.86, 0.81, 0.7))
	_boite(drap, Vector3(w - 0.06, 0.16, l - 0.1), _ici(Vector3(0, y + 0.08, l / 2.0)))
	var n := 12
	var lit := _etoffe(0, couverture, galon, couverture, Vector2(1, 1))
	var haut := func(u: float) -> Vector3:  # Profil de la couverture, d'un bord à l'autre.
		var x := lerpf(-w / 2.0 - 0.02, w / 2.0 + 0.02, u)
		var bord := pow(absf(u * 2.0 - 1.0), 6.0)
		return Vector3(x, y + 0.235 - bord * 0.2 + sin(u * 19.0) * 0.006, 0)
	for i in n:
		var a: Vector3 = haut.call(float(i) / n)
		var b: Vector3 = haut.call(float(i + 1) / n)
		var z0 := Vector3(0, 0, l * 0.36)
		var z1 := Vector3(0, 0, l - 0.02)
		_quad(lit, [a + z0, b + z0, b + z1, a + z1], Vector3.UP, [Vector2(float(i) / n, 0), Vector2(float(i + 1) / n, 0), Vector2(float(i + 1) / n, 1), Vector2(float(i) / n, 1)],
			[Vector2(a.x, 0), Vector2(b.x, 0), Vector2(b.x, l * 0.62), Vector2(a.x, l * 0.62)], true)
		_quad(drap, [a + z0 + Vector3(0, 0.012, -0.02), b + z0 + Vector3(0, 0.012, -0.02), b + z0 + Vector3(0, 0.012, 0.17), a + z0 + Vector3(0, 0.012, 0.17)], Vector3.UP, [], [], true)
		_quad(lit, [a + z1, b + z1, b + z1 - Vector3(0, 0.26, -0.02), a + z1 - Vector3(0, 0.26, -0.02)], Vector3.BACK, [], [], true)
	for i in oreillers:
		var x := (i - (oreillers - 1) / 2.0) * w * 0.46
		_tour(drap, [Vector2(0, -0.09), Vector2(0.6, -0.075), Vector2(0.95, -0.02), Vector2(1.0, 0.0), Vector2(0.95, 0.02), Vector2(0.6, 0.075), Vector2(0, 0.09)],
			Transform3D(Basis(Vector3(w * (0.21 if oreillers > 1 else 0.36), 0, 0), Vector3(0, 0.95, 0.35), Vector3(0, -0.05, 0.19)), Vector3(x, y + 0.26, 0.26)), 14)


func _paillasse() -> void:
	for x in [-0.45, 0.45]:
		_boite(_clair, Vector3(0.07, 0.26, 2.0), _ici(Vector3(x, 0.24, 1.02)))
		for z in [0.08, 1.96]:
			_boite(_clair, Vector3(0.1, 0.55 if z < 1.0 else 0.4, 0.1), _ici(Vector3(x, 0.27 if z < 1.0 else 0.2, z)))
	for z in [0.05, 1.99]:
		_boite(_clair, Vector3(0.9, 0.24, 0.05), _ici(Vector3(0, 0.34, z)))
	_literie(0.88, 1.92, 0.3, Color(0.3, 0.24, 0.17), Color(0.5, 0.42, 0.28), 1)
	_solide(Vector3(1.0, 0.55, 2.05), Vector3(0, 0.27, 1.02))


func _lit_marin() -> void:
	for x in [-0.7, 0.7]:
		_boite(_boise, Vector3(0.07, 0.24, 2.05), _ici(Vector3(x, 0.32, 1.05)))
		for z in [0.07, 2.08]:
			_tour(_boise, [Vector2(0.05, 0), Vector2(0.06, 0.05), Vector2(0.05, 0.2), Vector2(0.05, 0.6 if z > 1.0 else 1.0), Vector2(0.07, 0.63 if z > 1.0 else 1.03), Vector2(0.06, 0.7 if z > 1.0 else 1.1), Vector2(0, 0.74 if z > 1.0 else 1.14)], _ici(Vector3(x, 0, z)), 12)
	_boite(_lambris, Vector3(1.36, 0.62, 0.05), _ici(Vector3(0, 0.68, 0.07)))
	_boite(_boise, Vector3(1.44, 0.09, 0.09), _ici(Vector3(0, 1.0, 0.07)))
	_boite(_boise, Vector3(1.36, 0.4, 0.05), _ici(Vector3(0, 0.38, 2.08)))
	_literie(1.36, 2.0, 0.36, Color(0.1, 0.17, 0.27), Color(0.62, 0.5, 0.28), 2)
	# Coffre au pied du lit.
	_boite(_clair, Vector3(1.0, 0.36, 0.44), _ici(Vector3(0, 0.2, 2.42)))
	_boite(_boise, Vector3(1.04, 0.08, 0.48), _ici(Vector3(0, 0.42, 2.42)))
	for x in [-0.36, 0.36]:
		_boite(_fer, Vector3(0.05, 0.47, 0.5), _ici(Vector3(x, 0.235, 2.42)))
	_boite(_laiton, Vector3(0.1, 0.11, 0.03), _ici(Vector3(0, 0.36, 2.66)))
	_solide(Vector3(1.5, 0.65, 2.65), Vector3(0, 0.32, 1.32))


func _lit_amiral() -> void:
	var velours := Color(0.34, 0.05, 0.07)
	var or_ := Color(0.72, 0.52, 0.22)
	for x in [-0.86, 0.86]:
		_boite(_boise, Vector3(0.09, 0.3, 2.1), _ici(Vector3(x, 0.34, 1.1)))
		for z in [0.08, 2.14]:
			_tour(_boise, [Vector2(0.08, 0), Vector2(0.08, 0.45), Vector2(0.05, 0.5), Vector2(0.075, 0.6), Vector2(0.04, 0.72), Vector2(0.05, 1.3), Vector2(0.035, 1.8), Vector2(0.06, 1.88), Vector2(0.05, 2.12)], _ici(Vector3(x, 0, z)), 14)
			_tour(_laiton, [Vector2(0.045, 2.24), Vector2(0.065, 2.3), Vector2(0.03, 2.36), Vector2(0, 2.44)], _ici(Vector3(x, 0, z)), 12)
		_poutre(_boise, Vector3(x, 2.17, 0.02), Vector3(x, 2.17, 2.2), 0.1, 0.12)
		var m := _etoffe(0, velours, or_, velours, Vector2(1, 1))
		for z in [0.1, 2.1]:
			var s := 1.0 if z < 1.0 else -1.0
			_drap(m, Vector3(x, 2.12, z), Vector3(x, 2.12, z + s * 0.5), Vector3(x, 0.95, z), Vector3(x, 0.95, z + s * 0.16), Vector3(signf(x), 0, 0), 3.0, 0.035, Vector2(0.5, 1.2))
			_drap(m, Vector3(x, 0.95, z), Vector3(x, 0.95, z + s * 0.16), Vector3(x, 0.12, z), Vector3(x, 0.12, z + s * 0.3), Vector3(signf(x), 0, 0), 3.0, 0.03, Vector2(0.4, 0.8))
			_boite(_laiton, Vector3(0.12, 0.05, 0.2), _ici(Vector3(x, 0.95, z + s * 0.08)))
	for z in [0.08, 2.14]:
		_poutre(_boise, Vector3(-0.9, 2.17, z), Vector3(0.9, 2.17, z), 0.1, 0.12)
	_boite(_linge(velours * 0.8), Vector3(1.7, 0.02, 2.05), _ici(Vector3(0, 2.2, 1.1)))
	_boite(_boise, Vector3(1.66, 0.95, 0.06), _ici(Vector3(0, 0.85, 0.08)))
	_boite(_linge(velours), Vector3(1.4, 0.6, 0.05), _ici(Vector3(0, 0.95, 0.12)))
	_boite(_boise, Vector3(1.66, 0.42, 0.06), _ici(Vector3(0, 0.42, 2.14)))
	_literie(1.66, 2.05, 0.42, velours, or_, 2)
	_solide(Vector3(1.85, 0.75, 2.25), Vector3(0, 0.37, 1.12))


func _tabouret(p: Vector3) -> void:
	_tour(_clair, [Vector2(0.17, 0.43), Vector2(0.18, 0.45), Vector2(0.17, 0.48), Vector2(0, 0.48)], _ici(p), 14)
	for k in 3:
		var a := TAU * k / 3.0 + p.x
		_tube(_boise, p + Vector3(cos(a) * 0.17, 0, sin(a) * 0.17), p + Vector3(cos(a) * 0.1, 0.45, sin(a) * 0.1), 0.022, 0.028, 7)


func _table_ronde() -> void:
	_tour(_clair, [Vector2(0, 0.71), Vector2(0.58, 0.71), Vector2(0.6, 0.74), Vector2(0.58, 0.77), Vector2(0, 0.77)], _ici(Vector3.ZERO), 24)
	_tour(_boise, [Vector2(0.09, 0.08), Vector2(0.06, 0.2), Vector2(0.09, 0.4), Vector2(0.05, 0.6), Vector2(0.14, 0.71)], _ici(Vector3.ZERO), 12)
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		_poutre(_boise, Vector3(0, 0.13, 0), Vector3(cos(a) * 0.42, 0.04, sin(a) * 0.42), 0.08, 0.09)
	for k in 3:
		var a := TAU * k / 3.0 + 0.9
		_tabouret(Vector3(cos(a) * 0.86, 0, sin(a) * 0.86))
	_chope(Vector3(0.28, 0.77, 0.1), 0.6)
	_bouteille(Vector3(-0.1, 0.77, -0.22), 0.32, 0.05, 1)
	_bougie(Vector3(-0.05, 0.77, 0.12))
	_solide(Vector3(1.1, 0.8, 1.1), Vector3(0, 0.4, 0))


func _grande_table() -> void:
	_boite(_clair, Vector3(2.0, 0.07, 0.85), _ici(Vector3(0, 0.76, 0)))
	for x in [-0.75, 0.75]:
		_boite(_boise, Vector3(0.1, 0.08, 0.75), _ici(Vector3(x, 0.05, 0)))
		_poutre(_boise, Vector3(x, 0.06, -0.28), Vector3(x, 0.72, 0.2), 0.09, 0.09)
		_poutre(_boise, Vector3(x, 0.06, 0.28), Vector3(x, 0.72, -0.2), 0.09, 0.09)
	_poutre(_boise, Vector3(-0.8, 0.38, 0), Vector3(0.8, 0.38, 0), 0.07, 0.09)
	for z in [-0.75, 0.75]:
		_boite(_clair, Vector3(1.8, 0.05, 0.28), _ici(Vector3(0, 0.45, z)))
		for x in [-0.7, 0.7]:
			_boite(_boise, Vector3(0.06, 0.44, 0.24), _ici(Vector3(x, 0.22, z)))
	var etain := _unie(Color(0.42, 0.42, 0.42), 0.4, 0.8)
	for i in 4:
		var p := Vector3(-0.7 + 0.47 * i, 0.8, 0.24 if i % 2 else -0.24)
		_tour(etain, [Vector2(0, 0), Vector2(0.09, 0.003), Vector2(0.12, 0.018), Vector2(0.09, 0.01), Vector2(0, 0.008)], _ici(p), 16)
		_chope(p + Vector3(0.18, 0, 0.0), 1.0 + i)
	# Miche, volaille rôtie et chandelier.
	_tour(_unie(Color(0.55, 0.33, 0.14), 0.9, 0.0), [Vector2(0.13, 0), Vector2(0.15, 0.04), Vector2(0.1, 0.1), Vector2(0, 0.12)], _ici(Vector3(-0.35, 0.8, 0.02)), 14)
	_tour(etain, [Vector2(0, 0), Vector2(0.17, 0.004), Vector2(0.2, 0.025), Vector2(0, 0.01)], _ici(Vector3(0.4, 0.8, 0)), 18)
	_tour(_unie(Color(0.5, 0.24, 0.08), 0.45, 0.0), [Vector2(0.05, 0), Vector2(0.11, 0.03), Vector2(0.1, 0.1), Vector2(0, 0.14)], _ici(Vector3(0.4, 0.82, 0)), 14)
	_tour(_laiton, [Vector2(0.07, 0), Vector2(0.02, 0.03), Vector2(0.02, 0.18), Vector2(0.05, 0.2), Vector2(0, 0.2)], _ici(Vector3(0.05, 0.8, 0)), 12)
	_bougie(Vector3(0.05, 1.0, 0))
	_solide(Vector3(2.0, 0.8, 0.9), Vector3(0, 0.4, 0))


func _table_cartes() -> void:
	_boite(_boise, Vector3(1.6, 0.08, 1.0), _ici(Vector3(0, 0.8, 0)))
	_boite(_lambris, Vector3(1.46, 0.14, 0.86), _ici(Vector3(0, 0.7, 0)))
	for x in [-0.68, 0.68]:
		for z in [-0.38, 0.38]:
			_tour(_boise, [Vector2(0.06, 0), Vector2(0.04, 0.06), Vector2(0.06, 0.2), Vector2(0.035, 0.45), Vector2(0.06, 0.62), Vector2(0.06, 0.72)], _ici(Vector3(x, 0, z)), 12)
	var parchemin := _unie(Color(0.76, 0.63, 0.4), 0.9, 0.0)
	_boite(parchemin, Vector3(1.05, 0.008, 0.68), _ici(Vector3(-0.12, 0.845, 0.02), Vector3(0, 0.05, 0)))
	var terre := _unie(Color(0.4, 0.4, 0.2), 0.9, 0.0)
	for i in 9:
		var a := i * 2.4
		_tour(terre, [Vector2(0.03 + 0.012 * (i % 3), 0), Vector2(0.02, 0.005), Vector2(0, 0.006)], _ici(Vector3(-0.12 + cos(a) * 0.05 * i, 0.849, 0.02 + sin(a) * 0.031 * i)), 9)
	for x in [-0.64, 0.4]:
		_tube(parchemin, Vector3(x, 0.87, -0.32), Vector3(x + 0.03, 0.87, 0.36), 0.028, 0.028, 10)
	# Compas, dague plantée, globe.
	for s in [-1.0, 1.0]:
		_tube(_laiton, Vector3(-0.3, 0.98, 0.12), Vector3(-0.3 + s * 0.06, 0.85, 0.16), 0.007, 0.003, 6)
	var g := Vector3(0.6, 1.08, -0.18)
	var mer := _unie(Color(0.1, 0.22, 0.28), 0.35, 0.0)
	var profil := []
	for i in 13:
		var a := -PI / 2.0 + PI * i / 12.0
		profil.append(Vector2(cos(a) * 0.16, sin(a) * 0.16))
	_tour(mer, profil, _ici(g, Vector3(0, 0, 0.4)), 20)
	for i in 14:
		var d := Vector3(cos(i * 2.4) * sqrt(1.0 - pow(i / 7.0 - 1.0, 2.0)), i / 7.0 - 1.0, sin(i * 2.4) * sqrt(1.0 - pow(i / 7.0 - 1.0, 2.0)))
		_tour(terre, [Vector2(0.045, -0.006), Vector2(0.03, 0.006), Vector2(0, 0.008)], Transform3D(Basis(Quaternion(Vector3.UP, d.normalized() if d.y > -0.99 else Vector3.RIGHT)), g + d * 0.157), 8)
	_tour(_laiton, [Vector2(0.1, 0), Vector2(0.09, 0.02), Vector2(0.02, 0.04), Vector2(0.015, 0.09)], _ici(Vector3(0.6, 0.84, -0.18)), 14)
	for i in 14:
		var a := PI * 0.5 + PI * i / 14.0
		var b := PI * 0.5 + PI * (i + 1) / 14.0
		_tube(_laiton, g + Vector3(cos(a), sin(a), 0) * 0.18, g + Vector3(cos(b), sin(b), 0) * 0.18, 0.008, 0.008, 6)
	_bougie(Vector3(0.55, 0.84, 0.3))
	_tabouret(Vector3(-0.3, 0, 0.8))
	_solide(Vector3(1.6, 0.85, 1.0), Vector3(0, 0.42, 0))


func _etagere() -> void:
	for x in [-0.55, 0.55]:
		_boite(_boise, Vector3(0.06, 1.6, 0.32), _ici(Vector3(x, 0.8, 0.18)))
	for i in 4:
		_boite(_clair, Vector3(1.1, 0.04, 0.32), _ici(Vector3(0, 0.12 + 0.47 * i, 0.18)))
	_garnir(-0.48, 0.5, 0.14, 0.18, "bocaux")
	_garnir(-0.48, 0.5, 0.61, 0.18, "livres")
	_garnir(-0.48, 0.5, 1.08, 0.18, "bouteilles")
	_chope(Vector3(-0.3, 1.55, 0.18), 0.5)
	_bocal(Vector3(0.25, 1.55, 0.18), 0.24, 0.08, Color(0.6, 0.46, 0.14))
	_solide(Vector3(1.2, 1.6, 0.36), Vector3(0, 0.8, 0.18))


func _bibliotheque() -> void:
	_boite(_boise, Vector3(1.7, 2.1, 0.04), _ici(Vector3(0, 1.1, 0.03)))
	for x in [-0.86, 0.0, 0.86]:
		_boite(_boise, Vector3(0.07, 2.1, 0.34), _ici(Vector3(x, 1.1, 0.18)))
	_boite(_boise, Vector3(1.9, 0.1, 0.42), _ici(Vector3(0, 0.05, 0.2)))
	_boite(_boise, Vector3(1.95, 0.08, 0.46), _ici(Vector3(0, 2.17, 0.21)))
	_boite(_laiton, Vector3(1.8, 0.02, 0.005), _ici(Vector3(0, 2.11, 0.36)))
	for i in 5:
		var y := 0.12 + 0.41 * i
		_boite(_clair, Vector3(1.7, 0.035, 0.32), _ici(Vector3(0, y, 0.18)))
		if i < 5:
			for x0 in [-0.8, 0.06]:
				if (i * 2 + int(x0 > 0.0)) % 7 == 3:
					_bocal(Vector3(x0 + 0.2, y + 0.018, 0.2), 0.25, 0.08, Color(0.2, 0.3, 0.33))
					_livres(Vector3(x0 + 0.36, y + 0.018, 0.2), Vector3.RIGHT, 6)
				else:
					_livres(Vector3(x0, y + 0.018, 0.2), Vector3.RIGHT, 13)
	_solide(Vector3(1.8, 2.2, 0.4), Vector3(0, 1.1, 0.2))


func _tapis_corde() -> void:
	_tapis(Vector3(0, 0.004, 0), Vector2(2.6, 1.9), Color(0.12, 0.2, 0.28), Color(0.62, 0.58, 0.46), Color(0.3, 0.36, 0.4))


func _tapis_rouge() -> void:
	_tapis(Vector3(0, 0.004, 0), Vector2(3.2, 2.3), Color(0.32, 0.055, 0.05), Color(0.72, 0.52, 0.24), Color(0.08, 0.12, 0.2))


func _marine() -> void:
	_tableau(Vector3(0, 0.45 if H < 2.0 else 1.9, 0), Vector3.BACK, 1.0, 0.7)


func _carte_murale() -> void:
	_tableau(Vector3(0, 0.5 if H < 2.0 else 1.95, 0), Vector3.BACK, 1.25, 0.85, true)


func _trophee() -> void:
	var c := Vector3(0, 0.6 if H < 2.0 else 1.95, 0.05)
	var acier := _unie(Color(0.5, 0.51, 0.53), 0.28, 0.9)
	var o := Transform3D(Basis(Vector3.RIGHT, PI / 2.0), c)
	for s in [-1.0, 1.0]:
		var d := Vector3(s * 0.7, 0.72, 0).normalized()
		_poutre(acier, c - d * 0.32, c + d * 0.62, 0.012, 0.055)
		_boite(_laiton, Vector3(0.2, 0.03, 0.05), Transform3D(Basis(Vector3.BACK, -s * 0.77), c - d * 0.33 + Vector3(0, 0, 0.01)))
		_tube(_noir, c - d * 0.34, c - d * 0.48, 0.02, 0.02)
		_tour(_laiton, [Vector2(0, -0.03), Vector2(0.03, 0), Vector2(0, 0.03)], _ici(c - d * 0.5), 10)
	_tour(_boiserie(Color(0.5, 0.12, 0.09)), [Vector2(0.3, 0.02), Vector2(0.29, 0.05), Vector2(0.12, 0.09)], o, 28)
	_tour(_laiton, [Vector2(0.31, 0.01), Vector2(0.33, 0.035), Vector2(0.3, 0.06), Vector2(0.285, 0.05)], o, 28)
	_tour(_laiton, [Vector2(0.12, 0.085), Vector2(0.1, 0.12), Vector2(0.05, 0.15), Vector2(0, 0.155)], o, 18)
	for k in 8:
		var a := TAU * k / 8.0
		_tour(_laiton, [Vector2(0.02, 0.06), Vector2(0, 0.08)], o * _ici(Vector3(cos(a) * 0.22, 0.01, sin(a) * 0.22)), 8)


func _plante() -> void:
	var argile := _unie(Color(0.52, 0.25, 0.14), 0.9, 0.0)
	var c := Vector3(0, 0, 0.4)
	_tour(argile, [Vector2(0.17, 0), Vector2(0.24, 0.3), Vector2(0.27, 0.32), Vector2(0.27, 0.39), Vector2(0.23, 0.39), Vector2(0.22, 0.34), Vector2(0, 0.34)], _ici(c), 20)
	var vert := [_unie(Color(0.1, 0.24, 0.07), 0.7, 0.0), _unie(Color(0.16, 0.32, 0.09), 0.7, 0.0)]
	_tube(_boiserie(Color(0.6, 0.45, 0.3)), c + Vector3(0, 0.33, 0), c + Vector3(0.03, 0.8, 0.02), 0.05, 0.035)
	for k in 11:
		var a := TAU * k / 11.0 + 0.2 * (k % 2)
		var dehors := Vector3(cos(a), 0, sin(a) * 0.8)
		var cote := Vector3(-sin(a), 0, cos(a))
		var l := _g.randf_range(0.5, 0.68)
		var haut := _g.randf_range(0.3, 0.6)
		var avant := c + Vector3(0.03, 0.78, 0.02)
		for i in 6:
			var u := (i + 1) / 6.0
			var p := c + Vector3(0.03, 0.78, 0.02) + dehors * l * u + Vector3(0, haut * u * (1.5 - 1.35 * u), 0)
			_tube(vert[0], avant, p, 0.007, 0.005, 4)
			for s in [-1.0, 1.0]:
				var bout: Vector3 = (avant + p) / 2.0 + cote * s * 0.2 * sin(PI * minf(u + 0.05, 0.95)) + dehors * 0.08 - Vector3(0, 0.05, 0)
				for dessus in [1.0, -1.0]:
					_quad(vert[(i + k) % 2], [avant, p, bout, bout], Vector3.UP * dessus)
			avant = p
	_solide(Vector3(0.5, 0.8, 0.5), c + Vector3(0, 0.4, 0))


func _tonnelets() -> void:
	_fut_couche(Vector3(-0.1, 0.48, 0.5), 0.34, 0.8)
	_boite(_clair, Vector3(0.36, 0.05, 0.7), _ici(Vector3(0.55, 0.62, 0.42)))
	for z in [0.14, 0.7]:
		_boite(_boise, Vector3(0.3, 0.6, 0.05), _ici(Vector3(0.55, 0.3, z)))
	for i in 3:
		_chope(Vector3(0.52, 0.645, 0.2 + 0.2 * i), 0.4 + i)
	_solide(Vector3(1.3, 0.85, 0.9), Vector3(0.1, 0.42, 0.46))


func _armure() -> void:
	var acier := _unie(Color(0.5, 0.51, 0.53), 0.28, 0.9)
	for y in [0.35, 1.05]:
		_boite(_boise, Vector3(1.2, 0.07, 0.1), _ici(Vector3(0, y, 0.12)))
	for x in [-0.58, 0.58]:
		_boite(_boise, Vector3(0.09, 1.35, 0.1), _ici(Vector3(x, 0.67, 0.08)))
		_boite(_boise, Vector3(0.1, 0.07, 0.5), _ici(Vector3(x, 0.035, 0.25)))
	for i in 3:
		var x := -0.42 + 0.2 * i
		_tube(_clair, Vector3(x, 0.03, 0.3), Vector3(x, 1.75, 0.1), 0.018, 0.018)
		_tour(acier, [Vector2(0.022, 0), Vector2(0.03, 0.05), Vector2(0.055, 0.12), Vector2(0, 0.34)], _ici(Vector3(x, 1.72, 0.1), Vector3(-0.1, 0, 0)), 4)
	for i in 2:
		var x := 0.2 + 0.2 * i
		_poutre(acier, Vector3(x, 0.12, 0.26), Vector3(x, 0.98, 0.2), 0.01, 0.055)
		_boite(_laiton, Vector3(0.17, 0.03, 0.05), _ici(Vector3(x, 0.98, 0.2)))
		_tube(_noir, Vector3(x, 0.99, 0.2), Vector3(x, 1.13, 0.19), 0.018, 0.018)
		_tour(_laiton, [Vector2(0, -0.03), Vector2(0.03, 0), Vector2(0, 0.03)], _ici(Vector3(x, 1.15, 0.19)), 10)
	_bouclier(Vector3(0.0, 0.5, 0.34), Vector3.BACK, 0.27, 1)
	_solide(Vector3(1.3, 1.5, 0.5), Vector3(0, 0.75, 0.25))


func _lustre_bois() -> void:
	var y := H - 0.8
	_lustre(Vector3(0, y, 0), 0.5, 8, _boise, _fer)
	_lampe(Vector3(0, y + 0.1, 0), 1.2, 5.0)


func _lustre_dore() -> void:
	var y := H - 0.95
	_lustre(Vector3(0, y, 0), 0.55, 10, _laiton, _laiton)
	_lustre(Vector3(0, y + 0.32, 0), 0.32, 6, _laiton, _laiton)
	_lampe(Vector3(0, y + 0.25, 0), 1.8, 6.0)
