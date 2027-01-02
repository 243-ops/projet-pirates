extends "res://scenes/ennemis/bandit.gd"
## Le chef d'une île : beaucoup de vie, trois attaques annoncées au sol et une deuxième phase.
## - fente : il fonce tout droit (couloir rouge) ;
## - onde : il frappe le sol, saute ou sors du cercle ;
## - salve : des tirs en éventail ;
## - signature : une attaque propre à chaque chef (spores, lanternes, braises, crocs de glace, bordée).
## Une fois battu, il ne revient pas (drapeau « chef_<id> »).

const Costumes = preload("res://scripts/costumes_chefs.gd")
const NappeEnnemie = preload("res://scripts/nappe_ennemie.gd")

## id de l'île → nom, couleur de ses attaques, réplique d'entrée. Le costume est dans scripts/costumes_chefs.gd,
## l'attaque propre à chacun dans _signature().
const CHEFS := {
	"mycelia": {"nom": "Dame Amanite", "couleur": Color(0.85, 0.4, 1.0), "replique": "Mes spores ont faim, petit pirate."},
	"marais": {"nom": "Le Veilleur Noyé", "couleur": Color(0.45, 0.95, 0.6), "replique": "Encore une lumière… à éteindre."},
	"braisebec": {"nom": "Henrik Cœur-de-Forge", "couleur": Color(1.0, 0.45, 0.12), "replique": "Approche, que je te martèle !"},
	"givre": {"nom": "Mordgel", "couleur": Color(0.5, 0.85, 1.0), "replique": "Le froid garde tout. Il te gardera aussi."},
	"valcendre": {"nom": "Le Marteleur", "couleur": Color(1.0, 0.42, 0.1), "replique": "Tu entends battre, là-dessous ? C'est mon enclume. Et tu es posé dessus."},
	"orvelane": {"nom": "Le Baron Ronce", "couleur": Color(0.75, 0.95, 0.25), "replique": "Cette terre m'a tout pris. Je la reprends, épine par épine."},
	"aubemer": {"nom": "La Commodore Sourdine", "couleur": Color(0.72, 0.78, 0.9), "replique": "Une île, c'est un nom sur une carte. J'efface les noms."},
	"battant": {"nom": "L'Amirale Séverine Battant", "couleur": Color(1.0, 0.68, 0.32), "replique": "En mesure, je vous prie."},
	"cachet": {"nom": "Maître Sixtine Cachet", "couleur": Color(0.62, 0.6, 0.66), "replique": "Ne bougez plus. Ça prend très vite."},
	"vauclair": {"nom": "Le Comte Ambroise Vauclair", "couleur": Color(0.78, 0.16, 0.3), "replique": "Votre nom, je vous prie ? … Merci. Il est rayé."},
	"perchoir": {"nom": "Bise-Noire", "couleur": Color(0.62, 0.86, 1.0), "replique": "Le vent est à qui sait le boucher, petit pirate."},
	"sablier": {"nom": "Le Marchand d'Heures", "couleur": Color(1.0, 0.7, 0.28), "replique": "Ton temps, petit pirate… Je le rachète au poids."},
	"dormeuse": {"nom": "Maître Rabot, l'Écailleur", "couleur": Color(1.0, 0.62, 0.2), "replique": "Elle dort, elle ne sent rien. Toi, par contre…"},
	"coques": {"nom": "L'Amiral Vert-de-Gris", "couleur": Color(0.35, 0.95, 0.75), "replique": "À l'abordage… pour l'éternité !"},
}

var id := "mycelia"
var nom := ""
var couleur := Color.WHITE
var phase := 1
var tour := 0
## Vrai quand sa barre de vie est affichée en haut de l'écran.
var annonce := false
var salue := false
var renforts := false


func _ready() -> void:
	var fiche: Dictionary = CHEFS[id]
	nom = fiche["nom"]
	couleur = fiche["couleur"]
	stable = true
	distance_attaque = 9.0
	distance_detection = 20.0
	delai_attaque = 1.5
	corps.scale = Vector3.ONE * 1.45
	super._ready()
	Costumes.habiller(modele, id)
	if id == "aubemer":
		modele.tenir(load(Costumes.ARMES + "Weapon_Cutlass.gltf"), 1.05)
	$BarreDeVie.hide()
	var lueur := OmniLight3D.new()
	lueur.light_color = couleur
	lueur.light_energy = 1.2
	lueur.omni_range = 6.0
	lueur.position.y = 2.0
	add_child(lueur)


func _process(_delta: float) -> void:
	if mort:
		return
	if en_chasse and not salue:
		salue = true
		GameState.afficher_message("%s : « %s »" % [nom, CHEFS[id]["replique"]])
	if en_chasse:
		GameState.chef_change.emit(nom, vie, vie_max)
	elif annonce:
		GameState.chef_change.emit("", 0, 1)
	annonce = en_chasse


func _exit_tree() -> void:
	if annonce:
		GameState.chef_change.emit("", 0, 1)


## Un chef attaque même si un rocher le gêne.
func _voit(_joueur: Node3D) -> bool:
	return true


func _attaquer(joueur: Node3D) -> void:
	_attaque += 1
	var numero := _attaque
	tour += 1
	recharge = delai_attaque * (0.65 if phase == 2 else 1.0)
	var distance := _a_plat(joueur.global_position - global_position)
	if tour % 3 == 0:
		await _signature(joueur, numero)
	elif distance < 4.0:
		await _onde(joueur, numero)
	elif tour % 2 == 0:
		await _salve(joueur, numero)
	else:
		await _fente(joueur, numero)


