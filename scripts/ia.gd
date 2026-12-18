class_name IA
extends RefCounted
## Giocatore del computer per Time Agent. Ragiona come suggeriscono le «Note del giocatore» del regolamento:
## - punta agli eventi che spostano di più il distacco in PV dal primo (eventi «altalena» della propria razza);
## - cerca e distrugge gli operativi che si oppongono prima di alterare un evento;
## - le squadre servono a ripulire le tessere, gli agenti a restare nascosti a difendere;
## - si oppone quando l'avversario potrebbe danneggiarla nella tessera in cui si trova;
## - scollega il Viaggio nel Tempo (girando una tessera o invertendo un'invenzione) solo se così vince;
## - sceglie di giocare tardi nell'ordine di turno, ma per primo quando può chiudere la partita in testa.
## Non bara: delle tessere coperte conosce solo quelle che ha ricercato (e in quale zona sta ogni evento,
## che è scritto sul tabellone).

const T := preload("res://scripts/dati_tessere.gd")
const D := preload("res://scripts/dati.gd")

var R: Regole
var r := 0
var livello := 2          # 1 facile, 2 normale, 3 esperto
var _memo := {}           # decisioni già prese in questo turno (non toccano lo stato della partita)
const CREDITI_PER_PV := 10.0
## quanto vale un PV in crediti: chi è ricco spende più volentieri
func _ppv() -> float:
	return maxf(CREDITI_PER_PV, float(R.S["cr"][r]) / 6.0)

func _init(regole: Regole = null) -> void:
	R = regole

# ------------------------------------------------------------------ valutazione

## punteggio della posizione per la razza r (in PV di distacco dal migliore degli altri)
func valuta(st: Dictionary, chi := -1) -> float:
	if chi < 0:
		chi = r
	var g := R.giocatore_di(chi)
	var mio := 0.0
	var mio_rp := 0.0
	var altri := -999.0
	var rp_altri := 0.0
	var n_altri := 0
	for gi in R.S["gioc"].size():
		var v := 0.0
		var p := 0.0
		for rr in R.S["gioc"][gi]["razze"]:
			v += Regole.punti_da(st, rr, "pv")
			p += Regole.punti_da(st, rr, "rp")
		if gi == g:
			mio = v
			mio_rp = p
		else:
			altri = maxf(altri, v)
			rp_altri += p
			n_altri += 1
	var margine := mio - altri
	if not bool(st.get("t3", true)):
		# la partita finirebbe subito
		return (80.0 if margine > 0 else (35.0 if margine == 0 else -80.0)) + margine
	var rp_medio := rp_altri / maxf(1.0, n_altri)
	# chi è in testa vuole un Viaggio nel Tempo fragile (pochi indicatori raggiunti), chi insegue robusto
	var spenti := 7 - int(st.get("tt_acc", 7))
	var rete_tt := float(st.get("tt_rag", 60))
	var fragilita := 0.0
	var pressione := 1.0 + float(R.S["turno"]) / 15.0
	if margine >= 0.0:
		fragilita = pressione * spenti * 3.0 + (70.0 - rete_tt) * 0.2 + (6.0 if spenti >= 5 else 0.0)
	elif margine < -3.0:
		fragilita = -spenti * 0.3
	return margine + 0.12 * (mio_rp - rp_medio) + fragilita

var _st0 := {}
var _basi := {}
func stato0() -> Dictionary:
	if _st0.is_empty():
		_st0 = R.stato_attuale()
	return _st0

func base(chi := -1) -> float:
	if chi < 0:
		chi = r
	if not _basi.has(chi):
		_basi[chi] = valuta(stato0(), chi)
	return _basi[chi]

