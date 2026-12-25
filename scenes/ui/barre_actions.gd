extends Control
## La barre d'actions en bas de l'écran : arme, roulade, défense, puis les règles du pouvoir
## (1 à 6). Chaque case montre sa touche, son icône et sa valeur ; elle s'assombrit pendant la recharge.

const CASE := 50.0
const ECART := 7.0
const OR := Color(0.95, 0.76, 0.38)
const FOND := Color(0.05, 0.065, 0.1, 0.72)

var police: Font = preload("res://assets/polices/texte.ttf")


func _process(_delta: float) -> void:
	var joueur := get_tree().get_first_node_in_group("joueur")
	visible = joueur != null and not joueur.en_bateau and not GameState.en_dialogue
	queue_redraw()


func _draw() -> void:
	var j := get_tree().get_first_node_in_group("joueur")
	if j == null:
		return
	var p = j.pouvoir if GameState.has_fruit else null
	var cases := [
		{"touche": "F", "icone": "arme", "attente": j.recharge_arme / 0.6, "actif": true, "texte": "%d/3" % (j.coup + 1) if j.temps_coup > 0.0 else ""},
		{"touche": "Ctrl", "icone": "roulade", "attente": 0.0, "actif": j.garde >= 20.0, "texte": ""},
	]
	if p:
		cases.append({"touche": "Droit", "icone": "defense", "attente": 0.0, "actif": j.garde >= 25.0, "texte": String(p.defense)})
		cases.append({"espace": true})
		cases.append({"touche": "1", "icone": ["boule", "lance", "vague"][p.forme], "attente": j.recharge_pouvoir / 0.45, "actif": true, "texte": p.NOMS_FORMES[p.forme]})
		cases.append({"touche": "2", "icone": "taille", "valeur": p.taille / 2.0, "actif": true, "texte": "Taille"})
		cases.append({"touche": "3", "icone": "vitesse", "valeur": p.vitesse / 40.0, "actif": true, "texte": "Vitesse"})
		cases.append({"touche": "4", "icone": "rebond", "actif": p.rebondit, "texte": "Rebond", "verrou": 2})
		cases.append({"touche": "5", "icone": "explosion", "actif": p.explose, "texte": "Explose", "verrou": 3})
		cases.append({"touche": "6", "icone": "eventail", "actif": p.eventail, "texte": "Éventail", "verrou": 4})
	var largeur := 0.0
	for c in cases:
		largeur += 16.0 if c.has("espace") else CASE + ECART
	var x := (size.x - largeur) / 2.0
	var teinte: Color = p.couleur if p else OR
	for c in cases:
		if c.has("espace"):
			x += 16.0
			continue
		_case(Vector2(x, 0), c, teinte)
		x += CASE + ECART


func _case(o: Vector2, c: Dictionary, teinte: Color) -> void:
	var bloque: bool = GameState.niveau < int(c.get("verrou", 0))
	var actif: bool = c["actif"] and not bloque
	var boite := StyleBoxFlat.new()
	boite.bg_color = FOND
	boite.set_corner_radius_all(8)
	boite.set_border_width_all(2)
	boite.border_color = Color(teinte if String(c["touche"]).is_valid_int() else OR, 0.95 if actif else 0.25)
	draw_style_box(boite, Rect2(o, Vector2.ONE * CASE))
	var m := o + Vector2.ONE * CASE * 0.5
	var couleur := Color(1, 0.97, 0.9, 1.0 if actif else 0.35)
	if bloque:
		draw_arc(m + Vector2(0, -3), 6.0, PI, TAU, 12, couleur, 2.5)
		draw_rect(Rect2(m + Vector2(-9, -3), Vector2(18, 13)), couleur)
	else:
		_icone(c["icone"], m, couleur, teinte, float(c.get("valeur", 0.5)))
	var attente := clampf(float(c.get("attente", 0.0)), 0.0, 1.0)
	if attente > 0.0:
		draw_rect(Rect2(o + Vector2(2, 2 + (CASE - 4) * (1.0 - attente)), Vector2(CASE - 4, (CASE - 4) * attente)), Color(0, 0, 0, 0.5))
	var touche: String = c["touche"]
	var l := maxf(18.0, police.get_string_size(touche, 0, -1, 13).x + 8.0)
	draw_rect(Rect2(o + Vector2(-4, -6), Vector2(l, 16)), Color(0.93, 0.87, 0.74))
	draw_string(police, o + Vector2(-4, 7), touche, HORIZONTAL_ALIGNMENT_CENTER, l, 13, Color(0.12, 0.08, 0.05))
	var texte := "niv. %d" % int(c["verrou"]) if bloque else String(c["texte"])
	draw_string_outline(police, o + Vector2(-8, CASE + 14), texte, HORIZONTAL_ALIGNMENT_CENTER, CASE + 16, 13, 5, Color(0, 0, 0, 0.8))
	draw_string(police, o + Vector2(-8, CASE + 14), texte, HORIZONTAL_ALIGNMENT_CENTER, CASE + 16, 13, Color(1, 0.95, 0.85, 0.9 if actif else 0.55))


