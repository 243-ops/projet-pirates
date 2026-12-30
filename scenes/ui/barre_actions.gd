extends Control
## La barre d'actions en bas de l'écran : arme, roulade, défense, puis les règles du pouvoir
## (1 à 9) et la jauge de Déferlante (X). Chaque case montre sa touche, son icône et sa valeur ; elle s'assombrit pendant la recharge.

const Manette = preload("res://scripts/manette.gd")
const CASE := 48.0
const ECART := 12.0
const OR := Color(0.95, 0.76, 0.38)
const FOND := Color(0.05, 0.065, 0.1, 0.72)

var police: Font = preload("res://assets/polices/texte.ttf")


func _process(_delta: float) -> void:
	var joueur := get_tree().get_first_node_in_group("joueur")
	visible = joueur != null and not joueur.en_bateau and not GameState.en_dialogue and not joueur.faconnage.actif
	queue_redraw()


func _draw() -> void:
	var j := get_tree().get_first_node_in_group("joueur")
	if j == null:
		return
	var p = j.pouvoir if GameState.has_fruit else null
	var cases := [
		{"touche": Manette.nom_bouton(JOY_BUTTON_X) if Manette.active else "F", "icone": "arme", "attente": j.recharge_arme / 0.6, "actif": true, "texte": "%d/3" % (j.coup + 1) if j.temps_coup > 0.0 else ""},
		{"touche": Manette.nom_bouton(JOY_BUTTON_B) if Manette.active else "Ctrl", "icone": "roulade", "attente": 0.0, "actif": j.garde >= 20.0, "texte": ""},
	]
	if p and Manette.active:
		cases.append({"touche": Manette.nom_bouton(JOY_BUTTON_Y), "icone": ["boule", "lance", "vague", "couronne", "pluie"][p.forme], "attente": j.recharge_pouvoir / j.recharge_totale, "actif": true, "texte": "Pouvoir"})
	if p:
		cases.append({"touche": Manette.nom_gachette(JOY_AXIS_TRIGGER_LEFT) if Manette.active else "Droit", "icone": "defense", "attente": 0.0, "actif": j.garde >= 25.0, "texte": String(p.defense)})
		cases.append({"espace": true})
		cases.append({"touche": "Gauche" if Manette.active else "X", "icone": "deferlante", "valeur": j.deferlante / 100.0 if j.deferlante_active <= 0.0 else j.deferlante_active / j.DUREE_DEFERLANTE,
			"actif": j.deferlante >= 100.0 or j.deferlante_active > 0.0, "texte": "Déferl."})
		cases.append({"espace": true, "regles": true})
		var touche := 0
		for id in p.REGLES:
			touche += 1
			var valeur = p.get(id)
			var c := {"touche": Manette.nom_court(StringName("regle_" + id)) if Manette.active else str(touche), "regle": true, "icone": id, "choix": int(valeur), "texte": p.nom_valeur(id, valeur), "actif": true}
			match id:
				"forme":
					c["icone"] = ["boule", "lance", "vague", "couronne", "pluie"][p.forme]
					c["attente"] = j.recharge_pouvoir / j.recharge_totale
				"taille":
					c["valeur"] = p.taille / 2.0
				"vitesse":
					c["valeur"] = p.vitesse / 40.0
				_:
					c["actif"] = int(valeur) != 0
					if not c["actif"]:
						c["texte"] = p.REGLES[id]["nom"]
						c["bloque"] = not p.REGLES[id]["valeurs"].any(func(v): return v[2] != "" and p.est_connue(v[2]))
			cases.append(c)
	var largeur := 0.0
	for c in cases:
		largeur += (70.0 if Manette.active and c.has("regles") else 16.0) if c.has("espace") else CASE + ECART
	var x := (size.x - largeur) / 2.0
	var teinte: Color = p.couleur if p else OR
	for c in cases:
		if c.has("espace"):
			if Manette.active and c.has("regles"):
				# À la manette, les règles se changent en gardant LB enfoncé.
				var blanc := Color.WHITE if Manette.regles_tenues else Color(1, 0.95, 0.85, 0.75)
				var lb := Manette.nom_bouton(JOY_BUTTON_LEFT_SHOULDER) + " +"
				draw_string_outline(police, Vector2(x, CASE * 0.5 + 7), lb, HORIZONTAL_ALIGNMENT_CENTER, 58, 19, 6, Color(0, 0, 0, 0.8))
				draw_string(police, Vector2(x, CASE * 0.5 + 7), lb, HORIZONTAL_ALIGNMENT_CENTER, 58, 19, blanc)
				x += 54.0
			x += 16.0
			continue
		_case(Vector2(x, 0), c, teinte)
		x += CASE + ECART


