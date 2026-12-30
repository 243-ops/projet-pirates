extends Resource
## Le pouvoir donné par un fruit.
## Au lieu d'un arbre de compétences, le pouvoir est fait de « règles » que le joueur
## découvre (stèles des îles, niveaux) et combine lui-même.
## Pour ajouter une valeur à une règle : une ligne dans REGLES, sa stèle dans DECOUVERTES,
## et son effet dans lanceur.gd (départ du tir) ou projectile.gd (vol, impact).

enum Forme { BOULE, LANCE, VAGUE, COURONNE, PLUIE }
enum Trajectoire { DROITE, CHERCHEUSE, RETOUR, ORBITE }
enum Trace { AUCUNE, NAPPE, ECLATS }
enum Declencheur { IMMEDIAT, CHARGE, PIEGE }

## Les fruits possibles (100) sont dans scripts/fruits.gd : le premier fruit trouvé est tiré au hasard.
## Leurs effets sont appliqués à chaque coup (voir scenes/ennemis/bandit.gd, subir_attaque).
const Fruits = preload("res://scripts/fruits.gd")
## Bonus de dégâts d'une technique enregistrée (on la maîtrise mieux).
const BONUS_TECHNIQUE := 1.25
## Bonus quand les règles vont bien avec la famille du fruit (voir AFFINITES).
const BONUS_AFFINITE := 1.25
## Nombre de cibles qu'un pouvoir qui rebondit peut frapper.
const COUPS_REBOND := 3

const NOMS_FORMES := ["Boule", "Lance", "Vague", "Couronne", "Pluie"]

## Toutes les règles, dans l'ordre des touches 1 à 9. Une valeur = [valeur, nom, condition].
## condition : "" (connue dès le début), "niveau:3", ou l'identifiant d'une découverte.
const REGLES := {
	"forme": {"nom": "Forme", "valeurs": [[0, "Boule", ""], [1, "Lance", ""], [2, "Vague", ""],
		[3, "Couronne", "couronne"], [4, "Pluie", "pluie"]]},
	"taille": {"nom": "Taille", "valeurs": [[0.5, "Fine", ""], [1.0, "Normale", ""], [1.5, "Large", ""], [2.0, "Géante", ""]]},
	"vitesse": {"nom": "Vitesse", "valeurs": [[10.0, "Lente", ""], [20.0, "Normale", ""], [30.0, "Rapide", ""], [40.0, "Éclair", ""]]},
	"rebondit": {"nom": "Rebond", "valeurs": [[false, "Non", ""], [true, "Rebond", "niveau:2"]]},
	"explose": {"nom": "Explosion", "valeurs": [[false, "Non", ""], [true, "Explosion", "niveau:3"]]},
	"eventail": {"nom": "Éventail", "valeurs": [[false, "Non", ""], [true, "Éventail", "niveau:4"]]},
	"trajectoire": {"nom": "Trajectoire", "valeurs": [[0, "Droite", ""], [1, "Chercheuse", "chercheuse"],
		[2, "Retour", "retour"], [3, "Orbite", "orbite"]]},
	"trace": {"nom": "Trace", "valeurs": [[0, "Aucune", ""], [1, "Nappe", "nappe"], [2, "Éclats", "eclats"]]},
	"declencheur": {"nom": "Détente", "valeurs": [[0, "Immédiat", ""], [1, "Charge", "charge"], [2, "Piège", "piege"]]},
}

## Règles anciennes gravées sur les stèles des îles (scenes/world/epreuve.gd), une par île.
const DECOUVERTES := {
	"charge": {"nom": "Déclencheur : Charge", "ile": "Île du Départ",
		"effet": "Garde le clic enfoncé : plus tu attends, plus le coup est gros et fort."},
	"couronne": {"nom": "Forme : Couronne", "ile": "Îlot du Naufragé",
		"effet": "Ton pouvoir part tout autour de toi à la fois."},
	"chercheuse": {"nom": "Trajectoire : Chercheuse", "ile": "Récif des Mouettes",
		"effet": "Le tir tourne en vol pour suivre l'ennemi le plus proche."},
	"nappe": {"nom": "Trace : Nappe", "ile": "Mycélia",
		"effet": "L'impact laisse au sol une nappe qui blesse et applique les effets du fruit."},
	"retour": {"nom": "Trajectoire : Retour", "ile": "Escale des Mille Quais",
		"effet": "Le tir revient vers toi en traversant tout. Rattrape-le : tu peux retirer aussitôt."},
	"piege": {"nom": "Déclencheur : Piège", "ile": "Marais des Lanternes",
		"effet": "Le pouvoir se cache au sol et se déclenche quand un ennemi approche (3 pièges au plus)."},
	"pluie": {"nom": "Forme : Pluie", "ile": "Braisebec",
		"effet": "Ton pouvoir tombe du ciel à l'endroit que tu vises."},
	"eclats": {"nom": "Trace : Éclats", "ile": "Dent-de-Givre",
		"effet": "À l'impact, le tir se brise en quatre petits tirs."},
	"orbite": {"nom": "Trajectoire : Orbite", "ile": "Cimetière des Coques",
		"effet": "Le tir tourne autour de toi et frappe tout ce qui approche."},
}

