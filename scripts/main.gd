extends Control
## Time Agent Reborn: menu, partita sul cono del tempo in 3D, avversari del computer, partita online
## (Firebase), salvataggi, tutorial guidato, consigli, regolamento completo e replay finale continuo.

const T := preload("res://scripts/dati_tessere.gd")
const D := preload("res://scripts/dati.gd")

const NOTTE := Color("04050d")
const PANNELLO := Color(0.05, 0.07, 0.17, 0.93)
const PANNELLO2 := Color("142050")
const CIANO := Color("5ff3ff")
const CIANO2 := Color("a6f7ff")
const VIOLA := Color("8f6bff")
const ORO := Color("ffd36b")
const TESTO := Color("e6ecff")
const GRIGIO := Color("8f9cc4")
const ROSSO := Color("ff4d6d")
const VERDE := Color("49e39a")
const BTN_AZIONE := Color("1d3f9e")
const BTN_FINE := Color("6a2a8a")

var font_t: Font      # Orbitron (titoli)
var font_b: Font      # Exo 2 (testi)
var font_m: Font      # Exo 2 semigrassetto
var radice: Control
var contenitore: SubViewportContainer
var sv: SubViewport
var tavolo: Tavolo3D
var rete: Rete
var schermo := "menu"
var sporco := true
var par := {}

# impostazioni della nuova partita
var scenario := "6"
var posti_cfg: Array = []      # {"nome", "tipo": umano/ia/casa}
var velocita := 1.0            # 1 normale, 0.5 lenta, 2 veloce

# partita
var R: Regole
var ia: IA
var azioni: Array = []
var seme := 0
var gioc_cfg: Array = []
var variante := 0              # variante del tema scelta nella nuova partita
var vista := -1                # razza di cui si mostrano le conoscenze
var sel_unita := -1
var sel_nodo := -999
var attesa := 0.0
var overlay := ""
var overlay_dati := {}
var banner := ""
var banner_t := 0.0
var consiglio := ""
var salvato := ""
var versione := 0
var replay := {}
var tutorial := false
var tut_visti := {}
var tut_testo := ""
var tut_intro := -1
var tut_passo := 0          # passo corrente del tutorial guidato
var tut_coda := []          # spiegazioni in attesa (la partita si ferma finché non si preme Continua)
var tut_cons := ""          # consiglio mostrato nella guida
var tut_nascosta := false
var pv_vis := {}
var lab_replay: Label
var duelli := []            # ricerche e combattimenti da mostrare nel pannello destro, uno alla volta
var duello_t0 := 0
const DUELLO_DURATA := 3600

## operativi di una razza in un nodo (dopo l'azione)
func _quanti(n: int, r: int) -> int:
	return R.unita_in(n, r).size()

func _duello(d: Dictionary) -> void:
	if not replay.is_empty():
		return
	if duelli.is_empty():
		duello_t0 = Time.get_ticks_msec()
	duelli.append(d)
	sporco = true            # punti vittoria mostrati dall'istogramma (animazione)
var pagina_regole := 0
var capitolo := 0
var passa_a := -1
var visto_da := -1
var ultimo_qg := ""
var dadi_ultimi := ""

# online
var stanza_posti := {}
var ospite := false
var ospite_codice := ""
var ospite_nome := ""
var ospite_stato := ""
var ospite_slot := -1
var inviato := false

func _ready() -> void:
	font_t = load("res://assets/font/Orbitron.ttf")
	font_b = load("res://assets/font/Exo2.ttf")
	var fv := FontVariation.new()
	fv.base_font = font_b
	fv.variation_embolden = 0.6
	font_m = fv
	(font_t as FontFile).fallbacks = [font_b]
	var th := Theme.new()
	th.default_font = font_b
	th.default_font_size = 19
	theme = th
	contenitore = SubViewportContainer.new()
	contenitore.stretch = true
	contenitore.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(contenitore)
	sv = SubViewport.new()
	sv.msaa_3d = Viewport.MSAA_2X
	sv.handle_input_locally = false
	contenitore.add_child(sv)
	tavolo = Tavolo3D.new()
	sv.add_child(tavolo)
	tavolo.cliccato.connect(_clic_tavolo)
	contenitore.gui_input.connect(func(e):
		if schermo == "partita" and tavolo.R != null and tavolo.ingresso(e):
			contenitore.accept_event())
	radice = Control.new()
	radice.set_anchors_preset(Control.PRESET_FULL_RECT)
	radice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(radice)
	rete = Rete.new()
	add_child(rete)
	rete.evento.connect(_evento)
	par = rete.parametri()
	for a in OS.get_cmdline_user_args():
		if a.contains("="):
			par[a.get_slice("=", 0)] = a.get_slice("=", 1)
		else:
			par[a] = "1"
	salvato = rete.carica("timeagent_salvato") if rete.web else _leggi_file("user://salvato.json")
	posti_cfg = []
	_adatta_posti()
	if par.has("s"):
		ospite_codice = str(par["s"]).to_upper().left(4)
		ospite_nome = rete.carica("timeagent_nome")
		schermo = "entra"
	if rete.web:
		rete.inizia()
	get_viewport().size_changed.connect(_cambio_dimensioni)
	_cambio_dimensioni()
	if par.has("prova"):
		_prova.call_deferred(str(par["prova"]))

var telefono := false     # schermo piccolo (smartphone): impaginazione compatta con il pannello a schede
var tel_scheda := "azioni" # scheda aperta nel pannello in basso (telefono)
var tel_chiuso := false    # pannello del telefono ridotto per vedere tutto il tavolo

func _cambio_dimensioni() -> void:
	var fin := get_window()
	var dim := fin.size
	# dimensioni in punti CSS: su un telefono il lato corto è sotto i 560 punti
	var scala := maxf(1.0, DisplayServer.screen_get_scale())
	var css := Vector2(dim) / scala
	telefono = minf(css.x, css.y) < 560.0 or par.has("telefono")
	var voluta := Vector2i(1000, 1500) if dim.y > dim.x * 1.05 else Vector2i(1600, 1000)
	if telefono:
		# larghezza logica fissa (testi leggibili), altezza secondo le proporzioni dello schermo
		if dim.y >= dim.x:
			voluta = Vector2i(540, int(540.0 * dim.y / maxf(1.0, dim.x)))
		else:
			voluta = Vector2i(int(560.0 * dim.x / maxf(1.0, dim.y)), 560)
	if fin.content_scale_size != voluta:
		fin.content_scale_size = voluta
	sporco = true

func _leggi_file(p: String) -> String:
	if not FileAccess.file_exists(p):
		return ""
	return FileAccess.get_file_as_string(p)

func _scrivi_file(p: String, t: String) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	if f:
		f.store_string(t)

# ============================================================================ ciclo

func _process(d: float) -> void:
	if not duelli.is_empty() and Time.get_ticks_msec() - duello_t0 > int(DUELLO_DURATA / velocita):
		duelli.pop_front()
		duello_t0 = Time.get_ticks_msec()
		sporco = true
	if banner_t > 0.0:
		banner_t -= d
		if banner_t <= 0.0:
			banner = ""
			sporco = true
	if par.has("autotut") and tutorial and not tut_coda.is_empty():
		tut_coda.clear()
		sporco = true
	if not replay.is_empty():
		_passo_replay(d)
	elif schermo == "partita" and not ospite and R != null and overlay == "" and passa_a < 0 and tut_intro < 0:
		_controllo(d)
	if sporco:
		sporco = false
		_ridisegna()

func tipo_razza(r: int) -> String:
	if R == null or r < 0:
		return ""
	return str(R.S["gioc"][R.giocatore_di(r)]["tipo"])

## il computer decide quando tocca a una sua razza
func _controllo(d: float) -> void:
	if bool(R.S["fine"]):
		return
	var cd := R.chi_decide()
	var r := int(cd[0])
	if r < 0:
		return
	var tipo := tipo_razza(r)
	# per gli umani: l'opposizione dei compagni di squadra è automatica, il mantenimento iniziale anche
	if tipo != "ia" and not par.has("autoumano"):
		if cd[1] == "opposizione" and R.stessa_squadra(r, R.razza_attiva()):
			_esegui({"a": "opp", "n": int(R.richiesta_opposizione()[0]), "r": r, "si": false})
		return
	attesa += d
	var pausa := 0.55 / velocita
	if cd[1] == "opposizione":
		pausa = 0.25 / velocita
	if not duelli.is_empty():
		return
	if tutorial:
		pausa += 0.25
		if not tut_coda.is_empty():
			return
	if attesa < pausa:
		return
	attesa = 0.0
	var a := ia.decidi()
	if a.is_empty():
		return
	if not _esegui(a):
		var ripiego := {"qg:mantieni": "fine_qg", "gioco:movimento": "fine_mov", "gioco:scontri": "fine_scontri", "gioco:modifiche": "fine_turno"}
		if ripiego.has(cd[1]):
			_esegui({"a": ripiego[cd[1]]})

## applica un'azione alla partita vera (solo chi tiene la partita)
func _esegui(a: Dictionary) -> bool:
	R.eventi_ui.clear()
	var prima := {}
	for id in tavolo.pedine:
		prima[id] = tavolo.pedine[id].position
	var razza := R.razza_attiva()
	var decisore := int(R.chi_decide()[0])
	if not R.applica(a):
		return false
	azioni.append(a)
	if tutorial and decisore >= 0 and tipo_razza(decisore) == "umano":
		_tut_azione(str(a["a"]))
		if par.has("autoumano"):
			print("TUT passo ", tut_passo, " dopo ", a["a"], " turno ", R.S["turno"])
	versione += 1
	attesa = 0.0
	consiglio = ""
	_dopo_azione(prima)
	_salva()
	_pubblica()
	return true

func _dopo_azione(prima: Dictionary) -> void:
	_aggiorna_vista()
	tavolo.aggiorna(vista)
	if tutorial:
		_tut_spunti()
	for e in R.eventi_ui:
		match e["e"]:
			"viaggio":
				var id := int(e["id"])
				if tavolo.pedine.has(id):
					var p: Node3D = tavolo.pedine[id]
					var dest := p.position
					if prima.has(id):
						p.position = prima[id]
					tavolo.anima(id, [dest], 1.1 / velocita)
					tavolo.lampo(dest, D.COLORE[int(e["r"])], 0.8)
				rete.suono("viaggio")
			"muovi":
				var id2 := int(e["id"])
				if tavolo.pedine.has(id2):
					var p2: Node3D = tavolo.pedine[id2]
					var dest2 := p2.position
					var punti := []
					var via: Array = e["via"]
					for i in range(1, via.size() - 1):
						punti.append(tavolo.pos_nodo(int(via[i])) + Vector3(0, 0.12, 0))
					punti.append(dest2)
					if prima.has(id2):
						p2.position = prima[id2]
					tavolo.anima(id2, punti, (0.5 + 0.25 * punti.size()) / velocita)
				rete.suono("muovi")
			"gira":
				tavolo.lampo(tavolo.pos_nodo(int(e["h"])), CIANO, 1.0)
				rete.suono("gira")
			"girate_tutte":
				_banner("Il Viaggio nel Tempo sembrava scollegato: si girano tutte le tessere coperte.", 5.0)
			"cerca":
				var es: Dictionary = e["esito"]
				var testi := []
				for t in es["tiri"]:
					testi.append("%d+%d contro %d+%d %s" % [t["va"] - t["a"], t["a"], t["vb"] - t["b"], t["b"], "trovato" if t["ok"] else "nascosto"])
				dadi_ultimi = "Ricerca: " + ", ".join(testi)
				for t in es["tiri"]:
					_duello({"tipo": "RICERCA", "nodo": R.nome_nodo(int(e["n"])),
						"a": [int(t["rc"]), int(t["tc"]), "Ricerca", int(t["xa"]), int(t["a"]), _quanti(int(e["n"]), int(t["rc"]))],
						"b": [int(t["rb"]), int(t["tb"]), "Nascondersi", int(t["xb"]), int(t["b"]), _quanti(int(e["n"]), int(t["rb"]))],
						"esito": "TROVATO: ora si può attaccare" if t["ok"] else "NON TROVATO: resta nascosto",
						"buono": bool(t["ok"]), "regola": "Ricerca + dado almeno pari a nascondersi + dado"})
				rete.suono("trovato" if not es["trovati"].is_empty() else "dado")
			"attacco":
				var x: Dictionary = e["esito"]
				dadi_ultimi = "Attacco: %d+%d = %d contro difesa %d+%d = %d (%s)" % [x["ta"] - x["x"], x["x"], x["ta"], x["td"] - x["y"], x["y"], x["td"],
					{"distrutto": "bersaglio distrutto", "entrambi": "pareggio: distrutti entrambi", "nulla": "nessun effetto"}[x["esito"]]]
				tavolo.lampo(tavolo.pos_nodo(int(x["n"])), ROSSO if x["esito"] != "nulla" else GRIGIO, 1.2)
				_duello({"tipo": "COMBATTIMENTO", "nodo": R.nome_nodo(int(x["n"])),
					"a": [int(x["ra"]), int(x["ua"]), "Attacco", int(x["va"]), int(x["x"]), _quanti(int(x["n"]), int(x["ra"]))],
					"b": [int(x["rd"]), int(x["ud"]), "Difesa", int(x["vd"]), int(x["y"]), _quanti(int(x["n"]), int(x["rd"]))],
					"esito": {"distrutto": "DIFENSORE DISTRUTTO", "entrambi": "PAREGGIO: ELIMINATI ENTRAMBI", "nulla": "NESSUN EFFETTO: il difensore resiste"}[x["esito"]],
					"buono": x["esito"] != "nulla", "regola": "Attacco + dado più alto di difesa + dado; pari: muoiono entrambi"})
				rete.suono("colpo" if x["esito"] != "nulla" else "dado")
			"altera":
				tavolo.lampo(tavolo.pos_nodo(int(e["n"])), Color("#ff2d55") if e["inv"] else VERDE, 1.6)
				rete.suono("altera")
			"ruota":
				tavolo.lampo(tavolo.pos_nodo(int(e["n"])), VIOLA, 1.2)
				rete.suono("ruota")
			"ricerca":
				if tipo_razza(int(e["r"])) == "umano" or (ospite and int(e["r"]) == vista):
					rete.suono("trovato")
			"punti":
				_banner("Punti aggiornati: " + "; ".join(e["cambi"]) + ".", 5.0)
			"fine":
				rete.suono("fine")
				overlay = "fine"
	# selezioni non più valide
	if sel_unita >= 0 and R.unita(sel_unita).is_empty():
		sel_unita = -1
	_auto_mantieni()
	_tutorial_fase()
	sporco = true

## all'inizio del quartier generale di una razza umana gli operativi nel passato vengono mantenuti finché ci sono
## macchine del tempo libere (il giocatore può richiamarli)
func _auto_mantieni() -> void:
	if R.S["fase"] != "qg" or bool(R.S["fine"]):
		return
	var r := R.razza_attiva()
	var k := "%d_%d" % [int(R.S["turno"]), r]
	if ultimo_qg == k or tipo_razza(r) == "ia" or ospite:
		return
	ultimo_qg = k
	for u in R.S["unita"]:
		if int(u["r"]) == r and int(u["pos"]) != Regole.PRESENTE and not bool(u["mant"]) and R.tm_libere(r) > 0:
			if R.applica({"a": "mantieni", "u": int(u["id"]), "si": true}):
				azioni.append({"a": "mantieni", "u": int(u["id"]), "si": true})

## il punto di vista: la razza umana che sta decidendo (o l'unica umana)
func _aggiorna_vista() -> void:
	if R == null:
		return
	if ospite:
		vista = _razza_ospite()
		return
	var cd := R.chi_decide()
	var r := int(cd[0])
	var umane := []
	for rr in R.S["razze"]:
		if tipo_razza(rr) == "umano":
			umane.append(rr)
	if umane.is_empty():
		vista = -1
		return
	if r >= 0 and tipo_razza(r) == "umano":
		var giocatori_umani := {}
		for rr in umane:
			giocatori_umani[R.giocatore_di(rr)] = true
		if giocatori_umani.size() > 1 and vista >= 0 and R.giocatore_di(r) != R.giocatore_di(vista) and visto_da != R.giocatore_di(r):
			passa_a = R.giocatore_di(r)
		vista = r
	elif vista < 0 or not umane.has(vista):
		vista = umane[0]

func _razza_ospite() -> int:
	if R == null:
		return -1
	var cd := R.chi_decide()
	for g in R.S["gioc"].size():
		var gi: Dictionary = R.S["gioc"][g]
		if gi["tipo"] == "casa" and int(gi.get("slot", -1)) == ospite_slot:
			if int(cd[0]) >= 0 and gi["razze"].has(int(cd[0])):
				return int(cd[0])
			return int(gi["razze"][0])
	return -1

func _io_decido() -> bool:
	if R == null or bool(R.S["fine"]) or not replay.is_empty():
		return false
	var r := int(R.chi_decide()[0])
	if r < 0:
		return false
	if ospite:
		return R.S["gioc"][R.giocatore_di(r)]["tipo"] == "casa" and int(R.S["gioc"][R.giocatore_di(r)].get("slot", -1)) == ospite_slot and not inviato
	return tipo_razza(r) == "umano"

## manda un'azione: la esegue chi tiene la partita, oppure la spedisce alla stanza
func _manda(a: Dictionary) -> void:
	if ospite:
		if inviato:
			return
		inviato = true
		rete.atto(ospite_slot, "m", JSON.stringify(a))
		rete.suono("tocca")
		sporco = true
		return
	if not _esegui(a):
		_banner("Azione non permessa in questo momento.")

func _banner(t: String, durata := 4.0) -> void:
	banner = t
	banner_t = durata
	sporco = true

# ============================================================================ salvataggi e rete

func _pacchetto_salvataggio() -> String:
	return JSON.stringify({"seme": seme, "scenario": scenario, "gioc": gioc_cfg, "azioni": azioni, "tutorial": tutorial,
		"tut_passo": tut_passo, "tut_visti": tut_visti})

func _salva() -> void:
	if ospite or R == null or not replay.is_empty():
		return
	var j := "" if bool(R.S["fine"]) else _pacchetto_salvataggio()
	salvato = j
	if rete.web:
		rete.salva("timeagent_salvato", j)
		if versione % 6 == 0 or j == "":
			rete.salva_remoto(j)
	else:
		_scrivi_file("user://salvato.json", j)

## ricostruisce una partita dal seme e dalle azioni (salvataggi e replay)
func ricostruisci(j: String) -> Regole:
	var d = JSON.parse_string(j)
	if not d is Dictionary:
		return null
	var r := Regole.new()
	var g: Array = d["gioc"]
	r.nuova(str(d["scenario"]), g, int(d["seme"]))
	for a in d["azioni"]:
		var aa: Dictionary = _ripara(a)
		r.applica(aa)
	return r

