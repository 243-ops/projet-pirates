extends StaticBody3D
## Un habitant à qui parler avec la touche E.
## Il se tourne vers le joueur pendant la discussion, puis reprend sa position.
## Pour une discussion qui change selon la situation (mission…), se brancher
## sur le signal « va_parler » et remplir « lignes » (et « choix ») juste avant.
## Avec des choix, la réponse est dans GameState.dernier_choix quand « dialogue_termine » arrive.

const Peuples := preload("res://scripts/peuples.gd")

signal va_parler(pnj: Node3D)
signal dialogue_termine(pnj: Node3D)

@export var nom := "Habitant"
@export var lignes: PackedStringArray = ["Belle journée pour prendre la mer, pas vrai ?"]
## Réponses proposées à la fin (touches 1, 2, 3) ; vide = pas de choix.
@export var choix: PackedStringArray = []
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
## Tenue Quaternius « hommes/Farmer » ou « femmes/Medieval,Adventurer » (vide = automatique).
@export var tenue := ""
## Peuple (voir scripts/peuples.gd) ; vide = d'après le nom, sinon Alizéen.
@export var peuple := ""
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
	modele.tenue = tenue
	modele.charger(modele_3d)
	var origine: String = peuple if peuple != "" else Peuples.HABITANTS.get(nom, "")
	if origine != "":
		preload("res://scripts/apparence.gd").peupler(modele, origine, nom.hash())
	if chapeau_de_pirate:
		modele.ajouter_chapeau()
	var etiquette := Label3D.new()
	etiquette.text = nom
	etiquette.font_size = 36
	etiquette.outline_size = 10
	etiquette.modulate = Color(1.0, 0.92, 0.7)
	etiquette.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	etiquette.position.y = hauteur_nom
	# Les noms s'effacent de loin, pour ne pas encombrer l'écran.
	etiquette.visibility_range_end = 15.0
	etiquette.visibility_range_end_margin = 4.0
	etiquette.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	add_child(etiquette)
	# Une attitude à chacun, au lieu de la même pour tous.
	if animation_repos == "Idle":
		animation_repos = ["Idle", "Mains_Hanches", "Bras_Croises", "Idle_Neutral"][absi(nom.hash()) % 4]
	modele.jouer(animation_repos)
	if modele.vivant:
		_regarder_les_passants()


## La tête suit le joueur quand il passe tout près.
func _regarder_les_passants() -> void:
	var minuterie := Timer.new()
	minuterie.wait_time = 0.4 + randf() * 0.2
	minuterie.autostart = true
	add_child(minuterie)
	minuterie.timeout.connect(func():
		var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
		var pres := joueur != null and joueur.global_position.distance_to(global_position) < 5.0
		if modele.vivant:
			modele.vivant.regarder(joueur if pres else null))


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
		modele.jouer(["Parle_1", "Parle_2"][absi(nom.hash()) % 2])
	GameState.demarrer_dialogue(self, nom, lignes, choix)


func fin_dialogue() -> void:
	interlocuteur = null
	modele.jouer(animation_repos)
	dialogue_termine.emit(self)
