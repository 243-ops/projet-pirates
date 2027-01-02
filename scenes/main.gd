extends Node3D
## Scène principale : le monde (îles, océan), le joueur, les missions et l'interface.
## L'interface (scenes/ui/hud.tscn) écoute GameState toute seule.
## Au lancement, la partie sauvegardée est rechargée s'il y en a une.


const Qualite = preload("res://scripts/qualite.gd")
const Demarrage = preload("res://scripts/demarrage.gd")
const EcranTitre = preload("res://scenes/ui/ecran_titre.gd")


## Au vrai lancement, scenes/chargement.gd demande de bâtir le monde morceau par morceau, pour que la fenêtre
## réponde et montre où l'on en est. Sinon (tests, photos), tout est bâti d'un coup.
signal etape(nom: String)
signal bati
var par_etapes := false


func _ready() -> void:
	if not par_etapes:
		construire()


## Laisse une image s'afficher avant de bâtir la suite.
func _annoncer(nom: String) -> void:
	etape.emit(nom)
	await get_tree().process_frame
	await get_tree().process_frame


func construire() -> void:
	# Seuls le joueur, les bateaux et les ennemis glissent entre deux calculs de physique (réglé chez eux).
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	await _creer_archipel()
	if par_etapes:
		await _annoncer("Les grottes")
	_creer_grottes()
	if par_etapes:
		await _annoncer("Les royaumes")
	add_child(preload("res://scripts/fluidite.gd").new())
	var carte := preload("res://scenes/ui/carte.gd").new()
	carte.name = "Carte"
	add_child(carte)
	var vie_marine := preload("res://scripts/vie_marine.gd").new()
	vie_marine.name = "VieMarine"
	add_child(vie_marine)
	var voyage := preload("res://scripts/voyage.gd").new()
	voyage.name = "Voyage"
	add_child(voyage)
	var chemins := preload("res://scripts/chemins.gd").new()
	chemins.name = "Chemins"
	add_child(chemins)
	# La quête principale (scripts/recit.gd).
	var saga := preload("res://scripts/saga.gd").new()
	saga.name = "Saga"
	add_child(saga)
	var amiraute := preload("res://scripts/amiraute.gd").new()
	amiraute.name = "Amiraute"
	add_child(amiraute)
	# La deuxième grande quête, l'archéologie (scripts/fouilles.gd).
	var pages := preload("res://scripts/pages_de_pierre.gd").new()
	pages.name = "Pages"
	add_child(pages)
	# Les quêtes de couronne, une par royaume (scripts/couronne.gd).
	var couronnes := preload("res://scripts/couronne.gd")
	for id: String in couronnes.COURONNES:
		var c: Node3D = couronnes.new()
		c.id = id
		c.name = "Couronne_" + id
		add_child(c)
	# Les royaumes couronnés se gouvernent (scripts/regne.gd) ; les attaques se jouent dans la cour du château.
	var regnes := preload("res://scripts/regne.gd")
	for id: String in regnes.REGNES:
		var r: Node = regnes.new()
		r.id = id
		r.name = "Regne_" + id
		add_child(r)
		var b := preload("res://scripts/bataille_regne.gd").new()
		b.name = "Bataille_" + id
		b.regne = r
		b.couronne = get_node("Couronne_" + id)
		add_child(b)
	# Le repaire de la Dévoreuse, sur la route du Marais des Lanternes.
	var pieuvre := preload("res://scenes/ennemis/pieuvre.gd").new()
	pieuvre.name = "Pieuvre"
	pieuvre.position = Vector3(-255, 0, -45)
	add_child(pieuvre)
	bati.emit()
	_demarrer.call_deferred()


## Les îles à thème (scripts/iles.gd) sont construites en code par scripts/ile_thematique.gd.
func _creer_archipel() -> void:
	var fiches: Dictionary = preload("res://scripts/iles.gd").ILES
	for id in fiches:
		if fiches[id]["theme"] == "" or fiches[id].has("cachee"):
			continue
		if par_etapes:
			await _annoncer(fiches[id]["nom"])
		var ile := Node3D.new()
		ile.set_script(preload("res://scripts/royaume.gd") if fiches[id]["theme"] == "royaume" else preload("res://scripts/ile_thematique.gd"))
		ile.name = "Ile_" + id
		ile.set("id", id)
		ile.position = Vector3(fiches[id]["position"].x, 0.0, fiches[id]["position"].y)
		add_child(ile)
	# Les îles faites à la main reçoivent aussi leurs lieux, leur stèle et leurs crabes.
	for id in ["depart", "recif", "ilot"]:
		var place := Vector3(fiches[id]["position"].x, 0.0, fiches[id]["position"].y)
		var lieux := preload("res://scripts/lieux.gd").new()
		lieux.name = "Lieux_" + id
		lieux.id = id
		lieux.position = place
		add_child(lieux)
		var rodeurs := preload("res://scripts/rodeurs.gd").new()
		rodeurs.name = "Rodeurs_" + id
		rodeurs.id = id
		rodeurs.position = place
		add_child(rodeurs)
		if id != "ilot":
			var faune := preload("res://scripts/faune.gd").new()
			faune.name = "Faune_" + id
			faune.rayon = fiches[id]["rayon"]
			faune.position = place
			add_child(faune)