# --- Postures : le corps entier participe aux coups --------------------------------

## Il se ramasse en arrière, puis se détend vers l'avant à l'instant du coup.
func _armer(duree: float, recul := 0.35) -> void:
	var a := corps.create_tween()
	a.tween_property(corps, "rotation:x", recul, duree * 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	a.tween_property(corps, "rotation:x", -recul * 1.1, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	a.tween_property(corps, "rotation:x", 0.0, 0.35).set_trans(Tween.TRANS_SINE)


## Un bond sur place qui retombe pile à la fin de `duree`.
func _bondir(duree: float, hauteur: float) -> void:
	var a := corps.create_tween()
	a.tween_property(corps, "scale:y", corps.scale.x * 0.82, duree * 0.3).set_trans(Tween.TRANS_SINE)
	a.tween_property(corps, "scale:y", corps.scale.x, duree * 0.1)
	a.parallel().tween_property(corps, "position:y", hauteur, duree * 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	a.tween_property(corps, "position:y", 0.0, duree * 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _tournoyer(duree: float, tours := 1.0) -> void:
	var a: Tween = modele.create_tween()
	a.tween_property(modele, "rotation:y", TAU * tours, duree).from(0.0).set_trans(Tween.TRANS_SINE)
	a.tween_callback(func(): modele.rotation.y = 0.0)


func _interrompre() -> void:
	super._interrompre()
	corps.position.y = 0.0
	corps.rotation.x = 0.0
	corps.scale.y = corps.scale.x


# --- Attaques propres à chaque chef --------------------------------------------------

func _signature(joueur: Node3D, numero: int) -> void:
	temps_action = 1.9
	_tourner_vers(joueur.global_position - global_position, 1.0)
	match id:
		"mycelia": await _spores(joueur, numero)
		"marais": await _lanternes(joueur, numero)
		"braisebec": await _braises(joueur, numero)
		"givre": await _crocs(joueur, numero)
		"coques": await _bordee(joueur, numero)
		"perchoir": await _trombes(joueur, numero)
		"sablier": await _cadran(joueur, numero)
		"dormeuse": await _disques(joueur, numero)
		"valcendre": await _enclume(joueur, numero)
		"orvelane": await _ronces(joueur, numero)
		"aubemer": await _silence(joueur, numero)
		"vauclair": await _rature(joueur, numero)
		"cachet": await _sceller(joueur, numero)


## Le sol à cet endroit.
func _sol(p: Vector3) -> Vector3:
	var requete := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 12.0, p + Vector3.DOWN * 12.0)
	var ignores: Array[RID] = []
	for g in ["ennemi", "joueur"]:
		for n in get_tree().get_nodes_in_group(g):
			if n is CollisionObject3D:
				ignores.append(n.get_rid())
	requete.exclude = ignores
	var touche := get_world_3d().direct_space_state.intersect_ray(requete)
	return touche["position"] if not touche.is_empty() else p


## Une zone annoncée, puis le coup : `apres` est appelée avec le lieu à l'impact.
func _impact(lieu: Vector3, rayon: float, delai: float, force: float, apres: Callable) -> void:
	Sensations.zone(get_parent(), lieu, rayon, delai)
	await get_tree().create_timer(delai, false).timeout
	if mort or not is_inside_tree():
		return
	apres.call(lieu)
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	if joueur and _a_plat(joueur.global_position - lieu) < rayon and absf(joueur.global_position.y - lieu.y) < 1.6:
		joueur.subir_degats(int(degats * force), lieu)


## Sourdine : le silence tombe par cercles qui suivent le joueur. Touché, on ne peut plus lancer son pouvoir pendant quatre secondes.
func _silence(joueur: Node3D, numero: int) -> void:
	modele.jouer_action("Wave", 1.1)
	_armer(0.6)
	if phase == 2 and not renforts:
		renforts = true
		_appeler_les_gris()
	for i in (5 if phase == 2 else 3):
		if not is_instance_valid(joueur):
			return
		_impact(_sol(joueur.global_position), 2.1, 0.95, 0.7, _etouffer.bind(2.1))
		if not await _attendre(0.42, numero):
			return
	if phase == 2:
		_impact(_sol(global_position), 5.2, 1.1, 0.8, _etouffer.bind(5.2))
		await _attendre(1.1, numero)


func _etouffer(lieu: Vector3, rayon: float) -> void:
	Sons.jouer("impact", lieu, -4.0)
	Effets.onde(get_parent(), lieu + Vector3.UP * 0.2, couleur, rayon, 0.5)
	Effets.bouffee(get_parent(), lieu + Vector3.UP * 0.4, Color(0.3, 0.32, 0.36, 0.75), 18, 0.9, 1.1, 2.6, Vector3.UP * 0.6, false)
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	if joueur and _a_plat(joueur.global_position - lieu) < rayon and absf(joueur.global_position.y - lieu.y) < 1.6:
		if joueur.recharge_pouvoir < 1.0:
			GameState.afficher_message("Le silence t'enveloppe : ton pouvoir se tait un moment.")
		joueur.recharge_pouvoir = maxf(joueur.recharge_pouvoir, 4.0)


func _appeler_les_gris() -> void:
	GameState.afficher_message("« Procès-verbal. Deux agents. »")
	for cote in [-1.0, 1.0]:
		var m: Node3D = load("res://scenes/ennemis/bandit.tscn").instantiate()
		m.vie_max = 120
		m.degats = int(degats * 0.5)
		m.butin = 0
		m.get_node("Corps/Modele").tenue = "hommes/Suit"
		m.position = position + Vector3(3.0 * cote, 0.4, 0)
		get_parent().add_child(m)
		Costumes.uniforme(m.modele)
		vaincu.connect(func(_b: Node3D) -> void:
			if is_instance_valid(m):
				m.queue_free())


## Bise-Noire : des trombes annoncées au sol jettent le joueur en l'air. En colère, elle débouche un flacon qui aspire tout vers elle, puis souffle.
func _trombes(joueur: Node3D, numero: int) -> void:
	modele.jouer_action("Wave", 1.1)
	_armer(0.6)
	Sons.jouer("vent", global_position)
	if phase == 2:
		_impact(_sol(global_position), 4.4, 1.35, 0.9, _trombe.bind(4.4))
		var fin := Time.get_ticks_msec() + 5000
		var reste := 1.25
		while reste > 0.0 and Time.get_ticks_msec() < fin:
			await get_tree().physics_frame
			if mort or not is_inside_tree() or not is_instance_valid(joueur):
				return
			var delta := get_physics_process_delta_time()
			reste -= delta
			var vers := global_position - joueur.global_position
			vers.y = 0.0
			if vers.length() > 1.6 and vers.length() < 14.0:
				joueur.move_and_collide(vers.normalized() * 3.6 * delta)
		if not await _attendre(0.3, numero):
			return
	for i in (5 if phase == 2 else 4):
		if not is_instance_valid(joueur):
			return
		var devant: Vector3 = joueur.velocity * (0.45 if i % 2 else 0.0)
		devant.y = 0.0
		_impact(_sol(joueur.global_position + devant), 1.7, 0.85, 0.6, _trombe.bind(1.7))
		if not await _attendre(0.36, numero):
			return


func _trombe(lieu: Vector3, rayon: float) -> void:
	Sons.jouer("vent", lieu, 2.0)
	var colonne: Node3D = load("res://scripts/souffle.gd").tourbillon(rayon, 5.0)
	get_parent().add_child(colonne)
	colonne.global_position = lieu
	var t := colonne.create_tween()
	t.tween_property(colonne, "scale", Vector3(1.25, 1.0, 1.25), 0.6).from(Vector3(0.4, 0.3, 0.4)).set_ease(Tween.EASE_OUT)
	t.tween_property(colonne, "scale", Vector3(0.1, 1.2, 0.1), 0.35)
	t.tween_callback(colonne.queue_free)
	Effets.onde(get_parent(), lieu + Vector3.UP * 0.2, couleur, rayon, 0.4)
	Effets.bouffee(get_parent(), lieu + Vector3.UP * 0.3, Color(0.75, 0.8, 0.78, 0.7), 14, 0.8, 0.9, 3.0, Vector3.UP * 3.0, false)
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	if joueur and _a_plat(joueur.global_position - lieu) < rayon and absf(joueur.global_position.y - lieu.y) < 1.6:
		joueur.velocity.y = 9.0


## Maître Rabot : ses disques d'écaille filent droit, puis reviennent par le même chemin. En colère, il en lance trois à la fois, et la Vieille
## frissonne : le sol cogne autour de lui.
func _disques(joueur: Node3D, numero: int) -> void:
	modele.jouer_action("Wave", 1.1)
	_armer(0.6)
	var vers := joueur.global_position - global_position
	vers.y = 0.0
	vers = vers.normalized() if vers.length() > 0.1 else -global_basis.z
	for k: int in ([-1, 0, 1] if phase == 2 else [0]):
		var d := vers.rotated(Vector3.UP, 0.42 * k)
		_lancer_disque(d, 0.7)
	if phase == 2:
		if not await _attendre(1.0, numero):
			return
		GameState.afficher_message("La Vieille frissonne !")
		Sensations.secouer(0.4)
		Sons.jouer("ronflement", global_position, 2.0)
		for i in 6:
			var a := TAU * i / 6.0 + 0.3
			_impact(_sol(global_position + Vector3(cos(a), 0, sin(a)) * 3.6), 1.5, 1.0, 0.7, _frisson.bind(1.5))
	else:
		if not await _attendre(1.5, numero):
			return
		if is_instance_valid(joueur):
			vers = (joueur.global_position - global_position) * Vector3(1, 0, 1)
			if vers.length() > 0.1:
				_lancer_disque(vers.normalized(), 0.55)
	await _attendre(1.4, numero)


## Un aller, un retour : le chemin est annoncé, puis le disque touche ce qu'il croise, une fois dans chaque sens.
func _lancer_disque(d: Vector3, delai: float) -> void:
	const LONG := 11.0
	var depart := _sol(global_position)
	for i in 5:
		Sensations.zone(get_parent(), _sol(depart + d * (1.8 + i * 2.2)), 1.1, delai + 0.1 * i)
	await get_tree().create_timer(delai, false).timeout
	if mort or not is_inside_tree():
		return
	var disque: Node3D = Costumes.disque()
	get_parent().add_child(disque)
	Sons.jouer("hache", depart, 2.0)
	var touche := [false, false]
	var t := 0.0
	while t < 1.7 and is_inside_tree() and is_instance_valid(disque):
		var delta := get_physics_process_delta_time()
		t += delta
		var aller := sin(clampf(t / 1.7, 0.0, 1.0) * PI)
		var ici := depart + d * (0.8 + LONG * aller)
		disque.global_position = Vector3(ici.x, _sol(ici).y + 0.9, ici.z)
		disque.rotation.y += delta * 22.0
		var sens := 0 if t < 0.85 else 1
		var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
		if not mort and joueur and not touche[sens] and _a_plat(joueur.global_position - disque.global_position) < 1.0 and absf(joueur.global_position.y + 0.9 - disque.global_position.y) < 1.3:
			touche[sens] = true
			joueur.subir_degats(int(degats * 0.7), disque.global_position)
		await get_tree().physics_frame
	if is_instance_valid(disque):
		disque.queue_free()


func _frisson(lieu: Vector3, rayon: float) -> void:
	Effets.onde(get_parent(), lieu + Vector3.UP * 0.2, couleur, rayon, 0.4)
	Effets.poussiere(get_parent(), lieu, 9, 0.7)


## Marchand d'Heures : les coups tombent en rond autour du joueur, dans l'ordre d'un cadran, puis midi sonne au milieu. En colère, l'aiguille
## des minutes court en face, et deux fois il remonte le temps : il reprend sa place et un peu de la vie d'avant.
var _memoire := {}
var _retours := 0


func _cadran(joueur: Node3D, numero: int) -> void:
	modele.jouer_action("Wave", 1.1)
	_armer(0.6)
	Sons.jouer("vent", global_position)
	if phase == 2 and _retours < 2 and not _memoire.is_empty():
		_retours += 1
		Effets.onde(get_parent(), global_position + Vector3.UP * 0.2, couleur, 3.0, 0.5)
		Effets.bouffee(get_parent(), global_position + Vector3.UP, Color(couleur, 0.8), 26, 1.4, 1.0, 1.5, Vector3.UP * 2.0, false)
		global_position = _memoire["lieu"]
		vie = mini(vie_max, maxi(vie, mini(int(_memoire["vie"]), vie + int(vie_max * 0.1))))
		Effets.onde(get_parent(), global_position + Vector3.UP * 0.2, couleur, 3.0, 0.5)
		GameState.afficher_message("« Reprenons un peu plus tôt, veux-tu ? »")
	_memoire = {"lieu": global_position, "vie": vie}
	var centre := _sol(joueur.global_position)
	var depart := atan2(global_position.z - centre.z, global_position.x - centre.x)
	var pas := 0.15 if phase == 2 else 0.19
	for i in 8:
		for aiguille in (2 if phase == 2 else 1):
			var a := depart + TAU * i / 8.0 + PI * aiguille
			_impact(_sol(centre + Vector3(cos(a), 0, sin(a)) * 3.1), 1.25, 0.75, 0.6, _sonner.bind(1.25))
		if not await _attendre(pas, numero):
			return
	_impact(centre, 2.0, 0.7, 1.0, _sonner.bind(2.0))
	await _attendre(0.7, numero)


func _sonner(lieu: Vector3, rayon: float) -> void:
	Sons.jouer("impact", lieu, -6.0)
	Effets.onde(get_parent(), lieu + Vector3.UP * 0.2, couleur, rayon, 0.4)
	Effets.bouffee(get_parent(), lieu + Vector3.UP * 0.3, Color(0.85, 0.6, 0.32, 0.85), 14, 0.7, 0.9, 3.2, Vector3.UP * 1.6, false)


## Baron Ronce : une racine court vers le joueur en faisant jaillir des ronces, puis un cercle d'épines se referme.
## Vauclair : il raye le joueur d'un trait, puis de deux. En colère, il disparaît sous l'encre et reparaît dans son dos.
func _rature(joueur: Node3D, numero: int) -> void:
	modele.jouer_action("Wave", 1.0)
	_armer(0.5)
	var centre := joueur.global_position
	var base := atan2(centre.x - global_position.x, centre.z - global_position.z)
	for trait_ in (2 if phase >= 2 else 1):
		var a := base + (0.8 if trait_ == 0 else -0.8)
		for i in range(-3, 4):
			_impact(_sol(centre + Vector3(sin(a), 0, cos(a)) * 1.7 * i), 1.1, 0.7 + 0.35 * trait_ + 0.05 * (i + 3), 0.8, _tache)
	if phase < 2 or not await _attendre(1.6, numero) or not is_instance_valid(joueur):
		return
	_tache(global_position)
	var dos: Vector3 = joueur.corps.global_basis.z
	dos.y = 0.0
	var but := _sol(joueur.global_position + dos.normalized() * 2.6)
	var libre := PhysicsRayQueryParameters3D.create(joueur.global_position + Vector3.UP, but + Vector3.UP, 1, [get_rid(), joueur.get_rid()])
	if get_world_3d().direct_space_state.intersect_ray(libre).is_empty():
		global_position = but + Vector3.UP * 0.1
		_tache(but)
		_tourner_vers(joueur.global_position - global_position, 1.0)
	_impact(_sol(joueur.global_position), 1.5, 0.6, 1.0, _tache)


## Maître Cachet : un sceau géant tombe sur le joueur, et laisse une flaque de cire où l'on s'englue. En colère, trois sceaux de suite, puis un anneau de cire autour d'elle.
func _sceller(joueur: Node3D, numero: int) -> void:
	modele.jouer_action("Wave", 1.0)
	_armer(0.5)
	for coup in (2 if phase < 2 else 3):
		if not is_instance_valid(joueur):
			return
		var ou := _sol(joueur.global_position + joueur.velocity * Vector3(0.45, 0, 0.45) * float(coup % 2))
		_tomber(ou, 0.95)
		_impact(ou, 2.3, 0.95, 1.1, _couler_la_cire.bind(2.3))
		if not await _attendre(0.85 if phase < 2 else 0.65, numero):
			return
	if phase < 2:
		return
	for i in 8:
		var a := TAU * i / 8.0
		_impact(_sol(global_position + Vector3(sin(a), 0, cos(a)) * 4.2), 1.35, 0.9, 0.7, _couler_la_cire.bind(1.35))


## Le sceau de bronze descend du ciel, frappe, puis remonte.
func _tomber(ou: Vector3, delai: float) -> void:
	var sceau := MeshInstance3D.new()
	var bronze := StandardMaterial3D.new()
	bronze.albedo_color = Color(0.5, 0.33, 0.17)
	bronze.metallic = 0.9
	bronze.roughness = 0.38
	var P := preload("res://scripts/parures.gd")
	sceau.mesh = P.tour(P.lisse([[0.01, 0.0], [1.9, 0.0], [2.1, 0.12], [2.05, 0.5], [1.5, 0.75], [0.5, 1.0], [0.32, 2.2], [0.55, 2.7], [0.5, 3.2], [0.01, 3.5]]), 32)
	sceau.material_override = bronze
	get_parent().add_child(sceau)
	sceau.global_position = ou + Vector3.UP * 16.0
	var t := sceau.create_tween()
	t.tween_property(sceau, "global_position", ou + Vector3.UP * 0.05, delai).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
	t.tween_interval(0.35)
	t.tween_property(sceau, "global_position", ou + Vector3.UP * 20.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(sceau.queue_free)


func _couler_la_cire(lieu: Vector3, rayon: float) -> void:
	Sons.jouer("coup_recu", lieu, 1.0)
	Sensations.secouer(0.25)
	Effets.bouffee(get_parent(), lieu + Vector3.UP * 0.2, Color(0.62, 0.6, 0.66, 0.95), 12, 0.3, 0.7, 4.0, Vector3.DOWN * 8.0, false)
	var flaque := preload("res://scenes/ennemis/flaque_de_cire.gd").new()
	flaque.rayon = rayon
	get_parent().add_child(flaque)
	flaque.global_position = lieu + Vector3.UP * 0.04


func _tache(lieu: Vector3) -> void:
	Sons.jouer("plouf", lieu, -12.0)
	Effets.bouffee(get_parent(), lieu + Vector3.UP * 0.2, Color(0.035, 0.025, 0.045, 0.95), 16, 0.4, 0.8, 3.2, Vector3.DOWN * 6.0, false)


func _ronces(joueur: Node3D, numero: int) -> void:
	modele.jouer_action("Wave", 1.2)
	_armer(0.6)
	var vers := joueur.global_position - global_position
	vers.y = 0.0
	var pas := vers.normalized() * 2.1
	for i in range(1, clampi(int(vers.length() / 2.1) + 2, 3, 7)):
		_impact(_sol(global_position + pas * i), 1.35, 0.45 + 0.13 * i, 0.9, _pousser_ronce)
	if phase < 2 or not await _attendre(1.15, numero) or not is_instance_valid(joueur):
		return
	var centre := joueur.global_position
	for i in 7:
		var a := TAU * i / 7.0
		_impact(_sol(centre + Vector3(sin(a), 0, cos(a)) * 3.2), 1.3, 0.75, 0.8, _pousser_ronce)
	_impact(_sol(centre), 1.5, 1.25, 1.0, _pousser_ronce)


func _pousser_ronce(lieu: Vector3) -> void:
	Sons.jouer("bois_brise", lieu, -6.0)
	Effets.bouffee(get_parent(), lieu, Color(0.3, 0.36, 0.14, 0.9), 14, 0.4, 0.7, 3.5, Vector3.DOWN * 5.0, false)
	var touffe := Node3D.new()
	get_parent().add_child(touffe)
	touffe.global_position = lieu
	var bois := StandardMaterial3D.new()
	bois.albedo_color = Color(0.2, 0.12, 0.08)
	bois.roughness = 0.85
	var epine := StandardMaterial3D.new()
	epine.albedo_color = Color(0.5, 0.62, 0.2)
	for i in 6:
		var a := TAU * i / 6.0 + randf() * 0.5
		var tige := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.015
		c.bottom_radius = 0.11
		c.height = randf_range(1.3, 2.3)
		c.radial_segments = 6
		tige.mesh = c
		tige.material_override = bois
		tige.rotation = Vector3(0, a, 0)
		tige.rotate_object_local(Vector3.RIGHT, randf_range(0.2, 0.7))
		tige.position = tige.basis.y * c.height * 0.42
		touffe.add_child(tige)
		for k in 4:
			var pic := MeshInstance3D.new()
			var p := CylinderMesh.new()
			p.top_radius = 0.0
			p.bottom_radius = 0.035
			p.height = 0.2
			p.radial_segments = 5
			pic.mesh = p
			pic.material_override = epine
			pic.position = Vector3(0, (k - 1.5) * c.height * 0.2, 0)
			pic.rotation = Vector3(0, k * 2.1, PI * 0.42)
			pic.translate_object_local(Vector3.UP * 0.1)
			tige.add_child(pic)
	touffe.scale = Vector3(1, 0.02, 1)
	var t := touffe.create_tween()
	t.tween_property(touffe, "scale:y", 1.0, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(1.3)
	t.tween_property(touffe, "scale", Vector3(0.6, 0.02, 0.6), 0.5)
	t.tween_callback(touffe.queue_free)


## Amanite : des sporanges éclatent autour du joueur et laissent des flaques toxiques.
func _spores(joueur: Node3D, numero: int) -> void:
	modele.jouer_action("Wave", 1.3)
	_tournoyer(0.9)
	Effets.bouffee(get_parent(), global_position + Vector3.UP * 3.0, Color(couleur, 0.8), 30, 0.5, 1.2, 4.0, Vector3.DOWN * 2.0, true)
	if not await _attendre(0.35, numero) or not is_instance_valid(joueur):
		return
	for i in 8 if phase == 2 else 5:
		var ecart := Vector2.from_angle(TAU * i / 5.0 + randf()) * (0.0 if i == 0 else randf_range(3.0, 6.0))
		_impact(_sol(joueur.global_position + Vector3(ecart.x, 0, ecart.y)), 1.9, 1.05 + 0.08 * i, 0.9, func(p: Vector3):
			Effets.explosion(get_parent(), p + Vector3.UP * 0.4, couleur, 1.9)
			NappeEnnemie.poser(get_parent(), p, 1.9, maxi(2, degats / 3), couleur, 4.0))


## Veilleur : ses lanternes s'envolent et suivent le joueur, lentement.
func _lanternes(joueur: Node3D, numero: int) -> void:
	modele.jouer_action("Interact", 1.0)
	_armer(0.8, 0.25)
	if not await _attendre(0.7, numero) or not is_instance_valid(joueur):
		return
	var nombre := 6 if phase == 2 else 4
	for i in nombre:
		var a := TAU * i / nombre
		var depart := global_position + Vector3(cos(a) * 1.3, 2.0, sin(a) * 1.3)
		var vers := (joueur.global_position - depart).normalized()
		Balle.tirer(get_parent(), depart, Vector3(cos(a), 0.6, sin(a)) + vers, 7.5, self, int(degats * 0.8), couleur, 2.6)
		Effets.eclair(get_parent(), depart, couleur, 2.0, 5.0, 0.3)
		Sons.jouer("vent", global_position, -8.0)
		if not await _attendre(0.14, numero):
			return


## Henrik : il frappe le sol et des braises retombent tout autour du joueur.
func _braises(joueur: Node3D, numero: int) -> void:
	modele.jouer("Hache_Arme", 1.0, 0.2)
	_armer(0.6, 0.45)
	if not await _attendre(0.55, numero) or not is_instance_valid(joueur):
		return
	modele.jouer_action("Hache_Haute", 1.4, 0.05)
	Effets.explosion(get_parent(), global_position - corps.global_basis.z.normalized() * 1.6 + Vector3.UP * 0.3, couleur, 2.5)
	Sensations.secouer_depuis(self, global_position, 0.6)
	for i in 13 if phase == 2 else 8:
		var ecart := Vector2.from_angle(randf() * TAU) * (0.0 if i % 4 == 0 else randf_range(1.5, 6.5))
		var lieu := _sol(joueur.global_position + Vector3(ecart.x, 0, ecart.y))
		_chute(lieu, 0.95)
		_impact(lieu, 1.7, 0.95, 1.1, func(p: Vector3):
			Effets.explosion(get_parent(), p + Vector3.UP * 0.3, couleur, 1.8)
			Sons.jouer("explosion", p, -12.0))
		await get_tree().create_timer(0.13, false).timeout
		if mort or not is_instance_valid(joueur):
			return


## Une braise qui tombe du ciel et touche le sol au bout de `duree`.
func _chute(lieu: Vector3, duree: float) -> void:
	var b := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.4
	s.height = 0.8
	s.radial_segments = 8
	s.rings = 4
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.15, 0.08, 0.06)
	m.emission_enabled = true
	m.emission = couleur
	m.emission_energy_multiplier = 3.0
	s.material = m
	b.mesh = s
	get_parent().add_child(b)
	b.global_position = lieu + Vector3(4.0, 17.0, 3.0)
	var a := b.create_tween()
	a.tween_property(b, "global_position", lieu, duree).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	a.tween_callback(b.queue_free)


## Mordgel : des crocs de glace jaillissent en ligne vers le joueur.
func _crocs(joueur: Node3D, numero: int) -> void:
	modele.jouer("Hache_Arme", 1.0, 0.2)
	_armer(0.6, 0.45)
	if not await _attendre(0.55, numero) or not is_instance_valid(joueur):
		return
	var vers := joueur.global_position - global_position
	vers.y = 0.0
	vers = vers.normalized()
	modele.jouer_action("Hache_Haute", 1.2, 0.05)
	for i in range(1, 8):
		for angle in [-0.45, 0.0, 0.45] if phase == 2 else [0.0]:
			var lieu := _sol(global_position + vers.rotated(Vector3.UP, angle) * (1.0 + 1.9 * i))
			_impact(lieu, 1.3, 0.6, 1.2, _pousser_croc)
		await get_tree().create_timer(0.11, false).timeout
		if mort:
			return


func _pousser_croc(lieu: Vector3) -> void:
	var croc := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = 0.6
	c.height = 3.0
	c.radial_segments = 5
	c.rings = 1
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.6, 0.85, 1.0)
	m.roughness = 0.08
	m.emission_enabled = true
	m.emission = couleur
	m.emission_energy_multiplier = 0.5
	c.material = m
	croc.mesh = c
	get_parent().add_child(croc)
	croc.rotation = Vector3(randf_range(-0.2, 0.2), randf() * TAU, randf_range(-0.2, 0.2))
	croc.global_position = lieu + Vector3.DOWN * 1.6
	var a := croc.create_tween()
	a.tween_property(croc, "global_position:y", lieu.y + 1.3, 0.1).set_ease(Tween.EASE_OUT)
	a.tween_interval(1.1)
	a.tween_property(croc, "global_position:y", lieu.y - 1.7, 0.5)
	a.tween_callback(croc.queue_free)
	Effets.eclat(get_parent(), lieu + Vector3.UP * 0.4, couleur, 7, 4.0)
	Sons.jouer("impact", lieu, -6.0)


## Amiral : une bordée de canons fantômes balaie trois couloirs ; en colère, il appelle deux matelots.
func _bordee(joueur: Node3D, numero: int) -> void:
	modele.jouer("Idle_Gun_Pointing")
	Sons.jouer("vent", global_position)
	if phase == 2 and not renforts:
		renforts = true
		_appeler_matelots()
	var vers := joueur.global_position - global_position
	vers.y = 0.0
	vers = vers.normalized()
	var cote := vers.cross(Vector3.UP)
	var cible := _sol(joueur.global_position)
	var duree := 0.95 if phase == 2 else 1.2
	var couloirs := [-3.4, 0.0, 3.4]
	for d in couloirs:
		Sensations.zone(get_parent(), cible + cote * d - vers * 7.0, 1.1, duree, atan2(-vers.x, -vers.z), 14.0)
	if not await _attendre(duree, numero):
		return
	modele.jouer_action("Gun_Shoot", 1.0)
	for d in couloirs:
		var bouche: Vector3 = cible + cote * d - vers * 7.0 + Vector3.UP
		Effets.canon(get_parent(), bouche, vers)
		for i in 5:
			Effets.bouffee(get_parent(), bouche + vers * (2.0 + 2.6 * i), Color(couleur, 0.8), 5, 0.6, 0.45, 2.0, Vector3.UP, true)
		if is_instance_valid(joueur):
			var ecart: Vector3 = joueur.global_position - bouche
			var le_long := ecart.dot(vers)
			if le_long > 0.0 and le_long < 14.0 and absf(ecart.dot(cote)) < 1.3 and absf(ecart.y) < 2.2:
				joueur.subir_degats(int(degats * 1.4), bouche)
	Sensations.secouer_depuis(self, cible, 0.8)
	Sons.jouer("canon", cible)


func _appeler_matelots() -> void:
	for cote in [-1.0, 1.0]:
		var m: Node3D = load("res://scenes/ennemis/bandit.tscn").instantiate()
		m.vie_max = 70
		m.degats = int(degats * 0.5)
		m.butin = 0
		m.apparence = load("res://assets/quaternius/pirate-kit/Characters_Skeleton.gltf")
		m.position = position + Vector3(3.5 * cote, 0.4, 0)
		get_parent().add_child(m)
		Effets.explosion(get_parent(), m.global_position + Vector3.UP, couleur, 1.5)


func _fente(joueur: Node3D, numero: int) -> void:
	var duree := 0.55 if phase == 2 else 0.8
	temps_action = duree + 0.75
	var vers: Vector3 = joueur.global_position - global_position
	vers.y = 0.0
	vers = vers.normalized()
	_tourner_vers(vers, 1.0)
	Sensations.zone(get_parent(), global_position, 1.2, duree, atan2(-vers.x, -vers.z), 10.5)
	modele.jouer("Sabre_Arme", 1.0, 0.25)
	_armer(duree)
	if not await _attendre(duree, numero):
		return
	modele.jouer_action("Sabre_1", 0.8, 0.05)
	Sons.jouer("vent", global_position)
	Effets.poussiere(get_parent(), global_position, 10, 0.7)
	velocity = vers * 22.0
	var touche := false
	for i in 24:
		await get_tree().physics_frame
		if mort or numero != _attaque:
			return
		velocity.x = vers.x * 22.0
		velocity.z = vers.z * 22.0
		if not touche and is_instance_valid(joueur) and joueur.global_position.distance_to(global_position) < 1.9:
			touche = true
			joueur.subir_degats(int(degats * 1.4), global_position)
	Effets.taillade(corps, couleur, 1.0, 1.6)


func _onde(joueur: Node3D, numero: int) -> void:
	var duree := 0.8 if phase == 2 else 1.1
	var rayon := 5.5
	temps_action = duree + 0.5
	var centre := global_position
	Sensations.zone(get_parent(), centre, rayon, duree)
	modele.jouer("Hache_Arme", 1.0, 0.25)
	_bondir(duree, 2.4)
	if not await _attendre(duree, numero):
		return
	modele.jouer_action("Hache_Haute", 1.6, 0.05)
	Effets.onde(get_parent(), centre + Vector3.UP * 0.3, couleur, rayon, 0.35)
	Effets.poussiere(get_parent(), centre, 24, 1.0)
	Effets.eclair(get_parent(), centre, couleur, 4.0, 12.0, 0.3)
	Sensations.secouer_depuis(self, centre, 0.8)
	Sons.jouer("explosion", centre, -4.0)
	# On peut sauter par-dessus l'onde.
	if is_instance_valid(joueur) and _a_plat(joueur.global_position - centre) < rayon and joueur.is_on_floor():
		joueur.subir_degats(int(degats * 1.6), centre)


func _salve(joueur: Node3D, numero: int) -> void:
	var nombre := 7 if phase == 2 else 4
	temps_action = 0.9 + 0.12 * nombre
	modele.jouer("Idle_Sword")
	_tournoyer(0.65)
	Sensations.chiffre(get_parent(), global_position + Vector3.UP * 3.4, "!", couleur, true)
	if not await _attendre(0.7, numero):
		return
	for i in nombre:
		if not is_instance_valid(joueur):
			return
		var depart := global_position + Vector3.UP * 1.7
		var vers: Vector3 = (joueur.global_position + Vector3.UP - depart).normalized()
		vers = vers.rotated(Vector3.UP, (i - (nombre - 1) * 0.5) * 0.17)
		Balle.tirer(get_parent(), depart + vers * 1.3, vers, 14.0, self, int(degats * 0.8), couleur)
		modele.jouer_action("Sabre_%d" % (i % 2 + 1), 1.8, 0.05)
		Sons.jouer("tir", global_position, -8.0)
		if not await _attendre(0.12, numero):
			return


func subir_degats(degats_recus: int, origine: Vector3) -> void:
	super.subir_degats(degats_recus, origine)
	if phase == 1 and not mort and vie * 2 < vie_max:
		phase = 2
		vitesse *= 1.3
		modele.eclairer(couleur, 1.0)
		Effets.onde(get_parent(), global_position + Vector3.UP, couleur, 7.0, 0.7)
		Sensations.secouer_depuis(self, global_position, 0.9)
		GameState.afficher_message("%s entre dans une colère noire !" % nom)


func _mourir() -> void:
	if mort:
		return
	super._mourir()
	GameState.chef_change.emit("", 0, 1)
	GameState.drapeaux["chef_" + id] = true
	GameState.afficher_message("%s est vaincu ! L'île respire enfin." % nom)
	GameState.gagner_xp(80)
	for materiau in ["perle", "soie", "fil_or"]:
		GameState.ajouter_materiau(materiau, 2)
	Effets.explosion(get_parent(), global_position + Vector3.UP, couleur, 3.0)
	Sensations.arret(self, 0.9, 0.25)
	GameState.sauvegarder(true)


## Le Marteleur frappe le sol : des fissures de lave partent de lui en étoile. On se glisse entre les branches, qui tournent à chaque coup.
func _enclume(joueur: Node3D, numero: int) -> void:
	var vers := joueur.global_position - global_position
	var cap := atan2(vers.x, vers.z)
	var branches := 5 if phase < 2 else 6
	for coup in (2 if phase < 2 else 3):
		modele.jouer_action("Sword_Slash", 0.8)
		_armer(0.55, 0.5)
		for b in branches:
			var a := cap + TAU * (b + 0.5 * (coup % 2)) / branches
			for i in 5:
				_impact(_sol(global_position + Vector3(sin(a), 0, cos(a)) * (2.2 + 2.0 * i)), 0.95, 0.62 + 0.07 * i, 0.8, _fendre.bind(a))
		if not await _attendre(0.62, numero):
			return
		Sons.jouer("coup_recu", global_position, 2.0)
		Sensations.secouer(0.35)
		if not await _attendre(0.68, numero):
			return


func _fendre(lieu: Vector3, a: float) -> void:
	Sons.jouer("pierre_brisee", lieu, -9.0)
	Effets.bouffee(get_parent(), lieu, Color(1.0, 0.45, 0.1, 0.9), 8, 0.22, 0.6, 4.0, Vector3.DOWN * 7.0, true)
	var fente := Node3D.new()
	get_parent().add_child(fente)
	fente.global_position = lieu
	fente.rotation.y = a
	var roche := StandardMaterial3D.new()
	roche.albedo_color = Color(0.1, 0.085, 0.08)
	roche.roughness = 0.95
	var feu := StandardMaterial3D.new()
	feu.albedo_color = Color(1.0, 0.4, 0.08)
	feu.emission_enabled = true
	feu.emission = Color(1.0, 0.32, 0.05)
	feu.emission_energy_multiplier = 3.0
	for k in 7:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		var coeur := k == 0
		b.size = Vector3(0.34, 0.1, 2.1) if coeur else Vector3(randf_range(0.3, 0.6), randf_range(0.3, 0.7), randf_range(0.3, 0.7))
		m.mesh = b
		m.material_override = feu if coeur else roche
		if not coeur:
			m.position = Vector3((0.45 if k % 2 == 0 else -0.45) + randf_range(-0.1, 0.1), 0.05, randf_range(-0.9, 0.9))
			m.rotation = Vector3(randf_range(-0.5, 0.5), randf() * TAU, 0.6 if k % 2 == 0 else -0.6)
		fente.add_child(m)
	fente.scale.y = 0.05
	var t := fente.create_tween()
	t.tween_property(fente, "scale:y", 1.0, 0.1).set_trans(Tween.TRANS_BACK)
	t.tween_interval(0.5)
	t.tween_property(fente, "scale:y", 0.02, 0.5)
	t.tween_callback(fente.queue_free)
