extends Node3D
## L'Amirauté d'Airain : l'alerte du moment (elle monte quand on la défie, retombe quand on se cache) et ceux qu'elle envoie.
## Niveaux d'alerte : 1 patrouille, 2 chasseurs, 3 escadre, 4 un vaisseau de ligne. La prime (scripts/renommee.gd), elle, ne baisse jamais.
## Nœud « Amiraute » de main.gd, groupe « amiraute ». Dans un test, `active = false` la tient tranquille.

const Renommee = preload("res://scripts/renommee.gd")
const Iles = preload("res://scripts/iles.gd")
const NavireAmiraute = preload("res://scenes/bateaux/navire_amiraute.gd")
const BANDIT := preload("res://scenes/ennemis/bandit.tscn")
const Costumes = preload("res://scripts/costumes_chefs.gd")
const SEUILS := [6.0, 35.0, 65.0, 92.0]
const NIVEAUX := ["", "On te cherche", "Chasseurs en route", "Une escadre te traque", "Vaisseau de ligne !"]
## Niveau d'alerte → navires voulus autour du joueur.
const ESCADRES := [["patrouille"], ["patrouille"], ["patrouille", "chasseur"], ["patrouille", "chasseur", "chasseur"], ["chasseur", "chasseur", "vaisseau"]]
const LOIN := 430.0
## Îles où l'Amirauté ne débarque pas : la terre natale, les quais neutres, et les cailloux trop petits.
const PAISIBLES := ["depart", "escale", "ilot", "caillou", "aubemer"]
const TENUES := ["hommes/Swat", "femmes/Soldier"]

var active := true
var alerte := 0.0
var faux_pavillon := false
var _calme := 99.0
var _pavillon: Node3D
var _attente_navire := 12.0
var _attente_fiche := 2.0
var _attente_escouade := 150.0
var _escouade: Array = []


func _ready() -> void:
	add_to_group("amiraute")
	GameState._touche(&"faux_pavillon", [KEY_B])
	GameState.partie_chargee.connect(_repartir)
	GameState.joueur_reapparu.connect(func() -> void:
		alerte = minf(alerte, 30.0)
		_renvoyer_escouade()
		_renvoyer_l_amirale())


func _repartir() -> void:
	alerte = 0.0
	_poser_severine()
	for n in get_children():
		if n.is_in_group("navire_amiraute"):
			n.queue_free()
	_renvoyer_escouade()
	_renvoyer_l_amirale()


func niveau_alerte() -> int:
	var n := 0
	for s in SEUILS:
		if alerte >= s:
			n += 1
	return n


## On l'a défiée : l'alerte monte.
func signaler(force: float) -> void:
	var avant := niveau_alerte()
	alerte = clampf(alerte + force, 0.0, 100.0)
	_calme = 0.0
	if niveau_alerte() > avant:
		GameState.afficher_message("%s." % NIVEAUX[niveau_alerte()].trim_suffix(" !"))
		_attente_navire = minf(_attente_navire, 5.0)


func _barque() -> Node3D:
	return get_tree().get_first_node_in_group("barque_joueur")


func _joueur() -> Node3D:
	return get_tree().get_first_node_in_group("joueur")


func en_mer() -> bool:
	var b := _barque()
	return b != null and b.pilote != null


func _process(delta: float) -> void:
	if not active or GameState.creation_a_faire or _joueur() == null:
		return
	_compter_la_prime(delta)
	_faire_retomber(delta)
	_envoyer_des_navires(delta)
	_envoyer_une_escouade(delta)
	_guetter_l_amirale(delta)
	_faire_murmurer(delta)
	_poser_un_panneau(delta)


# --- La prime ------------------------------------------------------------------

func _compter_la_prime(delta: float) -> void:
	_attente_fiche -= delta
	if _attente_fiche > 0.0:
		return
	_attente_fiche = 1.5
	var r := Renommee.actualiser()
	if r["gain"] == 0:
		return
	var fiche := get_tree().get_first_node_in_group("fiche_recherche")
	if r["palier"] and fiche:
		fiche.derouler(r["raison"])
	elif r["gain"] >= 100 and Renommee.rang() > 0:
		GameState.afficher_message("Ta prime monte à %s pièces d'or." % Renommee.en_chiffres(Renommee.prime()))


# --- L'alerte --------------------------------------------------------------------

