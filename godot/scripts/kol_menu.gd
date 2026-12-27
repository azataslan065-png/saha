# KOL İLE MENÜ GEZİNME (saha.html KOLNAV): çubuk / yön tuşları en yakın düğmeye geçer, A seç, B geri, LB/RB sekme, sağ çubuk kaydırır. Seçili öğe sarı çerçeveli.
extends CanvasLayer
var ana
var odak: Control
var aktif := false
var _yon := Vector2i.ZERO
var _tekrar := 0.0
var _once := {}
var _ciz: Control
func _ready():
	layer = 90; process_mode = Node.PROCESS_MODE_ALWAYS; _ciz = Control.new(); _ciz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _ciz.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_ciz)
	_ciz.draw.connect(func():
		if aktif and is_instance_valid(odak) and odak.is_visible_in_tree(): _ciz.draw_style_box(_kutu(), odak.get_global_rect().grow(4)))
static func _kutu() -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = Color(1, 0.85, 0.2, 0.08); s.border_color = Color("#ffd84a"); s.set_border_width_all(3); s.set_corner_radius_all(16); return s
func _input(e):
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_P, KEY_ESCAPE] and ana.oyun_acik and not (get_viewport().gui_get_focus_owner() is LineEdit) and not ana.hud.tus_dinle.is_valid():
		if get_tree().paused: ana._devam()
		else: ana.hud.yeniden_bas = true
	if e is InputEventKey and e.pressed and ana.hud and not ana.hud.tus_dinle.is_valid() and not (get_viewport().gui_get_focus_owner() is LineEdit or get_viewport().gui_get_focus_owner() is TextEdit):   # klavye: oklar gezer, Enter seçer, Esc geri
		var y: Vector2i = {KEY_UP: Vector2i(0, -1), KEY_DOWN: Vector2i(0, 1), KEY_LEFT: Vector2i(-1, 0), KEY_RIGHT: Vector2i(1, 0)}.get(e.physical_keycode, Vector2i.ZERO); var tm: String = {KEY_ENTER: "menuSec", KEY_KP_ENTER: "menuSec", KEY_ESCAPE: "menuGeri"}.get(e.physical_keycode, "")
		var k := _kapsam() if y != Vector2i.ZERO or (tm != "" and not e.echo) else null
		if k != null:
			if y != Vector2i.ZERO: _git(k, y)
			else: _bas(k, tm)
			get_viewport().set_input_as_handled()
	if aktif and (e is InputEventScreenTouch or (e is InputEventMouseButton and e.pressed)): aktif = false; odak = null; _ciz.queue_redraw()
func _notification(n):   # Android geri tuşu: pencereyi kapatır, maçı duraklatır / sürdürür, ana menüde çıkışı sorar
	if n != NOTIFICATION_WM_GO_BACK_REQUEST or ana == null: return
	if get_tree().paused and ana.oyun_acik: ana._devam(); return
	if ana.oyun_acik: ana.hud.yeniden_bas = true; return
	var k := _kapsam(); if k and _geri(k): return
	if ana.menu and ana.menu.is_visible_in_tree():
		if await ana.menu._onay("Çıkış", [], "SAHA kapatılsın mı?", "Kapat"): get_tree().quit()
	else: get_tree().quit()
func _geri(k: Node) -> bool:
	for b in _ogeler(k): if b is Button and (b.text.begins_with("✕") or b.text.begins_with("‹") or b.text in ["Vazgeç", "Kapat", "Devam et", "Hayır"]): b.pressed.emit(); return true
	return false
func _kapsam() -> Node:   # en üstteki açık katman, onun da en üstteki penceresi
	var en: CanvasLayer = null
	for c in ana.get_children():
		if c is CanvasLayer and c != self and c.visible and c.layer >= 6 and (en == null or c.layer > en.layer) and not _ogeler(c).is_empty(): en = c
	if en == null: return null
	var k: Node = en
	for tur in 6:
		var ust: Control = null; var n := k.get_child_count(); var ek := Vector2(get_viewport().get_visible_rect().size)
		for i in range(n - 1, -1, -1):
			var c = k.get_child(i)
			if c is Control and c.visible and c.size.x >= ek.x * 0.95 and c.size.y >= ek.y * 0.95 and not _ogeler(c).is_empty(): ust = c; break
		if ust == null: break
		k = ust
	return k
func _ogeler(k: Node) -> Array:
	return k.find_children("*", "Control", true, false).filter(func(c): return (c is BaseButton and not c.disabled or c is Slider or c is LineEdit) and c.is_visible_in_tree() and c.modulate.a > 0.05 and c.size.x > 3 and c.size.y > 3)
