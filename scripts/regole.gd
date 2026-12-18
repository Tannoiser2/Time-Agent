class_name Regole
extends RefCounted
## Motore delle regole di Time Agent. Tutto lo stato della partita sta in S (un Dictionary che si
## salva in JSON): la stessa partita si ricostruisce rigiocando le azioni dallo stesso seme.
##
## Nodi del tabellone: 0..94 = esagoni del cono del tempo; 100+t = invenzione originale della
## tecnologia t (stampata sul tabellone dalla parte del passato); -1 = il presente.

const T := preload("res://scripts/dati_tessere.gd")
const D := preload("res://scripts/dati.gd")
const PRESENTE := -1
const INV := 100
const TT := 3

var S: Dictionary = {}
var rng := RandomNumberGenerator.new()
var eventi_ui: Array = []   # effetti da mostrare (dadi, scontri, rivelazioni)

# ------------------------------------------------------------------ preparazione

func nuova(scenario: String, giocatori: Array, seme: int) -> void:
	## giocatori: [{nome, tipo}] nell'ordine dello scenario
	rng.seed = seme
	var sc: Dictionary = D.SCENARI[scenario]
	S = {
		"v": 1, "seme": seme, "scenario": scenario, "turno": 0, "fase": "inizio", "fine": false,
		"razze": [], "gioc": [], "prop": [-1, -1, -1, -1, -1, -1],
		"cr": [0, 0, 0, 0, 0, 0], "tm": D.INIZIO_MACCHINE.duplicate(), "tm_usate": [0, 0, 0, 0, 0, 0],
		"ric_resto": [0, 0, 0, 0, 0, 0],
		"unita": [], "prossimo_id": 1,
		"tess": [], "inv_orig": [false, false, false, false, false, false, false],
		"noti": [{}, {}, {}, {}, {}, {}],
		"appl": {}, "diario": [], "ordine": [], "att": 0, "sotto": "",
		"opp": {}, "alt": {}, "scontri": {}, "chiede": [], "vinc": [], "turno_razza": -1,
		"mosse_turno": {},
	}
	for i in sc["giocatori"].size():
		var g: Dictionary = giocatori[i] if i < giocatori.size() else {"nome": "Giocatore %d" % (i + 1), "tipo": "ia"}
		var razze: Array = sc["giocatori"][i]
		S["gioc"].append({"nome": g.get("nome", ""), "tipo": g.get("tipo", "ia"), "razze": razze.duplicate(), "slot": g.get("slot", i)})
		for r in razze:
			S["razze"].append(r)
			S["prop"][r] = i
	S["razze"].sort()
	# tessere: si mescolano zona per zona e si piazzano coperte
	var per_sub := {}
	for i in T.TESSERE.size():
		var s: String = T.TESSERE[i]["sub"]
		if not per_sub.has(s):
			per_sub[s] = []
		per_sub[s].append(i)
	for s in per_sub:
		var l: Array = per_sub[s]
		_mescola(l)
	var usate := {}
	for h in T.ESAGONI.size():
		var s: String = T.ESAGONI[h]["sub"]
		var k: int = usate.get(s, 0)
		usate[s] = k + 1
		S["tess"].append({"t": per_sub[s][k], "su": false, "rot": 0, "inv": false})
	# operativi iniziali, nel presente
	for r in S["razze"]:
		for j in D.INIZIO_AGENTI[r]:
			_nuova_unita(r, 0)
		for j in D.INIZIO_SQUADRE[r]:
			_nuova_unita(r, 1)
	S["appl"] = stato_attuale()
	diario("Comincia la partita: %s." % sc["nome"])
	_inizia_turno()