## effetto di alterare il nodo n (evento/invenzione) e/o ruotarlo di g giri, per la razza chi
func delta_azione(n: int, alterare: bool, giri: int, chi := -1) -> float:
	var b := base(chi)
	var salvato := {}
	if n >= Regole.INV:
		if alterare:
			R.S["inv_orig"][n - Regole.INV] = not bool(R.S["inv_orig"][n - Regole.INV])
		var v := valuta(R.stato_attuale(), chi)
		if alterare:
			R.S["inv_orig"][n - Regole.INV] = not bool(R.S["inv_orig"][n - Regole.INV])
		return v - b
	var st: Dictionary = R.S["tess"][n]
	salvato = st.duplicate()
	if alterare:
		st["inv"] = not bool(st["inv"])
	if not bool(st["su"]):
		st["su"] = true
	st["rot"] = posmod(int(st["rot"]) + giri, 6)
	var v2 := valuta(R.stato_attuale(), chi)
	st["inv"] = salvato["inv"]
	st["su"] = salvato["su"]
	st["rot"] = salvato["rot"]
	return v2 - b

## miglior combinazione di modifiche in un nodo scoperto: [guadagno, alterare, giri, costo]
func migliore_modifica(n: int, chi := -1, crediti := 9999) -> Array:
	var best := [0.0, false, 0, 0]
	var costo_alt := R.costo_alterazione(n)
	var opzioni := []
	if costo_alt >= 0:
		opzioni.append([true, 0])
	if n < Regole.INV:
		for g in range(1, 6):
			opzioni.append([false, g])
			if costo_alt >= 0:
				opzioni.append([true, g])
	for o in opzioni:
		var c := (costo_alt if o[0] else 0) + (D.COSTO_ROTAZIONE if o[1] != 0 else 0)
		if c > crediti:
			continue
		var gu := delta_azione(n, o[0], o[1], chi)
		var util := gu - c / _ppv()
		if util > best[0] - best[3] / _ppv() + 0.001 and gu > 0.4:
			best = [gu, o[0], o[1], c]
	return best

## eventi ancora da localizzare (per la razza) in una sottozona, e tessere coperte sconosciute
func _sconosciute(sub: String) -> Array:
	var l := []
	for h in T.ESAGONI.size():
		if T.ESAGONI[h]["sub"] == sub and not R.scoperta(h) and not R.conosce(r, h):
			l.append(h)
	return l

func _eventi_ignoti(sub: String) -> Array:
	var noti := {}
	for h in T.ESAGONI.size():
		if T.ESAGONI[h]["sub"] == sub and R.conosce(r, h):
			var c := R.cosa(h)
			if c != "":
				noti[c] = true
	var l := []
	for k in D.EVENTI:
		if D.EVENTI[k]["sub"] == sub and not noti.has("ev:" + k):
			l.append(k)
	return l

## valore di un evento invertito/ripristinato per la razza (senza conoscere dove sia)
var _val_ev := {}
func valore_evento(k: String) -> float:
	if _val_ev.has(k):
		return _val_ev[k]
	var st := stato0().duplicate()
	var b := base()
	st[k] = not bool(st[k])
	var v := valuta(st) - b
	_val_ev[k] = v
	return v

## valore atteso di andare nel nodo h: [guadagno in PV, costo di modifica stimato]
var _cache_nodi := {}
func valore_nodo(h: int, crediti: int) -> Array:
	var ch := "%d_%d" % [h, crediti / 10]
	if _cache_nodi.has(ch):
		return _cache_nodi[ch]
	var v := _valore_nodo(h, crediti)
	_cache_nodi[ch] = v
	return v

## tessere d'uscita del Viaggio nel Tempo verso il presente (dalle note del giocatore: è lì che si taglia)
var _uscite := {}
func _uscita_tt(h: int) -> bool:
	if _uscite.is_empty():
		for ind in T.INDICATORI:
			if int(ind[0]) == Regole.TT:
				for p in ind[2]:
					_uscite[int(p[0])] = true
	return _uscite.has(h)

