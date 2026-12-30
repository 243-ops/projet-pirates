extends Node3D
## « Les Pages de Pierre » en jeu : l'archéologue, les pierres à fouiller, les traces du Grand Registre et les portes anciennes.
## Tout vient de scripts/fouilles.gd. Nœud « Pages » de main.gd, groupe « fouilles ». Chaque chose est posée quand on approche de son île.

const Fouilles := preload("res://scripts/fouilles.gd")
const Iles := preload("res://scripts/iles.gd")
const Equipage := preload("res://scripts/equipage.gd")
const Site := preload("res://scenes/world/site_fouille.gd")
const Porte := preload("res://scenes/world/porte_ancienne.gd")
const Trace := preload("res://scenes/items/trace_registre.gd")
const PNJ := preload("res://scenes/pnj/pnj.tscn")
const PORTEE := 260.0
## Au camp de Philomène, à côté de la première pierre.
const CAMP := Vector2(37.5, -10.5)

signal carnet_change

var archeologue: Node3D
var _poses := {}
var _suite := Callable()
var _attente := 1.0
var _calme := 0.0
var _choix_en_cours := ""
var _occupe := false


func _ready() -> void:
	add_to_group("fouilles")
	for i in 8:
		await get_tree().physics_frame
	GameState.partie_chargee.connect(_tout_ranger)
	GameState.equipage_change.connect(_archeologue_selon_l_equipage)
	set_process(true)


func _tout_ranger() -> void:
	for n in _poses.values():
		if is_instance_valid(n):
			n.queue_free()
	_poses.clear()
	if is_instance_valid(archeologue):
		archeologue.queue_free()
	archeologue = null


func _process(delta: float) -> void:
	_attente -= delta
	_calme = 0.0 if GameState.en_dialogue or _occupe else _calme + delta
	if _attente > 0.0:
		return
	_attente = 0.4
	poser_ce_qui_est_proche()
	_suite_de_l_histoire()


func _joueur() -> Node3D:
	return get_tree().get_first_node_in_group("joueur") as Node3D


# --- Poser les choses ------------------------------------------------------------------

## Une seule chose à la fois, pour que rien ne se voie ni ne saccade.
func poser_ce_qui_est_proche(portee := PORTEE) -> bool:
	var joueur := _joueur()
	if joueur == null or not is_instance_valid(get_parent().get_node_or_null("Saga")) or not get_parent().get_node("Saga").pret:
		return false
	var ici := Vector2(joueur.global_position.x, joueur.global_position.z)
	if joueur.global_position.y > 300.0:
		return false
	for quoi: String in _a_poser():
		if _poses.has(quoi):
			continue
		var fiche: Dictionary = _a_poser()[quoi]
		var voulu := _point(fiche["ile"], fiche["ou"])
		if ici.distance_to(Vector2(voulu.x, voulu.z)) > portee:
			continue
		var place := _place(fiche["ile"], voulu, fiche["rayon"])
		if place == Vector3.INF:
			continue
		var n: Node3D = fiche["creer"].call()
		n.name = quoi
		n.position = place
		var centre: Vector2 = Iles.ILES[fiche["ile"]]["position"]
		# Tourné vers le cœur de l'île : c'est de là qu'on arrive.
		n.rotation.y = atan2(centre.x - place.x, centre.y - place.z)
		_poses[quoi] = n
		add_child(n)
		return true
	return false


func _a_poser() -> Dictionary:
	var liste := {}
	var connues := Iles.connues()
	for ile: String in Fouilles.SITES:
		if ile != "aubemer" or connues.has(ile):
			liste["site_" + ile] = {"ile": ile, "ou": Fouilles.SITES[ile]["ou"], "rayon": 2.7, "creer": _creer_site.bind(ile)}
	if GameState.drapeaux.get("archeologue", 0) >= 2:
		for t: String in Fouilles.TRACES:
			if not Fouilles.etat()["traces"].has(t):
				liste["trace_" + t] = {"ile": Fouilles.TRACES[t]["ile"], "ou": Fouilles.TRACES[t]["ou"], "rayon": 0.5, "creer": _creer_trace.bind(t)}
	for p: String in Fouilles.PORTES:
		liste["porte_" + p] = {"ile": Fouilles.PORTES[p]["ile"], "ou": Fouilles.PORTES[p]["ou"], "rayon": 3.2, "creer": _creer_porte.bind(p)}
	if GameState.bateau_debloque:
		liste["Campement"] = {"ile": "depart", "ou": CAMP + Vector2(3.5, 4.5), "rayon": 1.7, "creer": _creer_campement}
	if GameState.bateau_debloque and not GameState.a_dans_equipage("philomene"):
		liste["Philomene"] = {"ile": "depart", "ou": CAMP, "rayon": 0.6, "creer": _creer_archeologue}
	return liste


