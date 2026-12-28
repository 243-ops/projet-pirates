extends "res://scripts/ile.gd"
const Iles := preload("res://scripts/iles.gd")
const TerrainRoyaume := preload("res://scripts/terrain_royaume.gd")
const Foret := preload("res://scripts/foret_royaume.gd")
@export var id := "orvelane"
var terrain: TerrainRoyaume
var foret: Foret
func _ready() -> void:
	rayon = Iles.ILES[id]["rayon"]
	nom_ile = Iles.ILES[id]["nom"]
	super._ready()
	terrain = TerrainRoyaume.new()
	terrain.name = "Terrain"
	add_child(terrain)
func distance_a_la_cote(p: Vector3) -> float:
	var q := Vector2(p.x - global_position.x, p.z - global_position.z)
	return q.length() - terrain.rayon_cote(q.x, q.y)
func tout_preparer(p: Vector3) -> void:
	terrain.afficher()
	if foret == null:
		foret = Foret.new()
		foret.terrain = terrain
		add_child(foret)
		await foret.semer()
	foret.finir(to_local(p))