func _icone(nom: String, m: Vector2, c: Color, teinte: Color, valeur: float) -> void:
	var v := Color(teinte.lightened(0.2), c.a)
	match nom:
		"arme":
			draw_line(m + Vector2(-11, 11), m + Vector2(12, -12), c, 4.0)
			draw_line(m + Vector2(-11, 2), m + Vector2(-2, 11), OR, 4.0)
		"roulade":
			draw_arc(m, 11.0, -0.4, 4.4, 24, c, 3.0)
			draw_colored_polygon(PackedVector2Array([m + Vector2(4, -10), m + Vector2(16, -8), m + Vector2(8, 3)]), c)
		"defense":
			draw_colored_polygon(PackedVector2Array([m + Vector2(-12, -11), m + Vector2(0, -15), m + Vector2(12, -11), m + Vector2(10, 5), m + Vector2(0, 14), m + Vector2(-10, 5)]), v)
			draw_line(m + Vector2(0, -12), m + Vector2(0, 11), Color(1, 1, 1, c.a * 0.7), 2.0)
		"boule":
			draw_circle(m, 12.0, v)
			draw_circle(m + Vector2(-3, -4), 4.5, c)
		"lance":
			draw_line(m + Vector2(-13, 13), m + Vector2(8, -8), v, 4.0)
			draw_colored_polygon(PackedVector2Array([m + Vector2(14, -14), m + Vector2(3, -9), m + Vector2(9, -3)]), c)
		"vague":
			for i in 3:
				draw_arc(m + Vector2(0, 8), 6.0 + 6.0 * i, PI * 1.12, PI * 1.88, 16, c if i == 2 else v, 3.0)
		"taille":
			draw_arc(m, 14.0, 0, TAU, 28, Color(c, 0.4), 1.5)
			draw_circle(m, 13.0 * clampf(valeur, 0.2, 1.0), v)
		"vitesse":
			for i in 4:
				var plein := i < roundi(valeur * 4.0)
				var a := m + Vector2(-14 + i * 7, -8)
				draw_polyline(PackedVector2Array([a, a + Vector2(7, 8), a + Vector2(0, 16)]), c if plein else Color(c, 0.25), 3.0)
		"rebond":
			draw_arc(m + Vector2(-8, 9), 8.0, PI, TAU, 14, v, 2.5)
			draw_arc(m + Vector2(6, 9), 6.0, PI, TAU, 14, v, 2.5)
			draw_circle(m + Vector2(11, 1), 4.5, c)
		"explosion":
			var pts := PackedVector2Array()
			for i in 16:
				pts.append(m + Vector2.from_angle(TAU * i / 16.0) * (15.0 if i % 2 == 0 else 7.5))
			draw_colored_polygon(pts, v)
			draw_circle(m, 4.5, c)
		"eventail":
			for a in [-0.55, 0.0, 0.55]:
				var d := Vector2.UP.rotated(a)
				draw_line(m + Vector2(0, 11), m + Vector2(0, 11) + d * 22.0, v, 2.5)
				draw_circle(m + Vector2(0, 11) + d * 22.0, 3.5, c)