func _valore_nodo(h: int, crediti: int) -> Array:
	var v := _valore_nodo_base(h, crediti)
	# difesa: dove un nemico potrebbe cambiare il passato a nostro danno, un nostro operativo
	# che si oppone lo blocca (9.2) e può cercarlo e distruggerlo
	var danno := _danno(h)
	if danno > 1.0:
		v = [float(v[0]) + danno * 0.7, v[1]]
	# chi è in testa va a prendere posizione sulle uscite del Viaggio nel Tempo
	if h < Regole.INV and _uscita_tt(h) and int(R.S["turno"]) >= 3:
		var m := base()
		if m >= 0.0:
			var extra := 1.6 + minf(m, 8.0) * 0.2
			# quando restano pochi indicatori accesi, si punta proprio alle loro tessere d'uscita
			if int(stato0().get("tt_acc", 7)) <= 2 and _porta_accesa(h):
				extra += 5.0 if not R.scoperta(h) else 3.5
			v = [float(v[0]) + extra, v[1]]
	return v

var _porte_accese := {}
func _porta_accesa(h: int) -> bool:
	if _porte_accese.is_empty():
		var acc := R.indicatori_accesi(true)
		_porte_accese["_"] = true
		for i in acc.size():
			if acc[i] and int(T.INDICATORI[i][0]) == Regole.TT:
				for p in T.INDICATORI[i][2]:
					_porte_accese[int(p[0])] = true
	return _porte_accese.has(h)

func _valore_nodo_base(h: int, crediti: int) -> Array:
	if h >= Regole.INV:
		var m := migliore_modifica(h, r, crediti)
		return [m[0], m[3]]
	if R.scoperta(h) or R.conosce(r, h):
		var m2 := migliore_modifica(h, r, crediti)
		return [m2[0] * (1.0 if R.scoperta(h) else 0.85), m2[3]]
	# girare una tessera coperta ha un valore di per sé: apre nuovi flussi e mostra a tutti cosa c'è
	var esplora := maxf(0.35, 1.1 - float(R.S["turno"]) * 0.03)
	if R.conosce(r, h):
		return [0.0, 0]
	var ignote := _sconosciute(T.ESAGONI[h]["sub"])
	if ignote.is_empty():
		return [esplora, 0]
	var tot := 0.0
	var costo := 0.0
	for k in _eventi_ignoti(T.ESAGONI[h]["sub"]):
		var v := valore_evento(k)
		if v > 0.5:
			tot += v
			costo += D.EVENTI[k]["costo"]
	return [tot / ignote.size() * 0.8 + esplora, costo / maxf(1.0, ignote.size())]

## operativi della razza (e dei compagni) già in un nodo
func _mie_in(n: int, escluso := -1) -> int:
	var c := 0
	for u in R.unita_in(n):
		if R.stessa_squadra(int(u["r"]), r) and int(u["id"]) != escluso:
			c += 1
	return c

## quanto vale mandare un operativo in più in un nodo dove ce ne sono già dei nostri:
## il primo prende tutto, un secondo serve solo se ci sono nemici da cercare e combattere, poi quasi niente
func _resa(n: int, escluso := -1) -> float:
	var mie := _mie_in(n, escluso)
	if mie == 0:
		return 1.0
	var serve := 1 + mini(2, _nemici_in(n))
	if mie < serve:
		return 0.55
	return 0.04

## quanto ci farebbe male un nemico presente nel nodo alterandolo (0 se nessun nemico o nessun danno)
func _danno(n: int) -> float:
	if n < Regole.INV and not R.scoperta(n):
		return 0.0
	if R.costo_alterazione(n) < 0:
		return 0.0
	var nemici := {}
	for u in R.unita_in(n):
		if not R.stessa_squadra(int(u["r"]), r):
			nemici[int(u["r"])] = true
	if nemici.is_empty():
		return 0.0
	var per_noi := delta_azione(n, true, 0, r)
	if per_noi >= -1.0:
		return 0.0
	for e in nemici:
		if delta_azione(n, true, 0, int(e)) > 0.5:
			return -per_noi
	return 0.0

