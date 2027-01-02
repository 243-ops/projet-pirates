extends Node3D
## La statue du souverain : le pirate du joueur, tel qu'il est habillé aujourd'hui, taillé dans la pierre et deux fois plus grand.

const Personnage := preload("res://scripts/personnage_modele.gd")


func _ready() -> void:
	tailler.call_deferred()


func tailler() -> void:
	var p := Node3D.new()
	p.set_script(Personnage)
	p.tenue = "hommes/Beach"
	p.scene_modele = load("res://assets/corps/hommes/Beach.glb")
	p.rotation.y = PI
	p.scale = Vector3.ONE * 3.1
	add_child(p)
	load("res://scripts/apparence.gd").appliquer(p, GameState.apparence, GameState.equipes, load("res://scripts/objets.gd"))
	p.jouer("Idle_Sword" if GameState.equipes.has("arme") else "Idle")
	if p.animations:
		p.animations.advance(0.4)
		p.animations.pause()
	p.process_mode = Node.PROCESS_MODE_DISABLED
	var pierre := StandardMaterial3D.new()
	pierre.albedo_color = Color(0.5, 0.49, 0.45)
	pierre.roughness = 0.85
	var grain := preload("res://scripts/batisses_royaume.gd")._crepi() as StandardMaterial3D
	pierre.normal_enabled = true
	pierre.normal_texture = grain.normal_texture
	pierre.normal_scale = 0.5
	pierre.uv1_triplanar = true
	pierre.uv1_scale = Vector3.ONE * 0.9
	for m: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
		m.material_override = pierre
		m.visibility_range_end = 150.0
