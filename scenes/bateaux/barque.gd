extends Node3D
## Le bateau du joueur, amarré au ponton : d'abord une barque, puis un sloop
## acheté au capitaine Mérou (voir NIVEAUX et ameliorer()).
## Débloqué après la mission d'entraînement : E pour monter, ZQSD pour naviguer,
## clic gauche pour tirer au canon, E près d'une côte (ou du ponton) pour débarquer.
## Le bateau n'utilise pas la physique : il évite simplement les îles (groupe « ile »).
## Il fait partie du groupe « navire » : les boulets ennemis peuvent le toucher.
## L'équipage recruté (scripts/equipage.gd) apparaît à bord et donne des bonus.

const Reglages = preload("res://scripts/reglages.gd")
const Navigation = preload("res://scripts/navigation.gd")
const Boulet = preload("res://scripts/boulet.gd")
const Equipage = preload("res://scripts/equipage.gd")
const PersonnageModele = preload("res://scripts/personnage_modele.gd")
const Equipement = preload("res://scripts/equipement.gd")
const Effets = preload("res://scripts/effets.gd")
const Mer = preload("res://scripts/mer.gd")
const Embruns = preload("res://scripts/embruns.gd")
const Navire = preload("res://scripts/navire.gd")

## Ce qui change d'un bateau à l'autre.
const NIVEAUX := {
	1: {
		"nom": "barque", "article": "la barque", "possessif": "Ta barque",
		"type": "barque", "longueur": 6.0,
		"coque": 100, "vitesse": 12.0, "canons": 1, "delai": 1.5,
		"rayon": 3.0, "marge": 2.0,
	},
	2: {
		"nom": "sloop", "article": "le sloop", "possessif": "Ton sloop",
		"type": "sloop", "longueur": 10.0,
		"coque": 200, "vitesse": 14.0, "canons": 2, "delai": 1.2,
		"rayon": 4.0, "marge": 3.0,
	},
	3: {
		"nom": "brick", "article": "le brick", "possessif": "Ton brick", "prix": 900,
		"type": "brick", "longueur": 13.0,
		"coque": 320, "vitesse": 13.5, "canons": 3, "delai": 1.3,
		"rayon": 5.0, "marge": 3.0, "decalage_port": 1.0,
	},
	4: {
		"nom": "frégate", "article": "la frégate", "possessif": "Ta frégate", "prix": 1800,
		"type": "fregate", "longueur": 17.0,
		"coque": 500, "vitesse": 13.0, "canons": 4, "delai": 1.2,
		"rayon": 6.5, "marge": 3.0, "decalage_port": 3.5,
	},
}
## Les marins porteurs d'un fruit attaquent seuls les navires ennemis à cette distance.
const PORTEE_FRUIT_EQUIPAGE := 45.0
const DELAI_FRUIT_EQUIPAGE := 4.0
const VITESSE_RECUL := 4.0
const ACCELERATION := 5.0
const VITESSE_ROTATION := 1.1
const SENSIBILITE_SOURIS := 0.003
const FORCE_CANON := 32.0
const DEGATS_CANON := 25
## Portée quand aucun ennemi n'est visé.
const PORTEE_PAR_DEFAUT := 40.0
const PORTEE_MAX := 90.0
## Membres d'équipage capables de tenir les canons, et leur portée d'attention.
const ARTILLEURS := ["canonniere", "tireuse"]
const PORTEE_ARTILLEUR := 75.0

@export var distance_interaction := 9.0
## Taille de la cible pour les boulets.
@export var rayon_coque := 3.0

var pilote: Node3D = null
var vitesse := 0.0
## Orientation de la caméra (souris), par rapport au bateau.
var lacet := 0.0
var tangage := 0.0
var temps := 0.0
var invite_actuelle := ""
var niveau := 1
var coque_max := 100
var coque := 100
var reparation := 0.0
var recharge_canon := 0.0
var transform_au_port: Transform3D
var modele: Node3D
var pont: Node3D
var port_de_base: Transform3D
var recharge_fruits := 0.0
var soin_accumule := 0.0
var embruns: Node3D

@onready var pivot_camera: Node3D = $PivotCamera
@onready var camera: Camera3D = $PivotCamera/SpringArm3D/Camera3D


func _ready() -> void:
	add_to_group("navire")
	add_to_group("barque_joueur")
	add_to_group("sauvegarde")
	embruns = Embruns.new()
	add_child(embruns)
	port_de_base = global_transform
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	transform_au_port = global_transform
	_appliquer_niveau()
	GameState.equipage_change.connect(_placer_equipage)
	if GameState.bateau_debloque:
		_rendre_accessible()
	else:
		GameState.bateau_pret.connect(_rendre_accessible)
	GameState.joueur_reapparu.connect(_revenir_au_port_si_abandonnee)


