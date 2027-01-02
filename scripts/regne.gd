extends Node
## Gouverner un royaume (étape 4 de PLAN.md). Un nœud « Regne_<id> » par royaume à couronne, créé par main.gd, groupe « regne ».
## Un tour = une journée du jeu. Chaque matin : récolte, chantiers finis, parfois quelqu'un qui demande audience, et un ordre à donner
## (on en garde trois au plus : rien n'est perdu quand on part en mer). Toutes les données sont dans scripts/regnes/<id>.gd.

signal change

const REGNES := {"orvelane": preload("res://scripts/regnes/orvelane.gd"), "valcendre": preload("res://scripts/regnes/valcendre.gd")}
const Couronne := preload("res://scripts/couronne.gd")
const Fouilles := preload("res://scripts/fouilles.gd")
const RESSOURCES := ["nourriture", "or", "savoir", "moral"]
const ORDRES_MAX := 3

var id := "orvelane"
var R: GDScript
var _heure := -1.0


func _ready() -> void:
	add_to_group("regne")
	R = REGNES[id]
	GameState.partie_chargee.connect(func() -> void: _heure = -1.0)


## Le matin se lève : minuit passé, ou une bonne nuit de sommeil.
func _process(_delta: float) -> void:
	var cycle := get_parent().get_node_or_null("CycleJour")
	if cycle == null:
		return
	var h: float = cycle.heure
	if _heure >= 0.0 and h < _heure - 5.0 and actif():
		nouveau_jour()
	_heure = h


func decision() -> String:
	return Couronne.decision_de(id)


func actif() -> bool:
	return decision() != ""


func etat() -> Dictionary:
	if not GameState.drapeaux.has("regnes"):
		GameState.drapeaux["regnes"] = {}
	var tous: Dictionary = GameState.drapeaux["regnes"]
	if not tous.has(id):
		var d: Dictionary = R.DEPART[decision() if actif() else "prise"]
		var amities := {}
		for v: String in R.VOISINS:
			amities[v] = R.VOISINS[v]["amitie"]
		tous[id] = {"jour": 1, "ordres": 1, "nourriture": d["nourriture"], "or": d["or"], "savoir": d["savoir"], "moral": d["moral"], "bati": {},
			"amities": amities, "traites": [], "decouvertes": [], "audience": "", "entendues": [], "prochaine": 2, "raid": 6, "victoires": 0, "treve": 0,
			"bataille": 0, "seul": decision() == "rendue", "buts": [], "journal": []}
	return tous[id]


func jour() -> int:
	return int(etat()["jour"])


func ordres() -> int:
	return int(etat()["ordres"])


func avoir(quoi: String) -> int:
	return int(etat()[quoi])


## Change une ressource sans jamais passer sous zéro (le moral reste entre 0 et 100).
func donner(quoi: String, combien: int) -> void:
	etat()[quoi] = clampi(avoir(quoi) + combien, 0, 100 if quoi == "moral" else 9999)


# --- Ce que le pays rapporte --------------------------------------------------------------

func bati(ouvrage: String) -> bool:
	return etat()["bati"].has(ouvrage) and int(etat()["bati"][ouvrage]) < jour()


func en_chantier(ouvrage: String) -> bool:
	return etat()["bati"].has(ouvrage) and not bati(ouvrage)


func fiche_ouvrage(ouvrage: String) -> Dictionary:
	for l: String in R.LIEUX:
		for o: Dictionary in R.LIEUX[l]["ouvrages"]:
			if o["id"] == ouvrage:
				return o
	return {}


## Toutes les fiches qui comptent : ouvrages finis, découvertes, traités.
func acquis() -> Array:
	var tout := []
	for o: String in etat()["bati"]:
		if bati(o):
			tout.append(fiche_ouvrage(o))
	for c: Dictionary in R.DECOUVERTES:
		for p: Dictionary in c["pas"]:
			if p["id"] in etat()["decouvertes"]:
				tout.append(p)
	for t: String in etat()["traites"]:
		var a: String = t.get_slice(":", 1)
		tout.append(R.ACTIONS[a] if R.ACTIONS.has(a) else R.ACTIONS_ENNEMI[a])
	return tout