## rischio di trovare operativi ostili nel nodo (numero di nemici presenti)
func _nemici_in(n: int) -> int:
	var c := 0
	for u in R.unita_in(n):
		if not R.stessa_squadra(int(u["r"]), r):
			c += 1
	return c

# ------------------------------------------------------------------ decisione

## prossima azione dell'IA per la razza che deve decidere ora (o {} se non tocca all'IA)
func decidi() -> Dictionary:
	var cd := R.chi_decide()
	r = int(cd[0])
	_cache_nodi.clear()
	_st0 = {}
	_basi = {}
	_val_ev = {}
	_porte_accese = {}
	if r < 0:
		return {}
	var cosa: String = cd[1]
	if cosa == "posto":
		return _scegli_posto()
	if cosa == "opposizione":
		var q := R.richiesta_opposizione()
		return {"a": "opp", "n": int(q[0]), "r": r, "si": _opporsi(int(q[0]))}
	match cosa:
		"qg:mantieni":
			return _qg()
		"gioco:movimento":
			return _movimento()
		"gioco:scontri":
			return _scontri()
		"gioco:modifiche":
			return _modifiche()
	return {}

func _scegli_posto() -> Dictionary:
	var liberi: Array = R.S["posti_liberi"]
	var margine := base()
	var primo := margine > 6.0 or (margine > 0.0 and int(R.S["turno"]) > 8)
	return {"a": "posto", "r": r, "p": liberi.min() if primo else liberi.max()}

func _opporsi(n: int) -> bool:
	var att := R.razza_attiva()
	if R.stessa_squadra(att, r):
		return false
	if n >= Regole.INV:
		return delta_azione(n, true, 0, r) < 0
	# l'avversario può alterare l'evento o ruotare la tessera: se può farci male ci opponiamo
	var peggio := 0.0
	var costo_alt := R.costo_alterazione(n)
	var opz := [[false, 1], [false, 2], [false, 3], [false, 4], [false, 5]]
	if costo_alt >= 0:
		opz.append([true, 0])
	for o in opz:
		var per_lui := delta_azione(n, o[0], o[1], att)
		if per_lui > 0.5:
			peggio = minf(peggio, delta_azione(n, o[0], o[1], r))
	return peggio < -0.9

# ---- quartier generale
func _qg() -> Dictionary:
	var cr := int(R.S["cr"][r])
	# 1. mantenere gli operativi utili nel passato
	var nel_passato := []
	for u in R.S["unita"]:
		if int(u["r"]) == r and int(u["pos"]) != Regole.PRESENTE:
			nel_passato.append(u)
	for u in nel_passato:
		var chiave := "qg%d_%d" % [int(R.S["turno"]), int(u["id"])]
		if bool(u["mant"]) or _memo.has(chiave):
			continue
		_memo[chiave] = true
		var vn := valore_nodo(int(u["pos"]), cr)
		var pos := int(u["pos"])
		# quanti dei nostri sono già stati mantenuti lì in questo quartier generale
		var tenuti := 0
		for o in R.S["unita"]:
			if int(o["pos"]) == pos and bool(o["mant"]) and R.stessa_squadra(int(o["r"]), r):
				tenuti += 1
		var serve := 1 + mini(2, _nemici_in(pos))
		var utile := false
		if _difende(pos) and tenuti < 2:
			utile = true
		elif tenuti < serve and vn[0] > 0.6:
			utile = true
		elif tenuti == 0 and R.tm_libere(r) > 1 and _vale_muoversi(u, cr):
			# restare nel passato per esplorare lungo i flussi il turno dopo (muoversi lì è gratis)
			utile = true
		if utile and R.tm_libere(r) > 0:
			return {"a": "mantieni", "u": int(u["id"]), "si": true}
	# 2. acquisti: almeno un operativo pronto nel presente per ogni macchina libera
	var nel_presente := 0
	for u in R.S["unita"]:
		if int(u["r"]) == r and int(u["pos"]) == Regole.PRESENTE:
			nel_presente += 1
	var tm_lib := R.tm_libere(r)
	if cr >= D.COSTO_MACCHINA + 30 and int(R.S["tm"][r]) < 2 + int(R.S["turno"]) / 2 and int(R.S["tm"][r]) < (9 if cr > 150 else 6):
		return {"a": "compra", "c": "macchina"}
	# operativi solo se serviranno: mai più di quelli che le macchine possono portare nel passato
	var totale := 0
	for u in R.S["unita"]:
		if int(u["r"]) == r:
			totale += 1
	if nel_presente < mini(tm_lib, 2) and cr >= 18 and totale < int(R.S["tm"][r]) + 2:
		var squadra_buona: bool = D.SQUADRA[r][2] >= 3 or D.SQUADRA[r][0] >= 3
		return {"a": "compra", "c": "squadra" if (squadra_buona and cr >= 25) else "agente"}
	# 3. ricerca: una macchina dedicata alle zone con eventi interessanti ancora da trovare
	if (tm_lib >= 2 or (tm_lib >= 1 and int(R.S["ric_resto"][r]) > 0)) and cr >= 12:
		var h := _da_ricercare()
		if h >= 0 and (int(R.S["ric_resto"][r]) > 0 or tm_lib > 1):
			return {"a": "ricerca", "h": h}
	return {"a": "fine_qg"}

