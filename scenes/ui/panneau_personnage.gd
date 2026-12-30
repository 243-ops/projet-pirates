extends Control
## Le panneau « Personnage » du menu pause (touche C) : tenue, sac, couture, compétences et pouvoir.
## Tout est construit en code et rafraîchi à chaque ouverture ou changement.

signal retour

const Manette = preload("res://scripts/manette.gd")
const Objets = preload("res://scripts/objets.gd")
const Fruits = preload("res://scripts/fruits.gd")

var onglets: TabContainer
var texte_recit: Label
var _place := -1
var grille_tenue: GridContainer
var total_tenue: Label
var texte_sac: Label
var liste_couture: VBoxContainer
var filtre_couture: OptionButton
var texte_competences: Label
var texte_pouvoir: Label
var liste_techniques: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var panneau := PanelContainer.new()
	panneau.custom_minimum_size = Vector2(940, 600)
	centre.add_child(panneau)
	var marges := MarginContainer.new()
	for cote in ["left", "right", "top", "bottom"]:
		marges.add_theme_constant_override("margin_" + cote, 14)
	panneau.add_child(marges)
	var lignes := VBoxContainer.new()
	marges.add_child(lignes)
	var haut := HBoxContainer.new()
	lignes.add_child(haut)
	var titre := Label.new()
	titre.text = "Personnage"
	visibility_changed.connect(func(): titre.text = "%s · %s" % [GameState.nom_pirate(), preload("res://scripts/peuples.gd").infos(GameState.apparence.get("peuple", ""))["nom"]])
	titre.add_theme_font_size_override("font_size", 24)
	titre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	haut.add_child(titre)
	var bouton_retour := Button.new()
	bouton_retour.text = "Retour"
	bouton_retour.pressed.connect(func(): retour.emit())
	haut.add_child(bouton_retour)
	onglets = TabContainer.new()
	onglets.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lignes.add_child(onglets)
	_onglet_tenue()
	_onglet_sac()
	_onglet_couture()
	_onglet_competences()
	_onglet_pouvoir()
	_onglet_recit()
	_defilant("Fouilles").add_child(_carnet)
	_legende = _defilant("Légende")
	for s in [GameState.tenue_change, GameState.inventaire_change, GameState.competence_change, GameState.or_change]:
		s.connect(func(_a = null): if visible: rafraichir())


## LB / RB : onglet voisin ; stick droit : faire défiler.
func _input(event: InputEvent) -> void:
	var sens := Manette.sens_onglet(event) if is_visible_in_tree() else 0
	if sens != 0:
		get_viewport().set_input_as_handled()
		onglets.current_tab = wrapi(onglets.current_tab + sens, 0, onglets.get_tab_count())
		_place = 0
		_replacer_focus.call_deferred()


func _process(delta: float) -> void:
	var pousse := Manette.axe(JOY_AXIS_RIGHT_Y) if is_visible_in_tree() and Manette.active else 0.0
	if absf(pousse) > 0.2:
		var page := onglets.get_current_tab_control()
		for d in [page] + page.find_children("*", "ScrollContainer", true, false):
			if d is ScrollContainer:
				d.scroll_vertical += int(pousse * 900.0 * delta)


func _focalisables() -> Array:
	return onglets.get_current_tab_control().find_children("*", "Control", true, false).filter(func(c):
		return c.focus_mode == Control.FOCUS_ALL and c.is_visible_in_tree() and not _condamne(c))


func _condamne(n: Node) -> bool:
	while n != null and n != onglets:
		if n.is_queued_for_deletion():
			return true
		n = n.get_parent()
	return false


## Les listes sont reconstruites à chaque changement : on remet le choix au même endroit.
func _replacer_focus() -> void:
	if not is_visible_in_tree():
		return
	var liste := _focalisables()
	if liste.is_empty():
		onglets.get_tab_bar().grab_focus()
	elif _place >= 0:
		liste[mini(_place, liste.size() - 1)].grab_focus()
	_place = -1


func rafraichir() -> void:
	_noter_focus()
	_remplir_tenue()
	_remplir_sac()
	_remplir_couture()
	_remplir_competences()
	_remplir_recit()
	_carnet.rafraichir()
	_remplir_legende()
	_remplir_pouvoir()


func _defilant(nom: String) -> VBoxContainer:
	var defilement := ScrollContainer.new()
	defilement.name = nom
	defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	defilement.follow_focus = true
	onglets.add_child(defilement)
	var boite := VBoxContainer.new()
	boite.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	defilement.add_child(boite)
	return boite