## Gain d'une journée : la terre, les ouvrages, puis ce que le peuple mange et ce que son humeur change.
func par_jour(quoi: String) -> int:
	if quoi == "moral":
		return (1 if avoir("moral") < 50 else 0) - (6 if avoir("nourriture") + par_jour("nourriture") < 0 else 0)
	var n: int = R.BASE[quoi]
	for f: Dictionary in acquis():
		n += int(f.get("jour", {}).get(quoi, 0))
	if quoi == "nourriture":
		return n - bouches()
	if quoi == "or":
		if avoir("moral") >= 70:
			n = roundi(n * 1.25)
		elif avoir("moral") < 30:
			n = roundi(n * 0.75)
		if decision() == "prise":
			n = roundi(n * 1.2)
	return n


## Ce que le royaume mange chaque jour : plus on bâtit, plus on est nombreux.
func bouches() -> int:
	return 5 + int(etat()["bati"].size() / 2.0)


func defense() -> int:
	var n := 4
	for f: Dictionary in acquis():
		n += int(f.get("defense", 0))
	return n


func _rabais() -> float:
	for c: Dictionary in R.DECOUVERTES:
		for p: Dictionary in c["pas"]:
			if p.has("rabais") and p["id"] in etat()["decouvertes"]:
				return 1.0 - float(p["rabais"])
	return 1.0


func prix(carte: Dictionary) -> int:
	return roundi(int(carte.get("cout", 0)) * (_rabais() if carte.get("genre", "") == "ouvrage" else 1.0))


# --- Les cartes ---------------------------------------------------------------------------

## Les trois cartes d'un lieu ou d'un voisin (moins s'il n'y a plus rien à y faire).
func cartes(lieu: String) -> Array:
	var c := []
	if R.LIEUX.has(lieu):
		for o: Dictionary in R.LIEUX[lieu]["ouvrages"]:
			if not etat()["bati"].has(o["id"]):
				c.append(o.merged({"genre": "ouvrage", "lieu": lieu, "image": o["id"]}))
	else:
		var v: Dictionary = R.VOISINS[lieu]
		var actions: Dictionary = R.ACTIONS_ENNEMI if v.get("ennemi", false) else R.ACTIONS
		for a: String in actions:
			var f: Dictionary = actions[a]
			if f.get("une_fois", false) and (lieu + ":" + a) in etat()["traites"]:
				continue
			if not v.get("ennemi", false) and int(etat()["amities"][lieu]) > int(f.get("a", 100)):
				continue
			if a == "treve" and int(etat()["treve"]) >= jour() or a == "defi" and int(etat()["bataille"]) > 0:
				continue
			c.append(f.merged({"id": a, "genre": "voisin", "lieu": lieu, "image": "action_" + a}))
	return c.slice(0, 3)


## Pourquoi une carte ne peut pas être jouée maintenant ("" = elle peut).
func empeche(carte: Dictionary) -> String:
	if ordres() <= 0:
		return "Plus d'ordre aujourd'hui"
	if carte["genre"] == "voisin" and carte.has("de") and int(etat()["amities"][carte["lieu"]]) < int(carte["de"]):
		return "Amitié %d nécessaire" % carte["de"]
	if avoir("or") < prix(carte):
		return "Il manque %d or" % (prix(carte) - avoir("or"))
	return ""


## Joue une carte. Rend ce qu'il s'est passé, "" si c'était impossible.
func jouer(carte: Dictionary) -> String:
	if empeche(carte) != "":
		return ""
	donner("or", -prix(carte))
	etat()["ordres"] = ordres() - 1
	var dit := ""
	if carte["genre"] == "ouvrage":
		etat()["bati"][carte["id"]] = jour()
		dit = "Les charpentiers se mettent au travail. Ce sera prêt demain."
		_montrer_dans_le_pays()
	else:
		var cle: String = carte["lieu"]
		etat()["amities"][cle] = clampi(int(etat()["amities"][cle]) + int(carte.get("amitie", 0)), 0, 100)
		if carte.get("une_fois", false):
			etat()["traites"].append(cle + ":" + carte["id"])
		donner("moral", int(carte.get("moral", 0)))
		etat()["victoires"] = int(etat()["victoires"]) + int(carte.get("conquete", 0))
		if carte.has("treve"):
			etat()["treve"] = jour() + int(carte["treve"])
		if carte.has("bataille"):
			etat()["bataille"] = int(carte["bataille"])
			dit = "Ils ont accepté. Descends dans la cour du château : ils arrivent."
		else:
			dit = "C'est fait. " + String(R.VOISINS[cle]["court"]) + (" vous salue." if not R.VOISINS[cle].get("ennemi", false) else " ne se doute de rien.")
	_noter(carte["nom"])
	_verifier_buts()
	GameState.sauvegarder(true)
	change.emit()
	return dit


