extends Node3D
## Un emplacement d'ouvrage dans le pays (scripts/regnes/<id>.gd) : rien, puis l'échafaudage le jour de la décision, puis l'ouvrage.
## Posé par royaume.gd. `terrain` sert à suivre la pente ; les objets posés autour prennent leur propre hauteur.

const Ouvrages := preload("res://scripts/ouvrages_regne.gd")
const Accessoires := preload("res://scripts/accessoires.gd")
const Lieu := preload("res://scripts/lieux_royaume.gd")
const Batisses := preload("res://scripts/batisses_royaume.gd")
const Royaumes := preload("res://scripts/royaumes.gd")

var fiche := {}
## Le royaume : il donne ses pierres, ses toits et ses drapeaux.
var pays := "orvelane"
## 0 = rien, 1 = en chantier, 2 = bâti.
var stade := 0
var _contenu: Node3D


func montrer(nouveau: int) -> void:
	if nouveau == stade:
		return
	var change_sous_nos_yeux := stade == 1 and nouveau == 2
	stade = nouveau
	if _contenu:
		_contenu.queue_free()
		_contenu = null
	if stade == 0:
		return
	_contenu = assembler([["echafaudage", 0, 0, 0, {"rayon": fiche["rayon"]}]] if stade == 1 else fiche["pose"], self, pays)
	add_child(_contenu)
	for m: GeometryInstance3D in _contenu.find_children("*", "GeometryInstance3D", true, false):
		m.visibility_range_end = 420.0 if m.name == "Formes" or stade == 1 else 190.0
	if change_sous_nos_yeux:
		var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
		if joueur and joueur.global_position.distance_to(global_position) < 90.0:
			preload("res://scripts/effets.gd").bouffee(get_parent(), global_position + Vector3.UP, Color(0.75, 0.68, 0.55), 40, 1.6, 2.2, 3.0, Vector3.UP * 0.4)


## Tous les morceaux d'un ouvrage réunis ; `hauteurs` = nœud posé dans le monde, pour suivre le terrain (ou rien : tout à plat).
static func assembler(pose: Array, hauteurs: Node3D = null, royaume := "orvelane") -> Node3D:
	var avant: Dictionary = Batisses._habit
	Batisses._habit = Royaumes.option(Royaumes.DONNEES[royaume], "PALETTE", {})
	var n := Node3D.new()
	n.name = "Ouvrage"
	for p: Array in pose:
		var morceau: Node3D
		if p[0] == "maison":
			var l := Lieu.new()
			l.donnees = Royaumes.DONNEES[royaume]
			morceau = l._maison(p[4]["v"])
			l.free()
		elif Accessoires.SORTES.has(p[0]):
			morceau = Accessoires.new()
			morceau.sorte = p[0]
			morceau.taille = p[3]
		else:
			morceau = Ouvrages.elever(p[0], p[4])
		var accessoire: bool = Accessoires.SORTES.has(p[0])
		morceau.position = Vector3(p[1], 0, p[2])
		morceau.rotation.y = deg_to_rad(p[4] if accessoire else p[3])
		if hauteurs and hauteurs.has_meta("altitude") and (accessoire or Vector2(p[1], p[2]).length() > 3.0):
			morceau.position.y = hauteurs.get_meta("altitude").call(Vector3(p[1], 0, p[2]))
		n.add_child(morceau)
	Batisses._habit = avant
	return n
