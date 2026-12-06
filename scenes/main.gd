extends Node3D
## Scène principale : le monde (île, océan), le joueur, les missions et l'interface.
## L'interface (scenes/ui/hud.tscn) écoute GameState toute seule.


func _ready() -> void:
	GameState.afficher_message.call_deferred("Bienvenue, pirate ! Un fruit étrange brille au sommet de la colline…")
