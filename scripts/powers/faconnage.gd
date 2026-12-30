extends Node3D
## Façonner son pouvoir dans la main. On garde A enfoncée (R1 à la manette) : le temps ralentit, le pouvoir
## flotte au-dessus de la paume, et chaque geste le change : l'étirer, l'écraser, le presser, le gonfler,
## le diviser, le courber. Un pantin d'ombre reçoit l'essai. On relâche pour garder, on secoue pour annuler.

const Pouvoir = preload("res://scripts/powers/pouvoir.gd")
const FormeMain = preload("res://scripts/powers/forme_main.gd")
const Pantin = preload("res://scripts/powers/pantin.gd")
const Lanceur = preload("res://scripts/powers/lanceur.gd")
const Conseil = preload("res://scripts/powers/conseil.gd")
const Manette = preload("res://scripts/manette.gd")

const RALENTI := 0.25
## De la forme la plus écrasée à la plus étirée (valeurs de la règle « forme »).
const FORMES := [3, 2, 0, 1, 4]
## Du plus pressé au plus gonflé : [taille, vitesse]. Plus c'est gros, plus c'est lent.
const CORPS := [[0.5, 40.0], [1.0, 30.0], [1.0, 20.0], [1.5, 20.0], [2.0, 10.0]]
## Chemin de souris (en pixels) qui compte pour un geste.
const TRAIT := 85.0
const DISTANCE_PANTIN := 7.0
## Énergie bue chaque seconde quand un ennemi est tout près : on ne reste pas la main ouverte en plein combat.
const COUT_COMBAT := 9.0
## Ce que fait la main : [animation, écrasement passager du pouvoir].
const GESTES := {
	"etirer": ["Faconne_Etire", Vector3(0.6, 0.6, 1.9)],
	"ecraser": ["Faconne_Ecrase", Vector3(1.7, 0.35, 1.3)],
	"presser": ["Faconne_Serre", Vector3(0.45, 0.45, 0.45)],
	"gonfler": ["Faconne_Ouvre", Vector3(1.7, 1.7, 1.7)],
	"diviser": ["Faconne_Ouvre", Vector3(1.9, 0.7, 0.8)],
	"courber": ["Faconne_Etire", Vector3(1.4, 0.8, 1.4)],
}
## Ce que le pirate se dit la première fois.
const REMARQUES := {
	"etirer": "Tiens… en l'étirant, il devient une lance !",
	"ecraser": "Je l'écrase, et il s'étale comme une vague.",
	"presser": "Plus je le serre, plus il est vif.",
	"gonfler": "Il est lourd, maintenant. Lent, mais lourd.",
	"diviser": "Il se partage en trois ! Chacun est un peu plus faible.",
	"courber": "Je peux courber son chemin…",
}

signal change(geste: String, reussi: bool)

var joueur: Node3D
var actif := false
var avant := {}            ## règles à l'ouverture de la main, pour annuler et comparer
var technique_avant := -1
var dernier_geste := ""
var refus := 0.0           ## tremblement quand la main ne sait pas faire
var conseil := ""
var pantins: Array = []

var _montre := {}
var _trait := Vector2.ZERO
var _pause_trait := 0.0
var _stick_pret := true
var _secousses := 0
var _temps_secousse := 0.0
var _dernier_sens := 0
var _essai := -1.0
var _pose := 0.0
var _temps := 0.0
var _boule: Node3D
var _versions := Node3D.new()
var _lampe := OmniLight3D.new()
var _voix := AudioStreamPlayer.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 20   # après le corps : la main est déjà à sa place
	top_level = true
	_boule = FormeMain.new()
	add_child(_boule)
	add_child(_versions)
	_lampe.omni_range = 3.5
	_lampe.light_energy = 1.4
	add_child(_lampe)
	_voix.bus = &"Master"
	add_child(_voix)
	hide()


func _exit_tree() -> void:
	if actif:
		actif = false
		Engine.time_scale = 1.0


func possible() -> bool:
	return GameState.has_fruit and joueur.pouvoir != null and not joueur.mort and not joueur.en_bateau and not joueur.nage \
		and not joueur.vol.actif and not GameState.en_dialogue and not get_tree().paused and joueur.charge < 0.0


