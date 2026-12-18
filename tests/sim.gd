extends SceneTree
## Partite automatiche fra IA: godot --headless -s tests/sim.gd -- [partite] [scenario]

func _init() -> void:
	var argv := OS.get_cmdline_user_args()
	var n := int(argv[0]) if argv.size() > 0 else 3
	var sc := str(argv[1]) if argv.size() > 1 else "6"
	var tot_turni := 0
	var vittorie := [0, 0, 0, 0, 0, 0]
	for p in n:
		var R := Regole.new()
		var gioc := []
		for i in Dati.SCENARI[sc]["giocatori"].size():
			gioc.append({"nome": "", "tipo": "ia"})
		R.nuova(sc, gioc, int(OS.get_environment("SEME") if OS.get_environment("SEME") != "" else "1000") + p)
		var ia := IA.new(R)
		var passi := 0
		var t0 := Time.get_ticks_msec()
		var errori := 0
		var conta := {}
		while not bool(R.S["fine"]) and passi < 20000 and int(R.S["turno"]) <= int(OS.get_environment("MAXT") if OS.get_environment("MAXT") != "" else "40"):
			var a := ia.decidi()
			if OS.get_environment("TRACCIA") != "": print(Time.get_ticks_msec() - t0, " ", R.chi_decide(), " ", a)
			if a.is_empty():
				print("nessuna decisione: ", R.chi_decide())
				break
			conta[a["a"]] = int(conta.get(a["a"], 0)) + 1
			if not R.applica(a):
				errori += 1
				# ripiego: chiude la fase
				var f := {"qg:mantieni": "fine_qg", "gioco:movimento": "fine_mov", "gioco:scontri": "fine_scontri", "gioco:modifiche": "fine_turno"}
				var cd := R.chi_decide()
				if f.has(cd[1]):
					R.applica({"a": f[cd[1]]})
				else:
					print("azione rifiutata senza ripiego: ", a, " ", cd)
					break
			passi += 1
		var su := 0
		for t in R.S["tess"]:
			if bool(t["su"]): su += 1
		var nel_passato := 0
		for u in R.S["unita"]:
			if int(u["pos"]) != -1: nel_passato += 1
		print("scoperte ", su, "/95  indicatori TT ", R.stato_attuale().get("tt_acc"), "  operativi nel passato ", nel_passato, " su ", R.S["unita"].size(), " crediti ", R.S["cr"])
		print("azioni: ", conta)
		var pile := {}
		for u in R.S["unita"]:
			if int(u["pos"]) != -1:
				var kk := "%d_%d" % [int(u["pos"]), int(u["r"])]
				pile[kk] = int(pile.get(kk, 0)) + 1
		var pm := 0
		for kk in pile: pm = maxi(pm, int(pile[kk]))
		var fermi := []
		for rr in R.S["razze"]:
			var c := 0
			for u in R.S["unita"]:
				if int(u["r"]) == rr and int(u["pos"]) == -1: c += 1
			fermi.append(c)
		print("operativi nel presente per razza: ", fermi)
		print("pila massima di una razza: ", pm, "  nodi occupati: ", pile.size())
		var acc := R.indicatori_accesi(true)
		for i in acc.size():
			if acc[i]:
				var ind: Array = DatiTessere.INDICATORI[i]
				for pp in ind[2]:
					var h := int(pp[0])
					print("  acceso ind %d tec %d zona %d: esagono %d (%s) su=%s porta=%d raggio=%d unita=%d" % [i, ind[0], ind[1], h, DatiTessere.ESAGONI[h]["sub"], R.scoperta(h), int(pp[1]), R.raggio(h, int(pp[1])), R.unita_in(h).size()])
		var pvs := []
		for r in R.S["razze"]:
			pvs.append("%s %d" % [Dati.SIGLA[r], R.pv(r)])
		print("partita %d: fine=%s turni=%d passi=%d rifiuti=%d tempo=%ds  PV: %s  vince %s" % [p, R.S["fine"], R.S["turno"], passi, errori,
			(Time.get_ticks_msec() - t0) / 1000, ", ".join(pvs), str(R.S["vinc"])])
		tot_turni += int(R.S["turno"])
		for g in R.S["vinc"]:
			for rr in R.S["gioc"][g]["razze"]:
				vittorie[rr] += 1
		var ultimi: Array = R.S["diario"].slice(maxi(0, R.S["diario"].size() - 6))
		for l in ultimi:
			print("   ", l)
	print("turni medi: ", float(tot_turni) / n, "  vittorie per razza: ", vittorie)
	quit()
