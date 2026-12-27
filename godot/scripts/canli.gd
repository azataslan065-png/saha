# GERÇEK ZAMANLI VERİTABANI (adım 12; saha.html fbDb.ref().on('value') / .set() karşılığı)
# Firebase Realtime Database REST akışı (Server-Sent Events): "put" / "patch" olayları yerel kopyaya işlenir, her değişimde
# `degisti(veri)` yayılır. Yazıcı tek bir kalıcı HTTPS bağlantısı kullanır; önceki yazı onaylanmadan yenisi gelirse eskisi atlanır
# (saha.html YAZMA KUYRUĞU: hatta en çok bir paket, gecikme birikmez).
extends Node

class Dinleyici extends Node:
	signal degisti(veri)
	signal koptu(neden: String)
	var host := ""
	var yol := ""                  # /test/sahaOdalar/x/net/durum.json?auth=...
	var veri = null
	var _c := HTTPClient.new()
	var _tampon := PackedByteArray()
	var _durum := 0                # 0 bağlanıyor, 1 istek gönderildi, 2 akış
	var _deneme := 0.0
	var acik := true
	var yenile := Callable()       # yol → güncel kimlik belgesiyle yol

	var _port := 443
	var _tls := true
	func baslat(tam_url: String):
		_tls = tam_url.begins_with("https://")
		var u := tam_url.trim_prefix("https://").trim_prefix("http://")
		host = u.get_slice("/", 0); yol = u.substr(host.length())
		_port = 443 if _tls else 80
		if host.contains(":"): _port = int(host.get_slice(":", 1)); host = host.get_slice(":", 0)
		_baglan()

	func _baglan():
		_c.close(); _tampon = PackedByteArray(); _durum = 0
		if _c.connect_to_host(host, _port, TLSOptions.client() if _tls else null) != OK: _deneme = 2.0

	func durdur():
		acik = false; _c.close(); queue_free()

	func _process(dt: float):
		if not acik: return
		if _deneme > 0.0:
			_deneme -= dt
			if _deneme <= 0.0: _baglan()
			return
		_c.poll()
		match _c.get_status():
			HTTPClient.STATUS_CONNECTED:
				if _durum == 0:
					if yenile.is_valid(): yol = yenile.call(yol)
					_c.request(HTTPClient.METHOD_GET, yol, ["Accept: text/event-stream"]); _durum = 1
				elif _durum == 2:
					_durum = 0   # akış bitti: yeniden iste
			HTTPClient.STATUS_BODY:
				if _durum == 1:
					var kod := _c.get_response_code()
					if kod == 307 or kod == 302:   # Firebase akışı başka sunucuya yönlendirebilir
						var h := _c.get_response_headers_as_dictionary()
						var yer := String(h.get("Location", h.get("location", "")))
						if yer != "": baslat(yer); return
					if kod != 200:
						emit_signal("koptu", "HTTP %d" % kod); _deneme = 3.0; _c.close(); return
					_durum = 2
				var geldi := false
				for n in 200:   # bekleyen bütün parçalar aynı karede okunur (kare başına tek parça okunurken yavaş cihazda gecikme birikiyordu)
					var parca := _c.read_response_body_chunk()
					if parca.is_empty(): break
					_tampon.append_array(parca); geldi = true
					_c.poll()
					if _c.get_status() != HTTPClient.STATUS_BODY: break
				if geldi: _isle()
			HTTPClient.STATUS_DISCONNECTED, HTTPClient.STATUS_CONNECTION_ERROR, HTTPClient.STATUS_CANT_CONNECT, HTTPClient.STATUS_CANT_RESOLVE, HTTPClient.STATUS_TLS_HANDSHAKE_ERROR:
				_deneme = 1.5

	func _isle():
		while true:
			var i := -1
			var a := _tampon.find(10)
			while a >= 0 and a + 1 < _tampon.size():
				if _tampon[a + 1] == 10: i = a; break
				a = _tampon.find(10, a + 1)
			if i < 0: return
			var blok := _tampon.slice(0, i).get_string_from_utf8(); _tampon = _tampon.slice(i + 2)
			var olay := ""; var data := ""
			for satir in blok.split("\n"):
				if satir.begins_with("event:"): olay = satir.substr(6).strip_edges()
				elif satir.begins_with("data:"): data += satir.substr(5).strip_edges()
			match olay:
				"put", "patch":
					var j = JSON.parse_string(data)
					if j is Dictionary: _uygula(String(j.get("path", "/")), j.get("data"), olay == "patch"); emit_signal("degisti", veri)
				"cancel", "auth_revoked":
					emit_signal("koptu", olay); _deneme = 2.0; _c.close()

	func _birlestir(hedef: Dictionary, d: Dictionary):
		for k in d:
			if d[k] == null: hedef.erase(k)
			else: hedef[k] = d[k]

	func _uygula(p: String, d, yama: bool):
		var parcalar := p.split("/", false)
		if parcalar.is_empty():
			if yama and veri is Dictionary and d is Dictionary:
				_birlestir(veri, d)
			else: veri = d
			return
		if not (veri is Dictionary): veri = {}
		var n: Dictionary = veri
		for i in parcalar.size() - 1:
			var k := parcalar[i]
			if not (n.get(k) is Dictionary): n[k] = {}
			n = n[k]
		var son := parcalar[-1]
		if yama and d is Dictionary:
			if not (n.get(son) is Dictionary): n[son] = {}
			_birlestir(n[son], d)
		elif d == null: n.erase(son)
		else: n[son] = d