func commencer() -> void:
	if actif or not possible():
		return
	actif = true
	avant = joueur.pouvoir.regles()
	technique_avant = joueur.technique_active
	_montre = {}
	_trait = Vector2.ZERO
	_secousses = 0
	_stick_pret = false
	_essai = -1.0
	_pose = 0.0
	conseil = ""
	dernier_geste = ""
	global_position = main()
	show()
	Sons.jouer("goutte", joueur.global_position, -8.0)
	if not _ennemi_proche(16.0):
		_appeler_pantins()


## On ouvre la main : ce qui a été façonné devient une version, rangée avec les autres.
func finir(garder := true) -> void:
	if not actif:
		return
	actif = false
	Engine.time_scale = 1.0
	hide()
	if joueur.modele.vivant:
		joueur.modele.vivant.lacher_haut()
	for p in pantins:
		if is_instance_valid(p):
			p.partir()
	pantins.clear()
	if garder and joueur.pouvoir and not Pouvoir.correspond(joueur.pouvoir.regles(), avant):
		joueur.enregistrer_technique(false)


## Tout revient comme avant.
func annuler() -> void:
	joueur.pouvoir.appliquer_regles(avant)
	joueur._choisir_technique(technique_avant)
	_secousses = 0
	conseil = ""
	dernier_geste = "annuler"
	_boule.bousculer(Vector3(1.5, 1.5, 1.5))
	_sonner(0.7)
	change.emit("annuler", true)


# --- Les gestes -----------------------------------------------------------------------

func geste(id: String) -> bool:
	if not actif:
		return false
	var p: Pouvoir = joueur.pouvoir
	var reussi := false
	match id:
		"etirer":
			reussi = _glisser_forme(1)
		"ecraser":
			reussi = _glisser_forme(-1)
		"presser":
			reussi = _glisser_corps(-1)
		"gonfler":
			reussi = _glisser_corps(1)
		"diviser":
			reussi = p.changer("eventail")
		"courber":
			reussi = p.changer("trajectoire")
	dernier_geste = id
	conseil = ""
	if reussi:
		joueur._choisir_technique(-1)
		_boule.bousculer(GESTES[id][1])
		if joueur.modele.vivant:
			joueur.modele.vivant.tenir_haut(GESTES[id][0], 1.0 / RALENTI)
			_pose = 0.4
		_remarquer(id)
	else:
		refus = 1.0
		_expliquer(id)
	_sonner(1.0 if reussi else 0.45)
	change.emit(id, reussi)
	return reussi


func _glisser_forme(sens: int) -> bool:
	var p: Pouvoir = joueur.pouvoir
	var i: int = FORMES.find(int(p.forme)) + sens
	if i < 0 or i >= FORMES.size() or not _connue("forme", FORMES[i]):
		return false
	p.forme = FORMES[i]
	return true


func _glisser_corps(sens: int) -> bool:
	var p: Pouvoir = joueur.pouvoir
	var ici := 0
	for i in CORPS.size():
		if _ecart(p, i) < _ecart(p, ici):
			ici = i
	var i := ici + sens
	if i < 0 or i >= CORPS.size():
		return false
	p.taille = CORPS[i][0]
	p.vitesse = CORPS[i][1]
	return true


static func _ecart(p: Pouvoir, i: int) -> float:
	return absf(p.taille - CORPS[i][0]) + absf(p.vitesse - CORPS[i][1]) / 20.0


static func _connue(id: String, valeur: Variant) -> bool:
	for v: Array in Pouvoir.REGLES[id]["valeurs"]:
		if is_equal_approx(float(v[0]), float(valeur)):
			return Pouvoir.est_connue(v[2])
	return false


func _remarquer(id: String) -> void:
	if not GameState.drapeaux.get("geste_" + id, false):
		GameState.drapeaux["geste_" + id] = true
		GameState.afficher_message("« %s »" % REMARQUES[id])


## Ce que la main ne sait pas encore faire, et où l'apprendre.
func _expliquer(id: String) -> void:
	var regle: String = {"etirer": "forme", "ecraser": "forme", "diviser": "eventail", "courber": "trajectoire"}.get(id, "")
	if regle == "":
		return
	for v: Array in Pouvoir.REGLES[regle]["valeurs"]:
		if not Pouvoir.est_connue(v[2]):
			if regle == "forme" and v[0] != (4 if id == "etirer" else 3):
				continue
			GameState.afficher_message("« Ma main ne sait pas encore faire ça. » (%s)" % Pouvoir.ou_trouver(v[2]))
			return


