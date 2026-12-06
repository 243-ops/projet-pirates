extends StaticBody3D
## Un habitant à qui parler avec la touche E.
## Il se tourne vers le joueur pendant la discussion, puis reprend sa position.
## Pour une discussion qui change selon la situation (mission…), se brancher
## sur le signal « va_parler » et remplir « lignes » juste avant.

signal va_parler(pnj: Node3D)
signal dialogue_termine(pnj: Node3D)

@export var nom := "Habitant"
@export var lignes: PackedStringArray = ["Belle journée pour prendre la mer, pas vrai ?"]
@export var distance_interaction := 3.0
@export var animation_repos := "Idle"
@export var hauteur_nom := 2.5
@export_group("Apparence")
@export var modele_3d: PackedScene = preload("res://assets/personnages/Knight.glb")
## Parties du personnage à cacher (ex. « Knight_Helmet », « Mage_Hat »).
@export var parties_cachees: PackedStringArray = []
## Accessoires tenus en main à montrer (ex. « 1H_Axe »).
@export var accessoires_visibles: PackedStringArray = []
@export var teinte := Color.WHITE
@export var chapeau_de_pirate := false

var interlocuteur: Node3D = null
var angle_de_repos := 0.0

@onready var corps: Node3D = $Corps
@onready var modele = $Corps/Modele


func _ready() -> void:
	add_to_group("interactif")
	angle_de_repos = corps.global_rotation.y
	modele.parties_cachees = parties_cachees
	modele.accessoires_visibles = accessoires_visibles
	modele.teinte = teinte
	modele.charger(modele_3d)
	if chapeau_de_pirate:
		modele.ajouter_chapeau()
	var etiquette := Label3D.new()
	etiquette.text = nom
	etiquette.font_size = 36
	etiquette.outline_size = 10
	etiquette.modulate = Color(1.0, 0.92, 0.7)
	etiquette.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	etiquette.no_depth_test = true
	etiquette.position.y = hauteur_nom
	add_child(etiquette)
	modele.jouer(animation_repos)


func _process(delta: float) -> void:
	var angle_voulu := angle_de_repos
	if is_instance_valid(interlocuteur):
		var vers := interlocuteur.global_position - global_position
		if Vector2(vers.x, vers.z).length() > 0.1:
			angle_voulu = atan2(-vers.x, -vers.z)
	corps.global_rotation.y = lerp_angle(corps.global_rotation.y, angle_voulu, 6.0 * delta)


func texte_invite() -> String:
	return "E : parler à %s" % nom


func interagir(joueur: Node3D) -> void:
	va_parler.emit(self)
	if lignes.is_empty():
		return
	interlocuteur = joueur
	if not animation_repos.begins_with("Sit"):
		modele.jouer_action("Interact")
	GameState.demarrer_dialogue(self, nom, lignes)


func fin_dialogue() -> void:
	interlocuteur = null
	modele.jouer(animation_repos)
	dialogue_termine.emit(self)