func _noter(ligne: String) -> void:
	etat()["journal"].append("Jour %d : %s" % [jour(), ligne])
	if etat()["journal"].size() > 12:
		etat()["journal"].pop_front()


# --- Découvertes --------------------------------------------------------------------------

## "" = on peut l'apprendre ; sinon la raison ; « su » si c'est déjà fait.
func empeche_decouverte(chemin: int, pas: int) -> String:
	var liste: Array = R.DECOUVERTES[chemin]["pas"]
	var d: Dictionary = liste[pas]
	if d["id"] in etat()["decouvertes"]:
		return "su"
	if pas > 0 and not liste[pas - 1]["id"] in etat()["decouvertes"]:
		return "D'abord : « %s »" % liste[pas - 1]["nom"]
	if Fouilles.nombre_de_pages() < int(d.get("pages", 0)):
		return "%d pages de pierre à lire (%d lues)" % [d["pages"], Fouilles.nombre_de_pages()]
	if avoir("savoir") < int(d["savoir"]):
		return "Il manque %d de savoir" % (int(d["savoir"]) - avoir("savoir"))
	return ""


func decouvrir(chemin: int, pas: int) -> bool:
	if empeche_decouverte(chemin, pas) != "":
		return false
	var d: Dictionary = R.DECOUVERTES[chemin]["pas"][pas]
	donner("savoir", -int(d["savoir"]))
	etat()["decouvertes"].append(d["id"])
	donner("moral", int(d.get("moral", 0)))
	for v: String in etat()["amities"]:
		if not R.VOISINS[v].get("ennemi", false):
			etat()["amities"][v] = mini(int(etat()["amities"][v]) + int(d.get("amitie", 0)), 100)
	_noter(d["nom"])
	_verifier_buts()
	GameState.sauvegarder(true)
	change.emit()
	return true


# --- Audiences et attaques ----------------------------------------------------------------

## Celle ou celui qui attend, prêt à afficher : { qui, tenue, texte, reponses: [[texte, aide]] }. Vide = personne.
func audience() -> Dictionary:
	var a := str(etat()["audience"])
	if a == "raid":
		var n := menace()
		return {"id": "raid", "qui": R.RAID["qui"], "tenue": R.RAID["tenue"], "texte": R.RAID["texte"] % n, "reponses": [
			[R.RAID["reponses"][0], R.RAID["aide"][0]], [R.RAID["reponses"][1], R.RAID["aide"][1] % [defense(), n]],
			[R.RAID["reponses"][2], R.RAID["aide"][2] % (n * 9)]]}
	for f: Dictionary in R.AUDIENCES:
		if f["id"] == a:
			return {"id": a, "qui": f["qui"], "tenue": f["tenue"], "texte": f["texte"],
				"reponses": f["reponses"].map(func(r: Array) -> Array: return [r[0], en_mots(r[1])])}
	return {}


## La force de la prochaine attaque : elle grandit avec les jours et la renommée du royaume.
func menace() -> int:
	return 5 + int(jour() / 3.0)


func repondre(n: int) -> String:
	var a := str(etat()["audience"])
	if a == "":
		return ""
	etat()["audience"] = ""
	var dit := ""
	if a == "raid":
		var force := menace()
		etat()["raid"] = jour() + 7
		if n == 0:
			etat()["bataille"] = clampi(force, 5, 10)
			dit = "Descends dans la cour du château : ils arrivent par la grille."
		elif n == 1:
			dit = _la_garde_se_bat(force)
		else:
			donner("or", -force * 9)
			donner("moral", -4)
			dit = "Ils sont repartis avec les coffres. Et avec le sourire."
	else:
		for f: Dictionary in R.AUDIENCES:
			if f["id"] == a:
				var r: Array = f["reponses"][n]
				for quoi: String in r[1]:
					donner(quoi, int(r[1][quoi]))
				dit = r[2]
		etat()["entendues"].append(a)
		etat()["prochaine"] = jour() + 3
	_verifier_buts()
	GameState.sauvegarder(true)
	change.emit()
	return dit


func _la_garde_se_bat(force: int) -> String:
	if defense() >= force:
		_victoire()
		donner("moral", 4)
		return "La garde a tenu. Ils sont repartis plus vite que leurs formulaires."
	donner("or", -force * 5)
	donner("moral", -8)
	return "La garde a reculé. Ils ont pris ce qu'ils ont trouvé. Il faut plus de défense."


func _victoire() -> void:
	etat()["victoires"] = int(etat()["victoires"]) + 1
	etat()["raid"] = maxi(int(etat()["raid"]), jour() + 6)