## Passe à une autre version rangée autour de la main.
func version(sens: int) -> void:
	if joueur.techniques.is_empty():
		refus = 1.0
		return
	var n: int = joueur.techniques.size()
	joueur._choisir_technique(posmod(joueur.technique_active + sens, n) if joueur.technique_active >= 0 else (0 if sens > 0 else n - 1))
	conseil = ""
	dernier_geste = "version"
	_boule.bousculer(Vector3(0.3, 0.3, 0.3))
	_sonner(1.2)
	change.emit("version", true)


func conseiller() -> void:
	var avis := Conseil.pour(joueur)
	conseil = avis["raison"]
	joueur.pouvoir.appliquer_regles(avis["regles"])
	joueur._choisir_technique(-1)
	dernier_geste = "conseil"
	_boule.bousculer(Vector3(1.5, 0.6, 1.5))
	_sonner(1.3)
	change.emit("conseil", true)


# --- Souris, touches, manette -----------------------------------------------------------

## Vrai si la main a pris cet événement (le reste du jeu ne doit pas le voir).
func recevoir(event: InputEvent) -> bool:
	if event is InputEventMouseMotion:
		tracer(event.relative)
		return true
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		version(1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
		return true
	if event.is_action_pressed(&"pouvoir"):
		geste("diviser")
	elif event.is_action_pressed(&"defendre"):
		geste("courber")
	elif event.is_action_pressed(&"sauter"):
		conseiller()
	elif event.is_action_pressed(&"technique_suivante"):
		version(1)
	elif event.is_action_pressed(&"roulade"):
		annuler()
	else:
		# Les règles fines (1 à 9) marchent aussi la main ouverte.
		return [&"attaque_arme", &"deferlante", &"interagir", &"enregistrer_technique"].any(func(a): return event.is_action_pressed(a))
	return true


## La souris dessine le geste : vers le haut, le bas, la gauche ou la droite.
func tracer(mouvement: Vector2) -> void:
	if _pause_trait > 0.0:
		return
	_trait += mouvement
	if _trait.length() < TRAIT:
		return
	var sens := _trait
	_trait = Vector2.ZERO
	_pause_trait = 0.13
	_vers(sens)


func _vers(sens: Vector2) -> void:
	if absf(sens.y) > absf(sens.x):
		_dernier_sens = 0
		_secousses = 0
		geste("etirer" if sens.y < 0.0 else "ecraser")
		return
	# Gauche, droite, gauche, droite très vite : on secoue la main.
	var cote := 1 if sens.x > 0.0 else -1
	_secousses = _secousses + 1 if cote == -_dernier_sens and _temps_secousse < 0.45 else 0
	_dernier_sens = cote
	_temps_secousse = 0.0
	if _secousses >= 3:
		annuler()
	else:
		geste("gonfler" if cote > 0 else "presser")


func _lire_stick() -> void:
	if not Manette.active:
		return
	var s := Vector2(Manette.axe(JOY_AXIS_RIGHT_X), Manette.axe(JOY_AXIS_RIGHT_Y))
	if s.length() < 0.35:
		_stick_pret = true
	elif s.length() > 0.7 and _stick_pret:
		_stick_pret = false
		_vers(s)


# --- Chaque image -----------------------------------------------------------------------

func _process(delta: float) -> void:
	if not actif:
		return
	if not Input.is_action_pressed(&"faconner") or not possible():
		finir()
		return
	# Le temps du joueur, pas celui du monde ralenti.
	delta = delta / maxf(Engine.time_scale, 0.01)
	Engine.time_scale = RALENTI
	_temps += delta
	_pause_trait = maxf(_pause_trait - delta, 0.0)
	_temps_secousse += delta
	_trait = _trait.move_toward(Vector2.ZERO, 90.0 * delta)
	refus = maxf(refus - 2.5 * delta, 0.0)
	_lire_stick()
	if _ennemi_proche(12.0):
		joueur.essence.energie -= COUT_COMBAT * delta
		if joueur.essence.energie <= 1.0:
			joueur.essence.energie = 1.0
			finir()
			return
	if joueur.modele.vivant:
		_pose -= delta
		if _pose <= 0.0:
			joueur.modele.vivant.tenir_haut("Faconne", 1.0 / RALENTI)
			_pose = 1.0e6
	var p: Pouvoir = joueur.pouvoir
	if not Pouvoir.correspond(p.regles(), _montre) or _montre.is_empty():
		var premier := _montre.is_empty()
		_montre = p.regles()
		_boule.montrer(p)
		_lampe.light_color = p.couleur
		_ranger_versions()
		_essai = 0.75 if premier else 0.35
	_placer(delta)
	if _essai >= 0.0:
		_essai -= delta
		if _essai < 0.0:
			essayer()


func _placer(delta: float) -> void:
	var but: Vector3 = main() + Vector3.UP * (0.24 + 0.09 * joueur.pouvoir.taille)
	global_position = global_position.lerp(but, 1.0 - exp(-18.0 * delta))
	var avancee: Vector3 = -joueur.camera.global_basis.z
	avancee.y = 0.0
	if avancee.length() > 0.01:
		global_basis = Basis.looking_at(avancee.normalized())
	_boule.position = Vector3(sin(_temps * 60.0) * 0.02 * refus, sin(_temps * 2.2) * 0.012, 0.0)
	_boule.animer(delta)
	for i in _versions.get_child_count():
		var v: Node3D = _versions.get_child(i)
		var a := _temps * 0.5 + TAU * i / _versions.get_child_count()
		v.position = v.position.lerp(Vector3(cos(a) * 0.42, 0.06 * sin(a * 2.0), sin(a) * 0.42), 1.0 - exp(-6.0 * delta))
		v.animer(delta)


func _ranger_versions() -> void:
	for v in _versions.get_children():
		_versions.remove_child(v)
		v.queue_free()
	for i in joueur.techniques.size():
		var p: Pouvoir = joueur.pouvoir.duplicate()
		p.appliquer_regles(joueur.techniques[i]["regles"])
		var v: Node3D = FormeMain.new()
		_versions.add_child(v)
		v.montrer(p, false)
		v.scale = Vector3.ONE * (0.42 if i == joueur.technique_active else 0.27)


## La paume gauche : c'est la main libre, la droite tient l'arme.
func main() -> Vector3:
	var sq: Skeleton3D = joueur.modele.squelette
	var os := sq.find_bone("Wrist.L") if sq else -1
	if os < 0:
		return joueur.global_position + Vector3.UP * 1.2 - joueur.corps.global_basis.z * 0.4
	return sq.global_transform * sq.get_bone_global_pose(os).origin


func _sonner(ton: float) -> void:
	_voix.stream = Sons.flux("tir")
	_voix.volume_db = -14.0
	# Un gros pouvoir gronde, un pouvoir vif siffle.
	_voix.pitch_scale = clampf(ton * (0.55 + joueur.pouvoir.vitesse / 30.0) / (0.5 + 0.5 * joueur.pouvoir.taille), 0.3, 3.0)
	_voix.play()


# --- L'essai ------------------------------------------------------------------------------

func _ennemi_proche(distance: float) -> bool:
	return get_tree().get_nodes_in_group("ennemi").any(func(e):
		return e is Node3D and not e.get("mort") and e.global_position.distance_to(joueur.global_position) < distance)


func _appeler_pantins() -> void:
	var devant: Vector3 = -joueur.camera.global_basis.z
	devant.y = 0.0
	devant = devant.normalized() if devant.length() > 0.01 else Vector3.FORWARD
	# Trois pantins : on voit d'un coup d'œil ce que valent un éventail ou une vague.
	for a: float in [0.0, -0.32, 0.32]:
		var lieu: Vector3 = joueur._point_au_sol(joueur.global_position + devant.rotated(Vector3.UP, a) * DISTANCE_PANTIN, 20.0)
		if absf(lieu.y - joueur.global_position.y) > 3.0 or lieu.y < 0.3:
			continue
		var p := Pantin.new()
		p.couleur = joueur.pouvoir.couleur
		joueur.get_parent().add_child(p)
		p.global_position = lieu
		p.look_at(Vector3(joueur.global_position.x, lieu.y, joueur.global_position.z))
		pantins.append(p)


## Le tir d'essai : gratuit, il ne touche que les pantins.
func essayer() -> void:
	pantins = pantins.filter(func(q): return is_instance_valid(q))
	if pantins.is_empty():
		return
	var tir: Pouvoir = joueur.pouvoir.duplicate()
	tir.set_meta("essai", true)
	var but: Vector3 = pantins[0].global_position + Vector3.UP
	var depart: Vector3 = joueur.global_position + Vector3.UP * 1.3
	Lanceur.salve(joueur, tir, depart, (but - depart).normalized(), pantins[0].global_position, joueur.force_du_pouvoir())
