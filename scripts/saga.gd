extends Node3D
## Fait vivre la quête principale décrite dans scripts/recit.gd (nœud « Saga » créé par main.gd).
## L'étape en cours est gardée dans GameState.drapeaux["saga"] (son identifiant), donc sauvegardée avec le reste.
## Elle commence toute seule quand le joueur a un sloop et au moins un marin.

const Recit := preload("res://scripts/recit.gd")
const Lieux := preload("res://scripts/lieux.gd")
const Iles := preload("res://scripts/iles.gd")
const Cloche := preload("res://scripts/cloche.gd")
const ObjetRecit := preload("res://scenes/items/objet_recit.gd")
const PNJ := preload("res://scenes/pnj/pnj.tscn")
const BANDIT := preload("res://scenes/ennemis/bandit.tscn")
const Costumes := preload("res://scripts/costumes_chefs.gd")
const GRIS := Color(0.21, 0.225, 0.24)
const TENUES_GRISES := ["hommes/Suit", "hommes/Suit,Worker,Worker,Swat", "hommes/Suit_catogan"]
## On s'écarte des camps de bandits et des habitants d'au moins cette distance.
const PAS := 1.6

signal etape_change(id: String)

var pret := false
var cloches := {}
## Ce que l'étape a posé dans le monde (effacé à la suivante).
var _poses: Array[Node3D] = []
var _personnage: Node3D
var _lignes_d_avant := PackedStringArray()
var _choix_d_avant := PackedStringArray()
var _restants := 0
var _lance := false
var _suite: Array[Node3D] = []
var _fin := Callable()
## L'île d'Aubemer, une fois remontée (scripts/aubemer.gd).
var aubemer: Node3D
var _batit := false


func _ready() -> void:
	add_to_group("saga")
	for i in 6:
		await get_tree().physics_frame
	for id: String in Recit.CLOCHES:
		_poser_cloche(id)
	pret = true
	GameState.partie_chargee.connect(_installer)
	_installer()
	var minuterie := Timer.new()
	minuterie.wait_time = 0.5
	minuterie.autostart = true
	minuterie.timeout.connect(_surveiller)
	add_child(minuterie)


func etape() -> Dictionary:
	var i := Recit.rang(str(GameState.drapeaux.get("saga", "")))
	return Recit.ETAPES[i] if i >= 0 else {}


## Chapitres déjà vécus, pour le carnet : [[titre, résumé]…].
static func carnet() -> Array:
	var id := str(GameState.drapeaux.get("saga", ""))
	var jusqu_a := 0
	if id == "fin":
		jusqu_a = Recit.CHAPITRES.size()
	elif Recit.rang(id) >= 0:
		jusqu_a = Recit.ETAPES[Recit.rang(id)]["chapitre"]
	return Recit.CHAPITRES.slice(0, jusqu_a)


func commencer() -> void:
	_passer_a(Recit.ETAPES[0]["id"])


func _surveiller() -> void:
	if not GameState.drapeaux.has("saga"):
		var bateau := get_tree().get_first_node_in_group("barque_joueur")
		if bateau and bateau.niveau >= 2 and not GameState.equipage.is_empty() and not GameState.en_dialogue:
			commencer()
		return
	var e := etape()
	if e.get("existant", false) and not is_instance_valid(_personnage) and not _batit:
		_aborder(e)
		if _personnage:
			_montrer_quete(e, _personnage.global_position)
	if e.get("genre", "") == "combat" and not _lance:
		var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
		if joueur and joueur.global_position.distance_to(_lieu(e)) < 26.0:
			_lancer_combat(e)


# --- Passer d'une étape à l'autre -----------------------------------------------

func finir() -> void:
	var e := etape()
	if e.is_empty():
		return
	if e.get("or", 0) > 0:
		GameState.ajouter_or(e["or"])
	if e.get("xp", 0) > 0:
		GameState.gagner_xp(e["xp"])
	var i := Recit.rang(e["id"]) + 1
	if i >= Recit.ETAPES.size():
		GameState.drapeaux["saga"] = "fin"
		GameState.sauvegarder(true)
		_installer()
		return
	if Recit.ETAPES[i]["chapitre"] != e["chapitre"]:
		GameState.afficher_message("Carnet mis à jour : « %s »" % Recit.CHAPITRES[e["chapitre"]][0])
	_passer_a(Recit.ETAPES[i]["id"])