func _texte(parent: Node, taille := 16) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", taille)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(label)
	return label


# --- Tenue -------------------------------------------------------------------

func _onglet_tenue() -> void:
	var boite := _defilant("Tenue")
	grille_tenue = GridContainer.new()
	grille_tenue.columns = 3
	grille_tenue.add_theme_constant_override("h_separation", 14)
	boite.add_child(grille_tenue)
	total_tenue = _texte(boite)


func _noter_focus() -> void:
	if _place < 0:
		_place = maxi(_focalisables().find(get_viewport().gui_get_focus_owner()), 0)
		_replacer_focus.call_deferred()


func _remplir_tenue() -> void:
	for enfant in grille_tenue.get_children():
		enfant.queue_free()
	for emplacement in Objets.EMPLACEMENTS:
		var nom := Label.new()
		nom.text = Objets.NOMS_EMPLACEMENTS[emplacement]
		grille_tenue.add_child(nom)
		var liste := OptionButton.new()
		liste.custom_minimum_size.x = 330
		liste.add_item("— rien —")
		liste.set_item_metadata(0, "")
		var porte: String = GameState.equipes.get(emplacement, "")
		for id in GameState.possedes:
			var o := Objets.infos(id)
			if o.get("emplacement", "") != emplacement:
				continue
			liste.add_item(o["nom"])
			liste.set_item_metadata(liste.item_count - 1, id)
			if id == porte:
				liste.select(liste.item_count - 1)
		liste.item_selected.connect(_changer_piece.bind(liste, emplacement))
		grille_tenue.add_child(liste)
		var stats := Label.new()
		stats.text = Objets.texte_stats(Objets.infos(porte).get("stats", {}))
		grille_tenue.add_child(stats)
	Manette.ecrire(total_tenue, "\nAvec cette tenue : %d de vie en plus, %d %% des coups arrêtés, +%d %% de vitesse, +%d %% de pouvoir, %d de garde, %d dégâts à l'arme (touche F).\nLe reste se trouve chez la couturière, à la forge, ou se coud (onglet Couture)." % [
		int(GameState.stat("vie")), roundi(GameState.protection() * 100), roundi(GameState.stat("vitesse") * 100),
		roundi(GameState.stat("degats_pouvoir") * 100), 100 + int(GameState.stat("garde")), int(GameState.stat("degats_arme"))])


func _changer_piece(index: int, liste: OptionButton, emplacement: String) -> void:
	var id: String = liste.get_item_metadata(index)
	if id == "":
		GameState.desequiper(emplacement)
	else:
		GameState.equiper(id)


# --- Sac ---------------------------------------------------------------------

func _onglet_sac() -> void:
	texte_sac = _texte(_defilant("Sac"))


func _remplir_sac() -> void:
	var lignes := ["Or : %d pièces\n" % GameState.pieces_or]
	var pioche: int = Objets.Minerais.pioche()
	lignes.append("Pioche : %s\n" % (Objets.Minerais.PIOCHES[pioche]["nom"] if pioche > 0 else "aucune (les forgerons en vendent)"))
	var tous := Objets.materiaux()
	var manquants := []
	for m in tous:
		var n := int(GameState.inventaire.get(m, 0))
		if n > 0:
			lignes.append("%s : %d" % [tous[m]["nom"], n])
		else:
			manquants.append("%s   (%s)" % [tous[m]["nom"], tous[m]["ou"]])
	lignes.append("\nÀ trouver :")
	lignes.append_array(manquants)
	texte_sac.text = "\n".join(lignes)


# --- Couture -----------------------------------------------------------------

func _onglet_couture() -> void:
	var boite := _defilant("Couture")
	var haut := HBoxContainer.new()
	boite.add_child(haut)
	var info := Label.new()
	info.text = "Que coudre ?"
	haut.add_child(info)
	filtre_couture = OptionButton.new()
	filtre_couture.add_item("Tout")
	for emplacement in Objets.EMPLACEMENTS:
		filtre_couture.add_item(Objets.NOMS_EMPLACEMENTS[emplacement])
	filtre_couture.item_selected.connect(func(_i): _remplir_couture())
	haut.add_child(filtre_couture)
	liste_couture = VBoxContainer.new()
	boite.add_child(liste_couture)