func _faire_retomber(delta: float) -> void:
	for n in get_tree().get_nodes_in_group("navire_amiraute"):
		if n.etat == n.Etat.CHASSE:
			_calme = 0.0
			alerte = minf(alerte + delta * 0.7, 100.0)
			break
	_calme += delta
	if _calme < 5.0 or alerte <= 0.0:
		return
	var avant := niveau_alerte()
	alerte = maxf(alerte - delta * (2.4 if faux_pavillon else 1.1), 0.0)
	if avant > 0 and niveau_alerte() == 0:
		GameState.afficher_message("L'Amirauté a perdu ta trace.")


## B à la barre (Carré à la manette) : hisser ou amener le faux pavillon.
func _unhandled_input(event: InputEvent) -> void:
	var bouton: bool = event is InputEventJoypadButton and event.is_action_pressed(&"attaque_arme")
	if en_mer() and (event.is_action_pressed(&"faux_pavillon") or bouton):
		get_viewport().set_input_as_handled()
		hisser(not faux_pavillon)


func hisser(faux: bool) -> void:
	if faux == faux_pavillon:
		return
	if faux:
		for n in get_tree().get_nodes_in_group("navire_amiraute"):
			if n.etat == n.Etat.CHASSE and n.global_position.distance_to(_barque().global_position) < 70.0:
				GameState.afficher_message("Trop tard pour changer de pavillon : ils te voient ! Sème-les d'abord.")
				return
	faux_pavillon = faux
	_dessiner_pavillon()
	GameState.afficher_message("Faux pavillon hissé : garde tes distances, et ne tire pas." if faux else "Ton vrai pavillon claque au vent.")


func demasquer(navire: Node3D) -> void:
	if faux_pavillon:
		faux_pavillon = false
		_dessiner_pavillon()
		signaler(14.0)
		GameState.afficher_message("%s a reconnu ton visage : le faux pavillon ne sert plus à rien !" % navire.nom_navire)


## Appelée par la barque à chaque tir : on ne canonne pas sous pavillon marchand.
func coup_de_canon() -> void:
	if faux_pavillon:
		faux_pavillon = false
		_dessiner_pavillon()
		GameState.afficher_message("Tu as tiré : ton faux pavillon ne trompe plus personne.")


func _dessiner_pavillon() -> void:
	if is_instance_valid(_pavillon):
		_pavillon.queue_free()
	_pavillon = null
	if not faux_pavillon:
		return
	var b := _barque()
	var haut := 4.0
	for m: MeshInstance3D in b.find_children("Habillage", "MeshInstance3D", true, false):
		haut = maxf(haut, m.position.y + m.get_aabb().end.y)
	_pavillon = Node3D.new()
	var toile := MeshInstance3D.new()
	var plan := PlaneMesh.new()
	plan.orientation = PlaneMesh.FACE_X
	plan.size = Vector2(1.9, 1.2)
	plan.subdivide_width = 12
	plan.subdivide_depth = 2
	toile.mesh = plan
	var m := ShaderMaterial.new()
	m.shader = load("res://scenes/bateaux/pavillon.gdshader")
	toile.material_override = m
	toile.position = Vector3(0, haut + 0.1, 1.0)
	_pavillon.add_child(toile)
	b.add_child(_pavillon)


# --- En mer ------------------------------------------------------------------------

func _envoyer_des_navires(delta: float) -> void:
	_attente_navire -= delta
	if _attente_navire > 0.0:
		return
	_attente_navire = 6.0
	var ou := _joueur().global_position
	var presents := {}
	for n in get_tree().get_nodes_in_group("navire_amiraute"):
		if n.global_position.distance_to(ou) > LOIN and n.etat != n.Etat.CHASSE:
			n.queue_free()
			continue
		presents[n.classe] = int(presents.get(n.classe, 0)) + 1
		if niveau_alerte() >= 2 and not faux_pavillon:
			n.chercher_vers(ou)
	# On ne les croise qu'en mer, une fois que le joueur a vraiment navigué.
	if not en_mer() or not GameState.drapeaux.get("navire_bandit_coule", false):
		return
	for classe: String in ESCADRES[niveau_alerte()]:
		if int(presents.get(classe, 0)) > 0:
			presents[classe] -= 1
			continue
		var p := _place_en_mer(ou)
		if p != Vector3.INF:
			envoyer(classe, p)
		_attente_navire = 10.0 if niveau_alerte() > 1 else 45.0
		return


func envoyer(classe: String, p: Vector3) -> Node3D:
	var n := NavireAmiraute.new()
	n.classe = classe
	n.amiraute = self
	n.position = p
	add_child(n)
	return n


