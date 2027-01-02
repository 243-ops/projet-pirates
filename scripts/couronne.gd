extends Node3D
## Joue la quête de couronne d'un royaume (données dans scripts/couronnes/<royaume>.gd) : l'appel du régent, les voix à
## gagner de trois manières, le conseil, le duel, le jugement, puis la décision dans la salle du trône (salle_trone.gd).
## main.gd en crée un par royaume. Tout est gardé dans GameState.drapeaux["couronnes"][royaume].
## Actes : "" → appel → voix → conseil → bataille → duel → jugement → trone → fini.

signal acte_change(nouvel_acte: String)

const COURONNES := {"orvelane": preload("res://scripts/couronnes/orvelane.gd"), "valcendre": preload("res://scripts/couronnes/valcendre.gd")}
const Iles := preload("res://scripts/iles.gd")
const Effets := preload("res://scripts/effets.gd")
const Costumes := preload("res://scripts/costumes_chefs.gd")
const ObjetRecit := preload("res://scenes/items/objet_recit.gd")
const Porte := preload("res://scripts/porte_trone.gd")
const Apparence := preload("res://scripts/apparence.gd")
const PNJ := preload("res://scenes/pnj/pnj.tscn")
const BANDIT := preload("res://scenes/ennemis/bandit.tscn")
const GRIS := Color(0.21, 0.225, 0.24)
const TENUES_GRISES := ["hommes/Suit", "hommes/Suit,Worker,Worker,Swat", "hommes/Suit_catogan"]
const ROLES := ["bretteur", "tireur", "bretteur", "brute", "tireur", "bretteur"]

var id := "orvelane"
var D: GDScript
var royaume: Node3D
## Salle du trône ouverte, si le joueur y est.
var salle: Node3D
var temps_restant := 0.0

var _suite := Callable()
var _pas_dit := Callable()
var _avant := {}
var _objets := {}
var _ennemis := {}
var _vague := 0
var _chef: Node3D
var _comte: Node3D
var _porte: Node3D
var _vasque: Node3D
var _lueur: OmniLight3D
var _compteur: Label


func _ready() -> void:
	add_to_group("couronne")
	D = COURONNES[id]
	var m := Timer.new()
	m.wait_time = 0.5
	m.timeout.connect(_surveiller)
	add_child(m)
	m.start()
	GameState.partie_chargee.connect(_recommencer)


# --- L'état --------------------------------------------------------------------------

static func etat_de(royaume_id: String) -> Dictionary:
	if not GameState.drapeaux.get("couronnes") is Dictionary:
		GameState.drapeaux["couronnes"] = {}
	var tous: Dictionary = GameState.drapeaux["couronnes"]
	if not tous.has(royaume_id):
		tous[royaume_id] = {"acte": "", "voix": {}}
	return tous[royaume_id]


## "" tant que rien n'est décidé, sinon « prise », « partagee » ou « rendue ».
static func decision_de(royaume_id: String) -> String:
	return str(etat_de(royaume_id).get("decision", "")) if GameState.drapeaux.has("couronnes") else ""


func etat() -> Dictionary:
	return etat_de(id)


func acte() -> String:
	return etat()["acte"]


func voix(cle: String) -> Dictionary:
	return etat()["voix"].get(cle, {})


func voix_gagnees() -> int:
	return D.VOIX.keys().filter(func(c: String) -> bool: return voix(c).get("gagnee", false)).size()


## La manière la plus employée : cœur, force ou négoce (à égalité, la première choisie).
func maniere() -> String:
	var comptes := {}
	var mieux := "coeur"
	for cle: String in etat()["voix"]:
		var v: String = voix(cle).get("voie", "coeur")
		comptes[v] = int(comptes.get(v, 0)) + 1
		if comptes[v] > int(comptes.get(mieux, 0)):
			mieux = v
	return mieux


func surnom() -> String:
	return D.SURNOMS[maniere()]


func _passer(nouveau: String) -> void:
	etat()["acte"] = nouveau
	_objectif()
	GameState.sauvegarder(true)
	acte_change.emit(nouveau)