func _remplir_couture() -> void:
	for enfant in liste_couture.get_children():
		enfant.queue_free()
	var niveau_couture := GameState.niveau_competence("couture")
	var filtre: String = "" if filtre_couture.selected <= 0 else Objets.EMPLACEMENTS[filtre_couture.selected - 1]
	var ids: Array = Objets.tous().keys().filter(func(id):
		var o := Objets.infos(id)
		return not o["recette"].is_empty() and not GameState.possede(id) \
			and (filtre == "" or o["emplacement"] == filtre))
	ids.sort_custom(func(a, b): return Objets.infos(a)["niveau"] < Objets.infos(b)["niveau"])
	for id in ids:
		var o := Objets.infos(id)
		var ligne := HBoxContainer.new()
		liste_couture.add_child(ligne)
		var texte := _texte(ligne, 14)
		texte.text = "%s : %s\n   %s · couture niv. %d" % [o["nom"], Objets.texte_stats(o["stats"]),
			Objets.texte_recette(o["recette"]), o["couture"]]
		var bouton := Button.new()
		bouton.text = "Coudre"
		bouton.disabled = niveau_couture < int(o["couture"]) or not GameState.a_materiaux(o["recette"])
		bouton.pressed.connect(_coudre.bind(id))
		ligne.add_child(bouton)


func _coudre(id: String) -> void:
	var o := Objets.infos(id)
	if not GameState.retirer_materiaux(o["recette"]):
		return
	GameState.obtenir_objet(id)
	GameState.gagner_competence("couture", 10 + 6 * int(o["niveau"]))
	GameState.afficher_message("Tu couds : %s !" % o["nom"])
	Sons.jouer("coffre")


# --- Compétences ---------------------------------------------------------------

func _onglet_competences() -> void:
	texte_competences = _texte(_defilant("Compétences"))


func _remplir_competences() -> void:
	var lignes := ["Niveau du pirate : %d (%d / %d XP)" % [GameState.niveau, GameState.experience, GameState.xp_suivant()]]
	for n in GameState.DEBLOCAGES:
		lignes.append("   niveau %d : %s%s" % [n, GameState.DEBLOCAGES[n], "  ✓" if GameState.niveau >= n else ""])
	lignes.append("")
	for id in GameState.COMPETENCES:
		var c: Dictionary = GameState.COMPETENCES[id]
		var xp := int(GameState.competences.get(id, 0))
		lignes.append("%s : niveau %d / %d  (%d XP, prochain niveau à %d)\n   %s" % [
			c["nom"], GameState.niveau_competence(id), GameState.NIVEAU_MAX_COMPETENCE, xp,
			30 * GameState.niveau_competence(id), c["effet"]])
	lignes.append("\nCombat : vaincre des ennemis. Couture : coudre. Récolte : ramasser des matériaux.\nNavigation : couler des navires. Commerce : acheter. Défense : encaisser en garde.")
	texte_competences.text = "\n".join(lignes)


# --- Récit : le carnet de la quête principale ------------------------------------

func _onglet_recit() -> void:
	texte_recit = _texte(_defilant("Récit"))


## Le carnet de fouilles (scenes/ui/carnet_fouilles.gd).
var _carnet := preload("res://scenes/ui/carnet_fouilles.gd").new()

## La légende : prime et rang, la fiche actuelle et les anciennes, celles de l'équipage, les îles délivrées.
var _legende: VBoxContainer


func _remplir_legende() -> void:
	var renommee := load("res://scripts/renommee.gd")
	var fiches := load("res://scenes/ui/fiche_recherche.gd")
	for e in _legende.get_children():
		e.queue_free()
	if renommee.rang() == 0:
		_texte(_legende).text = "Pour l'instant, l'Amirauté d'Airain ne connaît pas ton nom.\nCoule un pillard, délivre une île, aide quelqu'un sans demander la permission : ça viendra."
	else:
		_texte(_legende, 24).text = "%s, alias « %s »" % [GameState.nom_pirate(), renommee.surnom()]
		_texte(_legende).text = "%s · prime de %s pièces d'or" % [renommee.titre_du_rang(), renommee.en_chiffres(renommee.prime())]
	var iles: Array = renommee.liberte()
	_texte(_legende).text = "Îles délivrées : %d sur %d" % iles
	var rangee := HFlowContainer.new()
	rangee.add_theme_constant_override("h_separation", 14)
	_legende.add_child(rangee)
	for r in range(renommee.rang(), 0, -1):
		var photo: Texture2D = fiches.lire(r)
		if photo == null:
			continue
		var image := TextureRect.new()
		image.texture = photo
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.custom_minimum_size = Vector2(210, 300) if r == renommee.rang() else Vector2(112, 160)
		image.modulate = Color.WHITE if r == renommee.rang() else Color(0.8, 0.76, 0.7)
		rangee.add_child(image)
	if renommee.rang() > 0 and not GameState.equipage.is_empty():
		_texte(_legende, 20).text = "\nLes fiches de l'équipage"
		for id in GameState.equipage:
			var infos: Dictionary = preload("res://scripts/equipage.gd").infos(id)
			_texte(_legende).text = "%s : %s or.  %s" % [infos.get("nom", id), renommee.en_chiffres(renommee.prime_du_marin(id)), renommee.plainte(id)]
	var faits: Array = renommee.exploits().values()
	faits.sort_custom(func(a, b): return a[1] > b[1])
	if not faits.is_empty():
		_texte(_legende, 20).text = "\nCe que dit ton dossier"
		var lignes := PackedStringArray()
		for f in faits:
			lignes.append("· %s  (+%s)" % [f[0], renommee.en_chiffres(f[1])])
		_texte(_legende).text = "\n".join(lignes)