func _passer_a(id: String) -> void:
	GameState.drapeaux["saga"] = id
	GameState.drapeaux.erase("saga_compte")
	GameState.sauvegarder(true)
	_installer()


## Prépare l'étape en cours (au lancement, après un chargement, ou en passant à la suivante).
func _installer() -> void:
	if not pret or _batit:
		return
	_ranger()
	if GameState.drapeaux.get("aubemer_remontee", false):
		if aubemer == null:
			await _batir_aubemer()
			aubemer.show()
			_ouvrir_aubemer()
		_regler_mere_cloche()
	var e := etape()
	for id: String in cloches:
		cloches[id].verrou = _verrou(id)
	etape_change.emit(str(GameState.drapeaux.get("saga", "")))
	if e.is_empty():
		return
	var ou := _lieu(e)
	match e["genre"]:
		"parler", "apporter":
			if e.get("existant", false):
				_aborder(e)
			else:
				_personnage = _faire_venir(e, ou)
				_personnage.va_parler.connect(_preparer_paroles)
				_personnage.dialogue_termine.connect(_apres_paroles)
			if _personnage:
				ou = _personnage.global_position
		"ramasser":
			for i in int(e["nombre"]) - int(GameState.drapeaux.get("saga_compte", 0)):
				var o := ObjetRecit.new()
				o.dessin = e["objet"]
				o.libelle = e["libelle"]
				var angle := TAU * i / float(e["nombre"]) + 0.6
				var d: float = float(e.get("rayon", 8.0)) * (0.55 + 0.45 * float(i % 2))
				_poses.append(o)
				add_child(o)
				o.global_position = place_libre(e["ile"], ou + Vector3(cos(angle), 0, sin(angle)) * d, 0.5)
				o.ramasse.connect(_ramasser)
		"suite":
			for i in e["points"].size():
				var f := preload("res://scenes/world/fanal_recit.gd").new()
				f.nom = e["noms"][i]
				_poses.append(f)
				_suite.append(f)
				add_child(f)
				f.global_position = place_libre(e["ile"], _polaire(e["ile"], e["points"][i]), 0.7)
				f.allume_par_joueur.connect(_verifier_suite)
		"chef":
			if GameState.drapeaux.get("chef_" + e["chef"], false):
				finir.call_deferred()
				return
			_faire_venir_chef(e, ou)
	_montrer_quete(e, ou)


## Un habitant déjà là reçoit les paroles de l'étape. Dans un royaume, il n'existe qu'à l'approche de son village : `_surveiller` réessaie.
func _aborder(e: Dictionary) -> void:
	_personnage = _trouver_habitant(e["qui"])
	if _personnage == null:
		return
	_lignes_d_avant = _personnage.lignes
	_choix_d_avant = _personnage.choix
	_personnage.va_parler.connect(_preparer_paroles)
	_personnage.dialogue_termine.connect(_apres_paroles)


func _montrer_quete(e: Dictionary, ou: Vector3) -> void:
	var texte: String = e["quete"]
	if e["genre"] == "ramasser" and e["nombre"] > 1:
		texte += " (%d / %d)" % [GameState.drapeaux.get("saga_compte", 0), e["nombre"]]
	GameState.definir_quete(texte, ou)


func _ranger() -> void:
	if is_instance_valid(_personnage):
		if _personnage.va_parler.is_connected(_preparer_paroles):
			_personnage.va_parler.disconnect(_preparer_paroles)
			_personnage.dialogue_termine.disconnect(_apres_paroles)
		if _personnage.get_parent() == self:
			_personnage.queue_free()
		else:
			_personnage.lignes = _lignes_d_avant
			_personnage.choix = _choix_d_avant
	_personnage = null
	for n in _poses:
		if is_instance_valid(n):
			n.queue_free()
	_poses.clear()
	_suite.clear()
	_restants = 0
	_lance = false
	_fin = Callable()


# --- Parler ---------------------------------------------------------------------

