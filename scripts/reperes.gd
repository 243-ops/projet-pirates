extends RefCounted
## Où aller pour chaque mission annexe en cours : utilisé par la boussole et la mini-carte.
## Une mission se termine chez son donneur ; sinon elle mène à l'objet le plus proche, au navire à couler
## ou, si le lieu n'est pas encore construit (île lointaine), à l'endroit prévu dans les données.

const Iles = preload("res://scripts/iles.gd")
const Lieux = preload("res://scripts/lieux.gd")
const Orvelane = preload("res://scripts/orvelane.gd")

## Une couleur par mission, dans l'ordre où on les accepte (la même dans la liste, sur la boussole et sur la carte).
const COULEURS: Array[Color] = [Color(0.45, 0.85, 1.0), Color(0.75, 0.95, 0.4), Color(1.0, 0.6, 0.85),
	Color(1.0, 0.62, 0.3), Color(0.75, 0.65, 1.0), Color(0.4, 0.95, 0.75)]
## Missions de l'île du Départ dont les objets sont ailleurs : île où chercher.
const AILLEURS := {"herbes_de_lune": "recif", "chasse_pillards": "", "caisses_anselme": "depart"}
## Missions d'Orvelane sans objet à ramasser : lieu où aller.
const LIEUX_ORVELANE := {"fanal_rallume": "fanal", "baron_ronce": "abbaye"}

static var _cache: Array[Dictionary] = []
static var _image := -1000


static func couleur(id: String) -> Color:
	var rang := 0
	for autre in GameState.missions:
		if autre == id:
			break
		if int(GameState.missions[autre]["etat"]) == GameState.MISSION_EN_COURS:
			rang += 1
	return COULEURS[rang % COULEURS.size()]


## Liste de { id, titre, position, couleur, finie } ; recalculée trois fois par seconde au plus.
static func missions(arbre: SceneTree, depuis: Vector3) -> Array[Dictionary]:
	var maintenant := Time.get_ticks_msec()
	if maintenant - _image < 330 and maintenant >= _image:
		return _cache
	_image = maintenant
	return chercher(arbre, depuis)


static func chercher(arbre: SceneTree, depuis: Vector3) -> Array[Dictionary]:
	_cache = []
	for id: String in GameState.missions:
		if int(GameState.missions[id]["etat"]) != GameState.MISSION_EN_COURS:
			continue
		var finie: bool = GameState.mission_reussie(id)
		var ou: Variant = _couronne(arbre, id, finie) if id.begins_with("couronne_") or id.begins_with("voix_") else (_donneur(arbre, id) if finie else _but(arbre, id, depuis))
		if ou != null:
			_cache.append({"id": id, "titre": GameState.missions[id]["titre"], "position": ou, "couleur": couleur(id), "finie": finie})
	return _cache


## Les quêtes de couronne savent elles-mêmes où elles mènent.
static func _couronne(arbre: SceneTree, id: String, finie: bool) -> Variant:
	for c in arbre.get_nodes_in_group("couronne"):
		if id == "couronne_" + c.id or (id.begins_with("voix_") and c.D.VOIX.has(id.trim_prefix("voix_"))):
			return c.repere(id, finie)
	return null


static func _donneur(arbre: SceneTree, id: String) -> Variant:
	for n in arbre.get_nodes_in_group("interactif"):
		if n is Node3D and n.get("id_mission") == id:
			return n.global_position
	return _prevu(id, true)


static func _but(arbre: SceneTree, id: String, depuis: Vector3) -> Variant:
	var compteur: String = GameState.missions[id]["compteur"]
	var candidats: Array[Node] = []
	for n in arbre.get_nodes_in_group("objet_mission"):
		if n.compteur == compteur and n.is_in_group("interactif"):
			candidats.append(n)
	if compteur == "pillards_coules":
		for n in arbre.get_nodes_in_group("navire"):
			if n.get("drapeau_coule") == "" and n.has_method("est_ennemi") and n.est_ennemi():
				candidats.append(n)
	var meilleur: Variant = null
	var plus_pres := INF
	for n: Node3D in candidats:
		var d := n.global_position.distance_squared_to(depuis)
		if d < plus_pres:
			plus_pres = d
			meilleur = n.global_position
	return meilleur if meilleur != null else _prevu(id, false)


## L'endroit écrit dans les données, quand rien n'est encore construit.
static func _prevu(id: String, chez_le_donneur: bool) -> Variant:
	if Orvelane.MISSIONS.has(id):
		var milieu: Vector2 = Iles.ILES["orvelane"]["position"]
		for cle: String in Orvelane.LIEUX:
			var lieu: Dictionary = Orvelane.LIEUX[cle]
			var ici: bool = lieu.get("objets", {}).has(id) or LIEUX_ORVELANE.get(id, "") == cle
			if chez_le_donneur:
				ici = lieu.get("pnj", []).any(func(p: Dictionary) -> bool: return p.get("mission", "") == id)
			if ici:
				var c: Vector2 = milieu + lieu["centre"]
				return Vector3(c.x, 0, c.y)
		return Vector3(milieu.x, 0, milieu.y)
	for ile: String in Lieux.LIEUX:
		for lieu: Dictionary in Lieux.LIEUX[ile]:
			if lieu.get("pnj", []).any(func(p: Dictionary) -> bool: return p.get("mission", "") == id):
				return _milieu(ile)
	if chez_le_donneur:
		return Vector3.ZERO
	return _milieu(AILLEURS[id]) if AILLEURS.get(id, "") != "" else null


static func _milieu(ile: String) -> Vector3:
	var p: Vector2 = Iles.ILES[ile]["position"]
	return Vector3(p.x, 0, p.y)