func _ripara(x):
	if x is Dictionary:
		var o := {}
		for k in x:
			o[k] = _ripara(x[k])
		return o
	if x is Array:
		var l := []
		for v in x:
			l.append(_ripara(v))
		return l
	if x is float and x == floor(x) and absf(x) < 1e12:
		return int(x)
	return x

func _riprendi() -> void:
	var d = JSON.parse_string(salvato)
	if not d is Dictionary:
		return
	seme = int(d["seme"])
	scenario = str(d["scenario"])
	gioc_cfg = _ripara(d["gioc"])
	tutorial = bool(d.get("tutorial", false))
	tut_passo = int(d.get("tut_passo", 0))
	tut_visti = d.get("tut_visti", {}) if d.get("tut_visti", {}) is Dictionary else {}
	tut_coda = []
	R = ricostruisci(salvato)
	if R == null:
		return
	azioni = _ripara(d["azioni"])
	_inizia_schermo_partita()

func _pubblica() -> void:
	if ospite or not rete.web or rete.codice == "" or R == null:
		return
	# lo stato pubblicato porta solo le ultime righe del diario (la stanza resta leggera)
	var copia := R.S.duplicate()
	var dia: Array = R.S["diario"]
	copia["diario"] = dia.slice(maxi(0, dia.size() - 40))
	var j := JSON.stringify({"S": copia, "rng": R.rng.state, "seed": R.rng.seed})
	rete.stato({"fase": "gioco", "v": versione, "j": j, "dadi": dadi_ultimi, "banner": banner})

func _evento(e: Dictionary) -> void:
	match e.get("e"):
		"pronto":
			if salvato == "" and str(e.get("salvato", "")) != "":
				salvato = str(e["salvato"])
			sporco = true
		"stanza":
			sporco = true
			if R != null:
				_pubblica()
			else:
				rete.stato({"fase": "sala", "posti": _posti_sala()})
		"posto":
			stanza_posti[int(e["s"])] = {"uid": str(e["uid"]), "nome": str(e["nome"])}
			if R != null:
				for g in R.S["gioc"].size():
					if int(R.S["gioc"][g].get("slot", -1)) == int(e["s"]) and R.S["gioc"][g]["tipo"] == "casa":
						R.S["gioc"][g]["nome"] = str(e["nome"]).left(14)
				_pubblica()
			else:
				if int(e["s"]) < posti_cfg.size() and posti_cfg[int(e["s"])]["tipo"] == "casa":
					posti_cfg[int(e["s"])]["nome"] = str(e["nome"]).left(14)
				rete.stato({"fase": "sala", "posti": _posti_sala()})
			rete.suono("gira")
			sporco = true
		"via":
			stanza_posti.erase(int(e["s"]))
			sporco = true
		"atto":
			_atto_rete(int(e["s"]), str(e["k"]), str(e["v"]))
		"seduto":
			ospite_slot = int(e["slot"])
			ospite_stato = "seduto"
			sporco = true
		"gioco":
			_ricevi_gioco(str(e["d"]))
		"cacciato":
			ospite_stato = "La partita è stata chiusa da chi l'ha creata."
			sporco = true
		"errore_stanza", "errore":
			ospite_stato = str(e.get("msg", "errore"))
			sporco = true

func _posti_sala() -> Array:
	var l := []
	for i in posti_cfg.size():
		var p: Dictionary = posti_cfg[i]
		l.append({"nome": p["nome"], "tipo": p["tipo"], "preso": stanza_posti.has(i)})
	return l

func _atto_rete(slot: int, k: String, v: String) -> void:
	if ospite or R == null or k != "m":
		return
	var a = JSON.parse_string(v)
	if not a is Dictionary:
		return
	a = _ripara(a)
	var r := int(R.chi_decide()[0])
	if r < 0:
		return
	var gi: Dictionary = R.S["gioc"][R.giocatore_di(r)]
	if gi["tipo"] != "casa" or int(gi.get("slot", -1)) != slot:
		_pubblica()
		return
	if not _esegui(a):
		_pubblica()

func _ricevi_gioco(d: String) -> void:
	var j = JSON.parse_string(d)
	if not j is Dictionary or j.get("fase") != "gioco":
		return
	var prima := R == null
	var nuovo := Regole.new()
	if not nuovo.carica(str(j["j"])):
		return
	var pos_prima := {}
	if not prima:
		for id in tavolo.pedine:
			pos_prima[id] = tavolo.pedine[id].position
	R = nuovo
	inviato = false
	dadi_ultimi = str(j.get("dadi", ""))
	if str(j.get("banner", "")) != "":
		_banner(str(j["banner"]))
	if prima or schermo != "partita":
		_inizia_schermo_partita()
	else:
		tavolo.R = R
		_aggiorna_vista()
		tavolo.aggiorna(vista)
	if bool(R.S["fine"]) and overlay == "":
		overlay = "fine"
	if _io_decido():
		rete.suono("tocca")
	sporco = true

func _crea_stanza() -> void:
	stanza_posti = {}
	if rete.web:
		rete.avvia("")
	schermo = "sala"
	sporco = true

# ============================================================================ nuova partita

func _adatta_posti() -> void:
	var sc: Dictionary = D.SCENARI[scenario]
	var n: int = sc["giocatori"].size()
	while posti_cfg.size() < n:
		var i := posti_cfg.size()
		posti_cfg.append({"nome": "Stefano" if i == 0 else "", "tipo": "umano" if i == 0 else "ia"})
	while posti_cfg.size() > n:
		posti_cfg.pop_back()

func _nome_posto(i: int) -> String:
	var razze := []
	for r in D.SCENARI[scenario]["giocatori"][i]:
		razze.append(D.NOME_RAZZA[r])
	return "/".join(razze)

func _nuova_partita() -> void:
	seme = int(Time.get_unix_time_from_system()) % 1000000 + randi() % 1000
	if par.has("seme"):
		seme = int(par["seme"])
	gioc_cfg = []
	for i in posti_cfg.size():
		var p: Dictionary = posti_cfg[i]
		gioc_cfg.append({"nome": str(p["nome"]).strip_edges().left(14), "tipo": p["tipo"], "slot": i})
	R = Regole.new()
	R.nuova(scenario, gioc_cfg, seme)
	if not Tema.VARIANTI.is_empty():
		R.S["var"] = variante
	azioni = []
	_inizia_schermo_partita()
	_salva()
	_pubblica()

func _inizia_schermo_partita() -> void:
	ia = IA.new(R)
	schermo = "partita"
	overlay = ""
	sel_unita = -1
	sel_nodo = -999
	passa_a = -1
	tavolo.costruisci(R, font_b)
	_aggiorna_vista()
	tavolo.aggiorna(vista)
	tavolo.vista("normale")
	var vs := get_viewport_rect().size
	if vs.y > vs.x:
		tavolo.dist = 42.0
		tavolo.aggiorna_camera()
	_auto_mantieni()
	_tutorial_fase()
	sporco = true

func _avvia_tutorial() -> void:
	tutorial = true
	tut_visti = {}
	tut_passo = 0
	tut_coda = []
	tut_cons = ""
	tut_nascosta = false
	scenario = "6"
	posti_cfg = []
	for i in 6:
		posti_cfg.append({"nome": "Tu" if i == 5 else "", "tipo": "umano" if i == 5 else "ia"})
	par["seme"] = "2026"
	_nuova_partita()
	par.erase("seme")
	tut_intro = 0
	sporco = true

# ============================================================================ clic sul tavolo

func _clic_tavolo(nodo: int, id_unita: int) -> void:
	if R == null or not replay.is_empty():
		return
	var cd := R.chi_decide()
	var r := int(cd[0])
	var mio := _io_decido()
	var fase: String = cd[1]
	# clic su un operativo
	if id_unita >= 0:
		var u := R.unita(id_unita)
		if not u.is_empty() and mio and int(u["r"]) == r and fase in ["gioco:movimento", "qg:mantieni"]:
			sel_unita = id_unita if sel_unita != id_unita else -1
			tavolo.scelta_id = sel_unita
			if not u.is_empty() and int(u["pos"]) != Regole.PRESENTE:
				sel_nodo = int(u["pos"])
			tavolo.aggiorna(vista)
			sporco = true
			return
		if not u.is_empty() and int(u["pos"]) != Regole.PRESENTE:
			nodo = int(u["pos"])
	if nodo == -999:
		sel_nodo = -999
		sporco = true
		return
	# movimento: destinazione per l'operativo scelto
	if mio and fase == "gioco:movimento" and sel_unita >= 0:
		var u2 := R.unita(sel_unita)
		if not u2.is_empty():
			if int(u2["pos"]) == Regole.PRESENTE and nodo >= 0 and nodo < Regole.INV:
				var motivo := R.puo_inviare(sel_unita, nodo)
				if motivo == "":
					_manda({"a": "invia", "u": sel_unita, "h": nodo})
					sel_unita = -1
					tavolo.scelta_id = -1
					sel_nodo = nodo
					return
				_banner("Non puoi mandarlo lì: " + motivo + ".")
			elif int(u2["pos"]) != Regole.PRESENTE and R.destinazioni(sel_unita).has(nodo):
				_manda({"a": "muovi", "u": sel_unita, "n": nodo})
				sel_unita = -1
				tavolo.scelta_id = -1
				sel_nodo = nodo
				return
	# ricerca nel passato (quartier generale)
	if mio and fase == "qg:mantieni" and nodo >= 0 and nodo < Regole.INV and not R.scoperta(nodo):
		if R.conosce(r, nodo):
			sel_nodo = nodo
			sporco = true
			return
		_manda({"a": "ricerca", "h": nodo})
		sel_nodo = nodo
		overlay = ""
		return
	sel_nodo = nodo
	sporco = true

# ============================================================================ consiglio

func _consiglio() -> void:
	if R == null:
		return
	var prova := IA.new(R)
	var a := prova.decidi()
	consiglio = "Il computer al tuo posto: " + descrivi(a)
	sporco = true

func descrivi(a: Dictionary) -> String:
	match str(a.get("a", "")):
		"posto": return "sceglierebbe di giocare per %s." % ["primo", "secondo", "terzo", "quarto", "quinto", "sesto"][int(a["p"])]
		"mantieni": return "manterrebbe nel passato l'operativo in %s." % R.nome_nodo(int(R.unita(int(a["u"]))["pos"]))
		"compra": return "comprerebbe %s." % {"macchina": "una macchina del tempo", "agente": "un agente", "squadra": "una squadra"}[a["c"]]
		"ricerca": return "guarderebbe la tessera coperta in zona %s." % T.ESAGONI[int(a["h"])]["sub"]
		"fine_qg": return "chiuderebbe il quartier generale."
		"invia":
			var u := R.unita(int(a["u"]))
			return "manderebbe %s in zona %s (%d crediti)." % [Dati.chi(u), T.ESAGONI[int(a["h"])]["sub"], R.costo_viaggio(int(a["h"]), int(u["t"]))]
		"muovi": return "sposterebbe un operativo verso %s." % R.nome_nodo(int(a["n"]))
		"fine_mov": return "terminerebbe il movimento."
		"opp": return "si opporrebbe." if bool(a["si"]) else "non si opporrebbe."
		"cerca": return "cercherebbe i nemici in %s." % R.nome_nodo(int(a["n"]))
		"attacca": return "attaccherebbe un operativo %s." % D.NOME_RAZZA[int(R.unita(int(a["dif"]))["r"])]
		"fine_scontri": return "passerebbe alle modifiche."
		"altera": return "altererebbe %s." % R.nome_nodo(int(a["n"]))
		"ruota": return "ruoterebbe %s di %d×60°." % [R.nome_nodo(int(a["n"])), int(a["g"])]
		"fine_turno": return "chiuderebbe il turno."
	return "non saprebbe cosa fare."

# ============================================================================ replay finale continuo

func _avvia_replay() -> void:
	var d := _pacchetto_salvataggio()
	var rr := Regole.new()
	var j = JSON.parse_string(d)
	rr.nuova(scenario, gioc_cfg, seme)
	replay = {"R": rr, "i": 0, "t": 0.0, "azioni": azioni.duplicate(), "vero": R}
	R = rr
	tavolo.costruisci(R, font_b)
	tavolo.aggiorna(-1)
	tavolo.vista("alto")
	overlay = ""
	sporco = true

func _passo_replay(d: float) -> void:
	replay["t"] = float(replay["t"]) + d
	# ritmo continuo: le azioni senza effetti visibili passano subito, le altre ogni 0,22 s senza pause
	while float(replay["t"]) >= 0.0 and int(replay["i"]) < replay["azioni"].size():
		var a: Dictionary = replay["azioni"][int(replay["i"])]
		replay["i"] = int(replay["i"]) + 1
		var prima := {}
		for id in tavolo.pedine:
			prima[id] = tavolo.pedine[id].position
		R.eventi_ui.clear()
		R.applica(a)
		var visibile: bool = a["a"] in ["invia", "muovi", "attacca", "altera", "ruota"]
		tavolo.aggiorna(-1)
		for e in R.eventi_ui:
			match e["e"]:
				"viaggio", "muovi":
					var id := int(e["id"])
					if tavolo.pedine.has(id) and prima.has(id):
						var p: Node3D = tavolo.pedine[id]
						var dest := p.position
						p.position = prima[id]
						tavolo.anima(id, [dest], 0.5)
				"attacco":
					tavolo.lampo(tavolo.pos_nodo(int(e["esito"]["n"])), ROSSO, 1.0)
				"altera", "ruota":
					tavolo.lampo(tavolo.pos_nodo(int(e["n"])), VIOLA, 1.2)
				"gira":
					tavolo.lampo(tavolo.pos_nodo(int(e["h"])), CIANO, 0.7)
		if visibile:
			replay["t"] = float(replay["t"]) - 0.22
	if int(replay["i"]) >= replay["azioni"].size():
		replay["fine_t"] = float(replay.get("fine_t", 0.0)) + d
	# solo il contatore: ridisegnare tutta l'interfaccia a ogni fotogramma rendeva il pulsante Esci impossibile da premere
	if lab_replay != null and is_instance_valid(lab_replay):
		lab_replay.text = "Replay: azione %d di %d" % [int(replay["i"]), replay["azioni"].size()]

func _chiudi_replay() -> void:
	if replay.is_empty():
		return
	R = replay["vero"]
	replay = {}
	tavolo.costruisci(R, font_b)
	tavolo.aggiorna(vista)
	overlay = "fine"
	sporco = true

# ============================================================================ tutorial

const TUT_ORD := {"posto": 0, "qg:mantieni": 1, "gioco:movimento": 2, "opposizione": 3, "gioco:scontri": 4, "gioco:modifiche": 5}

## a che punto del turno è il giocatore umano: 0 ordine, 1 suo QG, 1.5 aspetta il suo turno, 2-5 sue fasi, 6 ha finito
func _tut_posizione() -> float:
	if bool(R.S["fine"]):
		return 9.0
	var umano := -1
	for rr in R.S["razze"]:
		if tipo_razza(int(rr)) == "umano":
			umano = int(rr)
	match str(R.S["fase"]):
		"ordine":
			return 0.0
		"qg":
			var io := (R.S["ordine"] as Array).find(umano)
			if int(R.S["att"]) < io:
				return 0.5
			return 1.0 if int(R.S["att"]) == io else 1.2
		"gioco":
			var io2 := (R.S["ordine"] as Array).find(umano)
			if int(R.S["att"]) < io2:
				return 1.5
			if int(R.S["att"]) > io2:
				return 6.0
			return float(TUT_ORD.get("gioco:" + str(R.S["sotto"]), 2))
	return 1.0

## passo attivo del tutorial (o {} se in questo momento non c'è niente da spiegare)
func _tut_attivo() -> Dictionary:
	if not tutorial or R == null:
		return {}
	var passi: Array = Testi.TUTORIAL_PASSI
	var turno := int(R.S["turno"])
	var pos := _tut_posizione()
	# salta i passi rimasti indietro (fasi che non ci sono state o già passate)
	while tut_passo < passi.size():
		var st: Dictionary = passi[tut_passo]
		var sp := float(TUT_ORD[st["f"]])
		if int(st["t"]) < turno or (int(st["t"]) == turno and sp < pos and not (pos == 1.2 and sp == 1.0)):
			tut_passo += 1
		else:
			break
	if tut_passo >= passi.size():
		return {}
	var p: Dictionary = passi[tut_passo]
	var cd := R.chi_decide()
	if int(p["t"]) == turno and int(cd[0]) >= 0 and tipo_razza(int(cd[0])) == "umano" and str(cd[1]) == str(p["f"]):
		return p
	return {}

func _tut_azione(a: String) -> void:
	var p := _tut_attivo()
	if p.is_empty():
		return
	# l'azione può completare anche un passo successivo della stessa fase (se il giocatore anticipa la guida)
	var passi: Array = Testi.TUTORIAL_PASSI
	for i in range(tut_passo, passi.size()):
		var q: Dictionary = passi[i]
		if int(q["t"]) != int(p["t"]) or str(q["f"]) != str(p["f"]):
			break
		if str(q["compito"]) != "" and a in str(q["compito"]).split(","):
			tut_passo = i + 1
			tut_cons = ""
			tavolo.evidenzia({})
			return

func _tut_spunto(chiave: String, testo: String) -> void:
	if tut_visti.has(chiave):
		return
	tut_visti[chiave] = true
	tut_coda.append(testo)

## spiegazioni legate a ciò che è appena successo (solo la prima volta)
func _tut_spunti() -> void:
	for e in R.eventi_ui:
		match str(e["e"]):
			"viaggio":
				if tipo_razza(int(e["r"])) != "umano":
					_tut_spunto("viaggio_ia", Testi.TUTORIAL_SPUNTI["viaggio_ia"] % [D.NOME_RAZZA[int(e["r"])], T.ESAGONI[int(e["h"])]["sub"]])
			"gira":
				var c := R.cosa(int(e["h"]))
				var nome := "una tessera senza eventi"
				if c.begins_with("ev:"):
					nome = D.EVENTI[c.substr(3)]["nome"]
				elif c.begins_with("inv:"):
					nome = "un'invenzione secondaria"
				_tut_spunto("gira", Testi.TUTORIAL_SPUNTI["gira"] % [T.ESAGONI[int(e["h"])]["sub"], nome])
			"altera":
				if tipo_razza(int(e["r"])) != "umano":
					_tut_spunto("altera_ia", Testi.TUTORIAL_SPUNTI["altera_ia"] % [D.NOME_RAZZA[int(e["r"])], R.nome_nodo(int(e["n"]))])
			"punti":
				_tut_spunto("punti", Testi.TUTORIAL_SPUNTI["punti"] % "; ".join(e["cambi"]))
			"cerca":
				_tut_spunto("cerca", Testi.TUTORIAL_SPUNTI["cerca"] % ("qualcuno è stato trovato" if not e["esito"]["trovati"].is_empty() else "nessuno è stato trovato"))
			"attacco":
				_tut_spunto("attacco", Testi.TUTORIAL_SPUNTI["attacco"] % {"distrutto": "il bersaglio è stato distrutto", "entrambi": "pareggio, eliminati entrambi", "nulla": "nessun effetto"}[str(e["esito"]["esito"])])
			"girate_tutte":
				_tut_spunto("girate_tutte", Testi.TUTORIAL_SPUNTI["girate_tutte"])