func _preparer_paroles(pnj: Node3D) -> void:
	var e := etape()
	if "proposition" in pnj:
		# Il a aussi une mission à donner : elle attendra la prochaine conversation.
		pnj.proposition = false
		pnj.remise = false
	pnj.choix = PackedStringArray(e.get("choix", []))
	pnj.lignes = PackedStringArray(e["lignes"])
	if e["genre"] == "apporter" and GameState.drapeaux.get("saga_compte", 0) > 0:
		pnj.lignes = PackedStringArray(e["merci"] if GameState.a_materiaux(e["materiaux"]) else e["attente"])


func _apres_paroles(_pnj: Node3D) -> void:
	var e := etape()
	if e.is_empty():
		return
	if e["genre"] == "apporter":
		var deja: bool = GameState.drapeaux.get("saga_compte", 0) > 0
		GameState.drapeaux["saga_compte"] = 1
		if deja and GameState.a_materiaux(e["materiaux"]):
			GameState.retirer_materiaux(e["materiaux"])
			Sons.jouer("impact", _personnage.global_position)
			finir()
		return
	if not e.has("choix"):
		finir()
		return
	var k := GameState.dernier_choix
	if k < 0 or k >= e["choix"].size():
		return
	var cout: int = e["cout"][k] if e.has("cout") else 0
	if cout > GameState.pieces_or:
		GameState.afficher_message("Il te faut %d pièces d'or." % cout)
		return
	if cout > 0:
		GameState.ajouter_or(-cout)
	if e.has("gain"):
		GameState.drapeaux[e["gain"][k]] = true
	if e["id"] == "choix":
		_jouer_la_fin()
	_raconter(e["qui"], e["reponses"][k], finir)


## Quelques lignes lues dans la boîte de dialogue, puis `ensuite`.
func _raconter(qui: String, lignes: Array, ensuite: Callable) -> void:
	_fin = ensuite
	while GameState.en_dialogue:
		await get_tree().process_frame
	GameState.demarrer_dialogue(self, qui, PackedStringArray(lignes))


func fin_dialogue() -> void:
	var f := _fin
	_fin = Callable()
	if f.is_valid():
		f.call()


func _trouver_habitant(qui: String) -> Node3D:
	for n in get_tree().get_nodes_in_group("interactif"):
		if n.has_signal("va_parler") and n.get("nom") == qui:
			return n
	return null


func _faire_venir(e: Dictionary, ou: Vector3) -> Node3D:
	var p := PNJ.instantiate()
	p.nom = e["qui"]
	p.tenue = e["tenue"]
	p.peuple = e.get("peuple", "")
	p.position = ou
	var centre: Vector2 = Iles.ILES[e["ile"]]["position"]
	p.rotation.y = atan2(ou.x - centre.x, ou.z - centre.y)
	add_child(p)
	if e.get("gris", false):
		Costumes.habiller(p.modele, "aubemer")
	return p


func _faire_venir_chef(e: Dictionary, ou: Vector3) -> void:
	var c := BANDIT.instantiate()
	c.set_script(load("res://scenes/ennemis/chef.gd"))
	c.id = e["chef"]
	c.vie_max = 780
	c.degats = 24
	c.butin = 200
	c.vitesse = 5.0
	c.position = ou + Vector3.UP * 0.6
	add_child(c)
	_poses.append(c)
	c.vaincu.connect(func(b: Node3D) -> void:
		_poses.erase(b)
		await get_tree().create_timer(2.5).timeout
		if etape().get("genre", "") == "chef":
			finir())


# --- Cloches --------------------------------------------------------------------

func _poser_cloche(id: String) -> void:
	var f: Array = Recit.CLOCHES[id]
	var c := Cloche.new()
	c.nom = f[0]
	c.rang = f[3]
	c.cadre = f[4]
	c.habit = f[5]
	c.name = "Cloche_" + id
	c.position = place_libre(f[1], _polaire(f[1], f[2]), 2.0) - Vector3.UP * 0.06
	var centre: Vector2 = Iles.ILES[f[1]]["position"]
	c.rotation.y = atan2(c.position.x - centre.x, c.position.z - centre.y)
	add_child(c)
	cloches[id] = c
	c.sonnee.connect(_cloche_sonnee.bind(id))