func _process(dt):
	var no: int = ana.hud.kol_no() if ana.hud else -1
	if no < 0: _ciz.queue_redraw(); return
	if ana.hud.kol_dinle != "": aktif = false; return
	if ana.hud.gec_bas:
		ana.hud.gec_bas = false
		for b in [ana._tek_gec, ana.toren._gec if ana.toren else null]: if is_instance_valid(b) and b.is_visible_in_tree() and not b.disabled: b.pressed.emit(); break
	var dr: bool = ana.hud._kol_basili(int(ana.hud.kol_harita.get("yen", -1)))
	if get_tree().paused and dr and not _once.get("yen", true) and ana.oyun_acik: ana._devam(); _once.yen = true; ana.hud._kol_once["yen"] = true; return
	_once["yen"] = dr
	var k := _kapsam()
	if k == null and aktif: aktif = false; odak = null; _ciz.queue_redraw()
	if k == null:
		for t in ana.hud.KOL_MENU: _once[t] = true
		return
	var j: Vector2 = ana.hud.kol_hareket(); var y := Vector2i.ZERO
	if j.length() > 0.5: y = Vector2i(signi(int(j.x * 10)), 0) if absf(j.x) > absf(j.y) else Vector2i(0, signi(int(j.y * 10)))
	if y != Vector2i.ZERO:
		_tekrar -= dt
		if y != _yon or _tekrar <= 0.0: _tekrar = 0.38 if y != _yon else 0.13; _git(k, y)
	_yon = y
	var kay := Input.get_joy_axis(no, 3)
	if absf(kay) > 0.25 and ana.hud.kol_hrk.cubuk != "sag":
		for s in k.find_children("*", "ScrollContainer", true, false): if s.is_visible_in_tree(): s.scroll_vertical += int(kay * 1100.0 * dt); break
	for t in ana.hud.KOL_MENU:
		var b: bool = ana.hud._kol_basili(int(ana.hud.kol_harita.get(t, -1)))
		if b and not _once.get(t, true): _bas(k, t)
		_once[t] = b
	if aktif: _ciz.queue_redraw()
func _git(k: Node, y: Vector2i):
	var L := _ogeler(k); if L.is_empty(): return
	if not is_instance_valid(odak) or not L.has(odak): odak = null
	if odak is Slider and y.x != 0: odak.value += y.x * maxf(odak.step, (odak.max_value - odak.min_value) / 20.0); return
	if odak == null:
		var son := _son; L.sort_custom(func(a, b): return a.get_global_rect().get_center().distance_squared_to(son) < b.get_global_rect().get_center().distance_squared_to(son)); _sec(L[0]); return
	var r := odak.get_global_rect(); var en: Control = null; var ep := 1e9
	for c in L:
		if c == odak: continue
		var q: Rect2 = c.get_global_rect(); var d := q.get_center() - r.get_center(); var ile: float = d.x * y.x + d.y * y.y
		if ile < 4.0: continue
		var yan: float = maxf(0.0, maxf(q.position.y - r.end.y, r.position.y - q.end.y)) if y.x != 0 else maxf(0.0, maxf(q.position.x - r.end.x, r.position.x - q.end.x))
		var p: float = ile + yan * 3.0 + (absf(d.y) if y.x != 0 else absf(d.x)) * 0.3
		if p < ep: ep = p; en = c
	if en: _sec(en)
var _son := Vector2(400, 200)
func _sec(c: Control):
	odak = c; aktif = true; var p := c.get_parent()
	while p:
		if p is ScrollContainer: p.ensure_control_visible(c)
		p = p.get_parent()
	(func(): if is_instance_valid(c): _son = c.get_global_rect().get_center()).call_deferred(); _ciz.queue_redraw()
func _bas(k: Node, t: String):
	match t:
		"menuSec":
			if not aktif or not is_instance_valid(odak) or not odak.is_visible_in_tree(): _git(k, Vector2i(0, 1)); return
			if odak is OptionButton: odak.select((odak.selected + 1) % odak.item_count); odak.item_selected.emit(odak.selected)
			elif odak is LineEdit: odak.grab_focus()
			elif odak is BaseButton and odak.toggle_mode: odak.button_pressed = not odak.button_pressed
			elif odak is BaseButton: odak.pressed.emit()
		"menuGeri":
			_geri(k)
		"sekmeSol", "sekmeSag":
			var m = ana.menu; if m == null or not m.is_visible_in_tree() or not m.is_ancestor_of(k) and k != m and not k.is_ancestor_of(m): return
			var S: Array = m.sekme_dugme.keys().filter(func(x): return m.sekme_dugme[x].visible); var i := S.find(m.sekme); m._ac(S[posmod((i if i >= 0 else 0) + (1 if t == "sekmeSag" else -1), S.size())]); odak = null