func _rendre_accessible() -> void:
	if pilote == null:
		add_to_group("interactif")


# --- Niveaux du bateau et équipage -------------------------------------------

func _infos() -> Dictionary:
	return NIVEAUX[niveau]


func nom_bateau() -> String:
	return _infos()["nom"]


## Remplace le bateau par un plus gros (appelé par le capitaine du port).
func ameliorer(nouveau_niveau: int) -> void:
	if not NIVEAUX.has(nouveau_niveau) or pilote != null:
		return
	niveau = nouveau_niveau
	_appliquer_niveau()
	_revenir_au_port()


func _appliquer_niveau() -> void:
	var infos := _infos()
	if modele:
		modele.free()
	modele = Navire.construire(infos["type"])
	modele.name = "Modele"
	add_child(modele)
	# Plus le bateau est grand, plus la caméra recule et monte (on voit par-dessus les voiles).
	var longueur: float = infos["longueur"]
	pivot_camera.position.y = 2.2 + longueur * 0.28
	$PivotCamera/SpringArm3D.spring_length = 5.0 + longueur * 1.35
	camera.h_offset = longueur * 0.16
	pont = modele.get_node("Pont")
	rayon_coque = infos["rayon"]
	# Les grands bateaux sont amarrés un peu plus loin, pour ne pas toucher la plage.
	transform_au_port = port_de_base
	transform_au_port.origin += -port_de_base.basis.z * float(infos.get("decalage_port", 0.0))
	appliquer_ameliorations()
	_placer_equipage()


## Les améliorations achetées au chantier naval (voir scenes/pnj/chantier.gd).
## Pièces achetées au chantier naval (scripts/equipement.gd) : coque, canons, voiles.
func appliquer_ameliorations() -> void:
	coque_max = int(_infos()["coque"] * (1.0 + 0.15 * Equipement.niveau_piece(niveau, "coque")))
	coque = coque_max


func _degats_canon() -> int:
	return DEGATS_CANON + 5 * Equipement.niveau_piece(niveau, "canons") + int(Equipage.total("degats_canon"))


func _vitesse_max() -> float:
	return float(_infos()["vitesse"]) * (1.0 + 0.06 * Equipement.niveau_piece(niveau, "voiles") + Equipage.total("vitesse")
		+ 0.02 * (GameState.niveau_competence("navigation") - 1) + (0.1 if GameState.drapeaux.get("mer_chante", false) else 0.0))


func _places() -> Array:
	var places := []
	for enfant in modele.get_children():
		if String(enfant.name).begins_with("Place"):
			places.append(enfant)
	return places


func places_libres() -> int:
	return _places().size() - GameState.equipage.size()


## Montre l'équipage recruté à son poste sur le pont.
func _placer_equipage() -> void:
	if modele == null:
		return
	var places := _places()
	for place in places:
		for ancien in place.get_children():
			ancien.queue_free()
	for i in mini(places.size(), GameState.equipage.size()):
		var infos := Equipage.infos(GameState.equipage[i])
		if infos.is_empty():
			continue
		var marin: Node3D = PersonnageModele.new()
		marin.name = "Marin"
		marin.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		marin.echelle = 0.75
		marin.parties_cachees = PackedStringArray(infos["parties_cachees"])
		marin.teinte = infos["teinte"]
		marin.tenue = infos.get("tenue", "")
		marin.scene_modele = load(Equipage.chemin_modele(GameState.equipage[i]))
		# Les marins regardent vers l'avant du bateau.
		marin.rotation.y = PI
		places[i].add_child(marin)
		preload("res://scripts/apparence.gd").peupler(marin, preload("res://scripts/peuples.gd").HABITANTS.get(infos["nom"], ""), String(infos["nom"]).hash())


func donnees_sauvegarde() -> Dictionary:
	return {"niveau": niveau}


func charger_sauvegarde(donnees: Dictionary) -> void:
	var sauve := int(donnees.get("niveau", 1))
	if sauve != niveau and NIVEAUX.has(sauve):
		niveau = sauve
		_appliquer_niveau()
	else:
		appliquer_ameliorations()


func texte_invite() -> String:
	return "E : monter dans " + _infos()["article"]