func _remplir_recit() -> void:
	var recit := preload("res://scripts/recit.gd")
	var pages := preload("res://scripts/saga.gd").carnet()
	var lignes := [recit.TITRE, ""]
	if not GameState.drapeaux.has("saga"):
		lignes.append("Les pages sont blanches. On dit que le vieux Bartok, au village, en sait plus long qu'il ne veut bien l'avouer.\nIl se confie plus volontiers à un pirate qui a un vrai navire et un équipage.")
	for p in pages:
		lignes.append("%s\n%s\n" % [p[0].to_upper(), p[1]])
	if GameState.quete_actuelle != "":
		lignes.append("En ce moment : %s" % GameState.quete_actuelle)
	texte_recit.text = "\n".join(lignes)


# --- Pouvoir -------------------------------------------------------------------

func _onglet_pouvoir() -> void:
	var boite := _defilant("Pouvoir")
	texte_pouvoir = _texte(boite)
	liste_techniques = VBoxContainer.new()
	boite.add_child(liste_techniques)


## L'atelier : une ligne par règle (◀ valeur ▶), le résultat, les techniques et les stèles à trouver.
func _remplir_pouvoir() -> void:
	_noter_focus()
	for enfant in liste_techniques.get_children():
		enfant.queue_free()
	if not GameState.has_fruit:
		texte_pouvoir.text = "Pas encore de fruit. Le premier t'attend au sommet de la colline… et il y en a cent dans l'archipel !"
		return
	texte_pouvoir.text = Fruits.decrire(GameState.nom_fruit)
	var joueur := get_tree().get_first_node_in_group("joueur")
	if joueur == null or joueur.pouvoir == null:
		return
	var p = joueur.pouvoir
	_titre_pouvoir("Atelier : combine tes règles")
	# Les réglages à gauche, ce qu'ils donnent à droite.
	var colonnes := HBoxContainer.new()
	colonnes.add_theme_constant_override("separation", 26)
	liste_techniques.add_child(colonnes)
	var reglages := VBoxContainer.new()
	colonnes.add_child(reglages)
	var bilan := VBoxContainer.new()
	bilan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bilan.add_theme_constant_override("separation", 10)
	colonnes.add_child(bilan)
	var touche := 0
	for id in p.REGLES:
		touche += 1
		_ligne_regle(reglages, joueur, id, touche)
	var resultat := _texte(bilan, 18)
	resultat.text = "%s\n%d dégâts par tir · un tir toutes les %.2f s%s%s" % [p.nom_technique(), p.degats_de_base(),
		joueur.DELAI_POUVOIR * p.cout(), " · perce les armures" if p.est_perforant() else "",
		" · AFFINITÉ +25 %" if p.affinite_active() else ""]
	resultat.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	var affinite := _texte(bilan, 14)
	if GameState.drapeaux.get("affinite_" + p.element, false):
		var a: Array = p.AFFINITES[p.element]
		affinite.text = "Affinité de ce fruit : %s %s." % [p.REGLES[a[0]]["nom"], p.nom_valeur(a[0], a[1])]
	else:
		affinite.text = "Affinité de ce fruit : inconnue. Essaie d'autres règles en combat !"
	var enregistrer := Button.new()
	Manette.ecrire(enregistrer, "Enregistrer cette technique (R)")
	enregistrer.pressed.connect(func(): joueur.enregistrer_technique(); _remplir_pouvoir())
	bilan.add_child(enregistrer)
	var inconnues := PackedStringArray()
	for id in p.REGLES:
		for v in p.REGLES[id]["valeurs"]:
			if not p.est_connue(v[2]):
				inconnues.append("%s : %s" % [p.REGLES[id]["nom"], p.ou_trouver(v[2])])
	if not inconnues.is_empty():
		var reste := _texte(bilan, 13)
		reste.text = "Valeurs à découvrir\n" + "\n".join(inconnues)
		reste.modulate.a = 0.6

	_remplir_essence(joueur)

	_titre_pouvoir("Techniques (Tab)")
	for i in joueur.techniques.size():
		_ligne_technique(joueur, i)

	_titre_pouvoir("Règles anciennes")
	for id in p.DECOUVERTES:
		var d: Dictionary = p.DECOUVERTES[id]
		var connue: bool = p.est_connue(id)
		var l := _texte(liste_techniques, 14)
		l.text = "%s — %s" % [d["nom"], d["effet"]] if connue else "? ? ? — une stèle t'attend : %s" % d["ile"]
		l.modulate.a = 1.0 if connue else 0.6

	_titre_pouvoir("Combinaisons")
	Manette.ecrire(_texte(liste_techniques, 14), """· Enchaînement : deux techniques différentes en moins de 3 s, +15 % à chaque fois (jusqu'à +60 %).
· Contre-attaque : juste après ta défense ou une esquive parfaite, ×1,5.
· Brisé : un ennemi gelé + 3e coup d'arme, tir perforant ou explosion.
· Électrocution : foudre sur un ennemi mouillé ou les pieds dans l'eau.
· Déflagration : feu ou explosion sur un ennemi empoisonné.
· Vapeur : eau ou glace sur un ennemi en feu.
· Déferlante (X) : une fois la jauge pleine, tirs plus gros et deux fois plus rapides.""")


