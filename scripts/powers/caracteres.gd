extends RefCounted
## Ce que font les caractères des fruits mûrs (evolutions.gd CARACTERES). Le joueur appelle `au_tir()` avant chaque tir,
## le projectile appelle `avant_coup()` puis `apres_coup()` quand il touche un ennemi. Les compteurs vivent dans essence.gd.

const Pouvoir = preload("res://scripts/powers/pouvoir.gd")
const Effets = preload("res://scripts/effets.gd")
const PORTEE := 6.0


## Le tir va partir : renvoie ce qui multiplie sa force (et peut le grossir).
static func au_tir(joueur: Node3D, tir: Pouvoir, depart: Vector3, direction: Vector3, force: float) -> float:
	var e: Node = joueur.essence
	e.tirs += 1
	match e.caractere():
		"geant":
			if e.tirs % 5 == 0:
				tir.taille += 1.6
				Effets.onde(joueur.get_parent(), joueur.global_position + Vector3.UP * 0.4, tir.couleur, 4.0, 0.35)
				return 2.0
		"meute":
			if e.tirs % 4 == 0:
				var petit: Pouvoir = tir.duplicate()
				petit.forme = Pouvoir.Forme.BOULE
				petit.taille = 0.5
				petit.vitesse = 18.0
				petit.explose = false
				petit.eventail = false
				petit.trace = Pouvoir.Trace.AUCUNE
				petit.trajectoire = Pouvoir.Trajectoire.CHERCHEUSE
				for a in [-0.7, 0.0, 0.7]:
					var d := (direction.rotated(Vector3.UP, a) + Vector3.UP * 0.3).normalized()
					load("res://scripts/powers/lanceur.gd").lancer(joueur, petit, depart, d, force * 0.5, false)
	return 1.0


## Avant le coup : les dégâts changés par le caractère.
static func avant_coup(joueur: Node3D, cible: Node, montant: int) -> int:
	match joueur.essence.caractere():
		"acheve":
			if cible.get("vie") != null and cible.get("vie_max") and float(cible.vie) < 0.4 * float(cible.vie_max):
				return int(montant * 1.6)
		"fond":
			if cible.get("fragilite") != null:
				cible.fragilite = 4.0
			if float(cible.get("armure") if cible.get("armure") != null else 0.0) > 0.0:
				cible.armure = maxf(cible.armure - 0.12, 0.0)
	return montant


## Après le coup : `lieu` = le point d'impact.
static func apres_coup(joueur: Node3D, cible: Node3D, montant: int, lieu: Vector3, source: Pouvoir) -> void:
	var e: Node = joueur.essence
	e.coups += 1
	var parent := joueur.get_parent()
	var c: Color = joueur.pouvoir.couleur
	match e.caractere():
		"couve":
			_plus_tard(joueur, cible, 1.0, func(ou: Vector3):
				Effets.explosion(parent, ou, c, 3.0)
				Sons.jouer("explosion", ou, -6.0)
				_blesser(joueur, ou, 3.4, montant * 0.6))
		"echo":
			_plus_tard(joueur, cible, 0.5, func(ou: Vector3):
				Effets.onde(parent, ou, c, 2.0, 0.3)
				if is_instance_valid(cible) and not cible.get("mort"):
					cible.subir_degats(maxi(1, int(montant * 0.5)), lieu))
		"saute":
			for autre in _voisins(joueur, cible.global_position, PORTEE, cible).slice(0, 2):
				Effets.eclat(parent, autre.global_position + Vector3.UP, c, 10)
				Effets.eclair(parent, (autre.global_position + cible.global_position) * 0.5 + Vector3.UP, c, 2.5, 5.0, 0.15)
				autre.subir_degats(maxi(1, int(montant * 0.5)), cible.global_position)
		"moisson":
			joueur.soigner_de(maxi(1, int(montant * 0.12)))
		"siphon":
			e.rendre(3.5)
		"rempart":
			joueur.garde = minf(joueur.garde + 6.0, joueur.garde_max())
		"ivresse":
			e.ivresse = minf(e.ivresse + 0.12, 0.6)
			e.reste_ivresse = 2.5
		"sillage":
			if e.coups % 3 == 0:
				load("res://scripts/powers/nappe.gd").poser(joueur, source if source else joueur.pouvoir, cible.global_position + Vector3.UP * 0.5, montant)
		"aimant":
			for autre in _voisins(joueur, cible.global_position, PORTEE, cible):
				if autre is CharacterBody3D and not autre.get("stable"):
					var vers: Vector3 = cible.global_position - autre.global_position
					vers.y = 0.0
					autre.velocity += vers.limit_length(5.0) * 2.2 + Vector3.UP * 1.5
			Effets.onde(parent, cible.global_position + Vector3.UP * 0.3, c, 3.0, 0.3)
		"souffle":
			for autre in _voisins(joueur, cible.global_position, 4.0, cible):
				autre.subir_degats(maxi(1, int(montant * 0.3)), cible.global_position)
				if autre is CharacterBody3D and not autre.get("stable"):
					var loin: Vector3 = autre.global_position - cible.global_position
					loin.y = 0.0
					autre.velocity += loin.normalized() * 9.0 + Vector3.UP * 3.0
			Effets.onde(parent, cible.global_position + Vector3.UP * 0.6, c, 4.0, 0.25)


static func _voisins(joueur: Node3D, centre: Vector3, rayon: float, sauf: Node) -> Array:
	var liste := joueur.get_tree().get_nodes_in_group("ennemi").filter(func(n):
		return n != sauf and n is Node3D and not n.get("mort") and n.has_method("subir_degats") and n.global_position.distance_to(centre) < rayon)
	liste.sort_custom(func(a, b): return a.global_position.distance_squared_to(centre) < b.global_position.distance_squared_to(centre))
	return liste


static func _blesser(joueur: Node3D, centre: Vector3, rayon: float, montant: float) -> void:
	for n in _voisins(joueur, centre, rayon, null):
		n.subir_degats(maxi(1, int(montant)), centre)


## Appelle `quoi(position de la cible)` après un délai, même si la cible a disparu entre-temps.
static func _plus_tard(joueur: Node3D, cible: Node3D, delai: float, quoi: Callable) -> void:
	var dernier := cible.global_position + Vector3.UP
	await joueur.get_tree().create_timer(delai, false).timeout
	if not is_instance_valid(joueur) or not joueur.is_inside_tree():
		return
	quoi.call(cible.global_position + Vector3.UP if is_instance_valid(cible) and cible.is_inside_tree() else dernier)