func interagir(joueur: Node3D) -> void:
	pilote = joueur
	vitesse = 0.0
	remove_from_group("interactif")
	lacet = 0.0
	tangage = 0.0
	joueur.embarquer(pont)
	camera.make_current()
	GameState.coque_change.emit(coque, coque_max, true)
	if not GameState.drapeaux.get("premiere_sortie", false):
		GameState.drapeaux["premiere_sortie"] = true
		var recif = null
		for ile in get_tree().get_nodes_in_group("ile"):
			if ile.nom_ile == "Récif des Mouettes":
				recif = ile.global_position
		GameState.definir_quete("Le vieux Bartok parle d'une île au nord-est : le Récif des Mouettes. Va la trouver !",
			recif)
	GameState.afficher_message("À toi la mer ! ZQSD pour naviguer, clic gauche pour tirer au canon.")
	_mettre_a_jour_invite()


func _unhandled_input(event: InputEvent) -> void:
	if pilote == null or preload("res://scripts/manette.gd").est_une_repetition(event):
		return
	var souris_capturee := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and souris_capturee:
		var r: Vector2 = Reglages.souris(event.relative) * SENSIBILITE_SOURIS
		lacet -= r.x
		tangage = clampf(tangage - r.y, -0.5, 0.3)
	elif event is InputEventMouseButton and event.pressed and not souris_capturee:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed(&"interagir"):
		get_viewport().set_input_as_handled()
		_debarquer()
	elif event.is_action_pressed(&"pouvoir"):
		tirer_au_canon()
	elif (event.is_action_pressed(&"artilleur") or (event is InputEventJoypadButton and event.is_action_pressed(&"verrouiller"))) and _artilleur_a_bord() != "":
		var main_levee: bool = not GameState.drapeaux.get("canons_a_la_main", false)
		GameState.drapeaux["canons_a_la_main"] = main_levee
		GameState.afficher_message("Tu prends les canons : vise avec la caméra !" if main_levee else "%s reprend les canons et tire toute seule." % _artilleur_a_bord())
		_mettre_a_jour_invite()


func _physics_process(delta: float) -> void:
	if pilote:
		var stick := Reglages.stick(delta)
		lacet -= stick.x
		tangage = clampf(tangage - stick.y, -0.5, 0.3)
	# La barque se balance doucement sur les vagues.
	temps += delta
	var longueur: float = _infos()["longueur"]
	Mer.flotter(self, longueur, longueur * 0.4, delta)
	if pilote:
		preload("res://scripts/sensations.gd").appliquer(camera, delta)
		# L'horizon reste droit même quand le bateau roule.
		pivot_camera.global_basis = Basis(Vector3.UP, global_rotation.y + lacet) * Basis(Vector3.RIGHT, tangage)
	embruns.regler(absf(vitesse) / 12.0 if pilote else 0.0, longueur)
	recharge_canon = maxf(recharge_canon - delta, 0.0)
	if pilote == null:
		return
	_reparer(delta)
	_soigner_pilote(delta)
	_attaques_des_fruits(delta)
	_tir_de_l_artilleur()

	var saisie := Input.get_vector(&"gauche", &"droite", &"avancer", &"reculer")
	var vitesse_voulue := -saisie.y * (_vitesse_max() if saisie.y < 0.0 else VITESSE_RECUL)
	vitesse = move_toward(vitesse, vitesse_voulue, ACCELERATION * delta)
	if vitesse > 1.5:
		Mer.laisser_trace(global_position - _avant() * float(_infos()["longueur"]) * 0.35, clampf(vitesse / 9.0, 0.0, 1.0))
	# La caméra recule et s'ouvre avec la vitesse.
	camera.fov = lerpf(camera.fov, 68.0 + 12.0 * clampf(vitesse / 14.0, 0.0, 1.0), 2.0 * delta)
	# On tourne mieux quand on avance, mais on peut pivoter sur place doucement.
	var agilite := clampf(absf(vitesse) / 4.0, 0.35, 1.0)
	rotation.y -= saisie.x * VITESSE_ROTATION * agilite * delta

	var suivante := global_position + _avant() * vitesse * delta
	if Navigation.position_bloquee(get_tree(), suivante, _infos()["marge"]):
		vitesse = 0.0
	else:
		global_position.x = suivante.x
		global_position.z = suivante.z
	_mettre_a_jour_invite()


## Le charpentier répare la coque petit à petit.
func _reparer(delta: float) -> void:
	var vitesse_reparation := Equipage.total("reparation")
	if coque >= coque_max or vitesse_reparation <= 0.0:
		return
	reparation += vitesse_reparation * delta
	if reparation >= 1.0:
		var points := int(reparation)
		reparation -= points
		coque = mini(coque + points, coque_max)
		GameState.coque_change.emit(coque, coque_max, true)