func _mescola(l: Array) -> void:
	for i in range(l.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var x = l[i]
		l[i] = l[j]
		l[j] = x

func _nuova_unita(r: int, tipo: int) -> Dictionary:
	var u := {"id": int(S["prossimo_id"]), "r": r, "t": tipo, "pos": PRESENTE, "mossa": false, "nuova": false, "scop": false, "mant": false}
	S["prossimo_id"] = int(S["prossimo_id"]) + 1
	# numero d'ordine della pedina fra quelle dello stesso tipo della razza (per i nomi dei temi)
	var chiave := "%d_%d" % [r, tipo]
	if not S.has("nati"):
		S["nati"] = {}
	u["n"] = int(S["nati"].get(chiave, 0))
	S["nati"][chiave] = int(u["n"]) + 1
	S["unita"].append(u)
	return u

func dado() -> int:
	return rng.randi_range(1, 6)

func diario(t: String) -> void:
	S["diario"].append(t)
	if S["diario"].size() > 400:
		S["diario"].pop_front()

# ------------------------------------------------------------------ accesso ai dati

func tessera_di(h: int) -> Dictionary:
	return T.TESSERE[int(S["tess"][h]["t"])]

func scoperta(h: int) -> bool:
	return bool(S["tess"][h]["su"])

## maschera dei flussi sul lato d (assoluto) dell'esagono h, tenendo conto della rotazione
func raggio(h: int, d: int) -> int:
	var st: Dictionary = S["tess"][h]
	var tt: Dictionary = T.TESSERE[int(st["t"])]
	return int(tt["raggi"][posmod(d - int(st["rot"]), 6)])

func cosa(h: int) -> String:
	return str(tessera_di(h)["cosa"])

func evento_di(h: int) -> String:
	var c := cosa(h)
	return c.substr(3) if c.begins_with("ev:") else ""

func invenzione_di(h: int) -> int:
	var c := cosa(h)
	if c.begins_with("inv:"):
		return "AGCTHFJ".find(c.substr(4))
	return -1

func zona(h: int) -> int:
	return int(T.ESAGONI[h]["z"])

func costo_viaggio(h: int, tipo: int) -> int:
	return D.COSTO_COLONNA[int(T.ESAGONI[h]["k"])] + (D.EXTRA_SQUADRA if tipo == 1 else 0)

func unita(id: int) -> Dictionary:
	for u in S["unita"]:
		if int(u["id"]) == id:
			return u
	return {}

func unita_in(nodo: int, r := -1) -> Array:
	var l := []
	for u in S["unita"]:
		if int(u["pos"]) == nodo and (r < 0 or int(u["r"]) == r):
			l.append(u)
	return l

func razza_attiva() -> int:
	if S["ordine"].is_empty() or int(S["att"]) >= S["ordine"].size():
		return -1
	return int(S["ordine"][int(S["att"])])

func giocatore_di(r: int) -> int:
	return int(S["prop"][r])

func stessa_squadra(a: int, b: int) -> bool:
	return giocatore_di(a) == giocatore_di(b)

func tm_libere(r: int) -> int:
	return int(S["tm"][r]) - int(S["tm_usate"][r])

## una razza conosce una tessera coperta se l'ha vista lei o un'altra razza dello stesso giocatore
func conosce(r: int, h: int) -> bool:
	if scoperta(h):
		return true
	for o in S["razze"]:
		if stessa_squadra(r, o) and S["noti"][o].has(str(h)):
			return true
	return false

# ------------------------------------------------------------------ percorsi delle tecnologie

func _lato_ha(h: int, d: int, t: int, presunto: bool) -> bool:
	if not scoperta(h):
		return presunto and D.TEC_ZONE[t].has(zona(h))
	return (raggio(h, d) & (1 << t)) != 0

## esagoni raggiunti dai flussi della tecnologia t partendo dalle invenzioni attive
func raggiunti(t: int, presunto: bool) -> Dictionary:
	var visti := {}
	var coda := []
	if not bool(S["inv_orig"][t]):
		for p in T.PORTE_INVENZIONI[str(t)]:
			var h := int(p[0])
			if not visti.has(h) and _lato_ha(h, int(p[1]), t, presunto):
				visti[h] = true
				coda.append(h)
	for h in T.ESAGONI.size():
		if scoperta(h) and invenzione_di(h) == t and not bool(S["tess"][h]["inv"]) and not visti.has(h):
			visti[h] = true
			coda.append(h)
	while not coda.is_empty():
		var h: int = coda.pop_back()
		for d in 6:
			if not _lato_ha(h, d, t, presunto):
				continue
			var n: int = T.VICINI[h][d]
			if n < 0 or visti.has(n):
				continue
			if _lato_ha(n, (d + 3) % 6, t, presunto):
				visti[n] = true
				coda.append(n)
	return visti

func collegata(t: int, presunto := true) -> bool:
	var vis := raggiunti(t, presunto)
	for ind in T.INDICATORI:
		if int(ind[0]) != t:
			continue
		for p in ind[2]:
			if vis.has(int(p[0])) and _lato_ha(int(p[0]), int(p[1]), t, presunto):
				return true
	return false

## per il viaggio nel tempo: quali dei sette indicatori sono raggiunti
func indicatori_accesi(presunto := true) -> Array:
	var out := []
	var cache := {}
	for ind in T.INDICATORI:
		var t := int(ind[0])
		if not cache.has(t):
			cache[t] = raggiunti(t, presunto)
		var acceso := false
		for p in ind[2]:
			if cache[t].has(int(p[0])) and _lato_ha(int(p[0]), int(p[1]), t, presunto):
				acceso = true
		out.append(acceso)
	return out

## stato attuale (presunto) di eventi e tecnologie: chiave evento -> invertito, "t<n>" -> collegata
func stato_attuale(presunto := true) -> Dictionary:
	var st := {}
	for k in D.EVENTI:
		st[k] = false
	for h in T.ESAGONI.size():
		var e := evento_di(h)
		if e != "" and bool(S["tess"][h]["inv"]) and scoperta(h):
			st[e] = true
	for t in 7:
		st["t%d" % t] = collegata(t, presunto)
	# quanti dei sette indicatori del Viaggio nel Tempo sono ancora raggiunti (serve all'IA)
	var vis := raggiunti(TT, presunto)
	var acc := 0
	for ind in T.INDICATORI:
		if int(ind[0]) != TT:
			continue
		for p in ind[2]:
			if vis.has(int(p[0])) and _lato_ha(int(p[0]), int(p[1]), TT, presunto):
				acc += 1
				break
	st["tt_acc"] = acc
	st["tt_rag"] = vis.size()
	return st

## punti (rp o pv) di una razza secondo uno stato
static func punti_da(st: Dictionary, r: int, quale: String) -> int:
	var v: int = (D.RP_INIZIO if quale == "rp" else D.PV_INIZIO)[r]
	for k in D.EVENTI:
		if bool(st.get(k, false)):
			v -= int(D.EVENTI[k][quale][r])
	for t in 7:
		if not bool(st.get("t%d" % t, true)):
			v -= int((D.TEC_RP if quale == "rp" else D.TEC_PV)[t][r])
	return v

func rp(r: int) -> int:
	return punti_da(S["appl"], r, "rp")

func pv(r: int) -> int:
	return punti_da(S["appl"], r, "pv")

## punteggio di un giocatore (somma delle sue razze)
func pv_giocatore(g: int, st = null) -> int:
	var tot := 0
	for r in S["gioc"][g]["razze"]:
		tot += punti_da(S["appl"] if st == null else st, r, "pv")
	return tot

# ------------------------------------------------------------------ fasi del turno

func _inizia_turno() -> void:
	S["turno"] = int(S["turno"]) + 1
	diario("— Turno %d —" % int(S["turno"]))
	# 5. entrate
	for r in S["razze"]:
		S["cr"][r] = int(S["cr"][r]) + rp(r)
	# 6. macchine del tempo di nuovo disponibili
	for r in S["razze"]:
		S["tm_usate"][r] = 0
		S["ric_resto"][r] = 0
	for u in S["unita"]:
		u["mant"] = false
	# 7. ordine di gioco
	S["ordine"] = []
	S["att"] = 0
	if int(S["turno"]) == 1:
		for r in D.ORDINE_PRIMO_TURNO:
			if S["razze"].has(r):
				S["ordine"].append(r)
		_inizia_qg()
	else:
		S["fase"] = "ordine"
		S["posti_liberi"] = []
		for i in S["razze"].size():
			S["posti_liberi"].append(i)
		S["ordine_scelto"] = []
		for i in S["razze"].size():
			S["ordine_scelto"].append(-1)
		_prossimo_a_scegliere()

## chi sceglie il posto: la razza con meno PV fra quelle che non hanno ancora scelto (pari: dado)
func _prossimo_a_scegliere() -> void:
	var resta := []
	for r in S["razze"]:
		if not S["ordine_scelto"].has(r):
			resta.append(r)
	if resta.is_empty():
		S["ordine"] = S["ordine_scelto"].duplicate()
		var nomi := []
		for r in S["ordine"]:
			nomi.append(D.NOME_RAZZA[r])
		diario("Ordine di gioco: " + ", ".join(nomi) + ".")
		_inizia_qg()
		return
	var minimo := 999
	for r in resta:
		minimo = mini(minimo, pv(r))
	var pari := []
	for r in resta:
		if pv(r) == minimo:
			pari.append(r)
	var chi: int = pari[0]
	if pari.size() > 1:
		chi = pari[rng.randi_range(0, pari.size() - 1)]
		diario("Pari nei PV: il dado decide che sceglie prima %s." % D.NOME_RAZZA[chi])
	S["sceglie"] = chi

func scegli_posto(r: int, posto: int) -> bool:
	if S["fase"] != "ordine" or int(S.get("sceglie", -1)) != r or not S["posti_liberi"].has(posto):
		return false
	S["ordine_scelto"][posto] = r
	S["posti_liberi"].erase(posto)
	diario("%s sceglie di giocare per %s." % [D.NOME_RAZZA[r], _ordinale(posto)])
	_prossimo_a_scegliere()
	return true

func _ordinale(i: int) -> String:
	return ["primo", "secondo", "terzo", "quarto", "quinto", "sesto"][i]

func _inizia_qg() -> void:
	S["fase"] = "qg"
	S["att"] = 0
	S["sotto"] = "mantieni"
	_prepara_qg_razza()

func _prepara_qg_razza() -> void:
	var r := razza_attiva()
	S["turno_razza"] = r
	S["sotto"] = "mantieni"
	# le unità nel passato sono da decidere: all'inizio nessuna è mantenuta
	for u in S["unita"]:
		if int(u["r"]) == r:
			u["mant"] = false

## mantenere un operativo nel passato usa una macchina del tempo; altrimenti torna nel presente
func mantieni(id: int, si: bool) -> bool:
	var u := unita(id)
	var r := razza_attiva()
	if u.is_empty() or int(u["r"]) != r or S["fase"] != "qg" or int(u["pos"]) == PRESENTE:
		return false
	if si == bool(u["mant"]):
		return true
	if si:
		if tm_libere(r) <= 0:
			return false
		S["tm_usate"][r] = int(S["tm_usate"][r]) + 1
		u["mant"] = true
	else:
		S["tm_usate"][r] = int(S["tm_usate"][r]) - 1
		u["mant"] = false
	return true

func compra(cosa_: String) -> bool:
	var r := razza_attiva()
	if S["fase"] != "qg":
		return false
	var costo: int = {"macchina": D.COSTO_MACCHINA, "agente": D.COSTO_AGENTE, "squadra": D.COSTO_SQUADRA}.get(cosa_, 999)
	if int(S["cr"][r]) < costo:
		return false
	S["cr"][r] = int(S["cr"][r]) - costo
	if cosa_ == "macchina":
		S["tm"][r] = int(S["tm"][r]) + 1
	else:
		_nuova_unita(r, 0 if cosa_ == "agente" else 1)
	diario("%s compra %s." % [D.NOME_RAZZA[r], {"macchina": "una macchina del tempo", "agente": "un agente", "squadra": "una squadra"}[cosa_]])
	return true

## ricerca nel passato: guardare una tessera coperta (1 credito). Ogni macchina usata vale 3 tessere.
func ricerca(h: int) -> bool:
	var r := razza_attiva()
	if S["fase"] != "qg" or h < 0 or h >= T.ESAGONI.size() or scoperta(h) or int(S["cr"][r]) < D.COSTO_RICERCA:
		return false
	if int(S["ric_resto"][r]) <= 0:
		if tm_libere(r) <= 0:
			return false
		S["tm_usate"][r] = int(S["tm_usate"][r]) + 1
		S["ric_resto"][r] = D.RICERCHE_PER_MACCHINA
	S["ric_resto"][r] = int(S["ric_resto"][r]) - 1
	S["cr"][r] = int(S["cr"][r]) - D.COSTO_RICERCA
	S["noti"][r][str(h)] = true
	eventi_ui.append({"e": "ricerca", "r": r, "h": h})
	return true

func fine_qg() -> void:
	var r := razza_attiva()
	# chi non è mantenuto torna nel presente
	var tornati := 0
	for u in S["unita"]:
		if int(u["r"]) == r and int(u["pos"]) != PRESENTE and not bool(u["mant"]):
			u["pos"] = PRESENTE
			tornati += 1
	if tornati > 0:
		diario("%s richiama %d operativ%s nel presente." % [D.NOME_RAZZA[r], tornati, "o" if tornati == 1 else "i"])
	S["ric_resto"][r] = 0
	S["att"] = int(S["att"]) + 1
	if int(S["att"]) >= S["ordine"].size():
		_inizia_turni_giocatori()
	else:
		_prepara_qg_razza()

func _inizia_turni_giocatori() -> void:
	S["fase"] = "gioco"
	S["att"] = 0
	_prepara_turno_razza()

func _prepara_turno_razza() -> void:
	var r := razza_attiva()
	S["turno_razza"] = r
	S["sotto"] = "movimento"
	S["opp"] = {}
	S["alt"] = {}
	S["scontri"] = {}
	S["chiede"] = []
	for u in S["unita"]:
		u["mossa"] = false
		u["nuova"] = false
		u["scop"] = false

# ------------------------------------------------------------------ movimento

## viaggio dal presente al passato con una macchina del tempo
func puo_inviare(id: int, h: int) -> String:
	var u := unita(id)
	var r := razza_attiva()
	if S["fase"] != "gioco" or S["sotto"] != "movimento":
		return "non è il momento"
	if u.is_empty() or int(u["r"]) != r:
		return "non è un tuo operativo"
	if int(u["pos"]) != PRESENTE:
		return "è già nel passato"
	if h < 0 or h >= T.ESAGONI.size():
		return "si può andare solo su una tessera"
	if tm_libere(r) <= 0:
		return "nessuna macchina del tempo libera"
	if not collegata(TT, true) and not bool(S["fine"]):
		return "il Viaggio nel Tempo è scollegato"
	if int(S["cr"][r]) < costo_viaggio(h, int(u["t"])):
		return "crediti insufficienti"
	return ""

func invia(id: int, h: int) -> bool:
	if puo_inviare(id, h) != "":
		return false
	var u := unita(id)
	var r := razza_attiva()
	var c := costo_viaggio(h, int(u["t"]))
	S["cr"][r] = int(S["cr"][r]) - c
	S["tm_usate"][r] = int(S["tm_usate"][r]) + 1
	u["pos"] = h
	u["mossa"] = true
	u["nuova"] = true
	diario("%s manda %s nel passato (zona %s, %d crediti)." % [D.NOME_RAZZA[r], Dati.chi(u), T.ESAGONI[h]["sub"], c])
	eventi_ui.append({"e": "viaggio", "r": r, "id": id, "h": h})
	_entra(h)
	return true

## entrando in una tessera coperta la si gira e la si orienta con il dado
func _entra(h: int) -> bool:
	if h < 0 or h >= T.ESAGONI.size() or scoperta(h):
		return false
	_gira(h)
	return true

func _gira(h: int) -> void:
	var st: Dictionary = S["tess"][h]
	var d6 := dado()
	# il bordo nero va sul numero uscito della guida di orientamento (1 = lato NE, poi in senso orario)
	var nero: int = int(T.TESSERE[int(st["t"])]["nero"])
	var verso := posmod(d6 - 1 + 5, 6)   # 1 -> NE(5), 2 -> E(0), 3 -> SE(1), 4 -> SW(2), 5 -> W(3), 6 -> NW(4)
	st["rot"] = posmod(verso - nero, 6)
	st["su"] = true
	var c := cosa(h)
	var nome := "una tessera senza eventi"
	if c.begins_with("ev:"):
		nome = D.EVENTI[c.substr(3)]["nome"]
	elif c.begins_with("inv:"):
		nome = "l'invenzione secondaria di " + D.TEC_NOME[invenzione_di(h)]
	diario("Si gira una tessera in %s: %s (dado %d)." % [T.ESAGONI[h]["sub"], nome, d6])
	eventi_ui.append({"e": "gira", "h": h, "dado": d6})
	_controlla_viaggio()

## nodi adiacenti a un nodo (esagono o invenzione originale) con il lato usato
func _vicini_nodo(n: int) -> Array:
	var out := []
	if n >= INV:
		var t := n - INV
		for p in T.PORTE_INVENZIONI[str(t)]:
			out.append([int(p[0]), -1, int(p[1])])
		return out
	for d in 6:
		var v: int = T.VICINI[n][d]
		if v >= 0:
			out.append([v, d, (d + 3) % 6])
	for t in 7:
		for p in T.PORTE_INVENZIONI[str(t)]:
			if int(p[0]) == n:
				out.append([INV + t, int(p[1]), -1])
	return out

## destinazioni possibili muovendo lungo la tecnologia t da un nodo (movimento nel passato, gratuito)
func destinazioni(id: int) -> Dictionary:
	## ritorna nodo -> [tecnologia, percorso]
	var u := unita(id)
	var out := {}
	if u.is_empty():
		return out
	var da := int(u["pos"])
	if da == PRESENTE or bool(u["mossa"]):
		return out
	for t in 7:
		var visti := {da: [da]}
		var coda := [da]
		while not coda.is_empty():
			var n: int = coda.pop_front()
			var puo_uscire := n == da or (n < INV and scoperta(n))
			if not puo_uscire:
				continue
			for v in _vicini_nodo(n):
				var dest: int = v[0]
				var lato_uscita: int = v[1]
				var lato_entrata: int = v[2]
				if visti.has(dest):
					continue
				# per uscire serve la tecnologia sul lato d'uscita
				if n < INV:
					if not scoperta(n) or (raggio(n, lato_uscita) & (1 << t)) == 0:
						continue
				else:
					if n - INV != t:
						continue
				# nelle invenzioni originali si entra solo partendo da una tessera adiacente
				if dest >= INV:
					if n != da or dest - INV != t:
						continue
					visti[dest] = visti[n] + [dest]
					continue
				visti[dest] = visti[n] + [dest]
				# si prosegue solo se anche il lato d'entrata ha la tecnologia (e la tessera è scoperta)
				if scoperta(dest) and lato_entrata >= 0 and (raggio(dest, lato_entrata) & (1 << t)) != 0:
					coda.append(dest)
		for k in visti:
			if k != da and not out.has(k):
				out[k] = [t, visti[k]]
	return out

func muovi(id: int, dest: int) -> bool:
	var u := unita(id)
	var r := razza_attiva()
	if S["fase"] != "gioco" or S["sotto"] != "movimento" or u.is_empty() or int(u["r"]) != r:
		return false
	var d := destinazioni(id)
	if not d.has(dest):
		return false
	var da := int(u["pos"])
	u["pos"] = dest
	u["mossa"] = true
	var t: int = d[dest][0]
	diario("%s sposta %s lungo %s." % [D.NOME_RAZZA[r], Dati.chi(u), D.TEC_NOME[t]])
	eventi_ui.append({"e": "muovi", "r": r, "id": id, "da": da, "a": dest, "via": d[dest][1], "tec": t})
	if dest < INV:
		_entra(dest)
	return true

func fine_movimento() -> void:
	if S["sotto"] != "movimento":
		return
	S["sotto"] = "opposizione"
	_chiedi_opposizioni()

# ------------------------------------------------------------------ opposizione, ricerca, combattimento

## nodi dove la razza attiva ha operativi
func nodi_attivi(r := -1) -> Array:
	if r < 0:
		r = razza_attiva()
	var l := []
	for u in S["unita"]:
		if int(u["r"]) == r and int(u["pos"]) != PRESENTE and not l.has(int(u["pos"])):
			l.append(int(u["pos"]))
	return l

func _chiedi_opposizioni() -> void:
	var r := razza_attiva()
	S["chiede"] = []
	for n in nodi_attivi(r):
		for o in S["razze"]:
			if o == r or unita_in(n, o).is_empty():
				continue
			S["chiede"].append([n, o])
			if not S["opp"].has(str(n)):
				S["opp"][str(n)] = {}
	_avanza_opposizioni()

## l'opposizione di ogni razza è chiesta e decisa da chi la controlla (IA o giocatore)
func richiesta_opposizione() -> Array:
	if S["sotto"] != "opposizione" or S["chiede"].is_empty():
		return []
	return S["chiede"][0]

func dichiara(n: int, o: int, si: bool) -> bool:
	var q := richiesta_opposizione()
	if q.is_empty() or int(q[0]) != n or int(q[1]) != o:
		return false
	S["opp"][str(n)][str(o)] = si
	S["chiede"].pop_front()
	diario("%s %s %s in %s." % [D.NOME_RAZZA[o], "si oppone a" if si else "non si oppone a", D.NOME_RAZZA[razza_attiva()], nome_nodo(n)])
	_avanza_opposizioni()
	return true

func _avanza_opposizioni() -> void:
	if S["chiede"].is_empty() and S["sotto"] == "opposizione":
		S["sotto"] = "scontri"

func si_oppone(n: int, o: int) -> bool:
	return bool(S["opp"].get(str(n), {}).get(str(o), false))

## operativi nemici che si oppongono ancora (e quindi bloccano le modifiche) in un nodo
func opposti_in(n: int) -> Array:
	var r := razza_attiva()
	var l := []
	for u in unita_in(n):
		if int(u["r"]) != r and si_oppone(n, int(u["r"])):
			l.append(u)
	return l

func nome_nodo(n: int) -> String:
	if n >= INV:
		return "l'invenzione di " + D.TEC_NOME[n - INV]
	if n == PRESENTE:
		return "il presente"
	if scoperta(n):
		var e := evento_di(n)
		if e != "":
			return "%s (%s)" % [D.EVENTI[e]["nome"], T.ESAGONI[n]["sub"]]
		var i := invenzione_di(n)
		if i >= 0:
			return "%s secondaria (%s)" % [D.TEC_NOME[i], T.ESAGONI[n]["sub"]]
	return "una tessera di %s" % T.ESAGONI[n]["sub"]

## ricerca: ogni operativo attivo nel nodo cerca ogni operativo nemico non ancora trovato
func cerca(n: int) -> Dictionary:
	var r := razza_attiva()
	var esito := {"tiri": [], "trovati": []}
	if S["fase"] != "gioco" or S["sotto"] != "scontri":
		return esito
	if S["scontri"].has("cercato_%d" % n):
		return esito
	S["scontri"]["cercato_%d" % n] = true
	var miei := unita_in(n, r)
	if miei.is_empty():
		return esito
	for nem in unita_in(n):
		if int(nem["r"]) == r or bool(nem["scop"]):
			continue
		var nv: Array = D.valori(int(nem["r"]), int(nem["t"]))
		for m in miei:
			var mv: Array = D.valori(r, int(m["t"]))
			var a := dado()
			var b := dado()
			var ok: bool = mv[0] + a >= nv[1] + b
			esito["tiri"].append({"cerca": int(m["id"]), "bersaglio": int(nem["id"]), "a": a, "b": b, "va": mv[0] + a, "vb": nv[1] + b, "ok": ok,
				"rc": r, "tc": int(m["t"]), "rb": int(nem["r"]), "tb": int(nem["t"]), "xa": int(mv[0]), "xb": int(nv[1])})
			if ok:
				nem["scop"] = true
				esito["trovati"].append(int(nem["id"]))
				break
	diario("%s cerca in %s: %d trovati su %d." % [D.NOME_RAZZA[r], nome_nodo(n), esito["trovati"].size(), _nemici(n).size()])
	eventi_ui.append({"e": "cerca", "n": n, "esito": esito})
	return esito

func _nemici(n: int) -> Array:
	var r := razza_attiva()
	var l := []
	for u in unita_in(n):
		if int(u["r"]) != r:
			l.append(u)
	return l

func puo_attaccare(att: int, dif: int) -> bool:
	var a := unita(att)
	var d := unita(dif)
	if a.is_empty() or d.is_empty() or S["sotto"] != "scontri":
		return false
	return int(a["r"]) == razza_attiva() and int(d["r"]) != razza_attiva() and int(a["pos"]) == int(d["pos"]) \
		and int(a["pos"]) != PRESENTE and bool(d["scop"]) and not S["scontri"].has("att_%d_%d" % [att, dif])

func attacca(att: int, dif: int) -> Dictionary:
	if not puo_attaccare(att, dif):
		return {}
	S["scontri"]["att_%d_%d" % [att, dif]] = true
	var a := unita(att)
	var d := unita(dif)
	var av: Array = D.valori(int(a["r"]), int(a["t"]))
	var dv: Array = D.valori(int(d["r"]), int(d["t"]))
	var x := dado()
	var y := dado()
	var ta: int = av[2] + x
	var td: int = dv[3] + y
	var es := {"att": att, "dif": dif, "x": x, "y": y, "ta": ta, "td": td, "n": int(a["pos"]),
		"ra": int(a["r"]), "ua": int(a["t"]), "rd": int(d["r"]), "ud": int(d["t"]), "va": int(av[2]), "vd": int(dv[3])}
	var n := int(a["pos"])
	if ta > td:
		es["esito"] = "distrutto"
		_elimina(d)
	elif ta == td:
		es["esito"] = "entrambi"
		_elimina(d)
		_elimina(a)
	else:
		es["esito"] = "nulla"
	var testo: String = {"distrutto": "distrutto", "entrambi": "pareggio: eliminati entrambi", "nulla": "nessun effetto"}[es["esito"]]
	diario("Attacco in %s: %s %s (%d) contro %s %s (%d): %s." % [nome_nodo(n), D.NOME_RAZZA[int(a["r"])], Dati.etichetta(a).to_lower() if Tema.NOMI.is_empty() else Dati.etichetta(a), ta,
		D.NOME_RAZZA[int(d["r"])], Dati.etichetta(d).to_lower() if Tema.NOMI.is_empty() else Dati.etichetta(d), td, testo])
	eventi_ui.append({"e": "attacco", "esito": es})
	return es

func _elimina(u: Dictionary) -> void:
	S["unita"].erase(u)

func fine_scontri() -> void:
	if S["sotto"] == "scontri":
		S["sotto"] = "modifiche"

# ------------------------------------------------------------------ alterare eventi e flussi

func puo_alterare(n: int) -> String:
	var r := razza_attiva()
	if S["fase"] != "gioco" or S["sotto"] != "modifiche":
		return "non è il momento"
	if unita_in(n, r).is_empty():
		return "non hai operativi qui"
	if not opposti_in(n).is_empty():
		return "ci sono operativi che si oppongono"
	if n >= INV:
		return ""
	if not scoperta(n):
		return "tessera coperta"
	return ""

func costo_alterazione(n: int) -> int:
	if n >= INV:
		return D.INV_COSTO[n - INV]
	var e := evento_di(n)
	if e != "":
		return int(D.EVENTI[e]["costo"])
	var i := invenzione_di(n)
	if i >= 0:
		return D.INV2_COSTO[i]
	return -1

func altera(n: int) -> bool:
	var r := razza_attiva()
	if puo_alterare(n) != "":
		return false
	var c := costo_alterazione(n)
	if c < 0 or int(S["cr"][r]) < c or S["alt"].get(str(n), {}).has("ev"):
		return false
	S["cr"][r] = int(S["cr"][r]) - c
	if not S["alt"].has(str(n)):
		S["alt"][str(n)] = {}
	S["alt"][str(n)]["ev"] = true
	var ora: bool
	if n >= INV:
		S["inv_orig"][n - INV] = not bool(S["inv_orig"][n - INV])
		ora = bool(S["inv_orig"][n - INV])
	else:
		S["tess"][n]["inv"] = not bool(S["tess"][n]["inv"])
		ora = bool(S["tess"][n]["inv"])
	diario("%s %s %s (%d crediti)." % [D.NOME_RAZZA[r], "inverte" if ora else "ripristina", nome_nodo(n), c])
	eventi_ui.append({"e": "altera", "n": n, "inv": ora, "r": r})
	_controlla_viaggio()
	return true

func puo_ruotare(n: int) -> String:
	if n >= INV:
		return "le invenzioni originali non si ruotano"
	var p := puo_alterare(n)
	if p != "":
		return p
	if S["alt"].get(str(n), {}).has("rot"):
		return "già ruotata in questo turno"
	if int(S["cr"][razza_attiva()]) < D.COSTO_ROTAZIONE:
		return "crediti insufficienti"
	return ""

func ruota(n: int, giri: int) -> bool:
	var r := razza_attiva()
	if puo_ruotare(n) != "" or posmod(giri, 6) == 0:
		return false
	S["cr"][r] = int(S["cr"][r]) - D.COSTO_ROTAZIONE
	if not S["alt"].has(str(n)):
		S["alt"][str(n)] = {}
	S["alt"][str(n)]["rot"] = true
	S["tess"][n]["rot"] = posmod(int(S["tess"][n]["rot"]) + giri, 6)
	diario("%s ruota %s di %d×60° (3 crediti)." % [D.NOME_RAZZA[r], nome_nodo(n), posmod(giri, 6)])
	eventi_ui.append({"e": "ruota", "n": n, "giri": giri, "r": r})
	_controlla_viaggio()
	return true

## 9.61-9.62: se il Viaggio nel Tempo risulta scollegato si girano tutte le tessere; se lo è davvero, fine
func _controlla_viaggio() -> void:
	if bool(S["fine"]) or collegata(TT, true):
		return
	var coperte := 0
	for h in T.ESAGONI.size():
		if not scoperta(h):
			coperte += 1
	if coperte > 0:
		diario("Il Viaggio nel Tempo sembra scollegato: si girano tutte le tessere ancora coperte.")
		for h in T.ESAGONI.size():
			if not scoperta(h):
				_gira_silenziosa(h)
		eventi_ui.append({"e": "girate_tutte"})
	if not collegata(TT, true):
		_fine_partita()
	else:
		diario("Grazie alle tessere girate il Viaggio nel Tempo resta collegato: si continua.")

func _gira_silenziosa(h: int) -> void:
	var st: Dictionary = S["tess"][h]
	var d6 := dado()
	var nero: int = int(T.TESSERE[int(st["t"])]["nero"])
	st["rot"] = posmod(posmod(d6 - 1 + 5, 6) - nero, 6)
	st["su"] = true

func _fine_partita() -> void:
	S["fine"] = true
	S["fase"] = "fine"
	for h in T.ESAGONI.size():
		if not scoperta(h):
			_gira_silenziosa(h)
	S["appl"] = stato_attuale(false)
	var migliore := -9999
	for g in S["gioc"].size():
		migliore = maxi(migliore, pv_giocatore(g))
	S["vinc"] = []
	for g in S["gioc"].size():
		if pv_giocatore(g) == migliore:
			S["vinc"].append(g)
	var nomi := []
	for g in S["vinc"]:
		nomi.append(nome_giocatore(g))
	diario("Il Viaggio nel Tempo è scollegato: la partita finisce. Vince %s con %d PV." % [" e ".join(nomi), migliore])
	eventi_ui.append({"e": "fine"})

func nome_giocatore(g: int) -> String:
	var gi: Dictionary = S["gioc"][g]
	var razze := []
	for r in gi["razze"]:
		razze.append(D.NOME_RAZZA[r])
	var n := str(gi["nome"])
	return ("/".join(razze)) if n == "" else "%s (%s)" % [n, "/".join(razze)]

## fine del turno della razza: aggiornamento di PV e RP, poi tocca alla prossima
func fine_turno() -> void:
	if S["fase"] != "gioco":
		return
	var r := razza_attiva()
	var prima: Dictionary = S["appl"].duplicate()
	S["appl"] = stato_attuale()
	var cambi := []
	for k in S["appl"]:
		if bool(S["appl"][k]) != bool(prima.get(k, S["appl"][k])):
			if k.begins_with("t"):
				var t := int(k.substr(1))
				cambi.append("%s %s" % [D.TEC_NOME[t], "si ricollega" if S["appl"][k] else "si scollega"])
			else:
				cambi.append("%s %s" % [D.EVENTI[k]["nome"], "invertito" if S["appl"][k] else "ripristinato"])
	if not cambi.is_empty():
		diario("Aggiornamento dei punti: " + "; ".join(cambi) + ".")
		eventi_ui.append({"e": "punti", "cambi": cambi})
	for u in S["unita"]:
		u["scop"] = false
	S["att"] = int(S["att"]) + 1
	if int(S["att"]) >= S["ordine"].size():
		_inizia_turno()
	else:
		_prepara_turno_razza()

# ------------------------------------------------------------------ azioni (per rete, salvataggi e replay)

## applica un'azione serializzata; ritorna vero se valida
func applica(a: Dictionary) -> bool:
	if bool(S.get("fine", false)):
		return false
	match str(a.get("a", "")):
		"posto": return scegli_posto(int(a["r"]), int(a["p"]))
		"mantieni": return mantieni(int(a["u"]), bool(a["si"]))
		"compra": return compra(str(a["c"]))
		"ricerca": return ricerca(int(a["h"]))
		"fine_qg":
			if S["fase"] != "qg": return false
			fine_qg()
			return true
		"invia": return invia(int(a["u"]), int(a["h"]))
		"muovi": return muovi(int(a["u"]), int(a["n"]))
		"fine_mov":
			if S["sotto"] != "movimento": return false
			fine_movimento()
			return true
		"opp": return dichiara(int(a["n"]), int(a["r"]), bool(a["si"]))
		"cerca":
			if S["sotto"] != "scontri": return false
			cerca(int(a["n"]))
			return true
		"attacca": return not attacca(int(a["att"]), int(a["dif"])).is_empty()
		"fine_scontri":
			if S["sotto"] != "scontri": return false
			fine_scontri()
			return true
		"altera": return altera(int(a["n"]))
		"ruota": return ruota(int(a["n"]), int(a["g"]))
		"fine_turno":
			if S["fase"] != "gioco" or S["sotto"] != "modifiche": return false
			fine_turno()
			return true
	return false

## a chi tocca decidere ora: [razza, cosa]
func chi_decide() -> Array:
	if bool(S.get("fine", false)):
		return [-1, "fine"]
	if S["fase"] == "ordine":
		return [int(S["sceglie"]), "posto"]
	if S["fase"] == "gioco" and S["sotto"] == "opposizione":
		var q := richiesta_opposizione()
		if not q.is_empty():
			return [int(q[1]), "opposizione"]
	return [razza_attiva(), str(S["fase"]) + ":" + str(S["sotto"])]

func salva() -> String:
	return JSON.stringify({"S": S, "rng": rng.state, "seed": rng.seed})

func carica(j: String) -> bool:
	var d = JSON.parse_string(j)
	if not (d is Dictionary) or not d.has("S"):
		return false
	S = d["S"]
	rng.seed = int(d.get("seed", 0))
	rng.state = int(d.get("rng", 0))
	_normalizza()
	return true

## dopo il JSON gli interi sono diventati float: si riportano a interi dove serve
func _normalizza() -> void:
	for k in ["turno", "att", "prossimo_id", "turno_razza", "seme", "sceglie"]:
		if S.has(k):
			S[k] = int(S[k])
	for k in ["razze", "prop", "cr", "tm", "tm_usate", "ric_resto", "ordine", "vinc", "posti_liberi", "ordine_scelto"]:
		if S.has(k):
			var l: Array = S[k]
			for i in l.size():
				l[i] = int(l[i])
	for u in S["unita"]:
		for k in ["id", "r", "t", "pos"]:
			u[k] = int(u[k])
	for t in S["tess"]:
		t["t"] = int(t["t"])
		t["rot"] = int(t["rot"])
	for g in S["gioc"]:
		var l: Array = g["razze"]
		for i in l.size():
			l[i] = int(l[i])
		g["slot"] = int(g.get("slot", 0))
	for c in S["chiede"]:
		c[0] = int(c[0])
		c[1] = int(c[1])