func _case(o: Vector2, c: Dictionary, teinte: Color) -> void:
	var bloque: bool = c.get("bloque", false)
	var actif: bool = c["actif"] and not bloque
	var boite := StyleBoxFlat.new()
	boite.bg_color = FOND
	boite.set_corner_radius_all(8)
	boite.set_border_width_all(2)
	boite.border_color = Color(teinte if c.has("regle") else OR, 0.95 if actif else 0.25) if not (c.has("regle") and Manette.regles_tenues) else Color.WHITE
	draw_style_box(boite, Rect2(o, Vector2.ONE * CASE))
	var m := o + Vector2.ONE * CASE * 0.5
	var couleur := Color(1, 0.97, 0.9, 1.0 if actif else 0.35)
	if bloque:
		draw_arc(m + Vector2(0, -3), 6.0, PI, TAU, 12, couleur, 2.5)
		draw_rect(Rect2(m + Vector2(-9, -3), Vector2(18, 13)), couleur)
	else:
		_icone(c["icone"], m, couleur, teinte, float(c.get("valeur", 0.5)), int(c.get("choix", 0)))
	var attente := clampf(float(c.get("attente", 0.0)), 0.0, 1.0)
	if attente > 0.0:
		draw_rect(Rect2(o + Vector2(2, 2 + (CASE - 4) * (1.0 - attente)), Vector2(CASE - 4, (CASE - 4) * attente)), Color(0, 0, 0, 0.5))
	var touche: String = c["touche"]
	var l := maxf(18.0, police.get_string_size(touche, 0, -1, 13).x + 8.0)
	draw_rect(Rect2(o + Vector2(-4, -6), Vector2(l, 16)), Color(0.93, 0.87, 0.74))
	draw_string(police, o + Vector2(-4, 7), touche, HORIZONTAL_ALIGNMENT_CENTER, l, 13, Color(0.12, 0.08, 0.05))
	var texte := String(c["texte"])
	draw_string_outline(police, o + Vector2(-8, CASE + 14), texte, HORIZONTAL_ALIGNMENT_CENTER, CASE + 16, 13, 5, Color(0, 0, 0, 0.8))
	draw_string(police, o + Vector2(-8, CASE + 14), texte, HORIZONTAL_ALIGNMENT_CENTER, CASE + 16, 13, Color(1, 0.95, 0.85, 0.9 if actif else 0.55))


