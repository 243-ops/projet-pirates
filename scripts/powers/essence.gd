extends Node
## L'essence du fruit : l'énergie que coûtent les tirs et le vol, l'expérience du fruit (12 niveaux), ses quatre stades
## (Éclosion, Floraison, Maturité, Éveil) et les points placés par le joueur. Nœud « Essence » du joueur.
## Tout est gardé par fruit dans GameState.drapeaux["essences"][nom du fruit] : reprendre un ancien fruit rend ses progrès.

const Evolutions = preload("res://scripts/powers/evolutions.gd")
const Iles = preload("res://scripts/iles.gd")

const BASE := 100.0
## Énergie d'un tir ordinaire (multipliée par le coût des règles).
const COUT_TIR := 7.0
const RECHARGE := 15.0
const NIVEAU_MAX := 12
const PAR_POINT := 5

## Ce qu'un point améliore : nom, effet par point (texte), valeur.
const VOIES := {
	"puissance": {"nom": "Puissance", "effet": "+6 % de dégâts", "valeur": 0.06},
	"taille": {"nom": "Taille", "effet": "tirs 8 % plus gros", "valeur": 0.08},
	"vitesse": {"nom": "Vitesse", "effet": "tirs 10 % plus rapides", "valeur": 0.10},
	"portee": {"nom": "Portée", "effet": "tirs qui durent 20 % plus longtemps", "valeur": 0.20},
	"reserve": {"nom": "Réserve", "effet": "+12 d'énergie", "valeur": 12.0},
	"aisance": {"nom": "Aisance", "effet": "tirs et vol 6 % moins coûteux", "valeur": 0.06},
}

var energie := BASE
## Attente avant que l'énergie remonte.
var repos := 0.0
## Tremblement de la barre après un refus (1 → 0).
var refus := 0.0
var _coups_recents: Array = []
var _temps := 0.0
## Compteurs des caractères (caracteres.gd). `ivresse` : part de recharge en moins, tant que les coups s'enchaînent.
var tirs := 0
var coups := 0
var ivresse := 0.0
var reste_ivresse := 0.0


func fiche() -> Dictionary:
	var toutes: Dictionary = GameState.drapeaux.get_or_add("essences", {})
	if not toutes.has(GameState.nom_fruit):
		toutes[GameState.nom_fruit] = {"xp": 0, "stade": 1, "points": {}, "branche": -1, "prouesse": 0}
	return toutes[GameState.nom_fruit]


func famille() -> String:
	return Evolutions.Fruits.infos(GameState.nom_fruit)["famille"]


# --- Énergie ---------------------------------------------------------------------

func maximum() -> float:
	return BASE + bonus("reserve") + 10.0 * (stade() - 1)


## Paie un coût. Sans assez d'énergie : rien n'est pris et la barre tremble.
func depenser(cout: float) -> bool:
	cout *= 1.0 - bonus("aisance")
	if energie < cout:
		if refus < 0.3:
			Sons.jouer("pas_bois", null, -8.0)
		refus = 1.0
		return false
	energie -= cout
	repos = 0.55
	return true


func rendre(montant: float) -> void:
	energie = minf(energie + montant, maximum())


## Appelé à chaque pas de physique par player.gd ; `au_sol` : en l'air, l'énergie ne remonte presque pas.
func couler(delta: float, au_sol: bool) -> void:
	repos = maxf(repos - delta, 0.0)
	refus = maxf(refus - 3.0 * delta, 0.0)
	_temps += delta
	reste_ivresse = maxf(reste_ivresse - delta, 0.0)
	if reste_ivresse <= 0.0:
		ivresse = 0.0
	if repos <= 0.0:
		rendre(RECHARGE * delta * (1.0 if au_sol else 0.12))
	energie = minf(energie, maximum())


# --- Niveaux et points --------------------------------------------------------------

## Expérience totale pour atteindre un niveau : 12, 36, 72, 120…
static func seuil(niveau_voulu: int) -> int:
	return 6 * niveau_voulu * (niveau_voulu - 1)


func niveau() -> int:
	var xp := int(fiche()["xp"])
	var n := 1
	while n < NIVEAU_MAX and xp >= seuil(n + 1):
		n += 1
	return n


