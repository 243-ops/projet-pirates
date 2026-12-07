extends Node3D
## Affiche « Avis de recherche » sur un poteau : elle montre la prime et le rang du joueur,
## se met à jour toute seule et se lit avec E. Elle se pose d'elle-même sur le sol.

const LARGEUR := 300
const HAUTEUR := 420

@export var distance_interaction := 2.5

var vue: SubViewport
var dessin: Control


func _ready() -> void:
	add_to_group("interactif")
	var bois := load("res://assets/materiaux/bois.tres") as Material
	var poteau := CSGBox3D.new()
	poteau.size = Vector3(0.15, 2.4, 0.15)
	poteau.position = Vector3(0, 1.2, -0.08)
	poteau.use_collision = true
	poteau.material = bois
	add_child(poteau)
	var planche := CSGBox3D.new()
	planche.size = Vector3(0.95, 1.25, 0.06)
	planche.position = Vector3(0, 1.75, 0)
	planche.material = bois
	add_child(planche)
	# L'affiche est dessinée en 2D dans une petite fenêtre, posée sur un panneau 3D.
	vue = SubViewport.new()
	vue.size = Vector2i(LARGEUR, HAUTEUR)
	vue.transparent_bg = false
	vue.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vue)
	dessin = Control.new()
	dessin.size = Vector2(LARGEUR, HAUTEUR)
	dessin.draw.connect(_dessiner)
	vue.add_child(dessin)
	var feuille := MeshInstance3D.new()
	var carre := QuadMesh.new()
	carre.size = Vector2(0.8, 1.12)
	feuille.mesh = carre
	var m := StandardMaterial3D.new()
	m.albedo_texture = vue.get_texture()
	m.roughness = 0.9
	feuille.material_override = m
	feuille.position = Vector3(0, 1.75, 0.035)
	add_child(feuille)
	GameState.prime_change.connect(func(_p, _r): _rafraichir())
	_poser_au_sol.call_deferred()


func _poser_au_sol() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	var depart := global_position + Vector3.UP * 20.0
	var requete := PhysicsRayQueryParameters3D.create(depart, global_position + Vector3.DOWN * 20.0)
	var touche := get_world_3d().direct_space_state.intersect_ray(requete)
	if not touche.is_empty():
		global_position.y = touche["position"].y


func _rafraichir() -> void:
	dessin.queue_redraw()
	vue.render_target_update_mode = SubViewport.UPDATE_ONCE


func _texte(police: Font, texte: String, y: float, taille: int, couleur: Color) -> void:
	var largeur := police.get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
	dessin.draw_string(police, Vector2((LARGEUR - largeur) * 0.5, y), texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, couleur)


func _dessiner() -> void:
	var police := dessin.get_theme_default_font()
	var encre := Color(0.25, 0.15, 0.08)
	dessin.draw_rect(Rect2(0, 0, LARGEUR, HAUTEUR), Color(0.9, 0.82, 0.62))
	dessin.draw_rect(Rect2(8, 8, LARGEUR - 16, HAUTEUR - 16), Color(0.55, 0.4, 0.25), false, 3.0)
	_texte(police, "AVIS DE RECHERCHE", 50, 30, encre)
	# Portrait : une silhouette de pirate au tricorne.
	var cadre := Rect2(55, 70, LARGEUR - 110, 190)
	dessin.draw_rect(cadre, Color(0.8, 0.7, 0.5))
	dessin.draw_rect(cadre, encre, false, 2.0)
	var c := cadre.get_center() + Vector2(0, 10)
	dessin.draw_colored_polygon(PackedVector2Array([c + Vector2(-80, 95), c + Vector2(-60, 40), c + Vector2(60, 40),
		c + Vector2(80, 95)]), Color(0.35, 0.22, 0.15))
	dessin.draw_circle(c + Vector2(0, -5), 38, Color(0.35, 0.22, 0.15))
	dessin.draw_colored_polygon(PackedVector2Array([c + Vector2(-62, -30), c + Vector2(0, -78), c + Vector2(62, -30),
		c + Vector2(0, -42)]), Color(0.12, 0.08, 0.05))
	dessin.draw_circle(c + Vector2(-13, -6), 4, Color(0.9, 0.82, 0.62))
	dessin.draw_circle(c + Vector2(13, -6), 4, Color(0.9, 0.82, 0.62))
	if GameState.prime > 0:
		_texte(police, "« %s »" % GameState.rang_prime(), 300, 22, encre)
		_texte(police, "%d OR" % GameState.prime, 350, 40, Color(0.55, 0.1, 0.05))
	else:
		_texte(police, "Aucun pirate connu…", 300, 20, encre)
		_texte(police, "pour l'instant.", 330, 20, encre)
	_texte(police, "Offerte par la Garde royale d'Ysaline", 392, 14, Color(encre, 0.8))


func texte_invite() -> String:
	return "E : lire l'affiche"


func interagir(_joueur: Node3D) -> void:
	if GameState.prime > 0:
		GameState.afficher_message("C'est ta tête ! « %s », %d or. Les chasseurs de primes vont te chercher…" % [GameState.rang_prime(), GameState.prime])
	else:
		GameState.afficher_message("Une affiche vide. Fais parler de toi, et c'est ton visage qui sera dessus !")