## Ce qu'on lit tant qu'une cloche ne veut pas chanter ("" = elle sonne).
func _verrou(id: String) -> String:
	var ici := Recit.rang(str(GameState.drapeaux.get("saga", "")))
	if GameState.drapeaux.get("saga", "") == "fin":
		return ""
	for i in Recit.ETAPES.size():
		if Recit.ETAPES[i].get("cloche", "") == id:
			if ici >= i:
				return ""
	return "Une vieille cloche de bronze, gravée de vagues. Tu tires, tu pousses : rien. Il lui manque quelque chose." if ici < 0 \
		else "Le bronze frémit sous ta main, mais la cloche reste muette. Pas encore."


func _cloche_sonnee(id: String) -> void:
	var e := etape()
	if e.get("cloche", "") != id or _lance:
		return
	_lance = true
	load("res://scripts/sensations.gd").secouer(0.35)
	await get_tree().create_timer(2.2).timeout
	if etape() != e:
		return
	if e["genre"] == "concert":
		await _concert(e)
	else:
		_raconter("La voix du bronze", e["souvenir"], finir)


# --- Aubemer --------------------------------------------------------------------

## Les sept cloches se répondent, puis la cité remonte : on la regarde sortir de la mer.
func _concert(e: Dictionary) -> void:
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	for i in 6:
		Sons.jouer("cloche_%d" % (i + 2), joueur.global_position + Vector3(12, 3, 0).rotated(Vector3.UP, i * 1.1), -2.0 - i, 0.0)
		await get_tree().create_timer(1.1).timeout
	if aubemer == null:
		await _batir_aubemer()
		var vue := Camera3D.new()
		vue.far = 2500.0
		vue.fov = 62.0
		add_child(vue)
		var c := aubemer.global_position
		vue.look_at_from_position(c + Vector3(66, 25, -88), c + Vector3(0, 7, 0))
		var avant := get_viewport().get_camera_3d()
		vue.make_current()
		joueur.set_physics_process(false)
		var glisse := create_tween()
		glisse.tween_method(func(u: float) -> void:
			vue.look_at_from_position(c + Vector3(66, 25, -88).rotated(Vector3.UP, u * 0.5), c + Vector3(0, 7, 0)), 0.0, 1.0, 12.0)
		await aubemer.cite.surgir(9.0)
		await get_tree().create_timer(3.0).timeout
		if is_instance_valid(avant):
			avant.make_current()
		vue.queue_free()
		joueur.set_physics_process(true)
		GameState.drapeaux["aubemer_remontee"] = true
		_ouvrir_aubemer()
	_raconter("La voix du bronze", e["souvenir"], finir)


## Construit l'île, cachée ; rend la main quand tout est posé.
func _batir_aubemer() -> void:
	_batit = true
	var ile := Node3D.new()
	ile.set_script(load("res://scripts/ile_thematique.gd"))
	ile.name = "Ile_aubemer"
	ile.set("id", "aubemer")
	var ou: Vector2 = Iles.ILES["aubemer"]["position"]
	ile.position = Vector3(ou.x, 0, ou.y)
	ile.hide()
	get_parent().add_child(ile)
	while ile.get("cite") == null or not ile.cite.pret:
		await get_tree().process_frame
	for i in 8:
		await get_tree().physics_frame
	aubemer = ile
	_batit = false


## La mer, les cartes et les voyages apprennent qu'il y a une île de plus.
func _ouvrir_aubemer() -> void:
	for n in get_parent().find_children("*", "MeshInstance3D", false, false) + get_parent().find_children("Ocean*", "", true, false):
		if n.has_method("_lire_les_iles"):
			n._lire_les_iles()
	var voyage := get_parent().get_node_or_null("Voyage")
	if voyage:
		voyage.ajouter("aubemer")


## La Mère-Cloche selon la fin choisie : muette, sonnée, ou fendue et tombée sur les dalles.
func _regler_mere_cloche() -> void:
	var c: Node3D = aubemer.cite.cloche
	c.verrou = "La Mère-Cloche. Son bronze est tiède sous ta main. Ce n'est pas encore le moment."
	if GameState.drapeaux.get("mer_chante", false):
		c.verrou = ""
	elif GameState.drapeaux.get("mer_libre", false):
		c.verrou = "La Mère-Cloche, fendue du haut en bas. Le vent passe dans la fente et fait une petite note, toute seule."
		aubemer.cite.briser()


