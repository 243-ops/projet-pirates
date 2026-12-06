extends Node3D
## Affiche un personnage KayKit (fichier .glb) et joue ses animations.
## Sert au joueur, aux ennemis et aux habitants.

signal animation_terminee(nom: String)

const EN_BOUCLE := [
	"Idle", "Unarmed_Idle", "2H_Melee_Idle", "Walking_A", "Walking_B", "Walking_C",
	"Running_A", "Running_B", "Jump_Idle", "Sit_Floor_Idle", "Sit_Chair_Idle",
	"Blocking", "Spellcasting", "Lie_Idle",
]

@export var scene_modele: PackedScene
@export var echelle := 0.85
## Accessoires tenus en main à garder visibles (ex. « 1H_Axe »).
@export var accessoires_visibles: PackedStringArray = []
## Parties du personnage à cacher (ex. « Mage_Hat »).
@export var parties_cachees: PackedStringArray = []
@export var teinte := Color.WHITE

var modele: Node3D
var animations: AnimationPlayer
var squelette: Skeleton3D
var animation_actuelle := ""


func _ready() -> void:
	if scene_modele and modele == null:
		charger(scene_modele)


func charger(scene: PackedScene) -> void:
	scene_modele = scene
	modele = scene.instantiate()
	modele.scale = Vector3.ONE * echelle
	modele.rotation.y = PI  # les modèles regardent vers +Z, Godot avance vers -Z
	add_child(modele)
	animations = modele.find_child("AnimationPlayer", true, false)
	squelette = modele.find_child("Skeleton3D", true, false)
	if animations:
		for nom in EN_BOUCLE:
			if animations.has_animation(nom):
				animations.get_animation(nom).loop_mode = Animation.LOOP_LINEAR
		animations.animation_finished.connect(func(nom): animation_terminee.emit(String(nom)))
	_trier_accessoires()
	if teinte != Color.WHITE:
		teindre(teinte)
	jouer("Idle")


func jouer(nom: String, vitesse := 1.0, fondu := 0.2) -> void:
	if animations == null or not animations.has_animation(nom):
		return
	if nom == animation_actuelle and animations.is_playing():
		animations.speed_scale = vitesse
		return
	animations.play(nom, fondu)
	animations.speed_scale = vitesse
	animation_actuelle = nom


## Joue une animation une seule fois, même si c'est déjà celle en cours.
func jouer_action(nom: String, vitesse := 1.0) -> void:
	if animations == null or not animations.has_animation(nom):
		return
	animations.play(nom, 0.1)
	animations.speed_scale = vitesse
	animations.seek(0.0, true)
	animation_actuelle = nom


func teindre(couleur: Color) -> void:
	teinte = couleur
	for maillage in _parties_du_corps():
		var matiere: Material = maillage.mesh.surface_get_material(0)
		if matiere is StandardMaterial3D:
			var copie: StandardMaterial3D = matiere.duplicate()
			copie.albedo_color = couleur
			maillage.material_override = copie


## Pose un chapeau de pirate sur la tête du personnage.
func ajouter_chapeau(couleur := Color(0.1, 0.07, 0.05)) -> void:
	if squelette == null:
		return
	var os_tete := squelette.find_bone("head")
	if os_tete < 0:
		return
	var haut_tete := 2.15
	for maillage in _parties_du_corps():
		if maillage.name.ends_with("_Head"):
			var boite: AABB = maillage.get_aabb()
			haut_tete = boite.position.y + boite.size.y
	retirer_chapeau()
	var attache := BoneAttachment3D.new()
	attache.name = "Chapeau"
	attache.bone_name = "head"
	squelette.add_child(attache)
	var matiere := StandardMaterial3D.new()
	matiere.albedo_color = couleur
	var bord := MeshInstance3D.new()
	var maillage_bord := CylinderMesh.new()
	maillage_bord.top_radius = 0.7
	maillage_bord.bottom_radius = 0.72
	maillage_bord.height = 0.06
	bord.mesh = maillage_bord
	bord.material_override = matiere
	bord.position.y = haut_tete - squelette.get_bone_global_rest(os_tete).origin.y - 0.2
	attache.add_child(bord)
	var calotte := MeshInstance3D.new()
	var maillage_calotte := CylinderMesh.new()
	maillage_calotte.top_radius = 0.36
	maillage_calotte.bottom_radius = 0.44
	maillage_calotte.height = 0.4
	calotte.mesh = maillage_calotte
	calotte.material_override = matiere
	calotte.position.y = 0.2
	bord.add_child(calotte)


func retirer_chapeau() -> void:
	if squelette and squelette.has_node("Chapeau"):
		var ancien := squelette.get_node("Chapeau")
		squelette.remove_child(ancien)
		ancien.queue_free()


func _trier_accessoires() -> void:
	var prefixe := String(modele.name) + "_"
	for maillage in modele.find_children("*", "MeshInstance3D", true, false):
		var nom := String(maillage.name)
		if nom.begins_with(prefixe):
			maillage.visible = not parties_cachees.has(nom)
		else:
			maillage.visible = accessoires_visibles.has(nom)


func _parties_du_corps() -> Array:
	var resultat := []
	var prefixe := String(modele.name) + "_"
	for maillage in modele.find_children("*", "MeshInstance3D", true, false):
		if String(maillage.name).begins_with(prefixe):
			resultat.append(maillage)
	return resultat