func gagner(xp: int) -> void:
	if not GameState.has_fruit:
		return
	var avant := niveau()
	fiche()["xp"] = int(fiche()["xp"]) + xp
	if niveau() > avant:
		GameState.afficher_message("Ton fruit grandit : niveau %d ! Un point à placer (C, onglet Pouvoir)." % niveau())
		Sons.jouer("coffre")
	_verifier()


func points_libres() -> int:
	var places := 0
	for id in fiche()["points"]:
		places += int(fiche()["points"][id])
	return niveau() - 1 - places


func points(id: String) -> int:
	return int(fiche()["points"].get(id, 0)) if GameState.has_fruit else 0


func placer(id: String) -> bool:
	if points_libres() <= 0 or points(id) >= PAR_POINT:
		return false
	fiche()["points"][id] = points(id) + 1
	return true


## Reprendre tous ses points : on doit pouvoir essayer sans se tromper.
func reprendre_points() -> void:
	fiche()["points"] = {}


func bonus(id: String) -> float:
	return points(id) * float(VOIES[id]["valeur"])


# --- Stades ------------------------------------------------------------------------

func stade() -> int:
	return int(fiche()["stade"]) if GameState.has_fruit else 1


## Le caractère choisi à la Maturité (« couve », « saute »…), "" avant.
func caractere() -> String:
	if stade() < 3 or int(fiche()["branche"]) < 0:
		return ""
	return Evolutions.branches(GameState.nom_fruit)[int(fiche()["branche"])]


## La prouesse à accomplir pour le stade suivant ({} au dernier).
func prouesse() -> Dictionary:
	return Evolutions.prouesse(famille(), stade() + 1)


func avancement() -> int:
	return int(fiche()["prouesse"])


## Quelque chose s'est passé : « toucher », « voler », « garder », « deferlante »… La prouesse en cours avance si c'est ce qu'elle demande.
func noter(quoi: String, quantite := 1.0, infos := {}) -> void:
	if not GameState.has_fruit or stade() >= 4:
		return
	var p := prouesse()
	if niveau() < int(p["niveau"]) or not Evolutions.compte(p, quoi, infos):
		return
	var avant := avancement()
	if avant >= int(p["nombre"]):
		return
	fiche()["prouesse"] = float(fiche()["prouesse"]) + quantite
	_verifier()


## Un tir vient de toucher un ennemi : le fruit apprend, et la prouesse avance si c'était la bonne façon.
func toucher(regles: Dictionary) -> void:
	var joueur: Node3D = get_parent()
	var cycle := get_tree().get_first_node_in_group("cycle_jour")
	_coups_recents = _coups_recents.filter(func(t): return _temps - t < 2.0)
	_coups_recents.append(_temps)
	if _coups_recents.size() >= 3:
		_coups_recents.clear()
		noter("serie")
	noter("toucher", 1.0, {"regles": regles, "ile": _ile(joueur.global_position), "nuit": cycle != null and cycle.est_nuit(),
		"haut": not joueur.is_on_floor(), "deferlante": joueur.deferlante_active > 0.0})
	gagner(1)


static func _ile(p: Vector3) -> String:
	for id in Iles.ILES:
		var c: Vector2 = Iles.ILES[id]["position"]
		if c.distance_to(Vector2(p.x, p.z)) < float(Iles.ILES[id]["rayon"]) + 12.0:
			return id
	return ""


func _verifier() -> void:
	if stade() >= 4 or not prete():
		return
	if stade() == 2:
		# La Maturité se choisit : deux branches, dans l'onglet Pouvoir.
		if not fiche().get("annoncee", false):
			fiche()["annoncee"] = true
			GameState.afficher_message("Ton fruit est mûr : deux chemins s'ouvrent. Choisis le tien (C, onglet Pouvoir).")
		return
	_monter()


func prete() -> bool:
	var p := prouesse()
	return not p.is_empty() and niveau() >= int(p["niveau"]) and avancement() >= int(p["nombre"])


## Choix de la branche (0 ou 1) à la Maturité ; ensuite, on peut en changer librement.
func choisir_branche(i: int) -> void:
	if stade() >= 3:
		fiche()["branche"] = i
	elif stade() == 2 and prete():
		fiche()["branche"] = i
		_monter()


func _monter() -> void:
	fiche()["stade"] = stade() + 1
	fiche()["prouesse"] = 0
	energie = maximum()
	var joueur := get_parent()
	if joueur.has_method("fruit_evolue"):
		joueur.fruit_evolue(stade())
	GameState.sauvegarder(true)