func _point(ile: String, ou: Variant) -> Vector3:
	return get_parent().get_node("Saga")._polaire(ile, ou)


func _place(ile: String, voulu: Vector3, rayon: float) -> Vector3:
	var iles := get_parent()
	var royaume := iles.get_node_or_null("Ile_" + ile)
	if royaume and "terrain" in royaume:
		if royaume.terrain == null:
			return Vector3.INF
		var centre: Vector2 = Iles.ILES[ile]["position"]
		var mieux := voulu
		var pente := 99.0
		# L'endroit le plus plat des environs.
		for k in 25:
			var p := voulu + (Vector3(cos(k * 2.4), 0, sin(k * 2.4)) * 1.6 * sqrt(float(k)))
			var y: float = royaume.terrain.altitude(p.x - centre.x, p.z - centre.y)
			var ecart := 0.0
			for a in 6:
				ecart = maxf(ecart, absf(royaume.terrain.altitude(p.x - centre.x + cos(a * TAU / 6) * rayon, p.z - centre.y + sin(a * TAU / 6) * rayon) - y))
			if ecart < pente:
				pente = ecart
				mieux = Vector3(p.x, y, p.z)
		return mieux
	return iles.get_node("Saga").place_libre(ile, voulu, rayon)


func _creer_site(ile: String) -> Node3D:
	var s := Site.new()
	s.ile = ile
	s.demandee.connect(_fouiller)
	return s


func _creer_trace(id: String) -> Node3D:
	var t := Trace.new()
	t.id = id
	t.trouvee.connect(_trace_trouvee)
	return t


func _creer_porte(id: String) -> Node3D:
	var p := Porte.new()
	p.id = id
	p.demandee.connect(_devant_la_porte)
	return p


func _creer_archeologue() -> Node3D:
	archeologue = PNJ.instantiate()
	archeologue.nom = Fouilles.ARCHEOLOGUE
	archeologue.tenue = "femmes/Adventurer,Worker,Worker,Adventurer_queue"
	archeologue.va_parler.connect(_preparer_paroles)
	archeologue.dialogue_termine.connect(_apres_paroles)
	# Sa tente reste plantée là, même quand elle a pris la mer.
	return archeologue


func _creer_campement() -> Node3D:
	var camp := Node3D.new()
	for o: Array in [["n:tent_smallOpen", Vector3.ZERO, 2.1, 0.0]]:
		var objet := preload("res://scripts/accessoires.gd").new()
		objet.sorte = o[0]
		objet.taille = o[2]
		objet.position = o[1]
		objet.rotation.y = o[3]
		camp.add_child(objet)
	return camp


func _archeologue_selon_l_equipage() -> void:
	if GameState.a_dans_equipage("philomene") and is_instance_valid(archeologue):
		archeologue.queue_free()
		archeologue = null
		_poses.erase("Philomene")


# --- Philomène ---------------------------------------------------------------------------

func _preparer_paroles(p: Node3D) -> void:
	p.choix = PackedStringArray()
	_choix_en_cours = ""
	match int(GameState.drapeaux.get("archeologue", 0)):
		0:
			p.lignes = PackedStringArray(Fouilles.RENCONTRE)
		1:
			p.lignes = PackedStringArray(["La pierre est juste là. Brosse doucement, du haut vers le bas. Et si elle éternue, recule."])
		2:
			p.lignes = PackedStringArray(Fouilles.APRES_PREMIERE)
		_:
			if histoire_complete() and not GameState.drapeaux.has("verite"):
				p.lignes = PackedStringArray(["Tu as les quatre âges ?! Donne. Donne donne donne."])
				_choix_en_cours = "revelation"
				return
			p.lignes = PackedStringArray(Fouilles.PAS_ENCORE)
			_choix_en_cours = "engager"
			p.choix = PackedStringArray(["Viens avec moi, on ira plus vite", "Je continue seul pour l'instant"])