## La bataille menée en personne dans la cour est terminée (scripts/bataille_regne.gd).
func fin_de_bataille(gagnee: bool) -> void:
	etat()["bataille"] = 0
	if gagnee:
		_victoire()
		donner("moral", 8)
		donner("or", 60)
		GameState.gagner_xp(120)
		GameState.afficher_message("La cour est libre ! Le royaume a vu qui se battait pour lui. (Trésor +60, moral +8)")
	else:
		donner("moral", -6)
		donner("or", -30)
		GameState.afficher_message("Les hommes gris ont pillé la cour. Le royaume soigne ses bosses. (Trésor −30, moral −6)")
	_verifier_buts()
	GameState.sauvegarder(true)
	change.emit()


# --- Le temps qui passe -------------------------------------------------------------------

## Depuis la table : « Finir la journée ». Le royaume dort, et l'on se retrouve au matin.
func finir_la_journee() -> String:
	var cycle := get_parent().get_node_or_null("CycleJour")
	if cycle:
		cycle.heure = 7.0
	_heure = 7.0
	return nouveau_jour()


func nouveau_jour() -> String:
	var e := etat()
	var finis := []
	for o: String in e["bati"]:
		if int(e["bati"][o]) == jour():
			finis.append(fiche_ouvrage(o))
	e["jour"] = jour() + 1
	for quoi: String in RESSOURCES:
		donner(quoi, par_jour(quoi))
	for o: Dictionary in finis:
		donner("moral", int(o.get("moral", 0)))
	e["ordres"] = mini(ordres() + 1, ORDRES_MAX)
	# Une bataille acceptée puis oubliée : la garde se débrouille.
	if int(e["bataille"]) > 0 and get_tree().get_first_node_in_group("bataille_regne") == null:
		_la_garde_se_bat(int(e["bataille"]))
		e["bataille"] = 0
	_qui_vient()
	if e["seul"] and ordres() >= ORDRES_MAX:
		_laisser_faire()
	_montrer_dans_le_pays()
	_verifier_buts()
	var dit := _nouvelles(finis)
	GameState.afficher_message(dit)
	change.emit()
	return dit


func _nouvelles(finis: Array) -> String:
	var m: String = R.NOM + ", jour %d. " % jour()
	if not finis.is_empty():
		var nom: String = finis[0]["nom"]
		m += "Terminé : « %s ». " % nom
	if etat()["audience"] == "raid":
		return m + "Des voiles grises approchent !"
	if etat()["audience"] != "":
		return m + "Quelqu'un demande audience."
	if avoir("nourriture") == 0:
		return m + "Les greniers sont vides !"
	return m + ("Un ordre t'attend à la table du royaume." if ordres() == 1 else "%d ordres t'attendent à la table du royaume." % ordres())


func _qui_vient() -> void:
	var e := etat()
	if e["audience"] != "":
		return
	if jour() >= int(e["raid"]) and jour() > int(e["treve"]) and int(e["bataille"]) == 0:
		e["audience"] = "raid"
		return
	if jour() < int(e["prochaine"]):
		return
	var libres: Array = R.AUDIENCES.filter(func(f: Dictionary) -> bool: return not f["id"] in e["entendues"])
	if libres.is_empty():
		e["entendues"] = []
		libres = R.AUDIENCES
	e["audience"] = libres[randi() % libres.size()]["id"]


## La conseillère gouverne seule pendant les voyages : elle suit ses propres conseils, et jamais un combat.
func _laisser_faire() -> void:
	if etat()["audience"] == "raid":
		repondre(1)
	elif etat()["audience"] != "":
		repondre(0)
	var c := conseil()
	if c.has("carte"):
		jouer(c["carte"])


func laisser_gouverner(oui: bool) -> void:
	etat()["seul"] = oui
	change.emit()


# --- Le conseil ---------------------------------------------------------------------------

