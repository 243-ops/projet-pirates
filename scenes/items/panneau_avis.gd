extends "res://scripts/camp_code.gd"
## Le panneau d'avis d'un port : la dernière fiche de recherche du joueur (la vraie image), les anciennes jaunies autour,
## et les règlements absurdes de l'Amirauté. Posé par scripts/amiraute.gd à côté du drapeau de voyage.

const Renommee = preload("res://scripts/renommee.gd")
const Fiche = preload("res://scenes/ui/fiche_recherche.gd")
const REGLEMENTS := [
	"ARTICLE 12\n\nIl est interdit\nde naviguer\nsans se plaindre\nau guichet.", "AVIS\n\nLa marée haute\nest reportée\nà mardi.",
	"DROIT DE PORT\n\nBateau : 3 or\nMouette : 1 or\nChant : 5 or", "ARTICLE 40\n\nTout trésor trouvé\nest réputé perdu.\nLe rapporter.",
	"PERDU\n\nune île.\nRécompense au\nbureau du cadastre."]
const NOUVELLES := ["Le conseil de l'Amirauté rappelle que l'horizon est une propriété privée.",
	"Un guichetier a été décoré pour avoir perdu le même dossier neuf fois.",
	"Les cloches sont toujours interdites. Fredonner reste toléré, à voix basse.",
	"Il est rappelé que rayer un nom d'une carte ne fait pas disparaître ceux qui y vivent. (Cette ligne a été barrée.)"]

@export var distance_interaction := 2.6
var _affiche := MeshInstance3D.new()
var _anciennes: Array[MeshInstance3D] = []
var _photo: Texture2D


func _ready() -> void:
	add_to_group("interactif")
	add_to_group("panneau_avis")
	_hasard.seed = hash(name)
	_dessiner(_charpente, 60.0)
	_bloc(Vector3(0, 1.2, 0), Vector3(2.2, 2.4, 0.25))
	_poser_papier(_affiche, Vector2(0.78, 1.114), Vector3(0, 1.5, 0.075), -0.02)
	for i in 4:
		var m := MeshInstance3D.new()
		var cote := -1.0 if i % 2 == 0 else 1.0
		_poser_papier(m, Vector2(0.42, 0.56), Vector3(cote * (0.68 + 0.02 * i), 1.83 - 0.62 * (i / 2), 0.07), _hasard.randf_range(-0.09, 0.09))
		_anciennes.append(m)
	rafraichir()


func _charpente() -> void:
	var clair := _bois(0.8)
	var fonce := _bois(0.5)
	for x in [-1.05, 1.05]:
		_a._poutre(fonce, Vector3(x, -0.4, 0), Vector3(x, 2.42, 0), 0.12, 0.12)
	for i in 8:
		_a._boite(clair, Vector3(2.04, 0.172, 0.04), Transform3D(Basis(Vector3.BACK, _hasard.randf_range(-0.004, 0.004)), Vector3(0, 0.82 + 0.18 * i, 0.03)))
	for y in [0.74, 2.24]:
		_a._poutre(fonce, Vector3(-1.1, y, 0.02), Vector3(1.1, y, 0.02), 0.09, 0.1)
	# Un petit toit de bardeaux contre la pluie.
	for s in [-1.0, 1.0]:
		_a._boite(fonce, Vector3(2.6, 0.035, 0.42), Transform3D(Basis(Vector3.RIGHT, s * 0.6), Vector3(0, 2.5, s * 0.16)))


func _poser_papier(m: MeshInstance3D, taille: Vector2, ou: Vector3, tour: float) -> void:
	var q := QuadMesh.new()
	q.size = taille
	m.mesh = q
	m.position = ou
	m.rotation.z = tour
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func _matiere_papier(t: Texture2D, ton: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(ton, ton * 0.97, ton * 0.9) if t else Color(0.78, 0.68, 0.5) * ton
	m.albedo_texture = t
	m.roughness = 1.0
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	return m


## Recolle la dernière fiche ; appelé aussi quand la prime vient de passer un palier.
func rafraichir() -> void:
	_photo = Fiche.photo
	_affiche.visible = _photo != null
	if _photo:
		_affiche.material_override = _matiere_papier(_photo, 0.92)
	var vieilles: Array = []
	for r in range(Renommee.rang() - 1, 0, -1):
		var t := Fiche.lire(r)
		if t:
			vieilles.append(t)
	for i in _anciennes.size():
		var m := _anciennes[i]
		for e in m.get_children():
			e.queue_free()
		var vieille: Texture2D = vieilles[i] if i < mini(vieilles.size(), 2) else null
		m.material_override = _matiere_papier(vieille, 0.72 if vieille else 0.95)
		if vieille == null:
			var l := Label3D.new()
			l.text = REGLEMENTS[(i + absi(name.hash())) % REGLEMENTS.size()]
			l.font = preload("res://assets/polices/texte.ttf")
			l.font_size = 40
			l.pixel_size = 0.0011
			l.outline_size = 0
			l.shaded = true
			l.modulate = Color(0.16, 0.08, 0.04)
			l.position.z = 0.004
			m.add_child(l)


func _process(_delta: float) -> void:
	if _photo != Fiche.photo:
		rafraichir()


func texte_invite() -> String:
	return "E : lire les avis"


func interagir(_joueur: Node3D) -> void:
	var lignes := PackedStringArray()
	if Renommee.rang() == 0:
		lignes.append("Aucune fiche à ton nom. Pour l'Amirauté, tu n'existes pas encore.")
	else:
		var s := Renommee.surnom()
		lignes.append("« %s, alias %s. %s. »" % [GameState.nom_pirate(), s, Renommee.titre_du_rang()])
		lignes.append("« Récompense : %s pièces d'or. En vie, si possible. »" % Renommee.en_chiffres(Renommee.prime()))
	lignes.append("« %s »" % NOUVELLES.pick_random())
	GameState.demarrer_dialogue(self, "Avis de l'Amirauté", lignes)


func fin_dialogue() -> void:
	pass