func _tutorial_fase() -> void:
	if not tutorial or R == null:
		return
	var cd := R.chi_decide()
	if str(R.S["fase"]) == "qg" and int(cd[0]) >= 0 and tipo_razza(int(cd[0])) == "ia":
		_tut_spunto("qg_ia", Testi.TUTORIAL_SPUNTI["qg_ia"])
	if str(cd[1]) == "opposizione" and int(cd[0]) >= 0 and tipo_razza(int(cd[0])) == "umano":
		_tut_spunto("opposizione", Testi.TUTORIAL_SPUNTI["opposizione"])
	_tut_attivo()

func _tut_consiglio() -> void:
	var prova := IA.new(R)
	var a := prova.decidi()
	tut_cons = "Il computer al tuo posto " + descrivi(a)
	var n := -1
	if a.has("h"):
		n = int(a["h"])
	elif a.has("n"):
		n = int(a["n"])
	tavolo.evidenzia({n: ORO} if n >= 0 else {})
	sporco = true

## riquadro della guida sopra il tavolo
func _guida(x: float, y: float, w: float) -> void:
	if not tutorial or R == null or not replay.is_empty() or overlay != "" or tut_intro >= 0:
		return
	var testo := ""
	var titolo := ""
	var bottoni := []
	if not tut_coda.is_empty():
		titolo = "GUIDA · COSA È SUCCESSO"
		testo = tut_coda[0]
		bottoni.append(["Continua", func():
			tut_coda.pop_front()
			sporco = true])
	else:
		var p := _tut_attivo()
		if p.is_empty():
			if tut_passo >= Testi.TUTORIAL_PASSI.size():
				return
			var cd := R.chi_decide()
			if int(cd[0]) < 0 or tipo_razza(int(cd[0])) == "umano":
				return
			titolo = "GUIDA"
			testo = "Sta giocando [b]%s[/b]: osserva le sue mosse sul tavolo e nel diario in basso. Toccherà presto a te." % D.NOME_RAZZA[int(cd[0])]
		else:
			titolo = "GUIDA · PASSO %d DI %d · %s" % [tut_passo + 1, Testi.TUTORIAL_PASSI.size(), str(p["tit"]).to_upper()]
			testo = str(p["testo"])
			if tut_cons != "":
				testo += "\n[color=#7fe0ff]%s[/color]" % tut_cons
			if str(p["compito"]) == "":
				bottoni.append(["Avanti", func():
					tut_passo += 1
					tut_cons = ""
					sporco = true])
			if bool(p.get("consiglio", false)):
				bottoni.append(["Consiglio", _tut_consiglio])
	if tut_nascosta:
		var pm := _pan(radice, x, y + 170, 220, 46, Color(0.05, 0.06, 0.18, 0.95), ORO, 2, 10)
		_btn(pm, 6, 4, 208, 38, "Mostra la guida", func():
			tut_nascosta = false
			sporco = true, PANNELLO2, 16)
		return
	# altezza secondo la lunghezza del testo (niente barre di scorrimento)
	var tw0 := w - 32 - (190 if not bottoni.is_empty() else 0)
	var righe := 0
	for par_ in testo.split("\n"):
		righe += 1 + int(par_.length() * 7.3 / maxf(200.0, tw0))
	var hh := clampf(56.0 + righe * 21.0, 110.0 if bottoni.size() < 2 else 168.0, 300.0)
	y += 216.0 - hh
	var g := _pan(radice, x, y, w, hh, Color(0.04, 0.05, 0.15, 0.94), ORO, 2, 12)
	_lab(g, 16, 10, w - 150, titolo, 17, ORO, font_m)
	_btn(g, w - 128, 6, 116, 32, "Nascondi", func():
		tut_nascosta = true
		sporco = true, PANNELLO2, 14)
	var tw := w - 32 - (190 if not bottoni.is_empty() else 0)
	_rtl(g, 16, 40, tw, hh - 48, testo, 16)
	var by := 44.0
	for b in bottoni:
		_btn(g, w - 186, by, 170, 48, b[0], b[1], BTN_AZIONE if b[0] != "Consiglio" else PANNELLO2, 17)
		by += 58

# ============================================================================ disegno dell'interfaccia

func _ridisegna() -> void:
	for n in radice.get_children():
		n.queue_free()
	var w := 1600.0
	var h := 1000.0
	var cs := get_window().content_scale_size
	if cs.x > 0:
		w = cs.x
		h = cs.y
	var vs := get_viewport_rect().size
	w = vs.x
	h = vs.y
	contenitore.visible = schermo == "partita"
	match schermo:
		"menu":
			_menu(w, h)
		"nuova":
			_schermo_nuova(w, h)
		"sala":
			_sala(w, h)
		"entra":
			_entra(w, h)
		"partita":
			_partita(w, h)
	if tut_intro >= 0:
		_intro_tutorial(w, h)
	elif overlay != "":
		_overlay(w, h)
	elif passa_a >= 0:
		_passa(w, h)
	if banner != "":
		var bw := minf(w - 40, 900.0)
		var p := _pan(radice, (w - bw) / 2, h - 250, bw, 80, Color(0.05, 0.06, 0.16, 0.96), CIANO, 2, 10)
		var l := _rtl(p, 16, 8, bw - 32, 66, banner, 19)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE

# ---------------------------------------------------------------- elementi

func _stile(sf: Color, bordo: Color, spess: int, rag: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = sf
	s.border_color = bordo
	s.set_border_width_all(spess)
	s.set_corner_radius_all(rag)
	s.shadow_color = Color(bordo.r, bordo.g, bordo.b, 0.18)
	s.shadow_size = 6 if spess > 0 else 0
	return s

func _pan(padre: Control, x: float, y: float, w: float, h: float, sf: Color, bordo: Color, spess := 2, rag := 8) -> Panel:
	var p := Panel.new()
	p.position = Vector2(x, y)
	p.size = Vector2(w, h)
	p.add_theme_stylebox_override("panel", _stile(sf, bordo, spess, rag))
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	padre.add_child(p)
	return p

## dimensione del carattere che fa stare il testo nella larghezza data (titoli più lunghi nei temi)
## pedina nel testo: «agente»/«squadra», oppure il nome del tema
func _min_op(u: Dictionary) -> String:
	return Dati.etichetta(u) if not Tema.NOMI.is_empty() else Dati.etichetta(u).to_lower()

func _dim_adatta(testo: String, f: Font, dim: int, w: float) -> int:
	while dim > 10 and f.get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, dim).x > w:
		dim -= 1
	return dim

