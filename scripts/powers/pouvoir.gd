extends Resource
## Le pouvoir donné par un fruit.
## Au lieu d'un arbre de compétences, le pouvoir est fait de « règles »
## que le joueur découvre et modifie lui-même (idée inspirée d'Aveltuner).
## Pour ajouter une règle : une variable ici, une touche dans game_state.gd,
## et son effet dans projectile.gd.

enum Forme { BOULE, LANCE, VAGUE }

## Les fruits possibles : le premier fruit trouvé est tiré au hasard parmi eux.
## L'élément donne un effet à chaque coup (voir scenes/ennemis/bandit.gd, subir_attaque).
const FRUITS := {
	"Fruit de l'Écume": {"element": "eau", "couleur": Color(0.35, 0.85, 1.0),
		"effet": "ralentit les ennemis"},
	"Fruit de la Braise": {"element": "feu", "couleur": Color(1.0, 0.45, 0.15),
		"effet": "brûle les ennemis quelques secondes"},
	"Fruit de l'Orage": {"element": "foudre", "couleur": Color(1.0, 0.95, 0.35),
		"effet": "la foudre saute sur un ennemi proche"},
	"Fruit de la Ronce": {"element": "ronce", "couleur": Color(0.45, 0.9, 0.35),
		"effet": "immobilise les ennemis un instant"},
}
## Bonus de dégâts d'une technique enregistrée (on la maîtrise mieux).
const BONUS_TECHNIQUE := 1.25
## Nombre de cibles qu'un pouvoir qui rebondit peut frapper.
const COUPS_REBOND := 3

const NOMS_FORMES := ["Boule", "Lance", "Vague"]

@export var nom := "Fruit de l'Écume"
@export var couleur := Color(0.35, 0.85, 1.0)
@export var forme: Forme = Forme.BOULE
@export_range(0.5, 2.0, 0.5) var taille := 1.0
@export_range(10.0, 40.0, 10.0) var vitesse := 20.0
@export var rebondit := false
## Explose à l'impact et blesse tout ce qui est autour.
@export var explose := false
@export var element := "eau"
## Trois tirs en éventail, chacun un peu moins fort (débloqué au niveau 4).
@export var eventail := false


static func fruit_au_hasard() -> String:
	return FRUITS.keys().pick_random()


## Règle le nom, la couleur et l'élément selon le fruit mangé.
func appliquer_fruit(nom_fruit: String) -> void:
	var infos: Dictionary = FRUITS.get(nom_fruit, FRUITS["Fruit de l'Écume"])
	nom = nom_fruit
	couleur = infos["couleur"]
	element = infos["element"]


## Lance fine et très rapide : elle perce les armures.
func est_perforant() -> bool:
	return forme == Forme.LANCE and taille <= 0.5 and vitesse >= 30.0


## Dégâts d'un coup : plus gros et plus rapide = plus fort ; une lance perforante frappe fort.
func degats_de_base() -> int:
	var d := 10.0 + 12.0 * taille + vitesse * 0.3
	if est_perforant():
		d *= 1.4
	return int(d)


func regles() -> Dictionary:
	return {"forme": forme, "taille": taille, "vitesse": vitesse, "rebondit": rebondit, "explose": explose,
		"eventail": eventail}


func appliquer_regles(d: Dictionary) -> void:
	forme = int(d.get("forme", 0)) as Forme
	taille = float(d.get("taille", 1.0))
	vitesse = float(d.get("vitesse", 20.0))
	rebondit = bool(d.get("rebondit", false))
	explose = bool(d.get("explose", false))
	eventail = bool(d.get("eventail", false))


## Un nom pour la technique formée par les règles actuelles (ex. « Lance perçante ricochet de l'Écume »).
func nom_technique() -> String:
	var mots := [NOMS_FORMES[forme]]
	if est_perforant():
		mots.append("perçante")
	elif taille >= 2.0:
		mots.append("géante")
	elif taille <= 0.5:
		mots.append("fine")
	if vitesse >= 40.0 and not est_perforant():
		mots.append("éclair")
	if rebondit:
		mots.append("ricochet")
	if explose:
		mots.append("explosive")
	if eventail:
		mots.append("en éventail")
	return " ".join(mots) + " " + nom.replace("Fruit ", "")


func forme_suivante() -> void:
	forme = (forme + 1) % NOMS_FORMES.size() as Forme


func taille_suivante() -> void:
	taille = 0.5 if taille >= 2.0 else taille + 0.5


func vitesse_suivante() -> void:
	vitesse = 10.0 if vitesse >= 40.0 else vitesse + 10.0


func decrire() -> String:
	var texte := "%s · forme : %s · taille : %.1f · vitesse : %d · rebond : %s · explosion : %s" % [
		nom, NOMS_FORMES[forme], taille, int(vitesse), "oui" if rebondit else "non",
		"oui" if explose else "non"]
	if eventail:
		texte += " · éventail"
	if est_perforant():
		texte += " · PERFORANT (perce les armures)"
	return texte
