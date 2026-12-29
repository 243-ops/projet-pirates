extends Node3D
## La mer vivante autour du bateau : butin qui flotte (à ramasser en passant dessus)
## et requins qui rôdent. Tout reste près du joueur, loin des côtes.

const Mer = preload("res://scripts/mer.gd")
const Effets = preload("res://scripts/effets.gd")
const Sensations = preload("res://scripts/sensations.gd")
const ModeleImporte = preload("res://scripts/modele_importe.gd")
const BUTINS := [
	["res://assets/kenney/pirate-kit/barrel.glb", 1.5, "or"],
	["res://assets/kenney/pirate-kit/crate.glb", 1.5, "materiau"],
	["res://assets/kenney/pirate-kit/crate-bottles.glb", 1.6, "materiau"],
	["res://assets/kenney/pirate-kit/chest.glb", 1.8, "coffre"],
]
const MATERIAUX := ["lin", "coton", "cuir", "plume", "nacre", "fer", "soie", "bois_flotte", "bois_flotte", "charbon"]
const NOMBRE_BUTIN := 12
const NOMBRE_REQUINS := 4

var butins: Array[Node3D] = []
var requins: Array[Node3D] = []
var hasard := RandomNumberGenerator.new()


func _ready() -> void:
	hasard.randomize()
	_peupler.call_deferred()


func _peupler() -> void:
	await get_tree().process_frame
	for i in NOMBRE_BUTIN:
		var b := Node3D.new()
		add_child(b)
		butins.append(b)
		_placer_butin(b, 70.0, 260.0)
	for i in NOMBRE_REQUINS:
		var r := Node3D.new()
		add_child(r)
		var m: Node3D = load("res://assets/quaternius/pirate-kit/Characters_Shark.gltf").instantiate()
		m.rotation.y = PI
		r.add_child(m)
		var anim := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if anim and anim.has_animation("Swim"):
			anim.get_animation("Swim").loop_mode = Animation.LOOP_LINEAR
			anim.play("Swim")
		r.set_meta("centre", _lieu_au_large(80.0, 200.0))
		r.set_meta("phase", hasard.randf() * TAU)
		requins.append(r)


func _ici() -> Vector3:
	var j := get_tree().get_first_node_in_group("joueur") as Node3D
	return j.global_position if j else Vector3.ZERO


## Un point de mer entre d_min et d_max du joueur, à au moins 25 m des côtes.
func _lieu_au_large(d_min: float, d_max: float) -> Vector3:
	var ici := _ici()
	for essai in 40:
		var a := hasard.randf() * TAU
		var d := hasard.randf_range(d_min, d_max)
		var p := Vector3(ici.x + cos(a) * d, 0.0, ici.z + sin(a) * d)
		var libre := true
		for ile in Mer.iles:
			if Vector2(p.x - ile.x, p.z - ile.y).length() < ile.z + 25.0:
				libre = false
				break
		if libre:
			return p
	return ici + Vector3(0, 0, 400)


func _placer_butin(b: Node3D, d_min: float, d_max: float) -> void:
	for ancien in b.get_children():
		ancien.queue_free()
	var tirage := hasard.randf()
	var choix: Array = BUTINS[3 if tirage > 0.92 else hasard.randi() % 3]
	b.set_meta("genre", choix[2])
	b.global_position = _lieu_au_large(d_min, d_max)
	var habit: Node3D = ModeleImporte.new()
	habit.longueur = choix[1]
	habit.fond = -0.55
	habit.scene = load(choix[0])
	b.add_child(habit)
	b.rotation.y = hasard.randf() * TAU


func _process(delta: float) -> void:
	var ici := _ici()
	var barque := get_tree().get_first_node_in_group("barque_joueur") as Node3D
	var en_mer: bool = barque != null and barque.pilote != null
	for b in butins:
		var p := b.global_position
		var loin := Vector2(p.x - ici.x, p.z - ici.z).length()
		b.visible = loin < 320.0
		if loin > 420.0:
			_placer_butin(b, 120.0, 300.0)
			continue
		b.global_position.y = Mer.hauteur(p.x, p.z)
		b.rotation.x = sin(Mer.temps * 1.3 + p.x) * 0.2
		b.rotation.z = cos(Mer.temps * 1.1 + p.z) * 0.25
		if en_mer and Vector2(p.x - barque.global_position.x, p.z - barque.global_position.z).length() < barque.rayon_coque + 2.0:
			_ramasser(b)
	for r in requins:
		_nager(r, ici, delta)


func _ramasser(b: Node3D) -> void:
	var lieu := b.global_position + Vector3.UP * 2.5
	var texte := ""
	match b.get_meta("genre"):
		"or", "coffre":
			var n := hasard.randi_range(8, 20) if b.get_meta("genre") == "or" else hasard.randi_range(60, 110)
			GameState.ajouter_or(n)
			texte = "+%d or" % n
			Sons.jouer("pieces", lieu)
		_:
			var id: String = MATERIAUX[hasard.randi() % MATERIAUX.size()]
			GameState.ajouter_materiau(id, 2)
			texte = "+2 %s" % preload("res://scripts/objets.gd").nom_materiau(id)
			Sons.jouer("coffre", lieu)
	GameState.gagner_competence("navigation", 1)
	Sensations.chiffre(get_parent(), lieu, texte, Color(1.0, 0.85, 0.4), true)
	Effets.gerbe_eau(get_parent(), b.global_position)
	_placer_butin(b, 120.0, 300.0)


## Les requins tournent en rond, l'aileron hors de l'eau.
func _nager(r: Node3D, ici: Vector3, delta: float) -> void:
	var centre: Vector3 = r.get_meta("centre")
	if centre.distance_to(Vector3(ici.x, 0, ici.z)) > 330.0:
		centre = _lieu_au_large(100.0, 220.0)
		r.set_meta("centre", centre)
	var phase: float = r.get_meta("phase") + delta * 0.28
	r.set_meta("phase", phase)
	var p := centre + Vector3(cos(phase) * 13.0, 0.0, sin(phase * 0.9) * 13.0)
	var avance := p - r.global_position
	p.y = Mer.hauteur(p.x, p.z) - 0.55
	r.global_position = p
	if Vector2(avance.x, avance.z).length() > 0.001:
		r.rotation.y = lerp_angle(r.rotation.y, atan2(-avance.x, -avance.z), 4.0 * delta)