func _lab(padre: Control, x: float, y: float, w: float, testo: String, dim := 19, col := TESTO, f: Font = null, allinea := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = testo
	l.position = Vector2(x, y)
	l.size = Vector2(w, dim * 1.45)
	l.custom_minimum_size = Vector2(w, 0)
	l.add_theme_font_size_override("font_size", dim)
	l.add_theme_color_override("font_color", col)
	l.add_theme_font_override("font", f if f else font_b)
	l.horizontal_alignment = allinea
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(l)
	return l

func _rtl(padre: Control, x: float, y: float, w: float, h: float, testo: String, dim := 18, col := TESTO) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.position = Vector2(x, y)
	r.size = Vector2(w, h)
	r.custom_minimum_size = Vector2(w, 10)
	r.scroll_active = false
	r.fit_content = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.add_theme_font_size_override("normal_font_size", dim)
	r.add_theme_font_size_override("bold_font_size", dim)
	r.add_theme_font_size_override("italics_font_size", dim)
	r.add_theme_font_override("normal_font", font_b)
	r.add_theme_font_override("bold_font", font_m)
	r.add_theme_font_override("italics_font", font_b)
	r.add_theme_color_override("default_color", col)
	r.text = testo
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	padre.add_child(r)
	return r

func _btn(padre: Control, x: float, y: float, w: float, h: float, testo: String, cb: Callable, sf := PANNELLO2, dim := 18, attivo := true, bordo := CIANO) -> Button:
	var b := Button.new()
	b.text = testo
	b.position = Vector2(x, y)
	b.size = Vector2(w, h)
	b.custom_minimum_size = Vector2(w, h)
	b.clip_text = true
	b.add_theme_font_override("font", font_m)
	b.add_theme_font_size_override("font_size", dim)
	b.add_theme_color_override("font_color", TESTO)
	b.add_theme_color_override("font_hover_color", CIANO2)
	b.add_theme_color_override("font_disabled_color", Color(0.45, 0.48, 0.6))
	b.add_theme_stylebox_override("normal", _stile(sf, bordo, 2, 8))
	b.add_theme_stylebox_override("hover", _stile(sf.lightened(0.12), CIANO2, 2, 8))
	b.add_theme_stylebox_override("pressed", _stile(sf.darkened(0.2), CIANO2, 2, 8))
	b.add_theme_stylebox_override("disabled", _stile(sf.darkened(0.4), Color(0.25, 0.28, 0.4), 2, 8))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.disabled = not attivo
	b.pressed.connect(func():
		rete.suono("tocca")
		cb.call())
	padre.add_child(b)
	return b

func _img(padre: Control, x: float, y: float, w: float, h: float, percorso: String, copri := true) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = load(percorso)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if copri else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.position = Vector2(x, y)
	tr.size = Vector2(w, h)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(tr)
	return tr

## foto di famiglia che sbiadisce (temi): colori che virano al seppia e figura che si dissolve
## dall'alto, tanto più quanto meno PV ha la razza; durante una scelta segue l'anteprima dei PV
var _shader_foto: Shader
func _foto(tr: TextureRect, r: int) -> void:
	if _shader_foto == null:
		_shader_foto = Shader.new()
		_shader_foto.code = """shader_type canvas_item;
uniform float vivo = 1.0;
float h1(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1.0, 0.0)), f.x), mix(h1(i + vec2(0.0, 1.0)), h1(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float s = clamp(vivo, 0.0, 1.0);
	float g = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	vec3 seppia = vec3(g * 1.05 + 0.06, g * 0.9 + 0.04, g * 0.7);
	vec3 col = mix(seppia, c.rgb, smoothstep(0.55, 1.0, s));
	vec3 carta = vec3(0.62, 0.56, 0.46);
	// prima la foto si scolora e diventa trasparente, poi sotto metà dei punti si dissolve dall'alto
	col = mix(carta, col, 0.35 + 0.65 * s);
	float d = n2(UV * vec2(7.0, 10.0) + vec2(0.0, TIME * 0.12)) * 0.35 + UV.y * 0.65;
	float soglia = clamp((0.5 - s) * 1.3, 0.0, 1.0);
	float a = smoothstep(soglia - 0.03, soglia + 0.03, d);
	float bordo = (1.0 - smoothstep(0.0, 0.025, abs(d - soglia))) * step(0.01, soglia);
	col = mix(carta, col, a) + vec3(1.0, 0.85, 0.5) * bordo * 0.45;
	COLOR = vec4(col, c.a);
}"""
	var m := ShaderMaterial.new()
	m.shader = _shader_foto
	var pv := float(R.pv(r))
	var ant := _anteprima_pv()
	pv += float(ant.get(r, 0))
	m.set_shader_parameter("vivo", pv / Tema.FOTO_PIENA)
	tr.material = m

## esagono disegnato (per i pulsanti delle tecnologie e le decorazioni), niente simboli dei font
## istogramma dei punti vittoria: una colonna sottile per razza, un segmento per punto,
## che sale e scende animata; in anteprima mostra in verde i punti che si guadagnerebbero e in rosso quelli persi
## anteprima di una tessera: esagono con le strisce colorate dei flussi su ogni lato, come sul tavolo
class _Anteprima extends Control:
	var raggi := []
	var dirs := []
	var colori := []
	var invertito := false
	func _draw() -> void:
		var c := size / 2
		var r := minf(size.x, size.y) / 2 - 2
		var vert := PackedVector2Array()
		for i in 6:
			var a: Vector2 = dirs[i]
			var b: Vector2 = dirs[(i + 1) % 6]
			vert.append(c + (a + b).normalized() * r)
		draw_colored_polygon(vert, Color(0.09, 0.1, 0.25))
		var chiuso := vert.duplicate()
		chiuso.append(vert[0])
		draw_polyline(chiuso, Color("#ff4d6d") if invertito else Color("#5a6cff"), 2.0, true)
		var ap := r * 0.866
		for d in 6:
			var m: int = raggi[d]
			var dir: Vector2 = dirs[d]
			var lat := Vector2(-dir.y, dir.x)
			var tec := -1
			for t in 7:
				if t != 3 and (m & (1 << t)) != 0:
					tec = t
			var strisce := []
			if tec >= 0:
				strisce.append([-0.13, colori[tec]])
				strisce.append([0.13, colori[tec]])
			if (m & 8) != 0:
				strisce.append([0.0, colori[3]])
			for s in strisce:
				var o: Vector2 = lat * float(s[1] if false else s[0]) * r
				draw_line(c + dir * r * 0.22 + o, c + dir * ap + o, s[1], maxf(2.0, r * 0.07), true)
		draw_circle(c, r * 0.2, Color(0.2, 0.22, 0.45))

class _Istogramma extends Control:
	var razze := []          # [[razza, colore, sigla, pv bersaglio, delta anteprima]]
	var vis: Dictionary      # razza -> pv mostrati (condiviso con main, così l'animazione continua fra un ridisegno e l'altro)
	var scala := 60.0
	var font: Font
	func _process(d: float) -> void:
		var mosso := false
		for x in razze:
			var r: int = x[0]
			var obiettivo := float(x[3])
			var v := float(vis.get(r, obiettivo))
			if absf(v - obiettivo) > 0.01:
				v = move_toward(v, obiettivo, maxf(4.0, absf(obiettivo - v) * 3.0) * d)
				vis[r] = v
				mosso = true
			else:
				vis[r] = obiettivo
		if mosso:
			queue_redraw()
	func _draw() -> void:
		var n := razze.size()
		if n == 0:
			return
		var col_w := size.x / n
		var basso := size.y - 74.0
		var alto := 26.0
		var uh := (basso - alto) / scala
		for i in n:
			var x: Array = razze[i]
			var r: int = x[0]
			var c: Color = x[1]
			var v := float(vis.get(r, float(x[3])))
			var dlt := int(x[4])
			var cx := col_w * i + col_w / 2.0
			var bw := minf(4.0, col_w * 0.3)
			# guida di fondo
			draw_rect(Rect2(cx - bw / 2, alto, bw, basso - alto), Color(1, 1, 1, 0.04))
			var pieni := int(round(v))
			for k in mini(pieni, int(scala)):
				var y0 := basso - (k + 1) * uh
				var cc := c
				if dlt < 0 and k >= pieni + dlt:
					cc = Color("#ff4d5e")   # punti che si perderebbero
				draw_rect(Rect2(cx - bw / 2, y0 + 0.6, bw, maxf(0.8, uh - 1.2)), cc)
			if dlt > 0:
				for k in range(pieni, mini(pieni + dlt, int(scala))):
					var y1 := basso - (k + 1) * uh
					draw_rect(Rect2(cx - bw / 2, y1 + 0.6, bw, maxf(0.8, uh - 1.2)), Color("#49e39a"), false, 1.0)
			var testo := str(int(round(v)))
			var tc := Color(0.9, 0.92, 1.0)
			if dlt != 0:
				testo = "%+d" % dlt
				tc = Color("#49e39a") if dlt > 0 else Color("#ff4d5e")
			var tw := font.get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			var ytop := basso - maxf(v, v + dlt) * uh - 6 - (12.0 if i % 2 == 1 else 0.0)
			draw_string(font, Vector2(cx - tw / 2, maxf(12.0, ytop)), testo, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, tc)
			# nome ruotato di 90 gradi sotto la colonna
			draw_set_transform(Vector2(cx + 5, basso + 8), -PI / 2)
			var nome: String = x[2]
			var nw := font.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			draw_string(font, Vector2(-nw, 0), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, c.lightened(0.25))
			draw_set_transform(Vector2.ZERO, 0)

## ricerca o combattimento: le due pedine con il loro valore, i dadi che rotolano e poi la somma e l'esito
class _Duello extends Control:
	var d: Dictionary
	var t0 := 0
	var font: Font
	var font_b: Font
	var tex_a: Texture2D
	var tex_b: Texture2D
	var col_a: Color
	var col_b: Color
	var vel := 1.0
	const ROTOLA := 1100
	func _process(_x: float) -> void:
		queue_redraw()
	func _dado(c: Vector2, lato: float, v: int, col: Color) -> void:
		var r := Rect2(c - Vector2(lato, lato) / 2, Vector2(lato, lato))
		draw_rect(r, Color(0.95, 0.93, 0.86))
		draw_rect(r, col, false, 3.0)
		var pp := {1: [[0, 0]], 2: [[-1, -1], [1, 1]], 3: [[-1, -1], [0, 0], [1, 1]], 4: [[-1, -1], [1, -1], [-1, 1], [1, 1]],
			5: [[-1, -1], [1, -1], [0, 0], [-1, 1], [1, 1]], 6: [[-1, -1], [1, -1], [-1, 0], [1, 0], [-1, 1], [1, 1]]}
		for q in pp[v]:
			draw_circle(c + Vector2(q[0], q[1]) * lato * 0.27, lato * 0.09, Color(0.1, 0.1, 0.15))
	func _testo(p: Vector2, s: String, sz: int, col: Color, f: Font = null) -> void:
		var ff := f if f != null else font
		var w := ff.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		draw_string(ff, p - Vector2(w / 2, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)
	func _draw() -> void:
		var w := size.x
		var trascorso := float(Time.get_ticks_msec() - t0) * vel
		var fermo := trascorso > ROTOLA
		_testo(Vector2(w / 2, 26), str(d["tipo"]), 18, Color("#ffd36b"), font_b)
		_testo(Vector2(w / 2, 46), str(d["nodo"]), 14, Color(0.75, 0.78, 0.9))
		for lato in [0, 1]:
			var x: Array = d["a"] if lato == 0 else d["b"]
			var cx := w * (0.25 if lato == 0 else 0.75)
			var col := col_a if lato == 0 else col_b
			var tex := tex_a if lato == 0 else tex_b
			var img := 110.0
			draw_texture_rect(tex, Rect2(cx - img / 2, 58, img, img), false)
			var quanti := int(x[5]) if x.size() > 5 else 1
			if quanti > 1:
				_testo(Vector2(cx + img / 2 - 4, 164), "×%d" % quanti, 18, col.lightened(0.35), font_b)
			_testo(Vector2(cx, 188), "%s %d" % [x[2], int(x[3])], 17, col.lightened(0.3), font_b)
			var v := int(x[4])
			if not fermo:
				v = 1 + int(trascorso / 70.0 + lato * 3) % 6
			var cy := 230.0 + (0.0 if fermo else sin(trascorso / 60.0 + lato) * 6.0)
			_dado(Vector2(cx, cy), 46.0, v, col)
			if fermo:
				_testo(Vector2(cx, 282), "%d + %d = %d" % [int(x[3]), int(x[4]), int(x[3]) + int(x[4])], 20, Color.WHITE, font_b)
		_testo(Vector2(w / 2, 136), "VS", 30, Color("#ff5c6c"), font_b)
		if fermo:
			_testo(Vector2(w / 2, 320), str(d["esito"]), 17, Color("#49e39a") if bool(d["buono"]) else Color("#ff8a8a"), font_b)
		_testo(Vector2(w / 2, 346), str(d["regola"]), 12, Color(0.7, 0.72, 0.8))

class _Esagono extends Control:
	var colore := Color.WHITE
	var pieno := true
	func _draw() -> void:
		var c := size / 2.0
		var r := minf(size.x, size.y) / 2.0 - 1.0
		var pts := PackedVector2Array()
		for i in 7:
			var a := deg_to_rad(60.0 * i + 30.0)
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		if pieno:
			draw_colored_polygon(pts.slice(0, 6), colore)
		draw_polyline(pts, colore.lightened(0.3), 2.0, true)

func _esa(padre: Control, x: float, y: float, lato: float, col: Color, pieno := true) -> void:
	var e := _Esagono.new()
	e.position = Vector2(x, y)
	e.size = Vector2(lato, lato)
	e.colore = col
	e.pieno = pieno
	e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(e)

func _sfondo(w: float, h: float) -> void:
	var p := _pan(radice, 0, 0, w, h, NOTTE, NOTTE, 0, 0)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tr := _img(radice, 0, 0, w, h, "res://assets/img/sfondo_menu.webp" if w >= h else "res://assets/img/sfondo_verticale.webp")
	tr.modulate = Color(0.62, 0.64, 0.78)

# ---------------------------------------------------------------- menu

func _menu(w: float, h: float) -> void:
	_sfondo(w, h)
	var pw := minf(620.0, w - 40)
	var x0 := (w - pw) / 2
	_lab(radice, 0, h * 0.08, w, "TIME AGENT", _dim_adatta("TIME AGENT", font_t, 86 if w > 1100 else 60, w - 40), CIANO2, font_t, HORIZONTAL_ALIGNMENT_CENTER)
	_lab(radice, 0, h * 0.08 + 112, w, "REBORN  ·  riscrivi la storia della galassia", 24, ORO, font_m, HORIZONTAL_ALIGNMENT_CENTER)
	var y := h * 0.32
	var voci := [
		["Nuova partita", func():
			scenario = scenario
			_adatta_posti()
			schermo = "nuova"
			sporco = true, BTN_AZIONE],
		["Tutorial guidato (gioca con gli Zytal)", _avvia_tutorial, PANNELLO2],
		["Regolamento completo", func():
			overlay = "regole"
			sporco = true, PANNELLO2],
		["Entra in una partita online", func():
			schermo = "entra"
			sporco = true, PANNELLO2],
	]
	if salvato != "":
		voci.insert(0, ["Riprendi la partita salvata", _riprendi, BTN_FINE])
	for v in voci:
		_btn(radice, x0, y, pw, 62, v[0], v[1], v[2], 24)
		y += 78
	_lab(radice, 0, h - 44, w, "Time Agent di Thomas Lehmann (1992). Versione digitale Reborn per la ludoteca.", _dim_adatta("Time Agent di Thomas Lehmann (1992). Versione digitale Reborn per la ludoteca.", font_b, 16, w - 16), GRIGIO, font_b, HORIZONTAL_ALIGNMENT_CENTER)

func _nome_tipo(t: String) -> String:
	return {"umano": "Tu (su questo schermo)", "ia": "Computer", "casa": "Online da casa"}.get(t, t)

func _schermo_nuova(w: float, h: float) -> void:
	_sfondo(w, h)
	var pw := minf(1260.0, w - 30)
	var ph := minf(900.0, h - 30)
	var x0 := (w - pw) / 2
	var y0 := (h - ph) / 2
	var p := _pan(radice, x0, y0, pw, ph, PANNELLO, CIANO, 2, 12)
	_lab(p, 0, 16, pw, "NUOVA PARTITA", 34, CIANO2, font_t, HORIZONTAL_ALIGNMENT_CENTER)
	var stretta := pw < 700
	var mx := 14.0 if stretta else 30.0
	var col_sc := 2 if stretta else 4
	_lab(p, mx, 76, pw - 2 * mx, "Scenario", 20, ORO, font_m)
	if not Tema.VARIANTI.is_empty():
		# temi con varianti (per esempio l'anno del presente): pulsanti a destra del titolo
		var nv := Tema.VARIANTI.size()
		var vw := minf((pw - 2 * mx - 110) / nv - 6, 230.0)
		for vi in nv:
			var vv := vi
			var vt := str(Tema.VARIANTI[vi].get("breve", Tema.VARIANTI[vi]["nome"])) if stretta else str(Tema.VARIANTI[vi]["nome"])
			_btn(p, pw - mx - (nv - vi) * (vw + 6) + 6, 70, vw, 34, vt, func():
				variante = vv
				sporco = true, BTN_AZIONE if variante == vi else PANNELLO2, 15 if not stretta else 12)
	var y := 110.0
	var cx := mx
	var bw := (pw - 2 * mx - (col_sc - 1) * 12) / col_sc
	var i := 0
	for k in D.ORDINE_SCENARI:
		var sc: Dictionary = D.SCENARI[k]
		var testo: String = sc["nome"].get_slice(":", 0)
		if k.length() > 1:
			testo = k + ": " + sc["nome"].get_slice(":", 1).strip_edges().replace(" (consigliato ai nuovi)", "")
		_btn(p, cx + (i % col_sc) * (bw + 12), y + (i / col_sc) * (56 if not stretta else 50), bw, 44, testo, func():
			scenario = k
			_adatta_posti()
			sporco = true, BTN_AZIONE if scenario == k else PANNELLO2, 17 if not stretta else 14)
		i += 1
	y += 120 if not stretta else 50 * ceil(i / 2.0) + 4
	_rtl(p, mx, y, pw - 2 * mx, 30, "[color=#ffd36b]%s[/color]" % D.SCENARI[scenario]["nome"], 19 if not stretta else 15)
	y += 44 if not stretta else 32
	_lab(p, mx, y, 300, "Giocatori", 20, ORO, font_m)
	y += 34
	var righe: int = posti_cfg.size()
	var rh := minf(62.0, (ph - y - (150 if not stretta else 160)) / maxf(1, righe))
	for j in righe:
		var pc: Dictionary = posti_cfg[j]
		var razze: Array = D.SCENARI[scenario]["giocatori"][j]
		var rx := mx
		for rr in razze:
			var t := _img(p, rx, y + 4, rh - 8, rh - 8, "res://assets/img/ritratto_%s.webp" % D.RAZZE[rr])
			rx += rh - 2
		_lab(p, rx + 6, y + (rh - 26) / 2, (330 if not stretta else pw * 0.42 - rx), _nome_posto(j), 20 if not stretta else 15, D.COLORE[razze[0]].lightened(0.2), font_m)
		var ne := LineEdit.new()
		ne.text = pc["nome"]
		ne.placeholder_text = "nome (facoltativo)" if not stretta else "nome"
		ne.max_length = 14
		ne.position = Vector2(pw * 0.42, y + 6)
		ne.size = Vector2(pw * (0.22 if not stretta else 0.25), rh - 14)
		ne.add_theme_font_size_override("font_size", 18)
		var jj := j
		ne.text_changed.connect(func(t): posti_cfg[jj]["nome"] = t)
		p.add_child(ne)
		var tb := pw * (0.3 if not stretta else 0.3)
		_btn(p, pw - mx - tb, y + 6, tb, rh - 14, _nome_tipo(pc["tipo"]) if not stretta else {"umano": "Tu", "ia": "Computer", "casa": "Online"}.get(pc["tipo"], ""), func():
			var ordine := ["umano", "ia", "casa"]
			posti_cfg[jj]["tipo"] = ordine[(ordine.find(posti_cfg[jj]["tipo"]) + 1) % 3]
			sporco = true, BTN_AZIONE if pc["tipo"] == "umano" else (BTN_FINE if pc["tipo"] == "casa" else PANNELLO2), 17)
		y += rh
	var vel: String = ["lenta", "normale", "veloce"][[0.5, 1.0, 2.0].find(velocita)]
	if stretta:
		var b3 := (pw - 2 * mx - 10) / 2.0
		_btn(p, mx, ph - 136, b3, 50, "Indietro", func():
			schermo = "menu"
			sporco = true, PANNELLO2, 16)
		_btn(p, mx + b3 + 10, ph - 136, b3, 50, "Velocità: " + vel, func():
			velocita = {0.5: 1.0, 1.0: 2.0, 2.0: 0.5}[velocita]
			sporco = true, PANNELLO2, 15)
	else:
		_btn(p, 30, ph - 76, 220, 56, "Indietro", func():
			schermo = "menu"
			sporco = true, PANNELLO2, 20)
	_btn(p, 270 if not stretta else -9999, ph - 76, 300, 56, "Computer: velocità " + vel, func():
		velocita = {0.5: 1.0, 1.0: 2.0, 2.0: 0.5}[velocita]
		sporco = true, PANNELLO2, 17)
	var online := false
	for q in posti_cfg:
		if q["tipo"] == "casa":
			online = true
	_btn(p, (pw - 330) if not stretta else mx, ph - 76, 300 if not stretta else pw - 2 * mx, 56, "Crea la stanza online" if online else "Inizia la partita", func():
		if online:
			_crea_stanza()
		else:
			tutorial = false
			_nuova_partita(), BTN_AZIONE, 21)

func _sala(w: float, h: float) -> void:
	_sfondo(w, h)
	var pw := minf(1000.0, w - 30)
	var ph := minf(700.0, h - 30)
	var p := _pan(radice, (w - pw) / 2, (h - ph) / 2, pw, ph, PANNELLO, CIANO, 2, 12)
	_lab(p, 0, 16, pw, "STANZA " + (rete.codice if rete.codice != "" else "..."), 36, CIANO2, font_t, HORIZONTAL_ALIGNMENT_CENTER)
	var y := 90.0
	if not rete.web:
		_rtl(p, 30, y, pw - 60, 60, "Il gioco online funziona nella versione web (nel browser).", 19)
	else:
		_rtl(p, 30, y, pw - 60, 60, "Manda questo link agli altri giocatori: [b]%s[/b]" % rete.url_casa, 19)
		_btn(p, pw - (250 if pw >= 700 else 180), y + 56, 220 if pw >= 700 else 166, 44, "Copia il link", func():
			rete.copia(rete.url_casa)
			_banner("Link copiato."), PANNELLO2, 18)
	y += 120
	for i in posti_cfg.size():
		var pc: Dictionary = posti_cfg[i]
		var stato := ""
		match pc["tipo"]:
			"umano": stato = "tu, su questo schermo"
			"ia": stato = "computer"
			"casa": stato = ("collegato: " + str(stanza_posti[i]["nome"])) if stanza_posti.has(i) else "in attesa..."
		var razze: Array = D.SCENARI[scenario]["giocatori"][i]
		_lab(p, 40, y, pw * 0.45, _nome_posto(i), 20, D.COLORE[razze[0]].lightened(0.2), font_m)
		_lab(p, pw * 0.5, y, pw * 0.45, stato, 19, VERDE if stanza_posti.has(i) else GRIGIO)
		y += 40
	var pronti := true
	for i in posti_cfg.size():
		if posti_cfg[i]["tipo"] == "casa" and not stanza_posti.has(i):
			pronti = false
	_btn(p, 30 if pw >= 700 else 14, ph - 76, 220 if pw >= 700 else (pw - 38) * 0.35, 56, "Annulla", func():
		schermo = "nuova"
		sporco = true, PANNELLO2, 20)
	_btn(p, (pw - 400) if pw >= 700 else 14 + (pw - 38) * 0.35 + 10, ph - 76, 370 if pw >= 700 else (pw - 38) * 0.65, 56, ("Inizia la partita" if pronti else "Inizia (posti liberi al computer)") if pw >= 700 else ("Inizia" if pronti else "Inizia col computer"), func():
		for i in posti_cfg.size():
			if posti_cfg[i]["tipo"] == "casa" and not stanza_posti.has(i):
				posti_cfg[i]["tipo"] = "ia"
		tutorial = false
		_nuova_partita(), BTN_AZIONE, 19)

func _entra(w: float, h: float) -> void:
	_sfondo(w, h)
	var pw := minf(620.0, w - 30)
	var ph := 470.0
	var p := _pan(radice, (w - pw) / 2, (h - ph) / 2, pw, ph, PANNELLO, CIANO, 2, 12)
	_lab(p, 0, 16, pw, "PARTITA ONLINE", 32, CIANO2, font_t, HORIZONTAL_ALIGNMENT_CENTER)
	var nome := LineEdit.new()
	nome.placeholder_text = "Il tuo nome"
	nome.text = ospite_nome
	nome.max_length = 14
	nome.position = Vector2(40, 100)
	nome.size = Vector2(pw - 80, 52)
	nome.add_theme_font_size_override("font_size", 24)
	nome.text_changed.connect(func(t): ospite_nome = t)
	p.add_child(nome)
	var cod := LineEdit.new()
	cod.placeholder_text = "CODICE"
	cod.text = ospite_codice
	cod.max_length = 4
	cod.position = Vector2(40, 170)
	cod.size = Vector2(pw - 80, 52)
	cod.add_theme_font_size_override("font_size", 28)
	cod.alignment = HORIZONTAL_ALIGNMENT_CENTER
	cod.text_changed.connect(func(t): ospite_codice = t.to_upper())
	p.add_child(cod)
	var msg := "Scrivi il tuo nome e il codice di 4 lettere della stanza."
	if ospite_stato == "seduto":
		msg = "[color=#49e39a]Sei nella stanza: aspetta che chi l'ha creata cominci la partita.[/color]"
	elif ospite_stato != "":
		msg = "[color=#ff8a9a]%s[/color]" % ospite_stato
	_rtl(p, 40, 240, pw - 80, 80, msg, 18, GRIGIO)
	_btn(p, 40 if pw >= 600 else 14, ph - 90, 200 if pw >= 600 else (pw - 38) / 2, 56, "Indietro", func():
		schermo = "menu"
		ospite = false
		sporco = true, PANNELLO2, 20)
	_btn(p, (pw - 280) if pw >= 600 else 14 + (pw - 38) / 2 + 10, ph - 90, 240 if pw >= 600 else (pw - 38) / 2, 56, "Entra", func():
		if ospite_nome.strip_edges() == "" or ospite_codice.length() != 4:
			ospite_stato = "Servono il nome e il codice di 4 lettere."
			sporco = true
			return
		rete.salva("timeagent_nome", ospite_nome)
		ospite = true
		ospite_stato = "Mi collego..."
		rete.entra(ospite_codice, ospite_nome.strip_edges(), -1)
		sporco = true, BTN_AZIONE, 22)

# ---------------------------------------------------------------- il tavolo

func _partita(w: float, h: float) -> void:
	if telefono:
		_partita_telefono(w, h)
		return
	_area_tavolo(0, 0, 0, 0)
	if tavolo.stretto:
		tavolo.stretto = false
		tavolo.vista("2d" if tavolo.modo_2d else "normale")
	var verticale := h > w
	var sx := 400.0 if not verticale else w
	var dx := 380.0 if not verticale else w
	var alto := 58.0
	var basso := 96.0
	# barra in alto
	var top := _pan(radice, 0, 0, w, alto, Color(0.03, 0.04, 0.12, 0.94), CIANO.darkened(0.4), 0, 0)
	_lab(top, 14, 12, 260, "TIME AGENT", _dim_adatta("TIME AGENT", font_t, 26, 250), CIANO2, font_t)
	var fase_testo := _testo_fase()
	if not verticale:
		_lab(top, 260, 15, w - 260 - 694, fase_testo, _dim_adatta(fase_testo, font_m, 19, w - 260 - 694) if w < 1500 else 19, ORO, font_m)
	var bx := w - 680.0
	for b in [["Eventi fermi" if not tavolo.gettoni_fermi else "Eventi in moto", func():
			tavolo.gettoni_fermi = not tavolo.gettoni_fermi
			sporco = true], ["Flussi fermi" if not tavolo.flussi_fermi else "Flussi in moto", func():
			tavolo.flussi_fermi = not tavolo.flussi_fermi
			tavolo.aggiorna(vista)
			sporco = true], ["Vista 3D" if tavolo.modo_2d else "Vista 2D", func():
			tavolo.vista("normale" if tavolo.modo_2d else "2d")
			sporco = true], ["Regole", func():
			overlay = "regole"
			sporco = true], ["Consiglio", _consiglio], ["Menu", func():
			overlay = "menu"
			sporco = true]]:
		_btn(top, bx, 9, 104, 40, b[0], b[1], PANNELLO2, 16)
		bx += 112
	if not replay.is_empty():
		var rp := _pan(radice, (w - 520) / 2, alto + 10, 520, 64, PANNELLO, ORO, 2, 10)
		lab_replay = _lab(rp, 16, 18, 300, "Replay: azione %d di %d" % [int(replay["i"]), replay["azioni"].size()], 19, ORO, font_m)
		_btn(rp, 360, 10, 144, 44, "Esci", _chiudi_replay, BTN_FINE, 18)
		return
	if verticale:
		_pannello_razze(radice, 0, alto, w, 250, true)
		_pannello_destro(radice, 0, h - 470, w, 470)
		_tecnologie(radice, 8, alto + 256, w - 16)
		_diario(radice, 0, h - 470 - basso, w, basso)
		_guida(8, h - 470 - basso - 226, w - 16)
		return
	_pannello_razze(radice, 0, alto, sx, h - alto - basso, false)
	_pannello_destro(radice, w - dx, alto, dx, h - alto - basso)
	if not duelli.is_empty():
		_scheda_duello(w - dx + 8, alto + 8, dx - 16)
	_tecnologie(radice, sx + 10, alto + 8, w - sx - dx - 20)
	_diario(radice, 0, h - basso, w, basso)
	_guida(sx + 10, h - basso - 226, w - sx - dx - 20)

## il 3D occupa solo la parte di schermo lasciata libera dai pannelli (margini in unità logiche)
func _area_tavolo(sopra: float, sotto: float, sinistra: float, destra: float) -> void:
	contenitore.set_anchors_preset(Control.PRESET_FULL_RECT)
	contenitore.offset_top = sopra
	contenitore.offset_bottom = -sotto
	contenitore.offset_left = sinistra
	contenitore.offset_right = -destra

var tel_ultima_decisione := ""
## smartphone: barra in alto, tecnologie compatte, tavolo, pannello a schede (in basso o a destra)
func _partita_telefono(w: float, h: float) -> void:
	if not tavolo.stretto:
		tavolo.stretto = true
		tavolo.vista("2d" if tavolo.modo_2d else "normale")
	var verticale := h >= w
	var alto := 74.0
	var top := _pan(radice, 0, 0, w, alto, Color(0.03, 0.04, 0.12, 0.96), CIANO.darkened(0.4), 0, 0)
	_lab(top, 10, 6, 220, "TIME AGENT", _dim_adatta("TIME AGENT", font_t, 20, 210), CIANO2, font_t)
	_btn(top, w - 92, 6, 84, 34, "Menu", func():
		overlay = "menu"
		sporco = true, PANNELLO2, 15)
	_lab(top, 10, 44, w - 20, _testo_fase(), 15, ORO, font_m)
	if not replay.is_empty():
		_area_tavolo(alto, 0, 0, 0)
		var rp := _pan(radice, 10, alto + 8, w - 20, 56, PANNELLO, ORO, 2, 10)
		lab_replay = _lab(rp, 12, 16, w - 170, "Replay: azione %d di %d" % [int(replay["i"]), replay["azioni"].size()], 16, ORO, font_m)
		_btn(rp, w - 146, 8, 116, 40, "Esci", _chiudi_replay, BTN_FINE, 16)
		return
	# quando tocca a te, il pannello si apre sulle azioni
	var cd := R.chi_decide()
	var chiave := "%s_%s_%s" % [R.S["turno"], cd[0], cd[1]]
	if _io_decido() and chiave != tel_ultima_decisione and not par.has("tab"):
		tel_ultima_decisione = chiave
		tel_scheda = "azioni"
		tel_chiuso = false
	if not duelli.is_empty():
		tel_chiuso = false
	var schede := [["azioni", "Azioni"], ["razze", "Razze"], ["punti", "Punti"], ["diario", "Diario"], ["altro", "Altro"]]
	var tab_h := 46.0
	var px: float
	var py: float
	var pw: float
	var ph: float
	if verticale:
		var sh := 0.0 if tel_chiuso else floorf(h * 0.46)
		pw = w
		px = 0
		py = h - sh - tab_h
		ph = sh
		_tecnologie_compatte(radice, 6, alto + 4, w - 12)
		_area_tavolo(alto + 48, sh + tab_h, 0, 0)
	else:
		pw = 0.0 if tel_chiuso else floorf(w * 0.42)
		px = w - pw
		py = alto
		ph = h - alto - tab_h
		_tecnologie_compatte(radice, 6, alto + 4, w - pw - 12)
		_area_tavolo(alto + 48, 0, 0, pw)
	# barra delle schede
	var tx := px if not verticale else 0.0
	var tw := (pw if not verticale else w)
	if not verticale and tel_chiuso:
		tx = w - 330
		tw = 330
	var barra := _pan(radice, tx, (py + ph) if not verticale else py, tw, tab_h, Color(0.03, 0.04, 0.12, 0.98), CIANO.darkened(0.4), 0, 0)
	var bwid := tw / schede.size()
	for i in schede.size():
		var k: String = schede[i][0]
		var attiva := k == tel_scheda and not tel_chiuso
		var etichetta: String = schede[i][1]
		if k == "azioni" and _io_decido() and tel_scheda != "azioni":
			etichetta = "Tocca a te"
		_btn(barra, i * bwid + 3, 4, bwid - 6, tab_h - 8, etichetta, func():
			if tel_scheda == k:
				tel_chiuso = not tel_chiuso
			else:
				tel_scheda = k
				tel_chiuso = false
			sporco = true, BTN_AZIONE if attiva else (BTN_FINE if etichetta == "Tocca a te" else PANNELLO2), 14 if bwid > 90 else 12)
	if tel_chiuso:
		return
	var cy := py + (tab_h if verticale else 0.0)
	match tel_scheda:
		"azioni":
			_pannello_destro(radice, px, cy, pw, ph)
			if not duelli.is_empty():
				_scheda_duello(px + 6, cy + 6, pw - 12)
		"razze":
			_pannello_razze(radice, px, cy, pw, ph, true)
		"punti":
			_istogramma(px + 6, cy + 6, pw - 12, ph - 12)
		"diario":
			var dp := _pan(radice, px, cy, pw, ph, Color(0.03, 0.04, 0.12, 0.96), CIANO.darkened(0.5), 0, 0)
			var righe: Array = R.S["diario"]
			var quante := int((ph - 70) / 22.0)
			var testo := ""
			for l in righe.slice(maxi(0, righe.size() - quante)):
				testo += str(l) + "\n"
			_rtl(dp, 12, 8, pw - 24, ph - 60, testo.strip_edges(), 15, GRIGIO)
			if dadi_ultimi != "":
				_rtl(dp, 12, ph - 52, pw - 24, 48, "[color=#ffd36b]%s[/color]" % dadi_ultimi, 14)
		"altro":
			var ap := _pan(radice, px, cy, pw, ph, PANNELLO, CIANO.darkened(0.5), 0, 0)
			var yy := 12.0
			for b in [["Vista 3D" if tavolo.modo_2d else "Vista 2D", func():
					tavolo.vista("normale" if tavolo.modo_2d else "2d")
					sporco = true], ["Eventi in moto" if tavolo.gettoni_fermi else "Eventi fermi", func():
					tavolo.gettoni_fermi = not tavolo.gettoni_fermi
					sporco = true], ["Flussi in moto" if tavolo.flussi_fermi else "Flussi fermi", func():
					tavolo.flussi_fermi = not tavolo.flussi_fermi
					tavolo.aggiorna(vista)
					sporco = true], ["Consiglio", _consiglio], ["Regolamento", func():
					overlay = "regole"
					sporco = true]]:
				_btn(ap, 12, yy, pw - 24, 48, b[0], b[1], PANNELLO2, 17)
				yy += 56
	if verticale:
		_guida(6, py - 232, w - 12)
	else:
		_guida(6, h - 232, w - pw - 12)

## tecnologie in piccolo per il telefono: esagono colorato e nome corto
func _tecnologie_compatte(padre: Control, x: float, y: float, w: float) -> void:
	var st := R.stato_attuale()
	var bw := w / 7.0
	for t in 7:
		var on := bool(st["t%d" % t])
		var presunta := on and not R.collegata(t, false)
		var col: Color = D.TEC_COLORE[t] if (on and not presunta) else (D.TEC_COLORE[t].darkened(0.55) if on else Color("#3a3f5a"))
		var c := _pan(padre, x + (6 - t) * bw + 2, y, bw - 4, 40, Color(0.03, 0.04, 0.12, 0.9), col, 2, 6)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_esa(c, 4, 9, 20, col, on and not presunta)
		var nome: String = D.TEC_BREVE[t]
		_lab(c, 26, 3, bw - 30, nome.left(6), 12, TESTO if on else GRIGIO, font_m)
		_lab(c, 26, 20, bw - 30, ("pres." if presunta else "ok") if on else "off", 11, (Color("#ffd36b") if presunta else VERDE) if on else ROSSO)

func _testo_fase() -> String:
	if R == null:
		return ""
	if bool(R.S["fine"]):
		return "Turno %d  ·  la partita è finita" % int(R.S["turno"])
	var cd := R.chi_decide()
	var r := int(cd[0])
	var nome: String = D.NOME_RAZZA[r] if r >= 0 else ""
	var f: String = {"posto": "scelta dell'ordine di gioco", "opposizione": "dichiarazione di opposizione",
		"qg:mantieni": "quartier generale (mantenere, comprare, ricercare)", "gioco:movimento": "movimento",
		"gioco:scontri": "ricerca e combattimento", "gioco:modifiche": "modifiche a eventi e flussi"}.get(cd[1], cd[1])
	return "Turno %d  ·  %s: %s" % [int(R.S["turno"]), nome, f]

func _tecnologie(padre: Control, x: float, y: float, w: float) -> void:
	var st := R.stato_attuale()
	var bw := (w - 6 * 6) / 7.0
	# stesso ordine del tabellone: zona 7 (Ringiovanimento) a sinistra, zona 1 (Antigravità) a destra
	for t in 7:
		var on := bool(st["t%d" % t])
		# collegata solo grazie alle tessere coperte (presunte collegate, 9.6)
		var presunta := on and not R.collegata(t, false)
		var col_t: Color = D.TEC_COLORE[t] if (on and not presunta) else (D.TEC_COLORE[t].darkened(0.55) if on else Color("#3a3f5a"))
		var c := _pan(padre, x + (6 - t) * (bw + 6), y, bw, 40, Color(0.03, 0.04, 0.12, 0.88), col_t, 2, 8)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_esa(c, 6, 8, 24, col_t, on and not presunta)
		_lab(c, 34, 2, bw - 38, D.TEC_BREVE[t], 14, TESTO if on else GRIGIO, font_m)
		_lab(c, 34, 19, bw - 38, ("presunta" if presunta else "collegata") if on else "scollegata", 12, (Color("#ffd36b") if presunta else VERDE) if on else ROSSO)
		var tt := t
		var bt := Button.new()
		bt.flat = true
		bt.size = c.size
		bt.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		bt.pressed.connect(func():
			overlay = "scheda"
			overlay_dati = {"tec": tt}
			sporco = true)
		c.mouse_filter = Control.MOUSE_FILTER_STOP
		c.add_child(bt)

func _pannello_razze(padre: Control, x: float, y: float, w: float, h: float, orizzontale: bool) -> void:
	var p := _pan(padre, x, y, w, h, PANNELLO, CIANO.darkened(0.5), 0, 0)
	var ordine: Array = R.S["ordine"] if not R.S["ordine"].is_empty() else R.S["razze"]
	var n := ordine.size()
	var att := R.razza_attiva()
	var deci := int(R.chi_decide()[0])
	var colonne := (3 if w >= 700 else 2) if orizzontale else 1
	var file := int(ceil(float(n) / colonne))
	# pannello a sinistra: a destra delle schede, per tutta l'altezza, l'istogramma dei punti vittoria
	var hist_w := 0.0 if orizzontale else 104.0
	if hist_w > 0:
		_istogramma(w - hist_w - 4, 6, hist_w, h - 12, p)
	var rh := (h - 12) / file
	var cw := (w - 12 - hist_w) / colonne
	for i in n:
		var r: int = ordine[i]
		var bx := 6.0 + (i % colonne) * cw
		var by := 6.0 + (i / colonne) * rh
		var bordo: Color = D.COLORE[r] if r == deci else (D.COLORE[r].darkened(0.5) if r == att else Color("#252b4a"))
		var c := _pan(p, bx, by, cw - 4, rh - 6, Color(0.04, 0.05, 0.14, 0.95), bordo, 3 if r == deci else 1, 8)
		var ch := rh - 6
		# fascia in alto: nome, punti vittoria e punti risorsa su una riga
		var fascia := _pan(c, 0, 0, cw - 4, 30, D.COLORE[r].darkened(0.55), D.COLORE[r].darkened(0.2), 0, 8)
		fascia.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var posto := ("%d° " % (i + 1)) if not R.S["ordine"].is_empty() else ""
		_lab(fascia, 8, 2 if cw >= 300 else 5, cw * 0.5, posto + D.NOME_RAZZA[r], 19 if cw >= 300 else 15, D.COLORE[r].lightened(0.45), font_m)
		# i PV stanno nell'istogramma; qui crediti e punti risorsa
		var pv_txt := ("[color=#ffd36b]PV [b]%d[/b][/color]  " % R.pv(r)) if orizzontale else ""
		var stretta_f := cw < 300
		_rtl(fascia, cw * (0.3 if stretta_f else 0.36), 4 if stretta_f else 3, cw * (0.7 if stretta_f else 0.64) - 14, 26, "[right]%s[color=#ffd36b]%s [b]%d[/b][/color]  [color=#7fe0ff]RP [b]%d[/b][/color][/right]" % [pv_txt, "Cr" if stretta_f else "Crediti", int(R.S["cr"][r]), R.rp(r)], 15 if stretta_f else 18)
		var lato := minf(ch - 36, 62.0)
		var ritr := _img(c, 6, 33, lato * 0.8, ch - 37, "res://assets/img/ritratto_%s.webp" % D.RAZZE[r])
		if Tema.FOTO:
			_foto(ritr, r)
		var tx := lato * 0.8 + 14
		var tw := cw - tx - 12
		var nel_p := 0
		var nel_pas := 0
		for u in R.S["unita"]:
			if int(u["r"]) == r:
				if int(u["pos"]) == Regole.PRESENTE:
					nel_p += 1
				else:
					nel_pas += 1
		var corto := tw < 230
		_lab(c, tx, 34, tw, ("Macchine libere %d/%d" if corto else "Macchine del tempo libere: %d su %d") % [R.tm_libere(r), int(R.S["tm"][r])], 13, ORO)
		if ch > 70:
			_lab(c, tx, 53, tw, ("Base %d · passato %d" if corto else "Operativi: %d alla base, %d nel passato") % [nel_p, nel_pas], 13, TESTO)
		var gi: Dictionary = R.S["gioc"][R.giocatore_di(r)]
		if ch > 92:
			_lab(c, tx, 72, tw, ("%s, " % gi["nome"] if str(gi["nome"]) != "" else "") + {"umano": "umano", "ia": "computer", "casa": "online"}.get(gi["tipo"], ""), 13, GRIGIO)
		var rr := r
		var bt := Button.new()
		bt.flat = true
		bt.position = Vector2.ZERO
		bt.size = c.size
		bt.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		bt.pressed.connect(func():
			overlay = "carta"
			overlay_dati = {"r": rr}
			sporco = true)
		c.add_child(bt)

func _diario(padre: Control, x: float, y: float, w: float, h: float) -> void:
	var p := _pan(padre, x, y, w, h, Color(0.03, 0.04, 0.12, 0.94), CIANO.darkened(0.5), 0, 0)
	var righe: Array = R.S["diario"]
	var ultimi := righe.slice(maxi(0, righe.size() - 3))
	var testo := ""
	for l in ultimi:
		testo += str(l) + "\n"
	_rtl(p, 14, 6, w * 0.64, h - 10, testo.strip_edges(), 16, GRIGIO)
	var dx := w * 0.66
	_rtl(p, dx, 6, w - dx - 14, h - 10, ("[color=#ffd36b]%s[/color]" % dadi_ultimi) if dadi_ultimi != "" else "", 16)

# ---------------------------------------------------------------- pannello delle azioni

func _pannello_destro(padre: Control, x: float, y: float, w: float, h: float) -> void:
	var p := _pan(padre, x, y, w, h, PANNELLO, CIANO.darkened(0.5), 0, 0)
	var cw := w - 28
	var cd := R.chi_decide()
	var r := int(cd[0])
	var yy := 12.0
	if bool(R.S["fine"]):
		_lab(p, 14, yy, cw, "PARTITA FINITA", 24, ORO, font_t)
		_btn(p, 14, yy + 50, cw, 50, "Risultati", func():
			overlay = "fine"
			sporco = true, BTN_AZIONE, 19)
		yy += 120
		_info_nodo(p, 14, yy, cw, h - yy - 10)
		return
	var mio := _io_decido()
	var chi: String = D.NOME_RAZZA[r] if r >= 0 else ""
	_lab(p, 14, yy, cw, chi.to_upper(), 24, D.COLORE[r].lightened(0.2) if r >= 0 else TESTO, font_t)
	yy += 38
	if not mio:
		var att := "Sta decidendo il computer..." if tipo_razza(r) == "ia" else "Aspetta: decide %s." % R.nome_giocatore(R.giocatore_di(r))
		if ospite and inviato:
			att = "Mossa inviata, aspetto la risposta..."
		_rtl(p, 14, yy, cw, 60, att, 18, GRIGIO)
		yy += 66
		_info_nodo(p, 14, yy, cw, h - yy - 10)
		return
	var fine_y := h - 64.0
	match cd[1]:
		"posto":
			_rtl(p, 14, yy, cw, 185, "Hai meno PV di chi non ha ancora scelto: decidi in che posizione giocare questo turno. Di solito conviene giocare [b]tardi[/b] (vedi cosa fanno gli altri); gioca [b]presto[/b] se puoi chiudere la partita in testa o eliminare operativi nemici prima che agiscano.", 17)
			yy += 130
			var liberi: Array = R.S["posti_liberi"]
			var bw := (cw - 10) / 3.0
			var i := 0
			for q in liberi:
				var qq := int(q)
				_btn(p, 14 + (i % 3) * (bw + 5), yy + (i / 3) * 54, bw, 46, "%d°" % (qq + 1), func(): _manda({"a": "posto", "r": r, "p": qq}), BTN_AZIONE, 20)
				i += 1
		"opposizione":
			var q := R.richiesta_opposizione()
			var n := int(q[0])
			sel_nodo = n
			_rtl(p, 14, yy, cw, 96, "[b]%s[/b] è arrivata in [b]%s[/b], dove ci sono i tuoi. Se ti opponi non potrà cambiare la tessera finché non avrà eliminato tutti i tuoi operativi qui." % [D.NOME_RAZZA[R.razza_attiva()], R.nome_nodo(n)], 16)
			yy += 98
			yy = _tabella_opposizione(p, yy, cw, n, r)
			_btn(p, 14, yy, cw / 2 - 5, 52, "Mi oppongo", func(): _manda({"a": "opp", "n": n, "r": r, "si": true}), Color("#7a1f3a"), 19)
			_btn(p, 14 + cw / 2 + 5, yy, cw / 2 - 5, 52, "Non mi oppongo", func(): _manda({"a": "opp", "n": n, "r": r, "si": false}), PANNELLO2, 19)
			yy += 66
		"qg:mantieni":
			yy = _pannello_qg(p, yy, cw, r)
			_btn(p, 14, fine_y, cw, 52, "Fine quartier generale", func():
				sel_unita = -1
				tavolo.scelta_id = -1
				_manda({"a": "fine_qg"}), BTN_FINE, 19)
			fine_y -= 8
		"gioco:movimento":
			yy = _pannello_movimento(p, yy, cw, r)
			_btn(p, 14, fine_y, cw, 52, "Fine movimento", func():
				sel_unita = -1
				tavolo.scelta_id = -1
				_manda({"a": "fine_mov"}), BTN_FINE, 19)
		"gioco:scontri":
			yy = _pannello_scontri(p, yy, cw, r)
			_btn(p, 14, fine_y, cw, 52, "Fine ricerca e scontri", func(): _manda({"a": "fine_scontri"}), BTN_FINE, 19)
		"gioco:modifiche":
			yy = _pannello_modifiche(p, yy, cw, r)
			_btn(p, 14, fine_y, cw, 52, "Fine turno (aggiorna i punti)", func(): _manda({"a": "fine_turno"}), BTN_FINE, 19)
	if consiglio != "":
		_rtl(p, 14, fine_y - 70, cw, 66, "[color=#ffd36b]%s[/color]" % consiglio, 16)
	_evidenzia(r, cd[1])

func _pannello_qg(p: Control, yy: float, cw: float, r: int) -> float:
	_rtl(p, 14, yy, cw, 66, "Crediti [b]%d[/b]   Macchine libere [b]%d[/b] su %d%s" % [int(R.S["cr"][r]), R.tm_libere(r), int(R.S["tm"][r]),
		("   Ricerche rimaste con la macchina in uso: %d" % int(R.S["ric_resto"][r])) if int(R.S["ric_resto"][r]) > 0 else ""], 17)
	yy += 44
	var bw := (cw - 10) / 3.0
	_btn(p, 14, yy, bw, 46, "Macchina 25", func(): _manda({"a": "compra", "c": "macchina"}), BTN_AZIONE, 16, int(R.S["cr"][r]) >= 25)
	_btn(p, 19 + bw, yy, bw, 46, "Agente 3", func(): _manda({"a": "compra", "c": "agente"}), BTN_AZIONE, 16, int(R.S["cr"][r]) >= 3)
	_btn(p, 24 + 2 * bw, yy, bw, 46, "Squadra 5", func(): _manda({"a": "compra", "c": "squadra"}), BTN_AZIONE, 16, int(R.S["cr"][r]) >= 5)
	yy += 56
	_rtl(p, 14, yy, cw, 70, "[b]Ricerca:[/b] tocca una tessera coperta per guardarla (1 credito; ogni macchina del tempo usata permette di guardarne fino a 3).", 16, GRIGIO)
	yy += 70
	# operativi nel passato: mantenere o richiamare
	var nel := []
	for u in R.S["unita"]:
		if int(u["r"]) == r and int(u["pos"]) != Regole.PRESENTE:
			nel.append(u)
	if not nel.is_empty():
		_lab(p, 14, yy, cw, "Operativi nel passato", 18, ORO, font_m)
		yy += 28
		var max_righe := int((p.size.y - yy - 160) / 40)
		for i in mini(nel.size(), max_righe):
			var u: Dictionary = nel[i]
			var id := int(u["id"])
			var mant := bool(u["mant"])
			_lab(p, 14, yy + 8, cw - 150, Dati.etichetta(u) + " in " + _breve_nodo(int(u["pos"])) + ("" if mant else " (torna)"), 16, TESTO if mant else GRIGIO)
			_btn(p, cw - 126, yy, 140, 36, ("Richiama " + ("agente" if int(u["t"]) == 0 else "squadra")) if mant else "Mantieni", func(): _manda({"a": "mantieni", "u": id, "si": not mant}), BTN_AZIONE if mant else Color("#5a2340"), 15, mant or R.tm_libere(r) > 0)
			yy += 40
		if nel.size() > max_righe:
			_lab(p, 14, yy, cw, "e altri %d (toccali sul tavolo)" % (nel.size() - max_righe), 15, GRIGIO)
			yy += 26
	_info_nodo(p, 14, yy + 6, cw, p.size.y - yy - 140)
	return yy

func _breve_nodo(n: int) -> String:
	if n >= Regole.INV:
		return "invenzione " + D.TEC_BREVE[n - Regole.INV]
	var e := R.evento_di(n)
	if R.scoperta(n) and e != "":
		return "%s (%s)" % [D.EVENTI[e]["breve"], T.ESAGONI[n]["sub"]]
	return "zona " + str(T.ESAGONI[n]["sub"])

func _pannello_movimento(p: Control, yy: float, cw: float, r: int) -> float:
	_rtl(p, 14, yy, cw, 46, "Crediti [b]%d[/b]   Macchine libere [b]%d[/b]" % [int(R.S["cr"][r]), R.tm_libere(r)], 17)
	yy += 34
	if sel_unita < 0:
		_rtl(p, 14, yy, cw, 110, "Scegli un operativo (qui sotto o sul tavolo): [b]nel presente[/b] lo mandi nel passato con una macchina del tempo, pagando il costo della colonna (+5 per le squadre); [b]nel passato[/b] lo sposti gratis lungo i flussi di una tecnologia.", 16, GRIGIO)
		yy += 112
		var miei := []
		for u in R.S["unita"]:
			if int(u["r"]) == r and not bool(u["mossa"]):
				miei.append(u)
		var bw := (cw - 8) / 2.0
		var k := 0
		var max_b := int((p.size.y - yy - 330) / 44) * 2
		for u in miei:
			if k >= max_b:
				break
			var id := int(u["id"])
			var dove := "presente" if int(u["pos"]) == Regole.PRESENTE else _breve_nodo(int(u["pos"]))
			_btn(p, 14 + (k % 2) * (bw + 8), yy + (k / 2) * 44, bw, 38, "%s: %s" % [Dati.etichetta(u), dove], func():
				sel_unita = id
				tavolo.scelta_id = id
				if int(R.unita(id)["pos"]) != Regole.PRESENTE:
					sel_nodo = int(R.unita(id)["pos"])
				tavolo.aggiorna(vista)
				sporco = true, BTN_AZIONE, 14)
			k += 1
		yy += ((k + 1) / 2) * 44 + 6
	else:
		var u := R.unita(sel_unita)
		var v: Array = D.valori(r, int(u["t"]))
		_rtl(p, 14, yy, cw, 70, "[b]%s %s[/b]   ricerca %d, nascondersi %d, attacco %d, difesa %d" % [Dati.etichetta(u), D.NOME_RAZZA[r], v[0], v[1], v[2], v[3]], 16)
		yy += 54
		if int(u["pos"]) == Regole.PRESENTE:
			_rtl(p, 14, yy, cw, 80, "Tocca la tessera di destinazione: il costo è scritto ai lati del cono (colonna)%s. Se la tessera è coperta si gira e l'operativo si ferma lì." % (", +5 per la squadra" if int(u["t"]) == 1 else ""), 16, GRIGIO)
		elif bool(u["mossa"]):
			_rtl(p, 14, yy, cw, 60, "Questo operativo si è già mosso in questo turno.", 16, GRIGIO)
		else:
			var dd := R.destinazioni(sel_unita)
			_rtl(p, 14, yy, cw, 80, "Mete raggiungibili lungo i flussi: %d (illuminate del colore della tecnologia). Tocca una meta." % dd.size(), 16, GRIGIO)
		yy += 80
		_btn(p, 14, yy, cw, 40, "Annulla la scelta", func():
			sel_unita = -1
			tavolo.scelta_id = -1
			tavolo.aggiorna(vista)
			sporco = true, PANNELLO2, 16)
		yy += 50
	_info_nodo(p, 14, yy, cw, p.size.y - yy - 140)
	return yy

func _pannello_scontri(p: Control, yy: float, cw: float, r: int) -> float:
	var nodi := []
	for n in R.nodi_attivi(r):
		for u in R.unita_in(n):
			if not R.stessa_squadra(int(u["r"]), r):
				nodi.append(n)
				break
	if nodi.is_empty():
		_rtl(p, 14, yy, cw, 60, "Non ci sono operativi di altre razze nelle tessere dove sei: niente da cercare.", 17, GRIGIO)
		return yy + 60
	if not nodi.has(sel_nodo):
		sel_nodo = nodi[0]
	var bw := (cw - 8) / 2.0
	var i := 0
	for n in nodi:
		var nn: int = n
		_btn(p, 14 + (i % 2) * (bw + 8), yy + (i / 2) * 44, bw, 38, _breve_nodo(nn), func():
			sel_nodo = nn
			sporco = true, BTN_AZIONE if nn == sel_nodo else PANNELLO2, 15)
		i += 1
	yy += ((i + 1) / 2) * 44 + 6
	var n := sel_nodo
	var cercato: bool = R.S["scontri"].has("cercato_%d" % n)
	if not cercato:
		_rtl(p, 14, yy, cw, 70, "Ogni tuo operativo qui cerca ogni operativo nemico: ricerca + dado contro nascondersi + dado (riesce se è maggiore o uguale).", 16, GRIGIO)
		yy += 70
		_btn(p, 14, yy, cw, 48, "Cerca in questa tessera", func(): _manda({"a": "cerca", "n": n}), BTN_AZIONE, 18)
		return yy + 56
	var miei := R.unita_in(n, r)
	var nemici := []
	for u in R.unita_in(n):
		if int(u["r"]) != r and bool(u["scop"]):
			nemici.append(u)
	if nemici.is_empty():
		_rtl(p, 14, yy, cw, 50, "Nessun nemico scoperto qui.", 17, GRIGIO)
		return yy + 50
	_rtl(p, 14, yy, cw, 50, "Attacco + dado contro difesa + dado: se superi distruggi, se pareggi muoiono entrambi.", 15, GRIGIO)
	yy += 46
	var max_r := int((p.size.y - yy - 80) / 46)
	var k := 0
	for a in miei:
		for dfn in nemici:
			if k >= max_r:
				break
			var aid := int(a["id"])
			var did := int(dfn["id"])
			if not R.puo_attaccare(aid, did):
				continue
			var pr := ia._prob(D.valori(r, int(a["t"]))[2], D.valori(int(dfn["r"]), int(dfn["t"]))[3])
			var opp := " (si oppone)" if R.si_oppone(n, int(dfn["r"])) else ""
			_btn(p, 14, yy, cw, 40, "%s contro %s %s%s: %d%%" % [_min_op(a), _min_op(dfn), D.NOME_RAZZA[int(dfn["r"])], opp, int(pr[0] * 100)],
				func(): _manda({"a": "attacca", "att": aid, "dif": did}), Color("#6a1f35"), 15)
			yy += 46
			k += 1
	return yy

func _pannello_modifiche(p: Control, yy: float, cw: float, r: int) -> float:
	_rtl(p, 14, yy, cw, 40, "Crediti [b]%d[/b]" % int(R.S["cr"][r]), 17)
	yy += 32
	var nodi := R.nodi_attivi(r)
	if nodi.is_empty():
		_rtl(p, 14, yy, cw, 60, "Non hai operativi nel passato: puoi solo chiudere il turno.", 17, GRIGIO)
		return yy + 60
	if not nodi.has(sel_nodo):
		sel_nodo = nodi[0]
	var bw := (cw - 8) / 2.0
	var i := 0
	for n in nodi:
		var nn: int = n
		var ok := R.puo_alterare(nn) == ""
		_btn(p, 14 + (i % 2) * (bw + 8), yy + (i / 2) * 42, bw, 36, _breve_nodo(nn), func():
			sel_nodo = nn
			sporco = true, BTN_AZIONE if nn == sel_nodo else (PANNELLO2 if ok else Color("#3a1a2a")), 14)
		i += 1
		if i >= 8:
			break
	yy += ((i + 1) / 2) * 42 + 6
	var n := sel_nodo
	var motivo := R.puo_alterare(n)
	if motivo != "":
		_rtl(p, 14, yy, cw, 50, "Qui non puoi modificare: " + motivo + ".", 16, ROSSO)
		return yy + 50
	var gia: Dictionary = R.S["alt"].get(str(n), {})
	var costo := R.costo_alterazione(n)
	if costo >= 0:
		var invertito: bool = bool(R.S["inv_orig"][n - Regole.INV]) if n >= Regole.INV else bool(R.S["tess"][n]["inv"])
		var effetto := _effetto_testo(n, true, 0, r)
		_btn(p, 14, yy, cw, 46, "%s (%d crediti)" % ["Ripristina" if invertito else "Inverti", costo], func(): _manda({"a": "altera", "n": n}), Color("#7a1f3a") if not invertito else Color("#1f6a4a"), 17,
			not gia.has("ev") and int(R.S["cr"][r]) >= costo)
		yy += 50
		_rtl(p, 14, yy, cw, 48, effetto, 14, GRIGIO)
		yy += 50
	if n < Regole.INV:
		_lab(p, 14, yy, cw, "Ruota la tessera (3 crediti, una volta per turno)", 16, ORO, font_m)
		yy += 26
		var rbw := (cw - 16) / 5.0
		for g in [1, 2, 3, 4, 5]:
			var gg: int = g
			_btn(p, 14 + (g - 1) * (rbw + 4), yy, rbw, 40, "%d°" % (gg * 60), func(): _manda({"a": "ruota", "n": n, "g": gg}), BTN_AZIONE, 15, R.puo_ruotare(n) == "")
		yy += 46
		var anteprime := ""
		for g in [1, 2, 3, 4, 5]:
			var t := _effetto_testo(n, false, g, r, true)
			if t != "":
				anteprime += "[b]%d°[/b] %s\n" % [g * 60, t]
		var ah := minf(130, p.size.y - yy - 80)
		_rtl(p, 14, yy, cw, ah, anteprime if anteprime != "" else "Nessuna rotazione cambia i collegamenti delle tecnologie.", 13, GRIGIO)
		yy += minf(ah, 24.0 + anteprime.count("\n") * 18.0)
	_info_nodo(p, 14, yy + 6, cw, p.size.y - yy - 150)
	return yy

## che cosa cambierebbe: tecnologie che si collegano/scollegano e PV della razza
func _effetto_testo(n: int, alterare: bool, giri: int, r: int, solo_tec := false) -> String:
	var prima := R.stato_attuale()
	var ia2 := IA.new(R)
	ia2.r = r
	# simulazione temporanea
	var st_prima := {}
	if n >= Regole.INV:
		R.S["inv_orig"][n - Regole.INV] = not bool(R.S["inv_orig"][n - Regole.INV])
	else:
		st_prima = R.S["tess"][n].duplicate()
		if alterare:
			R.S["tess"][n]["inv"] = not bool(R.S["tess"][n]["inv"])
		R.S["tess"][n]["rot"] = posmod(int(R.S["tess"][n]["rot"]) + giri, 6)
	var dopo := R.stato_attuale()
	if n >= Regole.INV:
		R.S["inv_orig"][n - Regole.INV] = not bool(R.S["inv_orig"][n - Regole.INV])
	else:
		R.S["tess"][n]["inv"] = st_prima["inv"]
		R.S["tess"][n]["rot"] = st_prima["rot"]
	var parti := []
	for t in 7:
		var k := "t%d" % t
		if bool(prima[k]) != bool(dopo[k]):
			parti.append("%s si %s" % [D.TEC_BREVE[t], "collega" if dopo[k] else "scollega"])
	if solo_tec:
		return ", ".join(parti)
	var pv_razze := []
	for rr in R.S["razze"]:
		var dpv := Regole.punti_da(dopo, rr, "pv") - Regole.punti_da(prima, rr, "pv")
		if dpv != 0:
			pv_razze.append("%s %+d" % [D.SIGLA[rr], dpv])
	var s := "PV: " + (", ".join(pv_razze) if not pv_razze.is_empty() else "nessun cambio")
	if not parti.is_empty():
		s += ". " + ", ".join(parti)
	return s + "."

## probabilità (su 36) che valore a + dado sia >= / > / == valore b + dado
func _prob(a: int, b: int, modo: String) -> float:
	var c := 0
	for x in range(1, 7):
		for y in range(1, 7):
			var u := a + x
			var v := b + y
			if (modo == "ge" and u >= v) or (modo == "gt" and u > v) or (modo == "eq" and u == v):
				c += 1
	return c / 36.0

## tabella per decidere se opporsi: cosa succede se non ti opponi, e che rischi corri se ti opponi
func _tabella_opposizione(p: Control, yy: float, cw: float, n: int, io: int) -> float:
	var lui := R.razza_attiva()
	var col_io: Color = D.COLORE[io]
	var col_lui: Color = D.COLORE[lui]
	# se non ti opponi
	var titolo := "[b]Se non ti opponi[/b]: "
	if (n >= Regole.INV or R.scoperta(n)) and R.costo_alterazione(n) >= 0 and not R.S["alt"].get(str(n), {}).has("ev"):
		var dl := delta_pv(n, true, 0)
		var a := int(dl.get(io, 0))
		var b := int(dl.get(lui, 0))
		titolo += "se %s inverte l'evento tu [color=%s]%+d PV[/color], %s [color=%s]%+d PV[/color]." % [D.NOME_RAZZA[lui],
			"#49e39a" if a > 0 else ("#ff6b7a" if a < 0 else "#c8cce0"), a, D.NOME_RAZZA[lui], "#49e39a" if b > 0 else ("#ff6b7a" if b < 0 else "#c8cce0"), b]
	else:
		titolo += "qui non c'è un evento da invertire, ma può ruotare la tessera e cambiare i flussi."
	_rtl(p, 14, yy, cw, 50, titolo, 15)
	yy += 52
	_rtl(p, 14, yy, cw, 26, "[b]Se ti opponi[/b]: può cercarti e attaccarti.", 15)
	yy += 28
	# una riga per ogni coppia (suo tipo di operativo, tuo tipo di operativo)
	var suoi := {}
	var miei := {}
	for u in R.unita_in(n):
		if int(u["r"]) == lui:
			suoi[int(u["t"])] = int(suoi.get(int(u["t"]), 0)) + 1
		elif int(u["r"]) == io:
			miei[int(u["t"])] = int(miei.get(int(u["t"]), 0)) + 1
	for ts in suoi:
		for tm in miei:
			var vs: Array = D.valori(lui, ts)
			var vm: Array = D.valori(io, tm)
			var riga := _pan(p, 14, yy, cw, 76, Color(0.06, 0.07, 0.18, 0.9), Color("#2c3358"), 1, 6)
			_img(riga, 2, 4, 60, 68, "res://assets/img/mini/%s_%s.webp" % [D.RAZZE[lui], "squadra" if ts == 1 else "agente"], false)
			_lab(riga, 2, 54, 60, "×%d" % suoi[ts], 13, col_lui.lightened(0.3), font_m, HORIZONTAL_ALIGNMENT_RIGHT)
			_img(riga, cw - 62, 4, 60, 68, "res://assets/img/mini/%s_%s.webp" % [D.RAZZE[io], "squadra" if tm == 1 else "agente"], false)
			_lab(riga, cw - 62, 54, 60, "×%d" % miei[tm], 13, col_io.lightened(0.3), font_m, HORIZONTAL_ALIGNMENT_RIGHT)
			var trova := _prob(int(vs[0]), int(vm[1]), "ge")
			var distr := _prob(int(vs[2]), int(vm[3]), "gt")
			var pari := _prob(int(vs[2]), int(vm[3]), "eq")
			_rtl(riga, 64, 3, cw - 130, 72, "[center][b]%d%%[/b] ti trova\n[b]%d%%[/b] ti distrugge, %d%% pari\n[font_size=11][color=#8a90b0]ric. %d / nasc. %d · att. %d / dif. %d[/color][/font_size][/center]" % [
				roundi(trova * 100), roundi(distr * 100), roundi(pari * 100), int(vs[0]), int(vm[1]), int(vs[2]), int(vm[3])], 14)
			yy += 80
	return yy + 6

func _scheda_duello(x: float, y: float, w: float) -> void:
	var d: Dictionary = duelli[0]
	var p := _pan(radice, x, y, w, 410, Color(0.03, 0.04, 0.12, 1.0), ORO, 2, 12)
	var c := _Duello.new()
	c.d = d
	c.t0 = duello_t0
	c.vel = velocita
	c.font = font_b
	c.font_b = font_m
	for lato in [0, 1]:
		var u: Array = d["a"] if lato == 0 else d["b"]
		var tex: Texture2D = load("res://assets/img/mini/%s_%s.webp" % [D.RAZZE[int(u[0])], "squadra" if int(u[1]) == 1 else "agente"])
		if lato == 0:
			c.tex_a = tex
			c.col_a = D.COLORE[int(u[0])]
		else:
			c.tex_b = tex
			c.col_b = D.COLORE[int(u[0])]
	c.position = Vector2(0, 0)
	c.size = Vector2(w, 356)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(c)
	_btn(p, w / 2 - 60, 362, 120, 40, "Avanti", func():
		duelli.pop_front()
		duello_t0 = Time.get_ticks_msec()
		sporco = true, PANNELLO2, 15)

## variazione dei PV di ogni razza se si alterasse (o ruotasse) il nodo n
func delta_pv(n: int, alterare: bool, giri: int) -> Dictionary:
	var prima := R.stato_attuale()
	var st_prima := {}
	if n >= Regole.INV:
		R.S["inv_orig"][n - Regole.INV] = not bool(R.S["inv_orig"][n - Regole.INV])
	else:
		st_prima = R.S["tess"][n].duplicate()
		if alterare:
			R.S["tess"][n]["inv"] = not bool(R.S["tess"][n]["inv"])
		R.S["tess"][n]["rot"] = posmod(int(R.S["tess"][n]["rot"]) + giri, 6)
	var dopo := R.stato_attuale()
	if n >= Regole.INV:
		R.S["inv_orig"][n - Regole.INV] = not bool(R.S["inv_orig"][n - Regole.INV])
	else:
		R.S["tess"][n]["inv"] = st_prima["inv"]
		R.S["tess"][n]["rot"] = st_prima["rot"]
	var out := {}
	for rr in R.S["razze"]:
		out[int(rr)] = Regole.punti_da(dopo, rr, "pv") - Regole.punti_da(prima, rr, "pv")
	return out

## anteprima dell'istogramma: quando decidi se cambiare un evento, mostra come cambierebbero i punti
func _anteprima_pv() -> Dictionary:
	if R == null or bool(R.S["fine"]) or not _io_decido():
		return {}
	var cd := R.chi_decide()
	if str(cd[1]) == "opposizione":
		var n_o := int(R.richiesta_opposizione()[0])
		if (n_o >= Regole.INV or R.scoperta(n_o)) and R.costo_alterazione(n_o) >= 0 and not R.S["alt"].get(str(n_o), {}).has("ev"):
			return delta_pv(n_o, true, 0)
		return {}
	if str(cd[1]) != "gioco:modifiche" or sel_nodo < 0:
		return {}
	if R.puo_alterare(sel_nodo) != "" or R.costo_alterazione(sel_nodo) < 0:
		return {}
	var gia: Dictionary = R.S["alt"].get(str(sel_nodo), {})
	if gia.has("ev"):
		return {}
	return delta_pv(sel_nodo, true, 0)

func _istogramma(x: float, y: float, w: float, h: float, padre: Control = null) -> void:
	if R == null:
		return
	var fondo := _pan(padre if padre != null else radice, x, y, w, h, Color(0.03, 0.04, 0.12, 0.78), CIANO.darkened(0.6), 1, 8)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lab(fondo, 0, 4, w, "PUNTI VITTORIA", 11, GRIGIO, font_m, HORIZONTAL_ALIGNMENT_CENTER)
	var ist := _Istogramma.new()
	ist.position = Vector2(4, 16)
	ist.size = Vector2(w - 8, h - 20)
	ist.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ist.font = font_m
	ist.vis = pv_vis
	var ant := _anteprima_pv()
	var massimo := 40
	# ordine alfabetico fisso: le colonne non cambiano posto con l'ordine di gioco
	var ordine: Array = (R.S["razze"] as Array).duplicate()
	ordine.sort_custom(func(a, b): return str(D.NOME_RAZZA[int(a)]) < str(D.NOME_RAZZA[int(b)]))
	for r in ordine:
		var pv := R.pv(int(r))
		var dlt := int(ant.get(int(r), 0))
		massimo = maxi(massimo, pv + maxi(0, dlt))
		ist.razze.append([int(r), D.COLORE[int(r)], D.NOME_RAZZA[int(r)], pv, dlt])
	ist.scala = float(int(ceil(massimo / 10.0)) * 10)
	fondo.add_child(ist)

## scheda della tessera scelta: evento, costo ed effetti sulle razze
func _info_nodo(p: Control, x: float, y: float, w: float, h: float) -> void:
	if h < 80 or sel_nodo == -999 or sel_nodo == Regole.PRESENTE:
		return
	var n := sel_nodo
	var box := _pan(p, x, y, w, minf(h, 230), Color(0.07, 0.09, 0.22, 0.95), VIOLA, 1, 8)
	var testo := ""
	if n >= Regole.INV:
		var t := n - Regole.INV
		testo = "[b]Invenzione originale: %s[/b]\nCosto per invertirla: %d. Se è invertita, la tecnologia può restare collegata solo grazie alle invenzioni secondarie.\nZone: %s." % [D.TEC_NOME[t], D.INV_COSTO[t], ", ".join(D.TEC_ZONE[t].map(func(z): return str(z)))]
	elif not R.scoperta(n) and not (vista >= 0 and R.conosce(vista, n)):
		var ev := []
		for k in D.EVENTI:
			if D.EVENTI[k]["sub"] == T.ESAGONI[n]["sub"]:
				ev.append(D.EVENTI[k]["nome"])
		testo = "[b]Tessera coperta, zona %s[/b]\nViaggio dal presente: %d crediti (agente), %d (squadra).\nEventi di questa zona: %s." % [T.ESAGONI[n]["sub"], R.costo_viaggio(n, 0), R.costo_viaggio(n, 1), ", ".join(ev) if not ev.is_empty() else "nessuno"]
	else:
		var c := R.cosa(n)
		var nota := "" if R.scoperta(n) else " (la conosci: è ancora coperta)"
		if c.begins_with("ev:"):
			var e: Dictionary = D.EVENTI[c.substr(3)]
			var eff := []
			for rr in R.S["razze"]:
				var dp := -int(e["pv"][rr])
				var dr := -int(e["rp"][rr])
				if dp != 0 or dr != 0:
					eff.append("%s PV %+d RP %+d" % [D.SIGLA[rr], dp, dr])
			testo = "[b]%s[/b]%s\nZona %s, costo %d. %s\nSe invertito: %s." % [e["nome"], nota, T.ESAGONI[n]["sub"], e["costo"], "[color=#ff4d6d]È invertito.[/color]" if bool(R.S["tess"][n]["inv"]) else "", "; ".join(eff)]
		elif c.begins_with("inv:"):
			var t2 := R.invenzione_di(n)
			testo = "[b]%s, invenzione secondaria[/b]%s\nZona %s, costo per invertirla %d. Fa partire i flussi di %s da questa tessera." % [D.TEC_NOME[t2], nota, T.ESAGONI[n]["sub"], D.INV2_COSTO[t2], D.TEC_NOME[t2]]
		else:
			testo = "[b]Tessera senza eventi[/b]%s\nZona %s: serve solo per i flussi delle tecnologie." % [nota, T.ESAGONI[n]["sub"]]
		testo += "\nViaggio: %d crediti (agente), %d (squadra)." % [R.costo_viaggio(n, 0), R.costo_viaggio(n, 1)]
	var ops := []
	for u in R.unita_in(n):
		ops.append("%s %s%s" % [D.NOME_RAZZA[int(u["r"])], _min_op(u), " (scoperto)" if bool(u["scop"]) else ""])
	if not ops.is_empty():
		testo += "\nOperativi: " + ", ".join(ops) + "."
	var tx := 10.0
	if n >= 0 and n < Regole.INV and (R.scoperta(n) or (vista >= 0 and R.conosce(vista, n))) and box.size.y >= 100:
		# anteprima della tessera vista dall'alto, ruotata come sul tavolo, con i colori dei flussi
		var lato := minf(96.0, box.size.y - 12)
		var ap := _Anteprima.new()
		ap.position = Vector2(6, 6)
		ap.size = Vector2(lato, lato)
		for d in 6:
			ap.raggi.append(R.raggio(n, d))
			var v := Tavolo3D.dir_lato(d)
			ap.dirs.append(Vector2(v.x, v.z))
		ap.colori = D.TEC_COLORE
		ap.invertito = bool(R.S["tess"][n]["inv"])
		ap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(ap)
		tx = lato + 14
	_rtl(box, tx, 6, w - tx - 10, box.size.y - 10, testo, 14)
	var scheda := {}
	if n >= Regole.INV:
		scheda = {"tec": n - Regole.INV}
	elif R.scoperta(n) or (vista >= 0 and R.conosce(vista, n)):
		var cc := R.cosa(n)
		if cc.begins_with("ev:"):
			scheda = {"ev": cc.substr(3)}
		elif cc.begins_with("inv:"):
			scheda = {"tec": R.invenzione_di(n)}
	if not scheda.is_empty() and box.size.y > 60:
		_btn(box, w - 104, box.size.y - 42, 96, 34, "Scheda", func():
			overlay = "scheda"
			overlay_dati = scheda
			sporco = true, BTN_AZIONE, 15)

func _evidenzia(r: int, fase: String) -> void:
	var ev := {}
	if sel_nodo != -999 and sel_nodo != Regole.PRESENTE:
		ev[sel_nodo] = ORO
	if fase == "gioco:movimento" and sel_unita >= 0:
		var u := R.unita(sel_unita)
		if not u.is_empty():
			if int(u["pos"]) == Regole.PRESENTE:
				for h in T.ESAGONI.size():
					if R.puo_inviare(sel_unita, h) == "":
						ev[h] = CIANO.darkened(0.2)
			else:
				var dd := R.destinazioni(sel_unita)
				for k in dd:
					ev[int(k)] = D.TEC_COLORE[int(dd[k][0])]
	elif fase == "opposizione":
		var q := R.richiesta_opposizione()
		if not q.is_empty():
			ev[int(q[0])] = ROSSO
	tavolo.evidenzia(ev)

# ---------------------------------------------------------------- finestre sopra il tavolo

func _finestra(w: float, h: float, pw: float, ph: float, titolo: String) -> Panel:
	var velo := _pan(radice, 0, 0, w, h, Color(0, 0, 0.02, 0.6), Color(0, 0, 0, 0), 0, 0)
	pw = minf(pw, w - 20)
	ph = minf(ph, h - 20)
	var p := _pan(radice, (w - pw) / 2, (h - ph) / 2, pw, ph, Color(0.04, 0.05, 0.15, 0.98), CIANO, 2, 14)
	_lab(p, 0, 14, pw, titolo, 28, CIANO2, font_t, HORIZONTAL_ALIGNMENT_CENTER)
	return p

func _overlay(w: float, h: float) -> void:
	match overlay:
		"regole":
			_regole(w, h)
		"carta":
			var r := int(overlay_dati["r"])
			var velo := _pan(radice, 0, 0, w, h, Color(0, 0, 0.02, 0.75), Color(0, 0, 0, 0), 0, 0)
			var cw := minf(w - 40, (h - 120) * 1.5)
			var ch := cw / 1.5
			var carta := _img(radice, (w - cw) / 2, (h - ch) / 2 - 30, cw, ch, "res://assets/img/carta_%s.webp" % D.RAZZE[r], false)
			if Tema.FOTO and R != null:
				_foto(carta, r)
			_btn(radice, (w - 240) / 2, (h + ch) / 2 - 10, 240, 52, "Chiudi", func():
				overlay = ""
				sporco = true, PANNELLO2, 20)
		"menu":
			var p := _finestra(w, h, 560, 440, "MENU")
			var y := 80.0
			for v in [["Torna alla partita", func():
					overlay = ""
					sporco = true], ["Regolamento", func():
					overlay = "regole"
					sporco = true], ["Esci al menu principale (la partita resta salvata)", func():
					overlay = ""
					schermo = "menu"
					R = null
					ospite = false
					sporco = true]]:
				_btn(p, 20, y, p.size.x - 40, 58, v[0], v[1], PANNELLO2, 19 if p.size.x > 480 else 15)
				y += 72
			var vel: String = ["lenta", "normale", "veloce"][[0.5, 1.0, 2.0].find(velocita)]
			_btn(p, 20, y, p.size.x - 40, 58, "Velocità del computer: " + vel, func():
				velocita = {0.5: 1.0, 1.0: 2.0, 2.0: 0.5}[velocita]
				sporco = true, PANNELLO2, 19)
		"tutorial":
			var pw := minf(760.0, w - 40)
			var p := _pan(radice, (w - pw) / 2, h - 420, pw, 300, Color(0.05, 0.06, 0.18, 0.97), ORO, 2, 12)
			_lab(p, 20, 12, pw - 40, "TUTORIAL", 22, ORO, font_t)
			_rtl(p, 20, 50, pw - 40, 190, tut_testo, 17)
			_btn(p, pw - 220, 246, 200, 44, "Ho capito", func():
				overlay = ""
				sporco = true, BTN_AZIONE, 18)
		"fine":
			_fine(w, h)
		"cronaca":
			_cronaca(w, h)
		"scheda":
			_scheda(w, h)

## scheda Reborn di un evento o di una tecnologia: illustrazione, zona, costo, effetti per razza, storia
func _scheda(w: float, h: float) -> void:
	var velo := _pan(radice, 0, 0, w, h, Color(0, 0, 0.02, 0.72), Color(0, 0, 0, 0), 0, 0)
	var pw := minf(1000.0, w - 30)
	var ph := minf(790.0, h - 30)
	var ev: String = overlay_dati.get("ev", "")
	var t := int(overlay_dati.get("tec", -1))
	var col: Color = Color("#ffd36b") if ev != "" else D.TEC_COLORE[t]
	var p := _pan(radice, (w - pw) / 2, (h - ph) / 2, pw, ph, Color(0.03, 0.04, 0.12, 0.99), col, 3, 16)
	var ih := minf(pw * 0.5, ph * 0.46)
	var im := _img(p, 3, 3, pw - 6, ih, "res://assets/img/ev_%s.webp" % ev if ev != "" else "res://assets/img/tec_%d.webp" % t)
	var tit := _pan(p, 30, ih - 34, pw - 60, 58, Color(0.02, 0.03, 0.1, 0.94), col, 2, 10)
	_lab(tit, 0, 12, pw - 60, (D.EVENTI[ev]["nome"] if ev != "" else D.TEC_NOME[t]).to_upper(), 26, TESTO, font_t, HORIZONTAL_ALIGNMENT_CENTER)
	var y := ih + 36
	var sotto := ""
	var storia := ""
	var righe := []
	if ev != "":
		var e: Dictionary = D.EVENTI[ev]
		sotto = "EVENTO GALATTICO  ·  zona %s  ·  costo per invertirlo o ripristinarlo: %d crediti" % [e["sub"], e["costo"]]
		storia = Testi.EVENTO_TESTO.get(ev, "")
		for r in 6:
			var dp := -int(e["pv"][r])
			var dr := -int(e["rp"][r])
			righe.append([r, dp, dr])
	else:
		sotto = "TECNOLOGIA  ·  invenzione originale: costo %d  ·  invenzione secondaria: costo %d" % [D.INV_COSTO[t], D.INV2_COSTO[t]]
		storia = Testi.TEC_TESTO[t]
		for r in 6:
			righe.append([r, -int(D.TEC_PV[t][r]), -int(D.TEC_RP[t][r])])
	if pw < 700:
		_rtl(p, 12, y, pw - 24, 44, "[color=#%s]%s[/color]" % [col.to_html(false), sotto], 13)
		y += 18
	else:
		_lab(p, 30, y, pw - 60, sotto, 16, col, font_m)
	y += 30
	_lab(p, 30, y, pw - 60, "Se %s:" % ("viene invertito" if ev != "" else "si scollega"), 16, GRIGIO)
	y += 26
	var stretta := pw < 700
	var colr := 3 if stretta else 6
	var mx := 12.0 if stretta else 30.0
	var cw := (pw - 2 * mx) / colr
	for i in 6:
		var rr: int = righe[i][0]
		var c := _pan(p, mx + (i % colr) * cw, y + (i / colr) * 98, cw - 6, 92, Color(0.05, 0.07, 0.18, 0.95), D.COLORE[rr].darkened(0.3), 1, 8)
		_img(c, 6, 6, 50, 80, "res://assets/img/ritratto_%s.webp" % D.RAZZE[rr])
		_lab(c, 60, 4, cw - 70, D.NOME_RAZZA[rr], 15, D.COLORE[rr].lightened(0.2), font_m)
		var dp: int = righe[i][1]
		var dr: int = righe[i][2]
		_lab(c, 60, 30, cw - 70, "PV %+d" % dp if dp != 0 else "PV =", 17, VERDE if dp > 0 else (ROSSO if dp < 0 else GRIGIO), font_m)
		_lab(c, 60, 56, cw - 70, "RP %+d" % dr if dr != 0 else "RP =", 17, VERDE if dr > 0 else (ROSSO if dr < 0 else GRIGIO), font_m)
	y += 104 if not stretta else 200
	if t >= 0 and R != null and not R.S.is_empty():
		var on := R.collegata(t, true)
		var vero := R.collegata(t, false)
		var stato := "[color=#49e39a]collegata al presente[/color]: un percorso di flussi scoperti va dall'invenzione all'indicatore di stato." if vero else ("[color=#ffd36b]collegata per presunzione[/color]: il percorso passa per tessere ancora coperte, che si considerano collegate finché non vengono girate (9.6). Girandole potrebbe scollegarsi." if on else "[color=#ff5c6c]scollegata[/color]: nessun percorso porta dall'invenzione all'indicatore di stato.")
		storia = "Stato attuale: " + stato + " Sul tabellone i suoi flussi accesi sono quelli raggiunti dall'invenzione; quelli spenti non portano da nessuna parte.\n\n[i]" + storia + "[/i]"
	else:
		storia = "[i]%s[/i]" % storia
	_rtl(p, mx, y, pw - 2 * mx, ph - y - 80, storia, 17 if not stretta else 14)
	_btn(p, (pw - 220) / 2, ph - 66, 220, 50, "Chiudi", func():
		overlay = ""
		sporco = true, PANNELLO2, 19)

func _passa(w: float, h: float) -> void:
	var p := _finestra(w, h, 640, 300, "PASSA IL DISPOSITIVO")
	_rtl(p, 30, 80, 580, 100, "Tocca a [b]%s[/b]. Gli altri non guardino: si vedranno le tessere che ha ricercato." % R.nome_giocatore(passa_a), 19)
	_btn(p, 180, 210, 280, 56, "Sono pronto", func():
		visto_da = passa_a
		passa_a = -1
		tavolo.aggiorna(vista)
		sporco = true, BTN_AZIONE, 20)

## «La storia riscritta»: il racconto di fine partita, a pagine senza barre di scorrimento
var pagina_cronaca := 0
func _cronaca(w: float, h: float) -> void:
	var p := _finestra(w, h, 1000, 780, "LA STORIA RISCRITTA" if w >= 700 else "LA NUOVA STORIA")
	var pw := p.size.x
	var ph := p.size.y
	var st := pw < 700
	var mx := 16.0 if st else 36.0
	var dim := 15 if st else 18
	var larg := pw - 2 * mx
	var alto := ph - 70 - 80
	# pagine: si riempiono con i paragrafi stimando le righe che occupano
	var f: Font = font_b
	var pagine := [[]]
	var usato := 0.0
	for par in Cronaca.paragrafi(R):
		var pulito: String = str(par)
		for tag in ["[b]", "[/b]", "[color=#ffd36b]", "[/color]"]:
			pulito = pulito.replace(tag, "")
		var righe := 0
		for riga in pulito.split("\n"):
			righe += maxi(1, ceili(f.get_string_size(riga, HORIZONTAL_ALIGNMENT_LEFT, -1, dim).x / (larg - 10)))
		var alt := righe * dim * 1.42 + dim * 0.9
		if usato + alt > alto and not pagine[pagine.size() - 1].is_empty():
			pagine.append([])
			usato = 0.0
		pagine[pagine.size() - 1].append(par)
		usato += alt
	pagina_cronaca = clampi(pagina_cronaca, 0, pagine.size() - 1)
	_rtl(p, mx, 66, larg, alto, "\n\n".join(pagine[pagina_cronaca]), dim)
	var by := ph - 70
	var bw := minf(200.0, (pw - 2 * mx - 24) / 3)
	_btn(p, mx, by, bw, 50, "Indietro", func():
		pagina_cronaca -= 1
		sporco = true, PANNELLO2, 17, pagina_cronaca > 0)
	_lab(p, mx + bw + 6, by + 12, pw - 2 * mx - 3 * bw - 12, "pagina %d di %d" % [pagina_cronaca + 1, pagine.size()], 16, GRIGIO, font_b, HORIZONTAL_ALIGNMENT_CENTER)
	_btn(p, pw - mx - 2 * bw - 12, by, bw, 50, "Avanti", func():
		pagina_cronaca += 1
		sporco = true, PANNELLO2, 17, pagina_cronaca < pagine.size() - 1)
	_btn(p, pw - mx - bw, by, bw, 50, "Chiudi", func():
		overlay = "fine" if bool(R.S["fine"]) else ""
		sporco = true, BTN_FINE, 17)

func _fine(w: float, h: float) -> void:
	var p := _finestra(w, h, 900, 640 if w >= 700 else h - 20, "LA STORIA SI È FERMATA" if w >= 700 else "FINE")
	var pw := p.size.x
	var ph := p.size.y
	var st := pw < 700
	_rtl(p, 20 if st else 30, 70, pw - (40 if st else 60), 110 if st else 70, "Il Viaggio nel Tempo è scollegato: nessuno può più cambiare il passato. Si girano tutte le tessere, si calcolano i collegamenti veri delle tecnologie e si contano i punti vittoria.", 17, GRIGIO)
	var cl := []
	for g in R.S["gioc"].size():
		cl.append([R.pv_giocatore(g), g])
	cl.sort()
	cl.reverse()
	var y := 140.0 if not st else 190.0
	var rh := minf(74.0, (ph - y - (90 if not st else 280)) / maxf(1, cl.size()))
	for c in cl:
		var g: int = c[1]
		var vince: bool = R.S["vinc"].has(g)
		var gi: Dictionary = R.S["gioc"][g]
		var x := 40.0 if not st else 16.0
		for r in gi["razze"]:
			_img(p, x, y, rh - 8, rh - 8, "res://assets/img/ritratto_%s.webp" % D.RAZZE[r])
			x += rh - 4
		_lab(p, x + 10, y + (rh - 36) / 2, pw - x - 140, R.nome_giocatore(g) + ("   VINCE" if vince else ""), 21 if not st else 16, D.COLORE[int(gi["razze"][0])].lightened(0.2), font_m)
		_lab(p, pw - 200, y + (rh - 40) / 2, 160 if not st else 184, "%d PV" % c[0], 26 if not st else 20, ORO if vince else TESTO, font_t, HORIZONTAL_ALIGNMENT_RIGHT)
		y += rh
	var bw := (pw - 80 - 3 * 14) / 4.0 if not st else pw - 32
	var bxs := [40.0, 40.0 + (bw + 14), 40.0 + 2 * (bw + 14), 40.0 + 3 * (bw + 14)] if not st else [16.0, 16.0, 16.0, 16.0]
	var bys := [570.0, 570.0, 570.0, 570.0] if not st else [ph - 256, ph - 196, ph - 136, ph - 76]
	_btn(p, bxs[3], bys[3], bw, 52, "La storia riscritta", func():
		overlay = "cronaca"
		pagina_cronaca = 0
		sporco = true, BTN_AZIONE, 17)
	_btn(p, bxs[0], bys[0], bw, 52, "Replay della partita", _avvia_replay, BTN_AZIONE, 17)
	_btn(p, bxs[1], bys[1], bw, 52, "Guarda il tavolo", func():
		overlay = ""
		sporco = true, PANNELLO2, 18)
	_btn(p, bxs[2], bys[2], bw, 52, "Menu principale", func():
		overlay = ""
		schermo = "menu"
		sporco = true, BTN_FINE, 18)

## regolamento a pagine (niente barre di scorrimento): capitoli a sinistra, testo a destra
var regole_indice := false   # telefono: elenco dei capitoli al posto del testo
func _regole(w: float, h: float) -> void:
	if w < 700:
		_regole_strette(w, h)
		return
	var p := _finestra(w, h, 1500, 940, "REGOLAMENTO")
	var pw := p.size.x
	var ph := p.size.y
	var lw := 330.0
	var y := 66.0
	var cap: Array = Testi.CAPITOLI
	var bh := minf(38.0, (ph - 150) / cap.size())
	for i in cap.size():
		var ii := i
		_btn(p, 16, y, lw, bh - 4, cap[i][0], func():
			capitolo = ii
			pagina_regole = 0
			sporco = true, BTN_AZIONE if i == capitolo else PANNELLO2, 14)
		y += bh
	var pagine := _pagine(cap[capitolo][1], int((pw - lw - 60) / 9.2), int((ph - 160) / 25.0))
	var con_immagine := str(cap[capitolo][0]).begins_with("11.")
	if con_immagine:
		pagine.insert(0, "")
	pagina_regole = clampi(pagina_regole, 0, pagine.size() - 1)
	_lab(p, lw + 40, 62, pw - lw - 60, cap[capitolo][0], 22, ORO, font_m)
	if con_immagine and pagina_regole == 0:
		_img(p, lw + 40, 98, pw - lw - 60, ph - 170, "res://assets/img/linea_tempo_orizzontale.webp", false)
	else:
		_rtl(p, lw + 40, 98, pw - lw - 60, ph - 170, pagine[pagina_regole], 17)
	_btn(p, lw + 40, ph - 66, 180, 48, "Indietro", func():
		pagina_regole -= 1
		sporco = true, PANNELLO2, 17, pagina_regole > 0)
	_lab(p, lw + 230, ph - 56, 200, "pagina %d di %d" % [pagina_regole + 1, pagine.size()], 17, GRIGIO, font_b, HORIZONTAL_ALIGNMENT_CENTER)
	_btn(p, lw + 440, ph - 66, 180, 48, "Avanti", func():
		pagina_regole += 1
		sporco = true, PANNELLO2, 17, pagina_regole < pagine.size() - 1)
	_btn(p, pw - 196, ph - 66, 180, 48, "Chiudi", func():
		overlay = ""
		sporco = true, BTN_FINE, 17)

## regolamento su schermo stretto: indice oppure testo del capitolo a tutta larghezza
func _regole_strette(w: float, h: float) -> void:
	var p := _finestra(w, h, w, h, "REGOLAMENTO")
	var pw := p.size.x
	var ph := p.size.y
	var cap: Array = Testi.CAPITOLI
	if regole_indice:
		var y := 64.0
		var bh := minf(52.0, (ph - 140) / cap.size())
		for i in cap.size():
			var ii := i
			_btn(p, 14, y, pw - 28, bh - 6, cap[i][0], func():
				capitolo = ii
				pagina_regole = 0
				regole_indice = false
				sporco = true, BTN_AZIONE if i == capitolo else PANNELLO2, 15)
			y += bh
		_btn(p, pw - 150, ph - 62, 136, 46, "Chiudi", func():
			overlay = ""
			sporco = true, BTN_FINE, 16)
		return
	var pagine := _pagine(cap[capitolo][1], int((pw - 28) / 8.6), int((ph - 200) / 23.0))
	pagina_regole = clampi(pagina_regole, 0, pagine.size() - 1)
	_btn(p, 14, 58, pw - 28, 40, cap[capitolo][0] + "  (indice)", func():
		regole_indice = true
		sporco = true, PANNELLO2, 15)
	_rtl(p, 14, 108, pw - 28, ph - 180, pagine[pagina_regole], 15)
	var bw := (pw - 28 - 16) / 3.0
	_btn(p, 14, ph - 62, bw, 46, "Indietro", func():
		if pagina_regole > 0:
			pagina_regole -= 1
		elif capitolo > 0:
			capitolo -= 1
			pagina_regole = 999
		sporco = true, PANNELLO2, 15, pagina_regole > 0 or capitolo > 0)
	_btn(p, 14 + bw + 8, ph - 62, bw, 46, "Avanti", func():
		if pagina_regole < pagine.size() - 1:
			pagina_regole += 1
		elif capitolo < cap.size() - 1:
			capitolo += 1
			pagina_regole = 0
		sporco = true, PANNELLO2, 15, pagina_regole < pagine.size() - 1 or capitolo < cap.size() - 1)
	_btn(p, 14 + 2 * (bw + 8), ph - 62, bw, 46, "Chiudi", func():
		overlay = ""
		sporco = true, BTN_FINE, 15)

## divide un testo in pagine che stanno nel riquadro (stima con caratteri per riga e righe per pagina)
func _pagine(testo: String, car_riga: int, righe: int) -> Array:
	var pag := []
	var cur := ""
	var usate := 0
	for par_ in testo.split("\n"):
		var n := maxi(1, int(ceil(float(par_.length()) / car_riga)))
		if usate + n > righe and cur != "":
			pag.append(cur.strip_edges())
			cur = ""
			usate = 0
		cur += par_ + "\n"
		usate += n
	if cur.strip_edges() != "":
		pag.append(cur.strip_edges())
	if pag.is_empty():
		pag.append("")
	return pag

func _intro_tutorial(w: float, h: float) -> void:
	var pagine: Array = Testi.TUTORIAL_INTRO
	var p := _finestra(w, h, 1240, 900, pagine[tut_intro][0])
	var pw := p.size.x
	var ph := p.size.y
	var imm := ["res://assets/img/carta_zytal.webp", "res://assets/img/fascia_tempo.webp", "res://assets/img/tec_3.webp", "res://assets/img/ev_zb_war1.webp"]
	var st := pw < 700
	var mx := 40.0 if not st else 14.0
	var ih := minf(340.0, ph * (0.38 if not st else 0.22))
	_img(p, mx, 66, pw - 2 * mx, ih, imm[tut_intro % imm.size()], tut_intro != 0)
	_rtl(p, mx, 80 + ih, pw - 2 * mx, ph - ih - 170, pagine[tut_intro][1], 18 if not st else 14)
	_btn(p, mx, ph - 76, 200 if not st else 130, 54, "Indietro", func():
		tut_intro = maxi(0, tut_intro - 1)
		sporco = true, PANNELLO2, 18, tut_intro > 0)
	_lab(p, 0, ph - 64, pw, "%d / %d" % [tut_intro + 1, pagine.size()], 18, GRIGIO, font_b, HORIZONTAL_ALIGNMENT_CENTER)
	_btn(p, pw - (280 if not st else 144), ph - 76, 240 if not st else 130, 54, "Avanti" if tut_intro < pagine.size() - 1 else "Gioca!", func():
		tut_intro += 1
		if tut_intro >= pagine.size():
			tut_intro = -1
		sporco = true, BTN_AZIONE, 19)

# ============================================================================ prove automatiche (screenshot)

func _prova(tipo: String) -> void:
	await get_tree().process_frame
	match tipo:
		"menu":
			pass
		"nuova":
			schermo = "nuova"
			sporco = true
		"entra":
			schermo = "entra"
			ospite_codice = "ABCD"
			sporco = true
		"sala":
			schermo = "sala"
			sporco = true
		"regole":
			overlay = "regole"
			capitolo = int(par.get("cap", "1"))
			sporco = true
		"partita", "avanzata":
			posti_cfg = []
			scenario = "6"
			_adatta_posti()
			par["seme"] = "77"
			variante = int(par.get("var", "0"))
			_nuova_partita()
			if tipo == "avanzata":
				# il computer gioca alcuni turni per tutti
				for i in 6:
					posti_cfg[i]["tipo"] = "ia"
				for g in R.S["gioc"]:
					g["tipo"] = "ia"
				var passi := 0
				var fase_voluta := str(par.get("fase", ""))
				while passi < 4000 and not bool(R.S["fine"]):
					var cdx := R.chi_decide()
					if int(R.S["turno"]) >= int(par.get("turni", "4")) and (fase_voluta == "" or (int(cdx[0]) == 5 and cdx[1] == fase_voluta)):
						break
					if par.has("opp") and cdx[1] == "opposizione" and int(R.S["turno"]) >= 2:
						break
					var a := ia.decidi()
					if a.is_empty() or not R.applica(a):
						var ripiego := {"qg:mantieni": "fine_qg", "gioco:movimento": "fine_mov", "gioco:scontri": "fine_scontri", "gioco:modifiche": "fine_turno"}
						var cd := R.chi_decide()
						if ripiego.has(cd[1]) and R.applica({"a": ripiego[cd[1]]}):
							azioni.append({"a": ripiego[cd[1]]})
					else:
						azioni.append(a)
					passi += 1
				R.S["gioc"][5]["tipo"] = "umano"
				if par.has("opp") and R.chi_decide()[1] == "opposizione":
					R.S["gioc"][5]["tipo"] = "ia"
					R.S["gioc"][R.giocatore_di(int(R.chi_decide()[0]))]["tipo"] = "umano"
				_inizia_schermo_partita()
				if par.has("replay"):
					gioc_cfg = R.S["gioc"].duplicate(true)
					_avvia_replay()
				if par.has("duello"):
					_duello({"tipo": "COMBATTIMENTO", "nodo": "4c Guerra Zytal-Buralti III", "a": [5, 1, "Attacco", 3, 5], "b": [0, 0, "Difesa", 2, 4],
						"esito": "DIFENSORE DISTRUTTO", "buono": true, "regola": "Attacco + dado più alto di difesa + dado; pari: muoiono entrambi"})
		"tutorial":
			_avvia_tutorial()
			if par.has("salta"):
				tut_intro = -1
				velocita = 2.0
		"fine":
			posti_cfg = []
			_adatta_posti()
			par["seme"] = "5"
			_nuova_partita()
			R._fine_partita()
			overlay = "fine"
		"scheda":
			posti_cfg = []
			_adatta_posti()
			par["seme"] = "77"
			_nuova_partita()
			overlay = "scheda"
			overlay_dati = {"ev": str(par.get("ev", "plague"))} if not par.has("tec") else {"tec": int(par["tec"])}
	sporco = true
	if par.has("vista"):
		tavolo.vista(str(par["vista"]))
		sporco = true
	if par.has("cam"):
		var c := str(par["cam"]).split(",")
		tavolo.bersaglio = Vector3(float(c[0]), 0, float(c[1]))
		tavolo.dist = float(c[2])
		tavolo.pitch = deg_to_rad(float(c[3]))
		tavolo.aggiorna_camera()
	if par.has("tab"):
		tel_scheda = str(par["tab"])
		tel_ultima_decisione = "x"
		sporco = true
	if par.has("ov"):
		overlay = str(par["ov"])
	if par.has("sel") and R != null:
		# prova: seleziona una tessera (sel=auto: la prima scoperta con dei flussi)
		if str(par["sel"]) == "auto":
			for h in T.ESAGONI.size():
				if R.scoperta(h) and R.raggio(h, 0) + R.raggio(h, 1) + R.raggio(h, 2) > 0:
					sel_nodo = h
					break
		else:
			sel_nodo = int(par["sel"])
		sporco = true
	if par.has("foto"):
		for i in int(par.get("attesa", "40")):
			await get_tree().process_frame
		if par.has("duello_ms"):
			duelli = [{"tipo": "COMBATTIMENTO", "nodo": "4c Guerra Zytal-Buralti III", "a": [5, 1, "Attacco", 3, 5], "b": [0, 0, "Difesa", 2, 4],
				"esito": "DIFENSORE DISTRUTTO", "buono": true, "regola": "Attacco + dado più alto di difesa + dado; pari: muoiono entrambi"}]
			velocita = 0.05
			duello_t0 = Time.get_ticks_msec() - int(int(par["duello_ms"]) / velocita)
			sporco = true
			for i in 3:
				await get_tree().process_frame
		if par.has("clic"):
			var c := str(par["clic"]).split(",")
			_clic_tavolo(int(c[0]), int(c[1]) if c.size() > 1 else -1)
			for i in 10:
				await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		img.save_png(str(par["foto"]))
		get_tree().quit()
