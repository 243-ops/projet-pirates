extends Control
## Sous la boussole : quatre petites ancres d'airain qui s'allument une à une avec l'alerte de l'Amirauté,
## ou un pavillon marchand quand le joueur se cache. Invisible quand tout est calme.

const CLAIR := Color(1.0, 0.76, 0.38)
const ETEINT := Color(0.1, 0.09, 0.1, 0.6)
var _niveau := -1
var _faux := false
var _vu := 0.0
var _part := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	position = Vector2(-90, 74)
	size = Vector2(180, 34)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate.a = 0.0


func _process(delta: float) -> void:
	var a := get_tree().get_first_node_in_group("amiraute")
	if a == null:
		return
	var n: int = a.niveau_alerte()
	var utile: bool = n > 0 or a.faux_pavillon
	modulate.a = move_toward(modulate.a, 1.0 if utile else 0.0, delta * 2.0)
	if n > _niveau and _niveau >= 0:
		_vu = 1.0
	_vu = maxf(_vu - delta * 1.5, 0.0)
	var part: float = a.alerte
	if n != _niveau or a.faux_pavillon != _faux or _vu > 0.0 or absf(part - _part) > 0.5:
		_niveau = n
		_faux = a.faux_pavillon
		_part = part
		queue_redraw()


func _draw() -> void:
	for i in 4:
		var c := Vector2(36 + 36 * i, 16)
		var plein := i < _niveau
		var t := 1.0 + (0.35 * _vu if i == _niveau - 1 else 0.0)
		draw_circle(c, 13.0 * t, Color(0.05, 0.04, 0.05, 0.55), true, -1.0, true)
		var teinte := CLAIR if plein else ETEINT
		if plein and _niveau >= 3:
			teinte = Color(1.0, 0.5, 0.28)
		draw_line(c + Vector2(0, -6) * t, c + Vector2(0, 8) * t, teinte, 2.4 * t, true)
		draw_line(c + Vector2(-4, -3) * t, c + Vector2(4, -3) * t, teinte, 2.0 * t, true)
		draw_arc(c + Vector2(0, 1) * t, 7.0 * t, 0.2, PI - 0.2, 14, teinte, 2.4 * t, true)
		draw_arc(c + Vector2(0, -8) * t, 2.0 * t, 0, TAU, 10, teinte, 1.4 * t, true)
	if _faux:
		# Le pavillon marchand, à droite des ancres.
		draw_line(Vector2(172, 2), Vector2(172, 32), Color(0.35, 0.24, 0.15), 2.5, true)
		draw_rect(Rect2(173, 4, 22, 7), Color(0.82, 0.72, 0.5))
		draw_rect(Rect2(173, 11, 22, 7), Color(0.16, 0.3, 0.4))