## Faire grandir son fruit : stade, prouesse en cours, points à placer et, à la Maturité, le chemin choisi.
func _remplir_essence(joueur: Node) -> void:
	var e: Node = joueur.essence
	var Evo = e.Evolutions
	var stade: int = e.stade()
	_titre_pouvoir("Ton fruit : niveau %d · %s" % [e.niveau(), Evo.STADES[stade]])
	var marche := HBoxContainer.new()
	marche.add_theme_constant_override("separation", 8)
	liste_techniques.add_child(marche)
	for i in range(1, 5):
		var case_ := Label.new()
		case_.text = Evo.STADES[i]
		case_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		case_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		case_.add_theme_font_size_override("font_size", 15)
		var s := StyleBoxFlat.new()
		s.bg_color = Color(joueur.pouvoir.couleur, 0.55) if i <= stade else Color(1, 1, 1, 0.07)
		s.border_color = Color(1.0, 0.85, 0.45)
		s.set_border_width_all(2 if i == stade else 0)
		s.set_corner_radius_all(5)
		s.set_content_margin_all(5)
		case_.add_theme_stylebox_override("normal", s)
		marche.add_child(case_)
	var p: Dictionary = e.prouesse()
	var suite := _texte(liste_techniques, 15)
	if p.is_empty():
		suite.text = "L'Éveil est atteint : lance ta Déferlante et regarde le décor changer."
	elif e.niveau() < int(p["niveau"]):
		suite.text = "Prochain stade, %s : utilise ton pouvoir jusqu'au niveau %d du fruit, une prouesse t'attendra." % [Evo.STADES[stade + 1], p["niveau"]]
	elif e.prete():
		suite.text = "Prouesse accomplie !"
	else:
		suite.text = "Prouesse pour %s : %s  (%d / %d)" % [Evo.STADES[stade + 1], p["texte"], e.avancement(), p["nombre"]]
	suite.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	# Les deux chemins de la Maturité : on peut toujours changer d'avis.
	if stade >= 3 or (stade == 2 and e.prete()):
		var choix := HBoxContainer.new()
		choix.add_theme_constant_override("separation", 10)
		liste_techniques.add_child(choix)
		for i in 2:
			var c: Dictionary = Evo.CARACTERES[Evo.branches(GameState.nom_fruit)[i]]
			var suivi: bool = stade >= 3 and int(e.fiche()["branche"]) == i
			var b := Button.new()
			b.text = "%s%s\n%s" % [Evo.nom_branche(GameState.nom_fruit, i), " (suivi)" if suivi else "", c["effet"]]
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.custom_minimum_size.y = 74
			b.add_theme_font_size_override("font_size", 15)
			b.disabled = suivi
			b.pressed.connect(func(): e.choisir_branche(i); _remplir_pouvoir())
			choix.add_child(b)
	var libres: int = e.points_libres()
	var titre := _texte(liste_techniques, 15)
	titre.text = "%d point%s à placer" % [libres, "s" if libres > 1 else ""] if libres > 0 else "Un nouveau point à chaque niveau du fruit."
	var grille := GridContainer.new()
	grille.columns = 2
	grille.add_theme_constant_override("h_separation", 18)
	liste_techniques.add_child(grille)
	for id: String in e.VOIES:
		var voie: Dictionary = e.VOIES[id]
		var ligne := HBoxContainer.new()
		ligne.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grille.add_child(ligne)
		var nom := _texte(ligne, 15)
		nom.text = "%s  %s\n%s par point" % [voie["nom"], "●".repeat(e.points(id)) + "○".repeat(e.PAR_POINT - e.points(id)), voie["effet"]]
		var plus := Button.new()
		plus.text = "+"
		plus.custom_minimum_size.x = 42
		plus.disabled = libres <= 0 or e.points(id) >= e.PAR_POINT
		plus.pressed.connect(func(): e.placer(id); _remplir_pouvoir())
		ligne.add_child(plus)
	var reprendre := Button.new()
	reprendre.text = "Reprendre tous mes points (gratuit)"
	reprendre.add_theme_font_size_override("font_size", 15)
	reprendre.disabled = e.fiche()["points"].is_empty()
	reprendre.pressed.connect(func(): e.reprendre_points(); _remplir_pouvoir())
	liste_techniques.add_child(reprendre)