## Hors de vue du joueur, en eau libre.
func _place_en_mer(ou: Vector3) -> Vector3:
	for essai in 24:
		var a := randf() * TAU
		var p := Vector3(ou.x, 0, ou.z) + Vector3(cos(a), 0, sin(a)) * randf_range(190.0, 280.0)
		var libre := true
		for ile in get_tree().get_nodes_in_group("ile"):
			if ile.distance_a_la_cote(p) < 75.0:
				libre = false
				break
		if libre:
			return p
	return Vector3.INF


# --- À terre -----------------------------------------------------------------------

## Vrai si l'on peut déranger le joueur : à pied, sur une île qui n'est pas neutre, sans dialogue, sans grotte, sans chef en colère.
func ile_du_joueur() -> String:
	var j := _joueur()
	if j == null or en_mer() or GameState.en_dialogue or get_tree().get_first_node_in_group("sous_terre") or not j.is_on_floor():
		return ""
	for id: String in Iles.connues():
		var i: Dictionary = Iles.ILES[id]
		if Vector2(j.global_position.x, j.global_position.z).distance_to(i["position"]) > i["rayon"] + 4.0:
			continue
		if id in PAISIBLES or i["theme"] == "royaume" or int(i["niveau"]) < 2:
			return ""
		return id
	return ""


func combat_en_cours() -> bool:
	for e in get_tree().get_nodes_in_group("ennemi"):
		if "en_chasse" in e and e.en_chasse:
			return true
	return false


func _envoyer_une_escouade(delta: float) -> void:
	_escouade = _escouade.filter(func(b): return is_instance_valid(b))
	if Renommee.rang() < 2 and niveau_alerte() < 2:
		return
	_attente_escouade -= delta * (2.5 if niveau_alerte() >= 2 else 1.0)
	if _attente_escouade > 0.0 or not _escouade.is_empty() or faux_pavillon:
		return
	_attente_escouade = 8.0
	var id := ile_du_joueur()
	if id == "" or combat_en_cours():
		return
	_attente_escouade = 420.0
	debarquer(id)


## Trois à six soldats et leur sergent débarquent du côté de la plage la plus proche.
func debarquer(id: String) -> void:
	var saga := get_tree().get_first_node_in_group("saga")
	var j := _joueur()
	if saga == null or j == null:
		return
	var ile: Dictionary = Iles.ILES[id]
	var centre := Vector3(ile["position"].x, 0, ile["position"].y)
	var vers := (j.global_position - centre) * Vector3(1, 0, 1)
	vers = vers.normalized() if vers.length() > 1.0 else Vector3.BACK
	var lieu := centre + vers.rotated(Vector3.UP, 0.7) * float(ile["rayon"]) * 0.82
	var rang := Renommee.rang()
	var nombre := clampi(2 + rang / 2, 3, 6)
	for i in nombre + 1:
		var sergent := i == nombre
		var a := TAU * i / float(nombre + 1)
		var place: Vector3 = saga.place_libre(id, lieu + Vector3(cos(a), 0, sin(a)) * 3.0, 0.7)
		if place == Vector3.INF:
			continue
		var b := BANDIT.instantiate()
		b.role = "bretteur" if sergent or i % 3 != 2 else "tireur"
		b.vie_max = (40 + 24 * int(ile["niveau"])) * (2 if sergent else 1)
		b.degats = 5 + 3 * int(ile["niveau"])
		b.butin = 40 if sergent else 12
		b.armure = clampf(0.05 * rang, 0.0, 0.35)
		b.distance_detection = 90.0
		b.distance_abandon = 130.0
		b.vitesse = 4.8
		b.get_node("Corps/Modele").tenue = TENUES[i % 2]
		b.position = place + Vector3.UP * 0.4
		add_child(b)
		Costumes.marine(b.modele, sergent)
		b.stable = sergent
		_escouade.append(b)
		b.vaincu.connect(_soldat_vaincu)
	if _escouade.is_empty():
		return
	GameState.afficher_message("Une escouade de l'Amirauté débarque ! « Rendez-vous, %s ! »" % GameState.nom_pirate())
	Sons.jouer("conque", lieu)


func _soldat_vaincu(b: Node3D) -> void:
	_escouade.erase(b)
	if _escouade.is_empty():
		GameState.ajouter_compteur("escouades_vaincues")
		signaler(12.0)
		GameState.afficher_message("L'escouade est en déroute.")


func _renvoyer_escouade() -> void:
	for b in _escouade:
		if is_instance_valid(b):
			b.queue_free()
	_escouade.clear()
	_attente_escouade = 240.0


# --- L'Amirale Battant -----------------------------------------------------------------

