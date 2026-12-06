extends Control
## Le panneau « Personnage » du menu pause (touche C) : tenue, sac, couture, compétences et pouvoir.
## Tout est construit en code et rafraîchi à chaque ouverture ou changement.

signal retour

const Objets = preload("res://scripts/objets.gd")
const Fruits = preload("res://scripts/fruits.gd")

var onglets: TabContainer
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
	for s in [GameState.tenue_change, GameState.inventaire_change, GameState.competence_change, GameState.or_change]:
		s.connect(func(_a = null): if visible: rafraichir())


func rafraichir() -> void:
	_remplir_tenue()
	_remplir_sac()
	_remplir_couture()
	_remplir_competences()
	_remplir_pouvoir()


func _defilant(nom: String) -> VBoxContainer:
	var defilement := ScrollContainer.new()
	defilement.name = nom
	defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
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
	total_tenue.text = "\nAvec cette tenue : %d de vie en plus, %d %% des coups arrêtés, +%d %% de vitesse, +%d %% de pouvoir, %d de garde, %d dégâts à l'arme (touche F).\nLe reste se trouve chez la couturière, à la forge, ou se coud (onglet Couture)." % [
		int(GameState.stat("vie")), roundi(GameState.protection() * 100), roundi(GameState.stat("vitesse") * 100),
		roundi(GameState.stat("degats_pouvoir") * 100), 100 + int(GameState.stat("garde")), int(GameState.stat("degats_arme"))]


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
	for m in Objets.MATERIAUX:
		var n := int(GameState.inventaire.get(m, 0))
		lignes.append("%s : %d   (%s)" % [Objets.MATERIAUX[m]["nom"], n, Objets.MATERIAUX[m]["ou"]])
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


# --- Pouvoir -------------------------------------------------------------------

func _onglet_pouvoir() -> void:
	var boite := _defilant("Pouvoir")
	texte_pouvoir = _texte(boite)
	liste_techniques = VBoxContainer.new()
	boite.add_child(liste_techniques)


func _remplir_pouvoir() -> void:
	for enfant in liste_techniques.get_children():
		enfant.queue_free()
	if not GameState.has_fruit:
		texte_pouvoir.text = "Pas encore de fruit. Le premier t'attend au sommet de la colline… et il y en a cent dans l'archipel !"
		return
	texte_pouvoir.text = Fruits.decrire(GameState.nom_fruit) + """

Combinaisons :
· Enchaînement : tire avec une technique, puis une autre (Tab) en moins de 3 s : +15 % par technique enchaînée (jusqu'à +60 %).
· Contre-attaque : juste après ta défense (clic droit), ton tir ou ton arme fait ×1,5.
· Lance fine et rapide (taille 0,5, vitesse 30+) : perce les armures. Avec rebond : touche plusieurs fois.

Techniques enregistrées (R) :"""
	var joueur := get_tree().get_first_node_in_group("joueur")
	if joueur == null:
		return
	for i in joueur.techniques.size():
		var ligne := HBoxContainer.new()
		liste_techniques.add_child(ligne)
		var nom := _texte(ligne, 14)
		nom.text = ("▶ " if i == joueur.technique_active else "   ") + String(joueur.techniques[i]["nom"])
		var activer := Button.new()
		activer.text = "Choisir"
		activer.pressed.connect(func(): joueur._choisir_technique(i); _remplir_pouvoir())
		ligne.add_child(activer)
		var oublier := Button.new()
		oublier.text = "Oublier"
		oublier.pressed.connect(func(): joueur.oublier_technique(i); _remplir_pouvoir())
		ligne.add_child(oublier)