## Chaque famille de fruit résonne avec une règle : à découvrir en essayant (+25 % de dégâts).
const AFFINITES := {
	"eau": ["forme", 2], "feu": ["explose", true], "foudre": ["trace", 2], "ronce": ["declencheur", 2],
	"glace": ["forme", 1], "venin": ["trace", 1], "vent": ["trajectoire", 2], "roche": ["taille", 2.0],
	"ombre": ["declencheur", 2], "lumiere": ["vitesse", 40.0], "corail": ["trajectoire", 3], "sable": ["forme", 2],
	"metal": ["forme", 1], "echo": ["forme", 3], "gravite": ["trajectoire", 1], "brume": ["trace", 1],
	"lave": ["forme", 4], "cristal": ["trace", 2], "spore": ["trace", 1], "astre": ["forme", 4],
}

@export var nom := "Fruit de l'Écume"
@export var couleur := Color(0.35, 0.85, 1.0)
@export var element := "eau"
## Effets de chaque coup (voir Fruits.EFFETS), défense du clic droit, puissance du fruit.
@export var effets: Array = ["lenteur"]
@export var defense := "soin"
@export var puissance := 1.0
@export_group("Règles")
@export var forme: Forme = Forme.BOULE
@export_range(0.5, 2.0, 0.5) var taille := 1.0
@export_range(10.0, 40.0, 10.0) var vitesse := 20.0
@export var rebondit := false
## Explose à l'impact et blesse tout ce qui est autour.
@export var explose := false
## Trois tirs en éventail, chacun un peu moins fort (débloqué au niveau 4).
@export var eventail := false
@export var trajectoire: Trajectoire = Trajectoire.DROITE
@export var trace: Trace = Trace.AUCUNE
@export var declencheur: Declencheur = Declencheur.IMMEDIAT


static func fruit_au_hasard() -> String:
	return Fruits.au_hasard()


## Règle le nom, la couleur et l'élément selon le fruit mangé.
func appliquer_fruit(nom_fruit: String) -> void:
	var infos: Dictionary = Fruits.infos(nom_fruit)
	nom = nom_fruit
	couleur = infos["couleur"]
	element = infos["element"]
	effets = infos["effets"].duplicate()
	defense = infos["defense"]
	puissance = infos["puissance"]


# --- Ce que valent les règles ---------------------------------------------------

## Lance fine et très rapide : elle perce les armures.
func est_perforant() -> bool:
	return forme == Forme.LANCE and taille <= 0.5 and vitesse >= 30.0


## Dégâts d'un coup : plus gros et plus rapide = plus fort ; une lance perforante frappe fort.
func degats_de_base() -> int:
	var d := 10.0 + 12.0 * taille + vitesse * 0.3
	if est_perforant():
		d *= 1.4
	if affinite_active():
		d *= BONUS_AFFINITE
	return int(d * puissance)


## Rien n'est gratuit : chaque règle allonge la recharge (1 = un tir toutes les 0,45 s).
func cout() -> float:
	var c := 1.0 + 0.3 * (taille - 1.0) + 0.012 * (vitesse - 20.0)
	c += 0.15 if rebondit else 0.0
	c += 0.35 if explose else 0.0
	c += 0.3 if eventail else 0.0
	c += [0.0, 0.0, 0.0, 0.7, 0.9][forme]
	c += [0.0, 0.3, 0.1, 0.7][trajectoire]
	c += [0.0, 0.5, 0.45][trace]
	c += [0.0, 0.1, 0.5][declencheur]
	return maxf(c, 0.6)