func _apres_paroles(_p: Node3D) -> void:
	match int(GameState.drapeaux.get("archeologue", 0)):
		0:
			GameState.drapeaux["archeologue"] = 1
			GameState.definir_quete("Fouiller la pierre de Philomène", _poses["site_depart"].global_position if _poses.has("site_depart") else _point("depart", Fouilles.SITES["depart"]["ou"]))
			GameState.sauvegarder(true)
			return
		2:
			GameState.drapeaux["archeologue"] = 3
			GameState.afficher_message("Carnet de fouilles reçu : panneau Personnage, onglet Fouilles.")
			carnet_change.emit()
			_rendre_la_quete()
			GameState.sauvegarder(true)
			return
	if _choix_en_cours == "revelation":
		_reveler()
	elif _choix_en_cours == "engager" and GameState.dernier_choix == 0:
		var bateau = get_tree().get_first_node_in_group("barque_joueur")
		if bateau == null or bateau.places_libres() <= 0:
			GameState.afficher_message("Philomène : « Sur ce bateau-là ? Et je m'assois où, sur l'ancre ? » (Il n'y a plus de place à bord.)")
			return
		GameState.recruter("philomene")
		GameState.afficher_message("Philomène Strate rejoint ton équipage : %s !" % Equipage.infos("philomene")["role"])
		Sons.jouer("pieces")
		GameState.sauvegarder(true)


## Après la première pierre, le carnet reprend l'étape de la quête principale.
func _rendre_la_quete() -> void:
	var saga := get_parent().get_node_or_null("Saga")
	if saga and not saga.etape().is_empty():
		saga._montrer_quete(saga.etape(), saga._lieu(saga.etape()))


# --- Fouiller, lire, ouvrir ------------------------------------------------------------------

func _fouiller(ile: String) -> void:
	if _occupe:
		return
	if Fouilles.a_la_page(ile):
		dire("Page « %s »" % Fouilles.SITES[ile]["nom"], [Fouilles.SITES[ile]["page"]])
		return
	if int(GameState.drapeaux.get("archeologue", 0)) == 0:
		if ile == "depart" and is_instance_valid(archeologue):
			GameState.afficher_message("Philomène : « Pas avec ces mains-là ! Viens d'abord me parler. »")
		else:
			GameState.afficher_message("Des gravures, sous la terre… Il faudrait un pinceau, et quelqu'un qui s'y connaît. Une archéologue campe à l'est de l'Île du Départ.")
		return
	_occupe = true
	var ecran: CanvasLayer = await get_parent().ouvrir_fouille(ile)
	_occupe = false
	if ecran.reussie:
		ajouter_page(ile, ecran.temoin, ecran.du_premier_coup)


func ajouter_page(ile: String, temoin := -1, du_premier_coup := false) -> void:
	var f := Fouilles.etat()
	if f["pages"].has(ile):
		return
	var fiche: Dictionary = Fouilles.SITES[ile]
	f["pages"][ile] = temoin
	GameState.ajouter_compteur("pages_de_pierre")
	GameState.gagner_xp(60 if du_premier_coup else 40)
	GameState.afficher_message("Page « %s » rangée dans le carnet (%d sur %d)." % [fiche["nom"], f["pages"].size(), Fouilles.SITES.size()])
	if is_instance_valid(_poses.get("site_" + ile)):
		_poses["site_" + ile].rafraichir()
	# Lire ces pierres est interdit : l'Amirauté finit toujours par l'apprendre.
	var amiraute := get_tree().get_first_node_in_group("amiraute")
	if amiraute and ile != "depart":
		amiraute.signaler(5.0)
	if int(GameState.drapeaux.get("archeologue", 0)) == 1:
		GameState.drapeaux["archeologue"] = 2
		GameState.definir_quete("Montrer la page à Philomène", archeologue.global_position if is_instance_valid(archeologue) else _point("depart", CAMP))
	if Fouilles.pages_de(fiche["age"]).size() == Fouilles.PAGES_PAR_AGE:
		var age: Dictionary = Fouilles.AGES[fiche["age"]]
		Sons.jouer("cloche_1")
		GameState.gagner_xp(120)
		GameState.afficher_message("« %s » : cet âge est reconstitué ! %s" % [age["nom"], age["gain"]])
		GameState.tenue_change.emit()
		dire(Fouilles.ARCHEOLOGUE if GameState.a_dans_equipage("philomene") else "Le carnet", [age["bilan"]])
	carnet_change.emit()
	GameState.sauvegarder(true)