## da qui, lungo i flussi, c'è qualcosa che valga la pena raggiungere?
func _vale_muoversi(u: Dictionary, cr: int) -> bool:
	var pos := int(u["pos"])
	var vicini := R._vicini_nodo(pos)
	for v in vicini:
		var n: int = v[0]
		if n < Regole.INV and not R.scoperta(n) and _mie_in(n) == 0:
			return true
		if float(valore_nodo(n, cr)[0]) * _resa(n) > 1.0:
			return true
	return false

func _difende(n: int) -> bool:
	if n >= Regole.INV or not R.scoperta(n):
		return false
	# tessera in cui una modifica ci farebbe male: restare a guardia
	var e := R.evento_di(n)
	if e == "":
		return false
	return delta_azione(n, true, 0, r) < -3.0

func _da_ricercare() -> int:
	var best := -1
	var bv := 0.9
	for sub in ["1a", "1b", "2a", "2b", "3a", "3b", "4a", "4b", "4c", "5a", "5b", "6a", "6b", "7a", "7b"]:
		var ign := _sconosciute(sub)
		if ign.is_empty():
			continue
		var v := 0.0
		for k in _eventi_ignoti(sub):
			v = maxf(v, absf(valore_evento(k)))
		if v > bv:
			bv = v
			# la più vicina al presente (costa meno arrivarci)
			ign.sort_custom(func(a, b): return int(T.ESAGONI[a]["k"]) > int(T.ESAGONI[b]["k"]))
			best = ign[0]
	return best