## Le meilleur prochain pas : { "lieu", "carte", "mot" }, ou seulement { "mot" } s'il vaut mieux attendre.
func conseil() -> Dictionary:
	var besoin := "or"
	var mot := "Le trésor d'abord. Le reste suivra."
	if par_jour("nourriture") < 1:
		besoin = "nourriture"
		mot = "On mange plus qu'on ne récolte. Occupons-nous des greniers."
	elif avoir("moral") < 42:
		besoin = "moral"
		mot = "Les gens font grise mine. Donnons-leur une raison de sourire."
	elif defense() < menace() and jour() + 3 >= int(etat()["raid"]):
		besoin = "defense"
		mot = "Les voiles grises reviendront. Soyons prêts."
	elif par_jour("or") > 45 and par_jour("savoir") < 8:
		besoin = "savoir"
		mot = "Les coffres vont bien. Remplissons les têtes."
	elif par_jour("or") > 60:
		besoin = "moral"
		mot = "On est riches. Soyons heureux, aussi."
	var mieux := {}
	var note := 0.0
	for lieu: String in R.LIEUX:
		for c: Dictionary in cartes(lieu):
			if prix(c) > avoir("or"):
				continue
			var n := _valeur(c, besoin) * 3.0 + _valeur(c, "or") * 0.5 + _valeur(c, "nourriture") + _valeur(c, "moral") * 0.6 + _valeur(c, "savoir") + _valeur(c, "defense") * 0.5
			n /= 60.0 + prix(c)
			if n > note:
				note = n
				mieux = {"lieu": lieu, "carte": c, "mot": mot}
	if mieux.is_empty():
		return {"mot": "Le trésor est trop maigre. Attendons demain, ou offre un peu de ton or."}
	if ordres() <= 0:
		mieux["mot"] = "Plus d'ordre pour aujourd'hui. Va prendre la mer, le pays travaille."
	return mieux


static func _valeur(c: Dictionary, quoi: String) -> float:
	if quoi == "moral" or quoi == "defense":
		return float(c.get(quoi, 0))
	return float(c.get("jour", {}).get(quoi, 0)) * (0.5 if quoi == "or" else 1.0)


# --- Le trésor et le pirate ---------------------------------------------------------------

func offrir(combien: int) -> bool:
	if GameState.pieces_or < combien:
		return false
	GameState.ajouter_or(-combien)
	donner("or", combien)
	change.emit()
	return true


## Puiser dans le trésor : permis, mais le peuple le voit.
func puiser(combien: int) -> bool:
	if avoir("or") < combien:
		return false
	donner("or", -combien)
	donner("moral", -5)
	GameState.ajouter_or(combien)
	change.emit()
	return true


# --- Les quatre grands règnes -------------------------------------------------------------

## Avancée de 0 à 1 vers chacun des buts.
func avancee(but: String) -> float:
	var n := 0.0
	match but:
		"alliance": n = etat()["traites"].filter(func(t: String) -> bool: return t.ends_with(":alliance")).size() / 3.0
		"conquete": n = int(etat()["victoires"]) / 5.0
		"savoir": n = etat()["decouvertes"].size() / 9.0
		"prosperite": n = etat()["bati"].size() / 25.0
	return clampf(n, 0.0, 1.0)


func _verifier_buts() -> void:
	for b: String in R.BUTS:
		if avancee(b) >= 1.0 and not b in etat()["buts"]:
			etat()["buts"].append(b)
			GameState.gagner_xp(400)
			GameState.ajouter_or(500)
			GameState.drapeaux["grand_regne_" + b] = true
			GameState.afficher_message("Un grand règne : %s ! %s (+500 or)" % [R.BUTS[b]["nom"], R.BUTS[b]["fin"]])
			Sons.jouer("cloche_mere")


# --- Dans le pays -------------------------------------------------------------------------

## Le royaume se met à jour : échafaudages le jour même, bâtiment le lendemain (scripts/royaume.gd `suivre_le_regne`).
func _montrer_dans_le_pays() -> void:
	var ile := get_parent().get_node_or_null("Ile_" + id)
	if ile and ile.has_method("suivre_le_regne"):
		ile.suivre_le_regne()


## « +4 nourriture, −10 or… » : des effets écrits pour tout le monde.
static func en_mots(effets: Dictionary) -> String:
	var m := PackedStringArray()
	for quoi: String in effets:
		var n := int(effets[quoi])
		m.append("%s%d %s" % ["+" if n > 0 else "−", absi(n), quoi])
	return "  ".join(m) if m.size() > 0 else "Rien ne change"


## Ce qu'une carte rapporte, en morceaux : [[ressource, texte]…].
static func gains(c: Dictionary) -> Array:
	var g := []
	for quoi: String in c.get("jour", {}):
		g.append([quoi, "+%d par jour" % c["jour"][quoi]])
	for quoi: String in ["moral", "defense"]:
		if c.has(quoi):
			g.append([quoi, "+%d" % c[quoi]])
	if c.has("amitie"):
		g.append(["amitie", "+%d" % c["amitie"]])
	return g