## Dégâts d'un seul tir : partagé en trois, en couronne ou en pluie, chacun est plus faible.
func force_par_coup() -> float:
	return degats_de_base() * ([1.0, 1.0, 1.0, 0.55, 0.7][forme] as float) * (0.6 if eventail and forme <= Forme.VAGUE else 1.0)


## Jusqu'où va le pouvoir, en mètres.
func portee() -> float:
	if trajectoire == Trajectoire.ORBITE:
		return 4.0
	if forme == Forme.PLUIE:
		return 28.0
	return vitesse * 4.0


func affinite_active() -> bool:
	var a: Array = AFFINITES.get(element, [])
	return not a.is_empty() and is_equal_approx(float(get(a[0])), float(a[1]))


# --- Les règles, une par une -----------------------------------------------------

func regles() -> Dictionary:
	var d := {}
	for id in REGLES:
		d[id] = get(id)
	return d


func appliquer_regles(d: Dictionary) -> void:
	forme = int(d.get("forme", 0)) as Forme
	taille = float(d.get("taille", 1.0))
	vitesse = float(d.get("vitesse", 20.0))
	rebondit = bool(d.get("rebondit", false))
	explose = bool(d.get("explose", false))
	eventail = bool(d.get("eventail", false))
	trajectoire = int(d.get("trajectoire", 0)) as Trajectoire
	trace = int(d.get("trace", 0)) as Trace
	declencheur = int(d.get("declencheur", 0)) as Declencheur


## Vrai si ces règles remplissent une condition, ex. {"forme": 1, "taille": 0.5}.
static func correspond(regles_du_tir: Dictionary, condition: Dictionary) -> bool:
	for id in condition:
		if not is_equal_approx(float(regles_du_tir.get(id, -1)), float(condition[id])):
			return false
	return true


static func nom_valeur(id: String, valeur: Variant) -> String:
	for v in REGLES[id]["valeurs"]:
		if is_equal_approx(float(v[0]), float(valeur)):
			return v[1]
	return "?"


## Une condition en toutes lettres : « Lance + Fine ».
static func texte_condition(condition: Dictionary) -> String:
	return " + ".join(condition.keys().map(func(id): return nom_valeur(id, condition[id])))


static func est_connue(condition: String) -> bool:
	if condition == "":
		return true
	var etat: Node = (Engine.get_main_loop() as SceneTree).root.get_node("GameState")
	if condition.begins_with("niveau:"):
		return etat.niveau >= int(condition.get_slice(":", 1))
	return etat.drapeaux.get("regle_" + condition, false)


## Comment obtenir une valeur encore inconnue.
static func ou_trouver(condition: String) -> String:
	if condition.begins_with("niveau:"):
		return "au niveau %s" % condition.get_slice(":", 1)
	return "stèle : %s" % DECOUVERTES[condition]["ile"]


## Passe à la valeur connue suivante (sens = -1 : précédente). Faux si aucune autre n'est connue.
func changer(id: String, sens := 1) -> bool:
	var valeurs: Array = REGLES[id]["valeurs"]
	var ici := 0
	for i in valeurs.size():
		if is_equal_approx(float(valeurs[i][0]), float(get(id))):
			ici = i
	for pas in range(1, valeurs.size()):
		var v: Array = valeurs[posmod(ici + pas * sens, valeurs.size())]
		if est_connue(v[2]):
			set(id, v[0])
			return true
	return false


func forme_suivante() -> void:
	changer("forme")


func taille_suivante() -> void:
	changer("taille")


func vitesse_suivante() -> void:
	changer("vitesse")


# --- Textes ----------------------------------------------------------------------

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
	if trajectoire != Trajectoire.DROITE:
		mots.append(["", "chercheuse", "fidèle", "satellite"][trajectoire])
	if rebondit:
		mots.append("ricochet")
	if explose:
		mots.append("explosive")
	if eventail:
		mots.append("en éventail")
	if trace != Trace.AUCUNE:
		mots.append(["", "stagnante", "brisée"][trace])
	if declencheur != Declencheur.IMMEDIAT:
		mots.append(["", "contenue", "embusquée"][declencheur])
	return " ".join(mots) + " " + nom.replace("Fruit ", "")


func decrire() -> String:
	var texte := "%s · %d dégâts · recharge ×%.1f" % [nom_technique(), degats_de_base(), cout()]
	if est_perforant():
		texte += " · perce les armures"
	if affinite_active():
		texte += " · AFFINITÉ !"
	return texte
