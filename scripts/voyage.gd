extends Node
## Les voyages automatiques : un drapeau planté sur chaque île se hisse quand on y pose le pied.
## Ensuite, depuis n'importe quel drapeau ou depuis la carte (M), on y retourne d'un coup : le bateau suit, l'heure avance.

const Iles = preload("res://scripts/iles.gd")
const Drapeau = preload("res://scenes/world/drapeau_voyage.gd")
const Navigation = preload("res://scripts/navigation.gd")
## Mètres parcourus en une heure de jeu.
const METRES_PAR_HEURE := 260.0
const PORT_D_ORVELANE := Vector3(-366, 0, 46)

var drapeaux := {}
var en_cours := false


func _ready() -> void:
	add_to_group("voyage")
	for id: String in Iles.connues():
		ajouter(id)


## Le drapeau d'une île (Aubemer reçoit le sien en remontant).
func ajouter(id: String) -> void:
	if drapeaux.has(id):
		return
	var d := Drapeau.new()
	d.name = "Drapeau_" + id
	d.id = id
	drapeaux[id] = d
	get_parent().add_child.call_deferred(d)


## Pourquoi on ne peut pas partir vers cette île ("" = on peut).
func empechement(id: String) -> String:
	if en_cours:
		return "Voyage en cours…"
	if not GameState.drapeaux.get("visite_" + id, false):
		return "Pose d'abord le pied sur l'île pour hisser son drapeau"
	if not GameState.bateau_debloque:
		return "Il te faut d'abord un bateau"
	if get_tree().get_first_node_in_group("sous_terre"):
		return "Remonte d'abord à l'air libre"
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	if joueur == null or joueur.mort:
		return "Impossible maintenant"
	for e in get_tree().get_nodes_in_group("ennemi"):
		if e.get("en_chasse") and e.global_position.distance_to(joueur.global_position) < 35.0:
			return "Impossible en plein combat"
	for n in get_tree().get_nodes_in_group("navire"):
		if n.has_method("est_ennemi") and n.est_ennemi() and n.global_position.distance_to(joueur.global_position) < 80.0:
			return "Impossible : un navire ennemi est trop près"
	var d: Node3D = drapeaux[id]
	if not d.pose or joueur.global_position.distance_to(d.global_position) < 30.0:
		return "Tu y es déjà" if d.pose else "Impossible maintenant"
	return ""


func partir(id: String) -> bool:
	var raison := empechement(id)
	if raison != "":
		GameState.afficher_message(raison + ".")
		return false
	en_cours = true
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	var barque := get_tree().get_first_node_in_group("barque_joueur") as Node3D
	var depart := joueur.global_position
	var ile: Dictionary = Iles.ILES[id]
	var rideau := CanvasLayer.new()
	rideau.layer = 60
	var noir := ColorRect.new()
	noir.color = Color(0.02, 0.05, 0.09)
	noir.modulate.a = 0.0
	noir.set_anchors_preset(Control.PRESET_FULL_RECT)
	var texte := Label.new()
	texte.text = "Cap sur %s…" % ile["nom"]
	texte.set_anchors_preset(Control.PRESET_FULL_RECT)
	texte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texte.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	texte.add_theme_font_override("font", load("res://assets/polices/titre.ttf"))
	texte.add_theme_font_size_override("font_size", 44)
	texte.add_theme_color_override("font_color", Color(1.0, 0.87, 0.6))
	noir.add_child(texte)
	rideau.add_child(noir)
	add_child(rideau)
	Sons.jouer("plouf")
	var fondu := create_tween()
	fondu.tween_property(noir, "modulate:a", 1.0, 0.5)
	await fondu.finished
	joueur.process_mode = Node.PROCESS_MODE_DISABLED
	var arrivee: Vector3 = drapeaux[id].arrivee()
	if barque.pilote:
		barque.quitter_la_barre(arrivee)
	joueur.global_position = arrivee
	joueur.velocity = Vector3.ZERO
	barque.amarrer(_mouillage(id, arrivee), id == "depart")
	# Un royaume se construit quand on approche : on attend qu'il soit prêt derrière le rideau.
	var pays := get_parent().get_node_or_null("Ile_" + id)
	if pays and pays.has_method("refuge"):
		var patience := 25.0
		while not pays.pret and patience > 0.0:
			await get_tree().process_frame
			patience -= get_process_delta_time()
		joueur.global_position = drapeaux[id].arrivee()
	await get_tree().create_timer(0.7).timeout
	var cycle := get_parent().get_node_or_null("CycleJour")
	if cycle:
		cycle.heure = fmod(cycle.heure + clampf(depart.distance_to(arrivee) / METRES_PAR_HEURE, 0.5, 6.0), 24.0)
	joueur.process_mode = Node.PROCESS_MODE_INHERIT
	joueur.reset_physics_interpolation()
	barque.reset_physics_interpolation()
	GameState.afficher_message("Te voilà à %s. Ton bateau t'attend au bord de l'eau." % ile["nom"])
	GameState.sauvegarder(true)
	en_cours = false
	fondu = create_tween()
	fondu.tween_property(noir, "modulate:a", 0.0, 0.7)
	fondu.tween_callback(rideau.queue_free)
	return true


## Une place pour le bateau : au large du drapeau, juste assez loin pour flotter.
func _mouillage(id: String, arrivee: Vector3) -> Vector3:
	var centre := Vector3(Iles.ILES[id]["position"].x, 0, Iles.ILES[id]["position"].y)
	var dehors := arrivee - centre
	dehors.y = 0.0
	dehors = dehors.normalized() if dehors.length() > 1.0 else Vector3.BACK
	for tour in 12:
		var cap := dehors.rotated(Vector3.UP, TAU / 24.0 * (tour / 2 + tour % 2) * (1.0 if tour % 2 else -1.0))
		var p := centre + cap * maxf(8.0, dehors.dot(arrivee - centre) - 4.0)
		for i in 60:
			if not Navigation.position_bloquee(get_tree(), p, 3.0):
				return p
			p += cap * 2.0
	return centre + dehors * (Iles.ILES[id]["rayon"] + 12.0)