## La ligne affichée dans la liste des missions.
func _objectif() -> void:
	var m := "couronne_" + id
	var qui: String = D.REGENT.get_slice(",", 0)
	match acte():
		"appel": GameState.accepter_mission(m, D.TITRE + " : on te demande au château", qui, m + "_appel", 1)
		"voix": GameState.accepter_mission(m, D.TITRE + ", voix gagnées", qui, m, D.VOIX.size())
		"conseil": GameState.accepter_mission(m, D.TITRE + " : le conseil", qui, m + "_conseil", 1)
		"bataille": GameState.accepter_mission(m, "Défends la cour du château", qui, m + "_bataille", 1)
		"duel": GameState.accepter_mission(m, "Affronte " + D.COMTE["nom"], qui, m + "_duel", 1)
		"jugement": GameState.accepter_mission(m, "Décide du sort de " + D.COMTE["nom"], qui, m + "_jugement", 1)
		"trone": GameState.accepter_mission(m, "Entre dans la salle du trône", qui, m + "_trone", 1)
		"fini": GameState.terminer_mission(m)


## Partie chargée : on range ce qui était posé, la minuterie remettra tout.
func _recommencer() -> void:
	_lacher_flamme()
	_vider(_objets)
	_vider(_ennemis)
	for n: Node3D in [_chef, _comte, _vasque]:
		if is_instance_valid(n):
			n.queue_free()
	_chef = null
	_comte = null
	_vasque = null
	_vague = 0
	_suite = Callable()
	_pas_dit = Callable()
	GameState.chef_change.emit("", 0, 1)


func _vider(table: Dictionary) -> void:
	for cle in table:
		for n in table[cle]:
			if is_instance_valid(n):
				n.queue_free()
	table.clear()


# --- Ce qui se passe autour du joueur ------------------------------------------------

func _surveiller() -> void:
	if royaume == null:
		royaume = get_parent().get_node_or_null("Ile_" + D.ILE) as Node3D
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	if joueur == null or royaume == null or not royaume.pret or not GameState.titre_vu:
		return
	if joueur.global_position.y > 300.0:
		return  # dans une grotte ou dans la salle du trône
	if _plat(joueur.global_position - royaume.global_position) > float(Iles.ILES[D.ILE]["rayon"]) + 120.0:
		return
	if acte() == "" and GameState.condition_remplie(D.CONDITION) and not GameState.en_dialogue:
		_passer("appel")
		GameState.afficher_message("Un messager du château te cherche : %s veut te voir." % D.REGENT.get_slice(",", 0))
	if acte() == "":
		return
	_brancher()
	_poser_porte()
	_poser_comte()
	if etat()["voix"].values().any(func(v: Variant) -> bool: return v is Dictionary and v.get("porte", false)) and not is_instance_valid(_vasque):
		_allumer_la_cour()
	match acte():
		"voix":
			for cle: String in etat()["voix"]:
				if not voix(cle).get("gagnee", false):
					_preparer_voix(cle, joueur)
		"bataille", "duel":
			_mener_la_bataille(joueur)