func _titre_pouvoir(texte: String) -> void:
	var l := _texte(liste_techniques, 20)
	Manette.ecrire(l, "\n" + texte)
	l.add_theme_color_override("font_color", Color(0.95, 0.76, 0.38))


func _ligne_regle(parent: Node, joueur: Node, id: String, touche: int) -> void:
	var p = joueur.pouvoir
	var ligne := HBoxContainer.new()
	parent.add_child(ligne)
	var nom := _texte(ligne)
	Manette.ecrire(nom, "%d  %s" % [touche, p.REGLES[id]["nom"]], p.REGLES[id]["nom"])
	nom.size_flags_horizontal = Control.SIZE_FILL
	nom.custom_minimum_size.x = 150
	for sens in [-1, 1]:
		var fleche := Button.new()
		fleche.text = "<" if sens < 0 else ">"
		fleche.custom_minimum_size.x = 38
		fleche.pressed.connect(func(): joueur.changer_regle(id, sens); _remplir_pouvoir())
		if sens < 0:
			ligne.add_child(fleche)
			var valeur := _texte(ligne)
			valeur.text = p.nom_valeur(id, p.get(id))
			valeur.size_flags_horizontal = Control.SIZE_FILL
			valeur.custom_minimum_size.x = 120
			valeur.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		else:
			ligne.add_child(fleche)


func _ligne_technique(joueur: Node, i: int) -> void:
	var t: Dictionary = joueur.techniques[i]
	var ligne := HBoxContainer.new()
	liste_techniques.add_child(ligne)
	# Le joueur peut baptiser sa technique (Entrée pour valider).
	var nom := LineEdit.new()
	nom.text = t["nom"]
	nom.max_length = 40
	nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nom.text_submitted.connect(func(texte: String):
		if texte.strip_edges() != "":
			t["nom"] = texte.strip_edges()
			t["baptisee"] = true
			if joueur.technique_active == i:
				joueur._choisir_technique(i)
		_remplir_pouvoir())
	ligne.add_child(nom)
	var maitrise := _texte(ligne, 14)
	maitrise.text = "maîtrise %d/3" % joueur.niveau_maitrise(i)
	maitrise.size_flags_horizontal = Control.SIZE_FILL
	maitrise.custom_minimum_size.x = 95
	var activer := Button.new()
	activer.text = "Active" if i == joueur.technique_active else "Choisir"
	activer.disabled = i == joueur.technique_active
	activer.pressed.connect(func(): joueur._choisir_technique(i); _remplir_pouvoir())
	ligne.add_child(activer)
	var oublier := Button.new()
	oublier.text = "Oublier"
	oublier.pressed.connect(func(): joueur.oublier_technique(i); _remplir_pouvoir())
	ligne.add_child(oublier)