func _icone(nom: String, m: Vector2, c: Color, teinte: Color, valeur: float, choix := 0) -> void:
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
		"couronne":
			draw_circle(m, 4.0, c)
			for i in 8:
				var d := Vector2.from_angle(TAU * i / 8.0)
				draw_line(m + d * 7.0, m + d * 14.0, v, 3.0)
		"pluie":
			for i in 3:
				var o := m + Vector2(-9 + 9 * i, -13 + 5 * (i % 2))
				draw_line(o, o + Vector2(0, 14), v, 3.0)
				draw_circle(o + Vector2(0, 16), 3.5, c)
		"trajectoire":
			match choix:
				1:
					draw_arc(m, 11.0, 0, TAU, 24, v, 2.0)
					draw_line(m + Vector2(-15, 0), m + Vector2(-6, 0), c, 2.0)
					draw_line(m + Vector2(6, 0), m + Vector2(15, 0), c, 2.0)
					draw_line(m + Vector2(0, -15), m + Vector2(0, -6), c, 2.0)
					draw_line(m + Vector2(0, 6), m + Vector2(0, 15), c, 2.0)
				2:
					draw_arc(m + Vector2(2, 0), 9.0, -PI / 2, PI / 2, 14, v, 3.0)
					draw_line(m + Vector2(2, -9), m + Vector2(-11, -9), v, 3.0)
					draw_line(m + Vector2(2, 9), m + Vector2(-6, 9), v, 3.0)
					draw_colored_polygon(PackedVector2Array([m + Vector2(-14, 9), m + Vector2(-5, 3), m + Vector2(-5, 15)]), c)
				3:
					draw_arc(m, 13.0, 0, TAU, 28, Color(c, 0.5), 1.5)
					draw_circle(m, 4.0, c)
					for i in 3:
						draw_circle(m + Vector2.from_angle(TAU * i / 3.0) * 13.0, 4.0, v)
				_:
					draw_line(m + Vector2(-13, 0), m + Vector2(8, 0), v, 3.0)
					draw_colored_polygon(PackedVector2Array([m + Vector2(15, 0), m + Vector2(5, -6), m + Vector2(5, 6)]), c)
		"trace":
			if choix == 2:
				for i in 4:
					var d := Vector2.from_angle(TAU * (i + 0.5) / 4.0)
					draw_colored_polygon(PackedVector2Array([m + d * 15.0, m + d.rotated(0.7) * 5.0, m + d.rotated(-0.7) * 5.0]), v)
			else:
				draw_set_transform(m + Vector2(0, 5), 0.0, Vector2(1.0, 0.45))
				draw_circle(Vector2.ZERO, 14.0, v)
				draw_arc(Vector2.ZERO, 9.0, 0, TAU, 20, c, 2.0)
				draw_set_transform(Vector2.ZERO)
		"declencheur":
			if choix == 2:
				draw_line(m + Vector2(-14, 10), m + Vector2(14, 10), c, 2.5)
				draw_colored_polygon(PackedVector2Array([m + Vector2(0, -13), m + Vector2(8, 8), m + Vector2(-8, 8)]), v)
			else:
				draw_arc(m, 13.0, -PI / 2, PI, 24, v, 3.5)
				draw_circle(m, 5.0, c)
		"deferlante":
			draw_circle(m, 15.0 * sqrt(clampf(valeur, 0.0, 1.0)), Color(v, 0.55))
			draw_arc(m, 15.0, -PI / 2, -PI / 2 + TAU * valeur, 28, v, 3.0)
			draw_colored_polygon(PackedVector2Array([m + Vector2(3, -12), m + Vector2(-7, 2), m + Vector2(-1, 2), m + Vector2(-3, 12), m + Vector2(7, -3), m + Vector2(1, -3)]), c)
		"taille":
			draw_arc(m, 14.0, 0, TAU, 28, Color(c, 0.4), 1.5)
			draw_circle(m, 13.0 * clampf(valeur, 0.2, 1.0), v)
		"vitesse":
			for i in 4:
				var plein := i < roundi(valeur * 4.0)
				var a := m + Vector2(-14 + i * 7, -8)
				draw_polyline(PackedVector2Array([a, a + Vector2(7, 8), a + Vector2(0, 16)]), c if plein else Color(c, 0.25), 3.0)
		"rebondit":
			draw_arc(m + Vector2(-8, 9), 8.0, PI, TAU, 14, v, 2.5)
			draw_arc(m + Vector2(6, 9), 6.0, PI, TAU, 14, v, 2.5)
			draw_circle(m + Vector2(11, 1), 4.5, c)
		"explose":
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
