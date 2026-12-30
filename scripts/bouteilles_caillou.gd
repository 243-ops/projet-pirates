extends Node3D
## Les bouteilles à la mer de Rosmonde : à chaque lecture, le message suivant.

const MESSAGES := [
	"« Si quelqu'un trouve ceci : je vais bien. Je n'ai simplement pas envie de rentrer tout de suite. »",
	"« À vendre : une barque, presque pas coulée. »",
	"« Papa, tu avais dit trois jours. J'ai mis une bougie à la fenêtre. Signé : Nin, 6 ans. »",
	"« Les hommes en gris ont acheté la cloche du village. Depuis, les poissons ne savent plus quand c'est dimanche. »",
	"« Recette de la soupe d'arêtes. Prendre des arêtes. Regretter. »",
	"« J'ai vu une île bouger. Personne ne me croit. L'île non plus, je pense. »",
	"« Nous avons trouvé une dalle couverte de signes, sous le sable. Elle parle d'un premier royaume, avant tous les autres. On l'a remise à sa place, et on a couru. »",
	"« Papa est rentré. Il a vu la bougie. Signé : Nin, 6 ans et demi. »",
]
@export var distance_interaction := 2.0
var _rang := 0


func _ready() -> void:
	add_to_group("interactif")


func texte_invite() -> String:
	return "E : lire une bouteille"


func interagir(_joueur: Node) -> void:
	GameState.afficher_message(MESSAGES[_rang])
	Sons.jouer("goutte", global_position)
	_rang = (_rang + 1) % MESSAGES.size()