## La cuisinière soigne le joueur à bord.
func _soigner_pilote(delta: float) -> void:
	var soin := Equipage.total("soin")
	if soin <= 0.0 or pilote.vie >= pilote.vie_max():
		return
	soin_accumule += soin * delta
	if soin_accumule >= 1.0:
		var points := int(soin_accumule)
		soin_accumule -= points
		pilote.vie = mini(pilote.vie + points, pilote.vie_max())
		GameState.vie_change.emit(pilote.vie, pilote.vie_max())


## Chaque marin porteur d'un fruit tire seul sur le navire ennemi le plus proche.
func _attaques_des_fruits(delta: float) -> void:
	recharge_fruits -= delta
	if recharge_fruits > 0.0:
		return
	recharge_fruits = DELAI_FRUIT_EQUIPAGE
	var cible: Node3D = null
	var distance_min := PORTEE_FRUIT_EQUIPAGE
	for navire in get_tree().get_nodes_in_group("navire"):
		if navire.has_method("est_ennemi"):
			var d: float = navire.global_position.distance_to(global_position)
			if d < distance_min:
				distance_min = d
				cible = navire
	if cible == null:
		return
	for id in GameState.equipage:
		var infos := Equipage.infos(id)
		if not infos.has("element"):
			continue
		var vers: Vector3 = cible.global_position + cible.velocite() * (distance_min / FORCE_CANON) - global_position
		vers.y = 0.0
		var direction: Vector3 = vers.normalized()
		var axe: Vector3 = direction.cross(Vector3.UP).normalized()
		var tir: Vector3 = direction.rotated(axe, Navigation.angle_de_tir(vers.length(), FORCE_CANON))
		var depart := global_position + Vector3.UP * 2.5
		Boulet.tirer(get_parent(), depart, tir, FORCE_CANON, self, int(Equipage.valeur(id, "degats_fruit")))
		Effets.eclat(get_parent(), depart, infos["couleur"], 16)


func _avant() -> Vector3:
	var avant := -global_basis.z
	avant.y = 0.0
	return avant.normalized()


## Vitesse actuelle dans le monde (pour que les ennemis visent devant la barque).
func velocite() -> Vector3:
	return _avant() * vitesse


# --- Canon -------------------------------------------------------------------

## Qui tire : le nom de l'artilleur (Lina ou Sacha) quand il s'occupe des canons, sinon "" (c'est le joueur qui vise).
func artilleur() -> String:
	if GameState.drapeaux.get("canons_a_la_main", false):
		return ""
	return _artilleur_a_bord()


func _artilleur_a_bord() -> String:
	for id in ARTILLEURS:
		if id in GameState.equipage:
			return String(Equipage.infos(id)["nom"]).get_slice(" ", 0)
	return ""


## Où partiront les boulets : { direction, portee, cible, point }. Le viseur (scenes/ui/viseur_bateau.gd) montre la même chose.
## À la main : on vise avec la caméra (lever les yeux = tirer plus loin), et un navire presque au centre est verrouillé.
## Avec un artilleur : le navire ennemi le plus proche, tout autour du bateau.
func visee() -> Dictionary:
	var seul := artilleur() == ""
	var direction := -camera.global_basis.z
	direction.y = 0.0
	direction = direction.normalized()
	var portee := remap(tangage, 0.0, 0.3, PORTEE_PAR_DEFAUT, PORTEE_MAX) if tangage > 0.0 else remap(tangage, -0.5, 0.0, 14.0, PORTEE_PAR_DEFAUT)
	var cible: Node3D = null
	var meilleur := deg_to_rad(15.0) if seul else PORTEE_ARTILLEUR
	var vers_cible := Vector3.ZERO
	for navire in get_tree().get_nodes_in_group("navire"):
		if navire == self or not navire.has_method("est_ennemi") or not navire.est_ennemi():
			continue
		var vers: Vector3 = navire.global_position - global_position
		vers.y = 0.0
		var note := direction.angle_to(vers) if seul else vers.length()
		if note < meilleur and vers.length() < PORTEE_MAX:
			meilleur = note
			cible = navire
			vers_cible = vers
	if cible:
		# On vise là où le navire sera quand le boulet arrivera.
		var devant: Vector3 = vers_cible + cible.velocite() * (vers_cible.length() / (FORCE_CANON * 0.95))
		devant.y = 0.0
		portee = devant.length()
		direction = devant.normalized()
	return {"direction": direction, "portee": portee, "cible": cible, "point": global_position + direction * (portee + 2.0)}


