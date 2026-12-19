class_name Cronaca
extends RefCounted
const T := preload("res://scripts/dati_tessere.gd")
## «La storia riscritta»: a fine partita racconta come è cambiata la storia rispetto a quella di
## partenza (tutti gli eventi accaduti, tutte le tecnologie collegate), evento per evento, in ordine
## dal passato più remoto, poi le tecnologie perdute e come è andata a ogni razza.

static func paragrafi(R: Regole) -> Array:
	var D = Dati
	var out := []
	var st: Dictionary = R.S["appl"] if not R.S["appl"].is_empty() else R.stato_attuale(false)
	var va := Tema.variante(R.S)
	# la storia di partenza
	var ini := []
	for r in R.S["razze"]:
		ini.append([int(D.PV_INIZIO[r]), int(r)])
	ini.sort()
	var primo: int = ini[ini.size() - 1][1]
	var ultimo: int = ini[0][1]
	out.append("[color=#ffd36b][b]La storia di partenza[/b][/color]\nAll'inizio la storia era quella che tutti conoscevano: i 23 eventi erano accaduti e le sette tecnologie arrivavano dal passato fino al presente. In testa c'erano i %s con %d punti vittoria, in fondo i %s con appena %d." % [D.NOME_RAZZA[primo], D.PV_INIZIO[primo], D.NOME_RAZZA[ultimo], D.PV_INIZIO[ultimo]])
	# gli eventi annullati, dal passato più remoto
	var testi := {}
	for c in Testi.CRONACA_ANNULLATO:
		testi[c[0]] = c[1]
	var cambi := []
	for h in T.ESAGONI.size():
		var e := R.evento_di(h)
		if e != "" and bool(st.get(e, false)) and bool(R.S["tess"][h]["inv"]):
			cambi.append([int(T.ESAGONI[h]["k"]), h, e])
	cambi.sort()
	var visti := {}
	var righe := []
	for c in cambi:
		var e: String = c[2]
		if visti.has(e):
			continue
		visti[e] = true
		var quando: String = str(va["anni"][int(c[0])]) if va.has("anni") else "Zona " + str(T.ESAGONI[int(c[1])]["sub"])
		righe.append("[b]%s · %s[/b]: %s" % [quando, D.EVENTI[e]["nome"], testi.get(e, "non è mai accaduto.")])
	if righe.is_empty():
		out.append("[color=#ffd36b][b]Il passato[/b][/color]\nNessun evento è stato cancellato: nonostante tutti i viaggi, la storia è rimasta quella di sempre.")
	else:
		out.append("[color=#ffd36b][b]Il passato riscritto[/b][/color]\n%s." % ("Un solo evento è stato cancellato" if righe.size() == 1 else "%d eventi sono stati cancellati dalla storia" % righe.size()))
		for l in righe:
			out.append(l)
	# le tecnologie
	var perse := []
	for t in 7:
		if not bool(st.get("t%d" % t, true)):
			perse.append("[b]%s[/b]: %s" % [D.TEC_NOME[t], Testi.CRONACA_TEC[t]])
	if perse.is_empty():
		out.append("[color=#ffd36b][b]Le tecnologie[/b][/color]\nTutte le tecnologie arrivano ancora fino al presente.")
	else:
		out.append("[color=#ffd36b][b]Le tecnologie[/b][/color]\n%s" % "\n".join(perse))
	# le razze
	var razze := []
	for r in R.S["razze"]:
		razze.append([R.pv(int(r)) - int(D.PV_INIZIO[r]), int(r)])
	razze.sort()
	razze.reverse()
	var rr := []
	for c in razze:
		var r: int = c[1]
		var d: int = c[0]
		var a := int(D.PV_INIZIO[r])
		var b := R.pv(r)
		var f := ""
		if d >= 10:
			f = "I %s escono trasformati: la nuova storia gli sorride (da %d a %d punti vittoria)." % [D.NOME_RAZZA[r], a, b]
		elif d > 0:
			f = "I %s hanno guadagnato terreno (da %d a %d punti vittoria)." % [D.NOME_RAZZA[r], a, b]
		elif d == 0:
			f = "Per i %s non è cambiato nulla: %d punti vittoria, come all'inizio." % [D.NOME_RAZZA[r], a]
		elif d > -10:
			f = "I %s hanno perso un po' del loro passato (da %d a %d punti vittoria)." % [D.NOME_RAZZA[r], a, b]
		else:
			f = "I %s escono a pezzi dalla nuova storia (da %d a %d punti vittoria)." % [D.NOME_RAZZA[r], a, b]
		if Tema.FOTO:
			var v := float(b) / Tema.FOTO_PIENA
			f += " " + ("La loro foto di famiglia è nitida." if v >= 1.0 else ("La loro foto di famiglia è sbiadita." if v >= 0.5 else "Della loro foto di famiglia resta poco o niente."))
		rr.append(f)
	out.append("[color=#ffd36b][b]Come è andata alle razze[/b][/color]\n" + "\n".join(rr))
	# la fine
	var vinc: Array = R.S["vinc"]
	var nomi := []
	for g in vinc:
		nomi.append(R.nome_giocatore(int(g)))
	if nomi.is_empty():
		out.append("La storia è ancora aperta: il Viaggio nel Tempo non si è ancora spento.")
	else:
		out.append("Quando il Viaggio nel Tempo si è spento, questa nuova storia è rimasta fissata per sempre. %s %s." % ["Vince" if nomi.size() == 1 else "Vincono", " e ".join(nomi)])
	return out