const AMIRALE := preload("res://scenes/ennemis/amirale.gd")
## Prime à partir de laquelle chaque rencontre peut avoir lieu.
const PRIMES_AMIRALE := [5000, 40000, 100000]
var amirale: Node3D
var _attente_amirale := 60.0
var severine: Node3D


## La rencontre à venir : 1, 2, 3, ou 0 quand l'histoire est finie.
static func prochaine_rencontre() -> int:
	var d: Dictionary = GameState.drapeaux
	if not d.get("battant_1", false):
		return 1
	if not d.get("battant_2", false):
		return 2
	for fin in ["battant_vaincue", "battant_epargnee", "battant_ralliee"]:
		if d.get(fin, false):
			return 0
	return 3


func _guetter_l_amirale(delta: float) -> void:
	_attente_amirale -= delta
	if _attente_amirale > 0.0 or is_instance_valid(amirale) or not _escouade.is_empty():
		return
	_attente_amirale = 10.0
	var n := prochaine_rencontre()
	if n == 0 or Renommee.prime() < PRIMES_AMIRALE[n - 1] or faux_pavillon:
		return
	var id := ile_du_joueur()
	if id == "" or combat_en_cours():
		return
	faire_venir_l_amirale(id)


func faire_venir_l_amirale(id: String) -> Node3D:
	var saga := get_tree().get_first_node_in_group("saga")
	var j := _joueur()
	var n := prochaine_rencontre()
	if saga == null or j == null or n == 0:
		return null
	var devant := -j.global_transform.basis.z * Vector3(1, 0, 1)
	devant = devant.normalized() if devant.length() > 0.1 else Vector3.FORWARD
	var p: Vector3 = saga.place_libre(id, j.global_position + devant * 9.0, 1.2)
	if p == Vector3.INF or p.distance_to(j.global_position) > 30.0:
		return null
	var a := BANDIT.instantiate()
	a.set_script(AMIRALE)
	a.rencontre = n
	var niveau := int(Iles.ILES[id]["niveau"])
	a.vie_max = [620, 950, 1350][n - 1] + 60 * niveau
	a.degats = [13, 18, 23][n - 1] + niveau
	a.butin = 0
	a.vitesse = 4.6
	a.position = p + Vector3.UP * 0.3
	add_child(a)
	amirale = a
	a.rencontre_finie.connect(_fin_de_rencontre.bind(n))
	a.arriver()
	GameState.afficher_message("Un roulement de tambour… Quelqu'un arrive." if n == 1 else "Tu connais ce roulement de tambour.")
	return a


func _fin_de_rencontre(choix: int, n: int) -> void:
	_attente_amirale = 600.0
	alerte = 0.0
	GameState.gagner_xp([90, 160, 260][n - 1])
	if n < 3:
		GameState.drapeaux["battant_%d" % n] = true
	else:
		match choix:
			0:
				GameState.drapeaux["battant_epargnee"] = true
				GameState.afficher_message("Séverine Battant s'en va sans uniforme. « On ne m'avait jamais laissé le dernier mot. Merci. »")
			1:
				GameState.drapeaux["battant_ralliee"] = true
				var b := _barque()
				if b and b.places_libres() > 0:
					GameState.recruter("severine")
					GameState.afficher_message("Séverine Battant rejoint ton équipage. « Je vous préviens : je me lève tôt. »")
				else:
					GameState.afficher_message("Séverine t'attendra à la taverne : ton bateau n'a plus de place à bord.")
					_poser_severine()
			2:
				GameState.drapeaux["battant_vaincue"] = true
				GameState.ajouter_or(600)
				GameState.afficher_message("Les tambours sont brisés. Le Fruit du Tambour retourne au monde.")
	GameState.sauvegarder(true)


## Le joueur est tombé, ou une autre partie est chargée : elle repassera.
func _renvoyer_l_amirale() -> void:
	if is_instance_valid(amirale) and not amirale.fini:
		amirale.queue_free()
		_attente_amirale = 240.0


## Ralliée mais sans place à bord : elle attend à la Taverne du Hareng Joyeux.
func _poser_severine() -> void:
	if is_instance_valid(severine):
		severine.queue_free()
	severine = null
	var taverne := get_tree().current_scene.find_child("Taverne", true, false) as Node3D if get_tree().current_scene else null
	if taverne == null or not GameState.drapeaux.get("battant_ralliee", false) or GameState.a_dans_equipage("severine"):
		return
	var p := preload("res://scenes/pnj/pnj.tscn").instantiate()
	p.set_script(load("res://scenes/pnj/recrue.gd"))
	p.nom = "Séverine Battant"
	p.tenue = "femmes/Suit,Suit,Suit,Soldier_tresse"
	p.id_membre = "severine"
	p.prix = 0
	p.presentation = PackedStringArray(["Capitaine. J'ai compté les clous du plafond : quatre cent douze. Il est temps que je serve à quelque chose."])
	p.position = Vector3(1.2, 0.06, 2.7)
	p.rotation.y = PI
	taverne.add_child(p)
	severine = p