func _trace_trouvee(id: String) -> void:
	Fouilles.etat()["traces"].append(id)
	_poses.erase("trace_" + id)
	GameState.gagner_xp(25)
	Sons.jouer("goutte")
	dire(Fouilles.TRACES[id]["nom"], [Fouilles.TRACES[id]["texte"], "(À épingler au mur des théories, dans le carnet de fouilles.)"])
	carnet_change.emit()
	GameState.sauvegarder(true)


## Mur des théories : vrai si ces deux indices vont ensemble.
func relier(a: String, b: String) -> bool:
	var fil := Fouilles.fil_entre(a, b)
	if fil == "" or Fouilles.etat()["fils"].has(fil):
		return false
	Fouilles.etat()["fils"].append(fil)
	GameState.gagner_xp(50)
	Sons.jouer("cloche_4")
	GameState.sauvegarder(true)
	return true


func _devant_la_porte(id: String) -> void:
	if _occupe:
		return
	var porte: Dictionary = Fouilles.PORTES[id]
	if Fouilles.etat()["portes"].has(id):
		dire("La tablette", [porte["tablette"]])
		return
	if Fouilles.signes_connus().is_empty():
		GameState.afficher_message("Trois creux ronds, et une phrase dans une langue oubliée. Il faudrait savoir lire ces signes…")
		return
	_occupe = true
	var ecran: CanvasLayer = await get_parent().ouvrir_serrure(id)
	_occupe = false
	if ecran.reussie:
		Fouilles.etat()["portes"].append(id)
		GameState.gagner_xp(80)
		_poses["porte_" + id].ouvrir()
		GameState.afficher_message("La pierre a compris. La porte s'enfonce dans le sol.")
		carnet_change.emit()
		GameState.sauvegarder(true)


# --- La révélation, la décision, la lettre --------------------------------------------------------

static func histoire_complete() -> bool:
	for k in Fouilles.AGES.size():
		if not Fouilles.age_complet(k):
			return false
	return true


func _suite_de_l_histoire() -> void:
	var joueur := _joueur()
	if joueur == null or _calme < 3.0 or _suite.is_valid() or not joueur.is_inside_tree() or get_tree().paused:
		return
	for e in get_tree().get_nodes_in_group("ennemi"):
		if e is Node3D and e.global_position.distance_to(joueur.global_position) < 26.0:
			return
	if histoire_complete() and not GameState.drapeaux.has("verite") and int(GameState.drapeaux.get("archeologue", 0)) >= 3:
		if GameState.a_dans_equipage("philomene"):
			_reveler()
	elif GameState.drapeaux.has("verite") and not GameState.drapeaux.get("registre_se_montre", false) and _calme > 45.0:
		GameState.drapeaux["registre_se_montre"] = true
		Sons.jouer("tambour_sec")
		dire("Une lettre grise", Fouilles.LETTRE, func() -> void:
			GameState.afficher_message("Le Grand Registre connaît ton nom.")
			GameState.sauvegarder(true))


func _reveler() -> void:
	dire(Fouilles.ARCHEOLOGUE, Fouilles.REVELATION + [Fouilles.CROYANCES[Fouilles.croyance()], Fouilles.QUESTION], _decider, Fouilles.DECISIONS)


func _decider() -> void:
	# Parti sans répondre : elle reposera la question.
	if GameState.dernier_choix < 0:
		return
	var k := GameState.dernier_choix
	GameState.drapeaux["verite"] = k
	GameState.drapeaux[Fouilles.DRAPEAUX_DECISION[k]] = true
	GameState.gagner_xp(300)
	carnet_change.emit()
	dire(Fouilles.ARCHEOLOGUE, Fouilles.REPONSES[k], func() -> void: GameState.sauvegarder(true))


## Quelques lignes dites par quelqu'un (ou lues), puis `ensuite`.
func dire(qui: String, lignes: Array, ensuite := Callable(), choix: Array = []) -> void:
	_suite = ensuite if ensuite.is_valid() else func() -> void: pass
	while GameState.en_dialogue:
		await get_tree().process_frame
	GameState.demarrer_dialogue(self, qui, PackedStringArray(lignes), PackedStringArray(choix))


func fin_dialogue() -> void:
	var s := _suite
	_suite = Callable()
	_calme = 0.0
	if s.is_valid():
		s.call()


## Où aller pour cette page (bouton « M'y guider » du carnet).
func guider(ile: String) -> void:
	var site: Node3D = _poses.get("site_" + ile)
	GameState.definir_objectif(site.global_position if is_instance_valid(site) else _point(ile, Fouilles.SITES[ile]["ou"]))