# ---- movimento
func _movimento() -> Dictionary:
	var cr := int(R.S["cr"][r])
	# 1. operativi già nel passato: spostarsi verso un nodo migliore lungo i flussi
	for u in R.S["unita"]:
		var chiave := "mv%d_%d_%d" % [int(R.S["turno"]), int(u["id"]), int(u["pos"])]
		if int(u["r"]) != r or int(u["pos"]) == Regole.PRESENTE or bool(u["mossa"]) or _memo.has(chiave):
			continue
		var qui := valore_nodo(int(u["pos"]), cr)
		var dest := R.destinazioni(int(u["id"]))
		var meglio := -1
		var resta := 1.0 if _difende(int(u["pos"])) and _mie_in(int(u["pos"]), int(u["id"])) < 2 else _resa(int(u["pos"]), int(u["id"]))
		var mv: float = (qui[0] * _ppv() - qui[1]) * resta + 2.0
		for n in dest:
			var vn := valore_nodo(int(n), cr)
			var util: float = (vn[0] * _ppv() - vn[1]) * _resa(int(n)) - _nemici_in(int(n)) * 2.0
			if util > mv:
				mv = util
				meglio = int(n)
		if meglio >= 0:
			return {"a": "muovi", "u": int(u["id"]), "n": meglio}
		_memo[chiave] = true   # nessuna mossa utile: resta dov'è
	# 2. mandare operativi dal presente
	if R.tm_libere(r) > 0 and R.collegata(3):
		var miglior := []
		var mu := 4.0 if livello >= 2 else 8.0
		for u in R.S["unita"]:
			if int(u["r"]) != r or int(u["pos"]) != Regole.PRESENTE:
				continue
			for h in T.ESAGONI.size():
				var viaggio := R.costo_viaggio(h, int(u["t"]))
				if viaggio > cr:
					continue
				var vn := valore_nodo(h, cr - viaggio)
				if vn[0] <= 0.5:
					continue
				var nem := _nemici_in(h)
				var forza: float = 1.0 if int(u["t"]) == 1 else (0.4 if nem > 0 else 1.0)
				var util: float = (vn[0] * _ppv() * forza - vn[1]) * _resa(h) - viaggio
				if viaggio + vn[1] > cr:
					util -= 6.0
				if util > mu:
					mu = util
					miglior = [int(u["id"]), h]
		if not miglior.is_empty():
			return {"a": "invia", "u": miglior[0], "h": miglior[1]}
	return {"a": "fine_mov"}

# ---- ricerca e combattimento
func _scontri() -> Dictionary:
	for n in R.nodi_attivi(r):
		var ostili := 0
		for u in R.unita_in(n):
			if not R.stessa_squadra(int(u["r"]), r):
				ostili += 1
		if ostili > 0 and not R.S["scontri"].has("cercato_%d" % n):
			return {"a": "cerca", "n": n}
	# attacchi: prima chi si oppone, poi i bersagli facili
	var miglior := []
	var mp := 0.0
	for n in R.nodi_attivi(r):
		for d in R.unita_in(n):
			if R.stessa_squadra(int(d["r"]), r) or not bool(d["scop"]):
				continue
			var opposto := R.si_oppone(n, int(d["r"]))
			for a in R.unita_in(n, r):
				if not R.puo_attaccare(int(a["id"]), int(d["id"])):
					continue
				var p := _prob(D.valori(r, int(a["t"]))[2], D.valori(int(d["r"]), int(d["t"]))[3])
				var soglia := 0.15 if opposto else 0.55
				var punteggio: float = p[0] - p[1] * 0.6 + (0.5 if opposto else 0.0)
				if p[0] >= soglia and punteggio > mp:
					mp = punteggio
					miglior = [int(a["id"]), int(d["id"])]
	if not miglior.is_empty():
		return {"a": "attacca", "att": miglior[0], "dif": miglior[1]}
	return {"a": "fine_scontri"}

## probabilità [vittoria, pareggio] di x+d6 contro y+d6
func _prob(x: int, y: int) -> Array:
	var v := 0
	var p := 0
	for a in range(1, 7):
		for b in range(1, 7):
			if x + a > y + b:
				v += 1
			elif x + a == y + b:
				p += 1
	return [v / 36.0, p / 36.0]

# ---- modifiche
func _modifiche() -> Dictionary:
	var cr := int(R.S["cr"][r])
	var best := []
	var bu := 0.0
	for n in R.nodi_attivi(r):
		if R.puo_alterare(n) != "":
			continue
		var m := migliore_modifica(n, r, cr)
		if m[0] <= 0.4:
			continue
		var gia: Dictionary = R.S["alt"].get(str(n), {})
		var alterare: bool = m[1] and not gia.has("ev")
		var giri: int = m[2] if not gia.has("rot") else 0
		if not alterare and giri == 0:
			continue
		var util: float = m[0] - m[3] / _ppv()
		if util > bu:
			bu = util
			best = [n, alterare, giri]
	if not best.is_empty():
		if best[1]:
			return {"a": "altera", "n": best[0]}
		return {"a": "ruota", "n": best[0], "g": best[2]}
	return {"a": "fine_turno"}