# --- Les ports ---------------------------------------------------------------------------

const PANNEAUX := ["depart", "escale", "orvelane", "valcendre", "sablier", "perchoir", "mycelia", "givre"]
const Panneau := preload("res://scenes/items/panneau_avis.gd")
var _panneaux := {}
var _attente_panneau := 3.0
var _attente_murmure := 20.0


## Un panneau d'avis à côté du drapeau de voyage, dès qu'on en approche.
func _poser_un_panneau(delta: float) -> void:
	_attente_panneau -= delta
	if _attente_panneau > 0.0:
		return
	_attente_panneau = 2.0
	for d in get_tree().get_nodes_in_group("drapeau_voyage"):
		if d.id in PANNEAUX and not _panneaux.has(d.id) and d.pose and d.global_position.distance_to(_joueur().global_position) < 160.0:
			var place := _pres_du_drapeau(d)
			_panneaux[d.id] = null
			if place == Vector3.INF:
				continue
			var p := Panneau.new()
			p.name = "Avis_" + d.id
			p.position = place
			# Il fait face au drapeau, là où l'on arrive.
			var vers: Vector3 = d.global_position - place
			p.rotation.y = atan2(vers.x, vers.z)
			add_child(p)
			_panneaux[d.id] = p
			return


func _pres_du_drapeau(d: Node3D) -> Vector3:
	var espace := get_world_3d().direct_space_state
	var forme := BoxShape3D.new()
	forme.size = Vector3(2.8, 1.8, 2.8)
	var bulle := PhysicsShapeQueryParameters3D.new()
	bulle.shape = forme
	for r: float in [3.6, 5.0, 6.5]:
		for i in 12:
			var a := TAU * i / 12.0
			var p := d.global_position + Vector3(cos(a), 0, sin(a)) * r
			var hauteurs: Array[float] = []
			for c: Vector3 in [Vector3.ZERO, Vector3(1.2, 0, 0), Vector3(-1.2, 0, 0), Vector3(0, 0, 1.2), Vector3(0, 0, -1.2)]:
				var t := espace.intersect_ray(PhysicsRayQueryParameters3D.create(p + c + Vector3.UP * 6.0, p + c + Vector3.DOWN * 4.0))
				if not t.is_empty():
					hauteurs.append(t["position"].y)
			if hauteurs.size() < 5 or hauteurs.max() - hauteurs.min() > 0.4 or absf(hauteurs[0] - d.global_position.y) > 0.8:
				continue
			bulle.transform.origin = Vector3(p.x, hauteurs.max() + 1.1, p.z)
			if espace.intersect_shape(bulle, 1).is_empty():
				return Vector3(p.x, hauteurs.min(), p.z)
	return Vector3.INF


## Un habitant qui te reconnaît : quelques mots au-dessus de sa tête.
func _faire_murmurer(delta: float) -> void:
	_attente_murmure -= delta
	if _attente_murmure > 0.0:
		return
	_attente_murmure = 1.0
	if Renommee.rang() == 0 or GameState.en_dialogue or en_mer():
		return
	for p in get_tree().get_nodes_in_group("interactif"):
		if not (p is CharacterBody3D or p is StaticBody3D) or not "interlocuteur" in p or not p.is_visible_in_tree():
			continue
		if p.global_position.distance_to(_joueur().global_position) > 5.0:
			continue
		_attente_murmure = randf_range(35.0, 60.0)
		var l := Label3D.new()
		l.text = Renommee.murmure()
		l.font = preload("res://assets/polices/texte.ttf")
		l.font_size = 34
		l.outline_size = 10
		l.pixel_size = 0.0042
		l.width = 520
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.modulate = Color(1.0, 0.94, 0.8, 0.0)
		l.position.y = 2.55
		p.add_child(l)
		var a := l.create_tween()
		a.tween_property(l, "modulate:a", 1.0, 0.4)
		a.tween_interval(4.0)
		a.tween_property(l, "modulate:a", 0.0, 0.8)
		a.tween_callback(l.queue_free)
		return