## Ce que l'on voit et entend au moment du choix.
func _jouer_la_fin() -> void:
	if aubemer == null:
		return
	if GameState.drapeaux.get("mer_chante", false):
		aubemer.cite.cloche.sonner()
	else:
		Sons.jouer("cloche_mere", aubemer.cite.cloche.global_position, 4.0, 0.0)
		aubemer.cite.briser(true)
	load("res://scripts/sensations.gd").secouer(0.6)


# --- Combats, objets, fanaux ----------------------------------------------------

func _lancer_combat(e: Dictionary) -> void:
	_lance = true
	GameState.afficher_message(e["cri"])
	Sons.jouer("cloche_7", _lieu(e), -6.0)
	var niveau: int = Iles.ILES[e["ile"]]["niveau"]
	var liste := []
	for groupe in e["ennemis"]:
		for i in groupe[1]:
			liste.append(groupe[0])
	var total := liste.size() + (1 if e.has("capitaine") else 0)
	_restants = total
	for i in total:
		var b := BANDIT.instantiate()
		var chef: bool = i == liste.size()
		b.role = "bretteur" if chef else liste[i]
		b.vie_max = 45 + 28 * niveau
		b.degats = 5 + 3 * niveau
		b.butin = 10 * niveau
		b.armure = clampf(0.08 * (niveau - 1), 0.0, 0.35)
		b.distance_detection = 30.0
		if chef:
			b.vie_max = e["capitaine"]["vie"]
			b.degats = e["capitaine"]["degats"]
			b.vitesse = 5.4
			b.butin = 60
		b.get_node("Corps/Modele").tenue = TENUES_GRISES[2] if chef else TENUES_GRISES[i % 2]
		var angle := TAU * i / float(total)
		b.position = place_libre(e["ile"], _lieu(e) + Vector3(cos(angle), 0, sin(angle)) * 5.0, 0.8) + Vector3.UP * 0.4
		add_child(b)
		b.modele.teindre(GRIS if not chef else GRIS * 0.55)
		Costumes.uniforme(b.modele, 1.0 if not chef else 0.7)
		_poses.append(b)
		if chef:
			b.stable = true
			var nom := Label3D.new()
			nom.text = e["capitaine"]["nom"]
			nom.font_size = 40
			nom.outline_size = 10
			nom.modulate = Color(0.85, 0.88, 0.95)
			nom.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			nom.position.y = 2.75
			b.add_child(nom)
		b.vaincu.connect(_ennemi_vaincu)


func _ennemi_vaincu(b: Node3D) -> void:
	_poses.erase(b)
	_restants -= 1
	if _restants > 0:
		return
	GameState.afficher_message("La Compagnie du Silence se replie.")
	await get_tree().create_timer(1.2).timeout
	if etape().get("genre", "") == "combat":
		finir()


func _ramasser(o: Node3D) -> void:
	_poses.erase(o)
	var e := etape()
	var n := int(GameState.drapeaux.get("saga_compte", 0)) + 1
	GameState.drapeaux["saga_compte"] = n
	if n < int(e["nombre"]):
		_montrer_quete(e, GameState.objectif)
		return
	_raconter(GameState.nom_pirate(), e["trouve"], finir)


func _verifier_suite(f: Node3D) -> void:
	var e := etape()
	var allumes := _suite.filter(func(x): return x.allume).size()
	if _suite[e["ordre"][allumes - 1]] != f:
		GameState.afficher_message(e["erreur"])
		Sons.jouer("goutte", f.global_position)
		await get_tree().create_timer(0.5).timeout
		for x in _suite:
			x.eteindre()
		return
	if allumes == _suite.size():
		Sons.jouer("cloche_4", f.global_position)
		# Les fanaux restent allumés jusqu'à la prochaine étape.
		var gardes := _poses.duplicate()
		_poses.clear()
		finir()
		_poses.append_array(gardes)


# --- Trouver sa place dans l'île ------------------------------------------------

