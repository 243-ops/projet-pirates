extends Control
## Petite icône dessinée du règne : nourriture, or, savoir, moral, defense, amitie, ordre, ennemi.

const COULEURS := {"nourriture": Color(0.93, 0.74, 0.34), "or": Color(1.0, 0.82, 0.32), "savoir": Color(0.5, 0.78, 0.95), "moral": Color(0.95, 0.45, 0.42),
	"defense": Color(0.75, 0.8, 0.86), "amitie": Color(0.55, 0.85, 0.55), "ordre": Color(1.0, 0.84, 0.5), "ennemi": Color(0.68, 0.72, 0.76)}

var sorte := "or"
var plein := true


static func creer(quoi: String, cote := 22.0) -> Control:
	var i: Control = load("res://scenes/ui/icone_regne.gd").new()
	i.sorte = quoi
	i.custom_minimum_size = Vector2.ONE * cote
	i.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return i


func _draw() -> void:
	var r := minf(size.x, size.y) * 0.5
	var c: Color = COULEURS[sorte]
	var ombre := c.darkened(0.45)
	draw_set_transform(size * 0.5, 0.0, Vector2.ONE * r)
	match sorte:
		"nourriture":
			draw_line(Vector2(0, 0.95), Vector2(0, -0.5), ombre, 0.12, true)
			for k in 3:
				for s in [-1.0, 1.0]:
					var p := Vector2(s * 0.3, 0.35 - k * 0.42)
					draw_colored_polygon([p + Vector2(-s * 0.3, 0.22), p + Vector2(s * 0.08, 0.05), p + Vector2(s * 0.16, -0.34), p + Vector2(-s * 0.2, -0.12)], c)
			draw_colored_polygon([Vector2(0, -1.0), Vector2(0.17, -0.7), Vector2(0, -0.4), Vector2(-0.17, -0.7)], c)
		"or":
			draw_circle(Vector2.ZERO, 0.9, ombre, true, -1.0, true)
			draw_circle(Vector2.ZERO, 0.78, c, true, -1.0, true)
			draw_arc(Vector2.ZERO, 0.52, 0, TAU, 24, ombre, 0.1, true)
			draw_line(Vector2(0, -0.28), Vector2(0, 0.28), ombre, 0.16, true)
		"savoir":
			for s in [-1.0, 1.0]:
				draw_colored_polygon([Vector2(0, -0.45), Vector2(s * 0.5, -0.68), Vector2(s * 0.95, -0.5), Vector2(s * 0.95, 0.55), Vector2(s * 0.5, 0.38), Vector2(0, 0.65)], c if s < 0 else c.darkened(0.18))
			draw_line(Vector2(0, -0.45), Vector2(0, 0.65), ombre, 0.1, true)
			for k in 2:
				draw_line(Vector2(-0.75, -0.25 + k * 0.3), Vector2(-0.25, -0.15 + k * 0.3), ombre, 0.08, true)
		"moral":
			var p := PackedVector2Array()
			for k in 28:
				var a := TAU * k / 28.0
				p.append(Vector2(0.92 * pow(sin(a), 3.0), -(0.75 * cos(a) - 0.3 * cos(2.0 * a) - 0.12 * cos(3.0 * a) - 0.06 * cos(4.0 * a)) - 0.05))
			draw_colored_polygon(p, c)
		"defense":
			draw_colored_polygon([Vector2(-0.75, -0.75), Vector2(0, -0.95), Vector2(0.75, -0.75), Vector2(0.7, 0.15), Vector2(0.4, 0.62), Vector2(0, 0.95), Vector2(-0.4, 0.62), Vector2(-0.7, 0.15)], c)
			draw_colored_polygon([Vector2(0, -0.72), Vector2(0.54, -0.58), Vector2(0.5, 0.1), Vector2(0, 0.68)], ombre)
		"amitie":
			for s in [-1.0, 1.0]:
				draw_line(Vector2(s * 0.3, 0.9), Vector2(s * 0.3, -0.85), ombre, 0.1, true)
				draw_colored_polygon([Vector2(s * 0.3, -0.85), Vector2(s * 0.95, -0.6), Vector2(s * 0.3, -0.2)], c)
		"ordre":
			draw_colored_polygon([Vector2(-0.8, -0.6), Vector2(0.8, -0.6), Vector2(0.8, 0.55), Vector2(-0.8, 0.55)], c if plein else Color(c, 0.18))
			if plein:
				draw_circle(Vector2(0.25, 0.3), 0.3, Color(0.7, 0.12, 0.1), true, -1.0, true)
				draw_line(Vector2(-0.55, -0.3), Vector2(0.5, -0.3), ombre, 0.1, true)
				draw_line(Vector2(-0.55, 0.0), Vector2(-0.1, 0.0), ombre, 0.1, true)
		"ennemi":
			draw_arc(Vector2(0, 0.1), 0.55, 0.0, PI, 16, c, 0.18, true)
			draw_line(Vector2(0, -0.75), Vector2(0, 0.65), c, 0.18, true)
			draw_line(Vector2(-0.4, -0.35), Vector2(0.4, -0.35), c, 0.16, true)