## L'artilleur tire tout seul dès qu'un navire ennemi est à portée.
func _tir_de_l_artilleur() -> void:
	if recharge_canon > 0.0 or artilleur() == "":
		return
	if visee()["cible"] != null:
		tirer_au_canon()


func delai_canon() -> float:
	return float(_infos()["delai"]) * maxf(0.3, 1.0 - Equipage.total("recharge"))


func tirer_au_canon() -> void:
	if recharge_canon > 0.0:
		return
	recharge_canon = delai_canon()
	get_tree().call_group("amiraute", "coup_de_canon")
	var v := visee()
	var direction: Vector3 = v["direction"]
	var hausse := Navigation.angle_de_tir(v["portee"], FORCE_CANON)
	var axe := direction.cross(Vector3.UP).normalized()
	var tir := direction.rotated(axe, hausse)
	var canons: int = _infos()["canons"]
	for i in canons:
		# Avec plusieurs canons, les boulets partent côte à côte.
		var decalage := (i - (canons - 1) / 2.0) * 1.4
		var depart := global_position + Vector3.UP * 1.6 + direction * 2.0 + axe * decalage
		Boulet.tirer(get_parent(), depart, tir, FORCE_CANON, self, _degats_canon())


func subir_degats(degats: int, _origine: Vector3) -> void:
	if pilote == null:
		return
	coque = maxi(coque - degats, 0)
	GameState.coque_change.emit(coque, coque_max, true)
	preload("res://scripts/sensations.gd").secouer(0.7)
	rotation.x += 0.08
	if coque <= 0:
		_couler()


func _couler() -> void:
	var joueur := pilote
	pilote = null
	vitesse = 0.0
	invite_actuelle = ""
	GameState.coque_change.emit(0, coque_max, false)
	Sons.jouer("plouf", global_position)
	joueur.debarquer(joueur.point_de_reapparition)
	GameState.afficher_message("%s a coulé ! Le capitaine Mérou l'a repêché et réparé au port." % _infos()["possessif"])
	_revenir_au_port()


# --- Débarquer et revenir au port --------------------------------------------

func _debarquer() -> void:
	var point = Navigation.point_de_debarquement(get_tree(), global_position)
	if point == null:
		GameState.afficher_message("Trop loin de la terre ! Approche-toi d'une côte pour débarquer.")
		return
	var joueur := pilote
	pilote = null
	vitesse = 0.0
	invite_actuelle = ""
	GameState.coque_change.emit(coque, coque_max, false)
	joueur.debarquer(point)
	if global_position.distance_to(transform_au_port.origin) < 12.0 and coque < coque_max:
		coque = coque_max
		GameState.afficher_message("Le capitaine Mérou répare ton bateau.")
	add_to_group("interactif")


## Voyage automatique (scripts/voyage.gd) : le pilote descend à terre…
func quitter_la_barre(point: Vector3) -> void:
	var joueur := pilote
	pilote = null
	vitesse = 0.0
	invite_actuelle = ""
	GameState.coque_change.emit(coque, coque_max, false)
	GameState.invite_change.emit("")
	joueur.debarquer(point)
	add_to_group("interactif")


## … et le bateau l'attend là, au bord de l'eau (ou à sa place au port).
func amarrer(place: Vector3, au_port: bool) -> void:
	if au_port:
		_revenir_au_port()
		return
	vitesse = 0.0
	global_position = Vector3(place.x, global_position.y, place.z)
	add_to_group("interactif")


func _revenir_au_port_si_abandonnee() -> void:
	if pilote == null and global_position.distance_to(transform_au_port.origin) > 12.0:
		_revenir_au_port()
		GameState.afficher_message.call_deferred("Le capitaine Mérou a ramené ton bateau au port.")


func _revenir_au_port() -> void:
	global_transform = transform_au_port
	coque = coque_max
	if GameState.bateau_debloque:
		add_to_group("interactif")


func _mettre_a_jour_invite() -> void:
	var texte := "ZQSD : naviguer"
	if _artilleur_a_bord() == "":
		texte += " · clic : canon"
	else:
		texte += " · G : viser moi-même" if artilleur() != "" else " · clic : canon · G : laisser tirer %s" % _artilleur_a_bord()
	if Navigation.point_de_debarquement(get_tree(), global_position) != null:
		texte += " · E : débarquer"
	else:
		texte += " · approche-toi d'une côte pour débarquer"
	if texte != invite_actuelle:
		invite_actuelle = texte
		GameState.invite_change.emit(texte)