func _polaire(ile: String, ou: Variant) -> Vector3:
	var centre: Vector2 = Iles.ILES[ile]["position"]
	var p: Vector2 = ou if ou is Vector2 else Lieux._direction(ile, ou[0]) * float(ou[1])
	return Vector3(centre.x + p.x, 0, centre.y + p.y)


func _lieu(e: Dictionary) -> Vector3:
	if e.has("cloche"):
		return cloches[e["cloche"]].global_position
	if not e.has("ou"):
		if e.has("points"):
			return place_libre(e["ile"], (_polaire(e["ile"], e["points"][0]) + _polaire(e["ile"], e["points"][1])) * 0.5, 0.5)
		return _polaire(e["ile"], Vector2.ZERO)
	var p := _polaire(e["ile"], e["ou"])
	var royaume := get_parent().get_node_or_null("Ile_" + String(e["ile"]))
	if royaume and "terrain" in royaume and royaume.terrain:
		p.y = royaume.terrain.altitude(e["ou"].x, e["ou"].y)
		return p
	return place_libre(e["ile"], p, 0.6)


## L'endroit libre, sec et plat le plus proche de `voulu`, sur le vrai sol de l'île.
func place_libre(ile: String, voulu: Vector3, rayon: float) -> Vector3:
	var espace := get_world_3d().direct_space_state
	var bulle := PhysicsShapeQueryParameters3D.new()
	var forme := CylinderShape3D.new()
	forme.radius = rayon + 0.3
	forme.height = 1.8
	bulle.shape = forme
	var secours := Vector3.INF
	for anneau in 16:
		var n := maxi(1, anneau * 6)
		for i in n:
			var p := voulu + Vector3(cos(TAU * i / n), 0, sin(TAU * i / n)) * PAS * anneau
			var sol := _sol(espace, p)
			if sol == Vector3.INF or sol.y < 0.95:
				continue
			if secours == Vector3.INF:
				secours = sol
			var plat := true
			for k in 6:
				var bord := _sol(espace, p + Vector3(cos(TAU * k / 6.0), 0, sin(TAU * k / 6.0)) * (rayon + 0.4))
				if bord == Vector3.INF or absf(bord.y - sol.y) > 0.12 + rayon * 0.16:
					plat = false
					break
			if not plat:
				continue
			bulle.transform.origin = sol + Vector3.UP * (1.35 + rayon * 0.1)
			if espace.intersect_shape(bulle, 1).is_empty() and not _dans_une_zone(ile, sol, rayon):
				return sol
	if secours == Vector3.INF:
		push_warning("Saga : aucun sol trouvé près de %s (%s)" % [voulu, ile])
		return Vector3(voulu.x, 1.2, voulu.z)
	return secours


## Les entrées de grotte et les stèles gardent leur place.
func _dans_une_zone(ile: String, p: Vector3, rayon: float) -> bool:
	var centre: Vector2 = Iles.ILES[ile]["position"]
	var q := Vector2(p.x, p.z) - centre
	var grottes: Dictionary = preload("res://scripts/grottes.gd").GROTTES
	if grottes.has(ile):
		var g: Vector3 = grottes[ile]["entree"]
		if q.distance_to(Vector2(g.x, g.y)) < 7.0 + rayon:
			return true
	if Lieux.AUTELS_DU_VENT.has(ile):
		var a: Vector3 = Lieux.AUTELS_DU_VENT[ile]
		if q.distance_to(Vector2(a.x, a.y)) < a.z + rayon:
			return true
	if Lieux.STELES.has(ile):
		var s: Array = Lieux.STELES[ile]
		if q.distance_to(Lieux._direction(ile, s[1]) * float(s[2])) < 7.0 + rayon:
			return true
	return false


## Le sol de l'île sous ce point (Vector3.INF si c'est un toit, un rocher ou la mer).
func _sol(espace: PhysicsDirectSpaceState3D, p: Vector3) -> Vector3:
	var r := PhysicsRayQueryParameters3D.create(Vector3(p.x, 45.0, p.z), Vector3(p.x, -2.0, p.z))
	var t := espace.intersect_ray(r)
	if t.is_empty():
		return Vector3.INF
	var n: Node = t["collider"]
	if not (n.name.begins_with("Plage") or n.name.begins_with("Colline") or n.get_parent().name.begins_with("Plage")):
		return Vector3.INF
	return t["position"]
