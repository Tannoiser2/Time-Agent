extends SceneTree
## Controlla che una partita si ricostruisca identica dal seme e dalle azioni (salvataggi, rete, replay)
func _init() -> void:
	var R := Regole.new()
	var g := []
	for i in 6: g.append({"nome": "", "tipo": "ia"})
	R.nuova("6", g, 4242)
	var ia := IA.new(R)
	var azioni := []
	var passi := 0
	while int(R.S["turno"]) < 4 and passi < 3000:
		var a := ia.decidi()
		if a.is_empty() or not R.applica(a):
			var f := {"qg:mantieni": "fine_qg", "gioco:movimento": "fine_mov", "gioco:scontri": "fine_scontri", "gioco:modifiche": "fine_turno"}
			var cd := R.chi_decide()
			a = {"a": f.get(cd[1], "")}
			if not R.applica(a): break
		azioni.append(JSON.parse_string(JSON.stringify(a)))
		passi += 1
	var R2 := Regole.new()
	R2.nuova("6", g, 4242)
	for a in azioni:
		var b := {}
		for k in a:
			b[k] = int(a[k]) if a[k] is float else a[k]
		if not R2.applica(b):
			print("ERRORE: azione rifiutata nel replay ", b)
			quit(1)
			return
	var s1 := JSON.stringify(R.S)
	var s2 := JSON.stringify(R2.S)
	print("azioni ", azioni.size(), " identiche: ", s1 == s2)
	# salvataggio e caricamento
	var R3 := Regole.new()
	R3.carica(R.salva())
	print("carica/salva: ", R3.stato_attuale() == R.stato_attuale(), " PV ", R3.pv(0) == R.pv(0))
	quit(0 if s1 == s2 else 1)
