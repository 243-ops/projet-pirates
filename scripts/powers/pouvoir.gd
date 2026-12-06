extends Resource
## Le pouvoir donné par un fruit.
## Au lieu d'un arbre de compétences, le pouvoir est fait de « règles »
## que le joueur découvre et modifie lui-même (idée inspirée d'Aveltuner).
## Pour ajouter une règle : une variable ici, une touche dans game_state.gd,
## et son effet dans projectile.gd.

enum Forme { BOULE, LANCE, VAGUE }

const NOMS_FORMES := ["Boule", "Lance", "Vague"]

@export var nom := "Fruit de l'Écume"
@export var couleur := Color(0.35, 0.85, 1.0)
@export var forme: Forme = Forme.BOULE
@export_range(0.5, 2.0, 0.5) var taille := 1.0
@export_range(10.0, 40.0, 10.0) var vitesse := 20.0
@export var rebondit := false
## Explose à l'impact et blesse tout ce qui est autour.
@export var explose := false


func forme_suivante() -> void:
	forme = (forme + 1) % NOMS_FORMES.size() as Forme


func taille_suivante() -> void:
	taille = 0.5 if taille >= 2.0 else taille + 0.5


func vitesse_suivante() -> void:
	vitesse = 10.0 if vitesse >= 40.0 else vitesse + 10.0


func decrire() -> String:
	return "%s · forme : %s · taille : %.1f · vitesse : %d · rebond : %s · explosion : %s" % [
		nom, NOMS_FORMES[forme], taille, int(vitesse), "oui" if rebondit else "non",
		"oui" if explose else "non"]