## Les entrées des grottes (scripts/grottes.gd).
func _creer_grottes() -> void:
	var fiches: Dictionary = preload("res://scripts/iles.gd").ILES
	var grottes: Dictionary = preload("res://scripts/grottes.gd").GROTTES
	# Les autels du vent, où l'on apprend à voler.
	var autel := preload("res://scenes/world/autel_vent.gd")
	for id: String in autel.AUTELS:
		var a := autel.new()
		a.name = "AutelVent_" + id
		a.id = id
		a.position = Vector3(fiches[id]["position"].x, 0.0, fiches[id]["position"].y)
		add_child(a)
	for id: String in grottes:
		var bouche := preload("res://scripts/bouche_grotte.gd").new()
		bouche.name = "Bouche_" + id
		bouche.id = id
		var e: Vector3 = grottes[id]["entree"]
		bouche.position = Vector3(fiches[id]["position"].x + e.x, 0.0, fiches[id]["position"].y + e.y)
		add_child(bouche)


func _demarrer() -> void:
	Qualite.appliquer(self)
	var reprise: bool = GameState.charger()
	var creer := GameState.creation_a_faire
	GameState.creation_a_faire = false
	if not GameState.titre_vu:
		GameState.titre_vu = true
		creer = not reprise
		if DisplayServer.get_name() != "headless":
			await _ecran_titre(preload("res://scripts/prechauffe.gd").new())
		Demarrage.noter("écran titre")
		await _ecran_titre(EcranTitre.new())
	if creer:
		var creation := preload("res://scenes/ui/creation_personnage.gd").new()
		creation.joueur = get_tree().get_first_node_in_group("joueur")
		Demarrage.noter("création du pirate")
		await _ecran_titre(creation)
	Demarrage.noter("en jeu")
	Demarrage.finir()
	if Demarrage.secours:
		Demarrage.secours = false
		GameState.afficher_message("Graphismes légers : le dernier lancement s'était arrêté en route. (Menu pause : réglages)")
	if reprise:
		GameState.afficher_message("Partie reprise. Bon retour, %s !" % GameState.nom_pirate())
	else:
		GameState.afficher_message("Bienvenue, %s ! Un fruit étrange brille au sommet de la colline…" % GameState.nom_pirate())
		var fruit := get_node_or_null("FruitMystere") as Node3D
		if fruit:
			GameState.definir_objectif(fruit.global_position)
		if creer:
			GameState.sauvegarder(true)


## Le barbier (scenes/pnj/barbier.gd) : le pirate s'assoit et change de tête.
func ouvrir_barbier(fauteuil: Node3D, prix: int) -> void:
	var creation := preload("res://scenes/ui/creation_personnage.gd").new()
	creation.joueur = get_tree().get_first_node_in_group("joueur")
	creation.fauteuil = fauteuil
	creation.prix = prix
	await _ecran_titre(creation)


## Le comptoir d'un marchand, d'un agent immobilier… (scenes/ui/panneau_boutique.gd).
func ouvrir_comptoir(vendeur: Node) -> void:
	if get_node_or_null("Comptoir"):
		return
	var comptoir := preload("res://scenes/ui/panneau_boutique.gd").new()
	comptoir.name = "Comptoir"
	comptoir.vendeur = vendeur
	await _ecran_titre(comptoir)


## La fouille d'une page de pierre (scenes/ui/fouille.gd) ; rend l'écran, qui dit si elle a réussi.
func ouvrir_fouille(ile: String) -> CanvasLayer:
	var fouille := preload("res://scenes/ui/fouille.gd").new()
	fouille.name = "Fouille"
	fouille.ile = ile
	await _ecran_titre(fouille)
	return fouille


## La serrure à signes d'une porte ancienne (scenes/ui/serrure_signes.gd).
func ouvrir_serrure(id: String) -> CanvasLayer:
	var serrure := preload("res://scenes/ui/serrure_signes.gd").new()
	serrure.name = "Serrure"
	serrure.id = id
	await _ecran_titre(serrure)
	return serrure


## La table du royaume (scenes/ui/table_royaume.gd) : depuis la salle du trône, ou la carte du monde si la volière est bâtie.
## Tout le reste attend, et rien d'autre n'est dessiné pendant ce temps.
func ouvrir_table(id: String) -> void:
	if get_node_or_null("TableRoyaume"):
		return
	var ecran := preload("res://scenes/ui/table_royaume.gd").new()
	ecran.name = "TableRoyaume"
	ecran.regne = get_node("Regne_" + id)
	$HUD.hide()
	get_tree().paused = true
	get_viewport().disable_3d = true
	add_child(ecran)
	await ecran.termine
	get_viewport().disable_3d = false
	get_tree().paused = false
	$HUD.show()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Le jeu attend derrière l'écran titre ou la création du personnage : pirate immobile, interface et menu pause cachés.
func _ecran_titre(titre: CanvasLayer) -> void:
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	var en_attente: Array[Node] = [joueur, $HUD, get_node_or_null("MenuPause"), get_node_or_null("Carte")]
	for n in en_attente:
		if n:
			n.process_mode = Node.PROCESS_MODE_DISABLED
	$HUD.hide()
	add_child(titre)
	await titre.termine
	for n in en_attente:
		if is_instance_valid(n):
			n.process_mode = Node.PROCESS_MODE_ALWAYS if n.name == &"MenuPause" or n.name == &"Carte" else Node.PROCESS_MODE_INHERIT
	$HUD.show()
	joueur.camera.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