static func _plat(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()


## [x, z] du royaume → point du monde, posé au sol.
func ici(p: Array) -> Vector3:
	return royaume.to_global(Vector3(p[0], royaume.terrain.altitude(p[0], p[1]), p[1]))


## Un point de la cour (repère du château) → point du monde, posé au sol.
func dans_la_cour(p: Vector2) -> Vector3:
	var q: Vector3 = royaume.to_local(royaume.lieux["chateau"].to_global(Vector3(p.x, 0, p.y)))
	return ici([q.x, q.z])


## L'endroit libre le plus proche : hors de l'eau, sans mur ni arbre.
func libre(p: Vector3, rayon := 0.6) -> Vector3:
	var forme := SphereShape3D.new()
	forme.radius = rayon
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forme
	var espace := get_world_3d().direct_space_state
	for k in 40:
		var l := royaume.to_local(p + Vector3(cos(k * 2.4), 0, sin(k * 2.4)) * sqrt(k) * 0.9)
		var sol := ici([l.x, l.z])
		if sol.y < 1.0:
			continue
		q.transform.origin = sol + Vector3.UP * (rayon + 0.55)
		if espace.intersect_shape(q, 1).is_empty():
			return sol
	return p


## Où mène la mission (boussole et mini-carte, voir reperes.gd).
func repere(mission: String, finie: bool) -> Variant:
	if royaume == null or not royaume.pret:
		var c: Vector2 = Iles.ILES[D.ILE]["position"]
		return Vector3(c.x, 0, c.y)
	if mission.begins_with("couronne_"):
		if acte() == "voix":
			for cle: String in D.VOIX:
				if not etat()["voix"].has(cle):
					return ici(D.VOIX[cle]["lieu"])
			return null
		return dans_la_cour(D.COUR if acte() in ["bataille", "duel", "jugement"] else Vector2(0, 2))
	var cle := mission.trim_prefix("voix_")
	var v: Dictionary = D.VOIX[cle]
	var voie: Dictionary = v["voies"][voix(cle).get("voie", "coeur")]
	if finie or voie["genre"] == "apporter":
		return ici(v["lieu"])
	if voie["genre"] == "course" and temps_restant > 0.0:
		return dans_la_cour(D.BATAILLE)
	var mieux: Variant = null
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	for o in _objets.get(cle, []):
		if is_instance_valid(o) and (mieux == null or o.global_position.distance_to(joueur.global_position) < mieux.distance_to(joueur.global_position)):
			mieux = o.global_position
	return mieux if mieux != null else ici(voie.get("ou", v["lieu"]))


# --- Les conversations ---------------------------------------------------------------

## Écoute les habitants de la quête, dehors comme dans la salle du trône.
func _brancher() -> void:
	var noms: Array = [D.REGENT, D.COMTE["nom"]] + D.GARDES
	for cle: String in D.VOIX:
		noms.append(D.VOIX[cle]["qui"])
	for n in get_tree().get_nodes_in_group("interactif"):
		if n.has_signal("va_parler") and n.get("nom") in noms and not n.va_parler.is_connected(_preparer_paroles):
			n.va_parler.connect(_preparer_paroles)
			n.dialogue_termine.connect(_apres_paroles)


func _preparer_paroles(pnj: Node3D) -> void:
	_suite = Callable()
	var saga := get_tree().get_first_node_in_group("saga")
	if (saga and saga.get("_personnage") == pnj) or pnj.get("proposition") or pnj.get("remise"):
		return  # une autre histoire passe d'abord
	var scene := _scene(pnj.nom)
	if scene.is_empty():
		return
	_avant = {"qui": pnj, "lignes": pnj.lignes, "choix": pnj.choix}
	pnj.lignes = PackedStringArray(scene[0])
	pnj.choix = PackedStringArray(scene[1])
	_suite = scene[2]


func _apres_paroles(pnj: Node3D) -> void:
	if _avant.get("qui") == pnj:
		pnj.lignes = _avant["lignes"]
		pnj.choix = _avant["choix"]
	_avant = {}
	var s := _suite
	_suite = Callable()
	if s.is_valid():
		s.call()


## [lignes, choix, suite] selon l'acte ; vide = il dit ses phrases habituelles.
func _scene(qui: String) -> Array:
	if qui in D.GARDES:
		return [[_fin()["salut"]], [], Callable()] if acte() == "fini" else []
	if qui == D.COMTE["nom"]:
		match acte():
			"voix", "conseil": return [D.COMTE["lignes"], D.COMTE["choix"], func() -> void: _repondre(qui, D.COMTE["reponses"], Callable())]
			"jugement": return [D.JUGEMENT, D.JUGEMENT_CHOIX, _juger]
		return []
	if qui == D.REGENT:
		match acte():
			"appel": return [D.APPEL, D.APPEL_CHOIX, _se_presenter]
			"voix": return [D.ATTENTE, [], Callable()]
			"conseil":
				var lignes: Array = D.CONSEIL.duplicate()
				lignes[1] = D.COMMENTAIRES[maniere()]
				return [lignes, D.CONSEIL_CHOIX, _tenir_conseil]
			"trone": return [D.SALLE, D.SALLE_CHOIX, _decider] if is_instance_valid(salle) else [D.TRONE, [], Callable()]
			"fini": return [_fin()["apres"], [], Callable()]
		return []
	for cle: String in D.VOIX:
		if D.VOIX[cle]["qui"] == qui and acte() == "voix":
			return _scene_voix(cle)
	return []


func _scene_voix(cle: String) -> Array:
	var v: Dictionary = D.VOIX[cle]
	var e := voix(cle)
	if e.is_empty():
		var choix := []
		for voie: String in v["voies"]:
			choix.append(v["voies"][voie]["choix"])
		return [v["lignes"], choix, _choisir_voie.bind(cle)]
	if e.get("gagnee", false):
		return []
	var voie: Dictionary = v["voies"][e["voie"]]
	if voie["genre"] == "apporter":
		if not _a_de_quoi(voie):
			return [["Il me faut encore : %s." % _prix(voie)], [], Callable()]
		return [voie["merci"], [], _gagner_voix.bind(cle)]
	if GameState.mission_reussie("voix_" + cle):
		return [voie["merci"], [], _gagner_voix.bind(cle)]
	return [[voie["oui"][-1]], [], Callable()]


func _a_de_quoi(voie: Dictionary) -> bool:
	return GameState.pieces_or >= int(voie.get("or", 0)) and GameState.a_materiaux(voie.get("materiaux", {}))


func _prix(voie: Dictionary) -> String:
	var mots := PackedStringArray()
	if voie.has("or"):
		mots.append("%d pièces d'or (tu en as %d)" % [voie["or"], GameState.pieces_or])
	for m: String in voie.get("materiaux", {}):
		mots.append("%d × %s (tu en as %d)" % [voie["materiaux"][m], preload("res://scripts/objets.gd").nom_materiau(m).to_lower(), int(GameState.inventaire.get(m, 0))])
	return ", ".join(mots)


## La réponse au choix que le joueur vient de faire, puis `ensuite` (rien s'il est parti sans choisir).
func _repondre(qui: String, reponses: Array, ensuite: Callable) -> void:
	var k := GameState.dernier_choix
	if k >= 0 and k < reponses.size():
		_raconter(qui, reponses[k], ensuite)


func _raconter(qui: String, lignes: Array, ensuite: Callable, choix := []) -> void:
	while GameState.en_dialogue:
		await get_tree().process_frame
	_pas_dit = ensuite
	GameState.demarrer_dialogue(self, qui, PackedStringArray(lignes), PackedStringArray(choix))


func fin_dialogue() -> void:
	var f := _pas_dit
	_pas_dit = Callable()
	if f.is_valid():
		f.call()


func _se_presenter() -> void:
	if GameState.dernier_choix == 0:
		_raconter(D.REGENT, D.APPEL_OUI, _passer.bind("voix"))


# --- Les voix ------------------------------------------------------------------------

func _choisir_voie(cle: String) -> void:
	var k := GameState.dernier_choix
	var voies: Dictionary = D.VOIX[cle]["voies"]
	if k < 0 or k >= voies.size():
		return
	var nom: String = voies.keys()[k]
	var voie: Dictionary = voies[nom]
	etat()["voix"][cle] = {"voie": nom}
	GameState.accepter_mission("voix_" + cle, voie["quete"], D.VOIX[cle]["qui"].get_slice(",", 0), "voix_" + cle, int(voie.get("nombre", 1)))
	_raconter(D.VOIX[cle]["qui"], voie["oui"], GameState.sauvegarder.bind(true))


func _gagner_voix(cle: String) -> void:
	var voie: Dictionary = D.VOIX[cle]["voies"][voix(cle)["voie"]]
	if voie["genre"] == "apporter":
		if not _a_de_quoi(voie):
			return
		GameState.retirer_materiaux(voie.get("materiaux", {}))
		if voie.has("or"):
			GameState.ajouter_or(-int(voie["or"]))
	etat()["voix"][cle]["gagnee"] = true
	GameState.terminer_mission("voix_" + cle)
	GameState.gagner_xp(60)
	Sons.jouer("coffre")
	GameState.afficher_message("%s parle pour toi ! (%d / %d)" % [D.VOIX[cle]["nom"], voix_gagnees(), D.VOIX.size()])
	if voix_gagnees() >= D.VOIX.size():
		_passer("conseil")
	else:
		GameState.ajouter_compteur("couronne_" + id)
		GameState.sauvegarder(true)


func _preparer_voix(cle: String, joueur: Node3D) -> void:
	if GameState.mission_reussie("voix_" + cle):
		return
	var voie: Dictionary = D.VOIX[cle]["voies"][voix(cle)["voie"]]
	match voie["genre"]:
		"ramasser":
			if not _objets.has(cle):
				_objets[cle] = []
				var pris: Array = voix(cle).get("pris", [])
				for i in voie["places"].size():
					if not pris.any(func(n: Variant) -> bool: return int(n) == i):
						_objets[cle].append(_poser(voie, libre(ici(voie["places"][i])), _ramasser.bind(cle, i)))
		"course":
			if temps_restant <= 0.0 and _objets.get(cle, []).is_empty():
				_objets[cle] = [_poser(voie, libre(ici(voie["ou"])), _prendre_la_flamme.bind(cle))]
		"combat":
			var ou := ici(voie["ou"])
			var loin := _plat(joueur.global_position - ou)
			if not _ennemis.has(cle) and loin < 42.0:
				var reste := int(voie["nombre"]) - GameState.progression_mission("voix_" + cle)
				_ennemis[cle] = _lever_troupe(ou, reste, voie["cri"], GameState.ajouter_compteur.bind("voix_" + cle))
			elif _ennemis.has(cle) and loin > 130.0:
				_renvoyer(cle)


func _renvoyer(cle: String) -> void:
	for b in _ennemis.get(cle, []):
		if is_instance_valid(b):
			b.queue_free()
	_ennemis.erase(cle)


func _poser(voie: Dictionary, ou: Vector3, quand: Callable) -> Node3D:
	var o := ObjetRecit.new()
	o.dessin = voie.get("modele", "fiole_huile")
	o.libelle = voie["libelle"]
	o.position = ou
	add_child(o)
	if voie["genre"] == "course":
		o.add_child(_flamme(1.2))
	o.ramasse.connect(func(_o: Node3D) -> void: quand.call())
	return o


func _ramasser(cle: String, i: int) -> void:
	var pris: Array = voix(cle).get("pris", [])
	pris.append(i)
	etat()["voix"][cle]["pris"] = pris
	GameState.ajouter_compteur("voix_" + cle)


# --- La flamme à porter --------------------------------------------------------------

static func _flamme(force: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.62, 0.28)
	l.light_energy = 2.2 * force
	l.omni_range = 9.0 * force
	l.position.y = 1.2
	return l


func _prendre_la_flamme(cle: String) -> void:
	_objets.erase(cle)
	temps_restant = float(D.VOIX[cle]["voies"][voix(cle)["voie"]]["temps"])
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	_lueur = _flamme(1.3)
	joueur.add_child(_lueur)
	var couche := CanvasLayer.new()
	couche.layer = 5
	_compteur = Label.new()
	_compteur.theme = load("res://scenes/ui/theme_pirate.tres")
	_compteur.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_compteur.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_compteur.offset_top = 74
	_compteur.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_compteur.add_theme_font_override("font", load("res://assets/polices/titre.ttf"))
	_compteur.add_theme_font_size_override("font_size", 30)
	_compteur.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_compteur.add_theme_constant_override("outline_size", 8)
	couche.add_child(_compteur)
	add_child(couche)
	GameState.afficher_message("La flamme vacille. Cours au château !")


func _process(delta: float) -> void:
	if temps_restant <= 0.0:
		return
	temps_restant -= delta
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	var reste := ceili(temps_restant)
	_compteur.text = "La flamme : %d s" % maxi(reste, 0)
	_compteur.add_theme_color_override("font_color", Color(1.0, 0.84, 0.5) if reste > 20 else Color(1.0, 0.36, 0.22))
	if is_instance_valid(_lueur):
		_lueur.light_energy = 2.9 * (0.8 + 0.2 * sin(temps_restant * 13.0)) * clampf(temps_restant / 25.0, 0.35, 1.0)
	if _plat(joueur.global_position - dans_la_cour(D.BATAILLE)) < 9.0:
		_lacher_flamme()
		for cle: String in D.VOIX:
			if voix(cle).get("voie", "") != "" and D.VOIX[cle]["voies"][voix(cle)["voie"]]["genre"] == "course":
				etat()["voix"][cle]["porte"] = true
				GameState.ajouter_compteur("voix_" + cle)
		_allumer_la_cour()
		Sons.jouer("explosion", joueur.global_position, -8.0)
	elif temps_restant <= 0.0:
		_lacher_flamme()
		GameState.afficher_message("Le vent a soufflé la flamme. Une autre t'attend au fanal.")


func _lacher_flamme() -> void:
	temps_restant = 0.0
	if is_instance_valid(_lueur):
		_lueur.queue_free()
	if is_instance_valid(_compteur):
		_compteur.get_parent().queue_free()


## Le feu du couronnement brûle désormais au milieu de la cour.
func _allumer_la_cour() -> void:
	_vasque = preload("res://scripts/accessoires.gd").new()
	_vasque.sorte = "feu"
	_vasque.name = "FeuDuCouronnement"
	_vasque.position = libre(dans_la_cour(D.BATAILLE), 0.5)
	add_child(_vasque)
	_vasque.add_child(_flamme(1.6))


# --- Le Comte et ses hommes ----------------------------------------------------------

func _poser_porte() -> void:
	if is_instance_valid(_porte):
		return
	_porte = Porte.new()
	_porte.name = "PorteTrone"
	_porte.couronne = self
	_porte.position = D.PORTE
	royaume.lieux["chateau"].add_child(_porte)


func _poser_comte() -> void:
	var present := acte() in ["voix", "conseil", "jugement"]
	if is_instance_valid(_comte) == present:
		return
	if not present:
		_comte.queue_free()
		_comte = null
		return
	_comte = PNJ.instantiate()
	_comte.nom = D.COMTE["nom"]
	_comte.tenue = Costumes.TENUES[D.COMTE["chef"]]["tenue"]
	_comte.position = libre(dans_la_cour(D.COUR), 0.5)
	add_child(_comte)
	Costumes.habiller(_comte.modele, D.COMTE["chef"])
	var vers := dans_la_cour(D.BATAILLE) - _comte.position
	_comte.rotation.y = atan2(-vers.x, -vers.z)
	_brancher()


func _lever_troupe(ou: Vector3, nombre: int, cri: String, quand: Callable) -> Array:
	GameState.afficher_message(cri)
	Sons.jouer("tambour", ou, -4.0)
	var niveau: int = Iles.ILES[D.ILE]["niveau"]
	var troupe := []
	for i in nombre:
		var b := BANDIT.instantiate()
		b.role = ROLES[i % ROLES.size()]
		b.vie_max = 45 + 28 * niveau
		b.degats = 5 + 3 * niveau
		b.butin = 10 * niveau
		b.armure = clampf(0.08 * (niveau - 1), 0.0, 0.35)
		b.distance_detection = 30.0
		b.get_node("Corps/Modele").tenue = TENUES_GRISES[i % 3]
		var a := TAU * i / float(nombre)
		b.position = libre(ou + Vector3(cos(a), 0, sin(a)) * 5.5, 0.7) + Vector3.UP * 0.4
		add_child(b)
		b.modele.teindre(GRIS)
		Costumes.uniforme(b.modele, 1.0)
		b.vaincu.connect(func(_b: Node3D) -> void: quand.call())
		troupe.append(b)
	return troupe


## La page de pierre du royaume, ou bien le drapeau que ses données réclament (PREUVE).
func _preuve() -> bool:
	var drapeau: Variant = D.get_script_constant_map().get("PREUVE")
	return GameState.drapeaux.get(drapeau, false) if drapeau is String else preload("res://scripts/fouilles.gd").a_la_page(D.ILE)


func _tenir_conseil() -> void:
	var k := GameState.dernier_choix
	if k < 0:
		return
	if k == 2 and not _preuve():
		_raconter(D.REGENT, D.SANS_PREUVE, Callable())
		return
	etat()["conseil"] = ["vote", "epee", "preuve"][k]
	_raconter(D.REGENT, D.CONSEIL_REPONSES[k], _passer.bind("bataille" if k == 0 else "duel"))


func _mener_la_bataille(joueur: Node3D) -> void:
	var loin := _plat(joueur.global_position - dans_la_cour(D.BATAILLE))
	if loin > 95.0:
		# Il est parti (ou K.O.) : tout recommencera à son retour.
		if _ennemis.has("bataille") or is_instance_valid(_chef):
			_renvoyer("bataille")
			_vague = 0
			if is_instance_valid(_chef):
				_chef.queue_free()
				GameState.chef_change.emit("", 0, 1)
			_chef = null
		return
	if loin > 38.0 or GameState.en_dialogue:
		return
	if acte() == "duel":
		if _chef == null:
			_faire_entrer_le_comte()
	elif not _ennemis.has("bataille"):
		_ennemis["bataille"] = _lever_troupe(dans_la_cour(D.BATAILLE), D.VAGUES[_vague], D.CRI if _vague == 0 else "Une deuxième ligne franchit la grille !", _un_de_moins)


func _un_de_moins() -> void:
	var debout: Array = _ennemis.get("bataille", []).filter(func(b: Variant) -> bool: return is_instance_valid(b) and not b.mort)
	if not debout.is_empty():
		return
	_ennemis.erase("bataille")
	_vague += 1
	if _vague >= D.VAGUES.size():
		_vague = 0
		_passer("duel")


func _faire_entrer_le_comte() -> void:
	GameState.afficher_message(D.CRI_DUEL)
	_chef = BANDIT.instantiate()
	_chef.set_script(load("res://scenes/ennemis/chef.gd"))
	_chef.id = D.COMTE["chef"]
	_chef.vie_max = D.COMTE["vie"]
	_chef.degats = D.COMTE["degats"]
	_chef.butin = 200
	_chef.vitesse = 5.4
	_chef.position = libre(dans_la_cour(D.COUR), 0.7) + Vector3.UP * 0.4
	add_child(_chef)
	_chef.vaincu.connect(_comte_vaincu)


func _comte_vaincu(_b: Node3D) -> void:
	await get_tree().create_timer(2.5).timeout
	_chef = null
	if acte() == "duel":
		_passer("jugement")


func _juger() -> void:
	var k := GameState.dernier_choix
	if k < 0:
		return
	GameState.drapeaux[D.JUGEMENT_FAITS[k]] = true
	_repondre(D.COMTE["nom"], D.JUGEMENT_REPONSES, _passer.bind("trone"))


# --- La salle du trône ---------------------------------------------------------------

func _fin() -> Dictionary:
	for d: Dictionary in D.DECISIONS:
		if d["cle"] == etat().get("decision", ""):
			return d
	return D.DECISIONS[0]


## E devant la couronne.
func proposer_la_couronne() -> void:
	if acte() == "trone":
		_raconter(D.REGENT, D.SALLE, _decider, D.SALLE_CHOIX)


func _decider() -> void:
	var k := GameState.dernier_choix
	if k < 0 or acte() != "trone":
		return
	var d: Dictionary = D.DECISIONS[k]
	etat()["decision"] = d["cle"]
	etat()["surnom"] = surnom()
	_raconter(D.REGENT, d["paroles"], _couronner.bind(d))


func _couronner(d: Dictionary) -> void:
	GameState.drapeaux[d["fait"]] = true
	GameState.obtenir_objet(d["objet"])
	GameState.equiper(d["objet"])
	GameState.gagner_xp(300)
	_passer("fini")
	GameState.afficher_message(d["message"] % [GameState.nom_pirate(), surnom()])
	Sons.jouer("cloche_mere")
	if is_instance_valid(salle):
		salle.celebrer()