# Tek bağlantılı hızlı yazıcı: PUT / PATCH / DELETE. `bekliyor` iken yeni yazı istenirse en son istek saklanır ve sıra gelince o gönderilir.
class Yazici extends Node:
	var host := ""
	var _c := HTTPClient.new()
	var _kuyruk := []            # [yontem, yol, govde]
	var _gonderildi := false
	var _yanit_bekle := 0.0
	var son_rtt := 0.0
	var son_kod := 0
	var _ayrildi := false
	var _bas := 0

	var _port := 443
	var _tls := true
	func baslat(db_url: String):
		_tls = db_url.begins_with("https://")
		host = db_url.trim_prefix("https://").trim_prefix("http://")
		_port = 443 if _tls else 80
		if host.contains(":"): _port = int(host.get_slice(":", 1)); host = host.get_slice(":", 0)
		_bagla()

	func _bagla():
		_c.connect_to_host(host, _port, TLSOptions.client() if _tls else null)

	func yaz(yol: String, deger, yontem := HTTPClient.METHOD_PUT, atlanabilir := true):
		var g := JSON.stringify(deger)
		if atlanabilir:   # aynı yola bekleyen eski yazı varsa yenisiyle değiştir
			for q in _kuyruk:
				if q[1] == yol and q[0] == yontem: q[2] = g; return
		_kuyruk.append([yontem, yol, g])

	func _process(dt: float):
		_c.poll()
		var s := _c.get_status()
		if s == HTTPClient.STATUS_DISCONNECTED or s == HTTPClient.STATUS_CONNECTION_ERROR or s == HTTPClient.STATUS_CANT_CONNECT or s == HTTPClient.STATUS_TLS_HANDSHAKE_ERROR:
			_gonderildi = false; _bagla(); return
		if _gonderildi:
			_yanit_bekle += dt
			if s == HTTPClient.STATUS_REQUESTING or s == HTTPClient.STATUS_BODY: _ayrildi = true
			if s == HTTPClient.STATUS_BODY:
				_c.read_response_body_chunk()
			elif s == HTTPClient.STATUS_CONNECTED:   # request() durumu hemen REQUESTING yapar; sonraki poll'da CONNECTED = yanıt bitti
				_gonderildi = false; son_rtt = Time.get_ticks_msec() - _bas; son_kod = _c.get_response_code()
			if _yanit_bekle > 4.0: _gonderildi = false; _c.close()
			return
		if s == HTTPClient.STATUS_CONNECTED and not _kuyruk.is_empty():
			var q: Array = _kuyruk.pop_front()
			if _c.request(q[0], q[1], ["Content-Type: application/json"], q[2]) == OK:
				_gonderildi = true; _ayrildi = false; _yanit_bekle = 0.0; _bas = Time.get_ticks_msec()

var yazici: Yazici
var _veri: Node

func kur(veri_dugumu: Node):
	process_mode = Node.PROCESS_MODE_ALWAYS   # duraklatılmış maçta da dinler (bakım, zorunlu güncelleme)
	_veri = veri_dugumu
	yazici = Yazici.new(); add_child(yazici)
	yazici.baslat(_veri.DB)

func _yol(y: String) -> String:
	return _veri._u("/%s%s.json?auth=%s" % [_veri.ONEK, y, _veri._id_token])

# yol önek olmadan (ör. "sahaOdalar/ABC/net/durum")
func dinle(y: String) -> Dinleyici:
	var d := Dinleyici.new(); add_child(d)
	d.yenile = func(eski: String): var i := eski.find("auth="); return eski if i < 0 else eski.substr(0, i) + "auth=" + _veri._id_token
	d.baslat(_veri.DB + _yol(y))
	return d

func yaz(y: String, deger, atlanabilir := true):
	yazici.yaz(_yol(y), deger, HTTPClient.METHOD_PUT, atlanabilir)

func guncelle(y: String, deger: Dictionary):
	yazici.yaz(_yol(y), deger, HTTPClient.METHOD_PATCH, false)

func sil(y: String):
	yazici.yaz(_yol(y), null, HTTPClient.METHOD_DELETE, false)
