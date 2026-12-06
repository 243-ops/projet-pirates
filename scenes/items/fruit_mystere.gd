extends Area3D
## Le fruit de la première quête. Le toucher donne son pouvoir au joueur.

## Vide : le fruit est tiré au hasard quand on le mange.
@export var nom_du_fruit := ""

var temps := 0.0
var hauteur_de_base := 0.0


func _ready() -> void:
	hauteur_de_base = position.y
	body_entered.connect(_on_corps_entre)
	GameState.partie_chargee.connect(func():
		if GameState.has_fruit:
			queue_free())


func _process(delta: float) -> void:
	temps += delta
	rotate_y(delta * 1.5)
	position.y = hauteur_de_base + sin(temps * 2.0) * 0.2


func _on_corps_entre(corps: Node3D) -> void:
	if corps.is_in_group("joueur") and not GameState.has_fruit:
		Sons.jouer("coffre")
		GameState.obtenir_fruit(nom_du_fruit)
		queue_free()
