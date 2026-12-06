extends Node3D
## Scène principale : relie la quête et les messages à l'interface.

@onready var message: Label = $HUD/Message
@onready var quete: Label = $HUD/Quete

var temps_message := 0.0


func _ready() -> void:
	GameState.message_affiche.connect(afficher)
	GameState.quete_change.connect(func(texte): quete.text = texte)
	GameState.fruit_obtained.connect(_on_fruit_obtenu)
	afficher("Bienvenue, pirate ! Un fruit étrange brille au sommet de la colline…")


func _process(delta: float) -> void:
	if temps_message > 0.0:
		temps_message -= delta
		message.modulate.a = clampf(temps_message, 0.0, 1.0)


func afficher(texte: String) -> void:
	message.text = texte
	message.modulate.a = 1.0
	temps_message = 5.0


func _on_fruit_obtenu(nom: String) -> void:
	GameState.definir_quete("Quête terminée : tu as mangé le %s.\nProchaine étape : le ponton, où arrivera ton premier bateau." % nom)
