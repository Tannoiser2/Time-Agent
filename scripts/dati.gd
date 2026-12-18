class_name Dati
extends RefCounted
## Dati del gioco Time Agent (Tom Lehmann, 1992): razze, operativi, eventi, tecnologie, costi.
## Valori presi dalla carta di riferimento e dal foglio TimeAgent.xls (con la correzione ufficiale
## di Guerra Roo-Buralti I: PV «3-1-3-1»).

## Razze, nell'ordine dei valori della carta di riferimento
const RAZZE := ["buralti", "fiolli", "umani", "roo", "veneb", "zytal"]
const NOME_RAZZA := ["Buralti", "Fiolli", "Umani", "Roo", "Veneb", "Zytal"]
const TITOLO_RAZZA := ["Guerrieri dell'Iperspazio", "Vampiri Interstellari", "Nuovi Arrivati Galattici",
	"Artefici Genetici", "Filosofi dei Buchi Neri", "Banditi del Tempo"]
const SIGLA := ["B", "F", "U", "R", "V", "Z"]
const COLORE := [Color("#9be36b"), Color("#3d8bff"), Color("#ffc93c"), Color("#17b890"), Color("#ff8f4a"), Color("#ff3e6c")]

## Valori degli operativi: [ricerca, nascondersi, attacco, difesa]
const AGENTE := [[5, 2, 0, 2], [1, 1, 1, 4], [2, 3, 2, 1], [0, 5, 0, 0], [1, 4, 0, 2], [3, 4, 1, 1]]
const SQUADRA := [[0, 0, 5, 3], [4, 0, 2, 4], [3, 1, 3, 2], [3, 2, 4, 1], [3, 2, 2, 3], [4, 2, 3, 2]]

## Situazione iniziale: macchine del tempo, agenti, squadre
const INIZIO_MACCHINE := [1, 1, 1, 2, 2, 3]
const INIZIO_AGENTI := [1, 1, 1, 1, 1, 1]
const INIZIO_SQUADRE := [0, 0, 0, 0, 0, 1]
const RP_INIZIO := [45, 35, 30, 25, 20, 20]
const PV_INIZIO := [49, 27, 29, 26, 35, 9]
## Ordine del primo turno (per PV decrescenti): Buralti, Veneb, Umani, Fiolli, Roo, Zytal
const ORDINE_PRIMO_TURNO := [0, 4, 2, 1, 3, 5]

## Costi
const COSTO_AGENTE := 3
const COSTO_SQUADRA := 5
const COSTO_MACCHINA := 25
const COSTO_RICERCA := 1
const COSTO_ROTAZIONE := 3
const EXTRA_SQUADRA := 5
const RICERCHE_PER_MACCHINA := 3
## Costo del viaggio nel passato per colonna (0 = passato più remoto, 14 = vicino al presente)
const COSTO_COLONNA := [75, 65, 56, 48, 41, 35, 30, 26, 22, 18, 15, 12, 9, 7, 5]

## Tecnologie: 0 Antigravità, 1 Ingegneria genetica, 2 Fusione fredda, 3 Viaggio nel tempo,
## 4 Iperguida, 5 Campi di forza, 6 Ringiovanimento
const TEC_CHIAVE := ["antigravita", "genetica", "fusione", "tempo", "iperguida", "campi", "ringiovanimento"]
const TEC_NOME := ["Antigravità", "Arte Genetica", "Fusione Fredda", "Viaggio nel Tempo", "Iperguida", "Campi di Forza", "Ringiovanimento"]
const TEC_BREVE := ["Antigrav.", "Arte Genetica", "Fus. Fredda", "Viaggio Tempo", "Iperguida", "Campi Forza", "Ringiov."]
const TEC_COLORE := [Color("#d7e3f0"), Color("#39e07a"), Color("#ffae1a"), Color("#ff2d55"), Color("#5ff3ff"), Color("#2f6dff"), Color("#e8b36a")]
const TEC_ZONE := [[1, 2], [1, 2, 3], [3, 4], [1, 2, 3, 4, 5, 6, 7], [4, 5], [5, 6, 7], [6, 7]]
## Invenzioni originali (stampate sul tabellone): zona e costo per invertirle
const INV_ZONA := [1, 2, 3, 4, 5, 6, 7]
const INV_COSTO := [25, 25, 25, 75, 25, 25, 25]
## Invenzioni secondarie (sulle tessere): costo per invertirle
const INV2_COSTO := [15, 10, 5, 25, 5, 10, 15]
## Punti risorsa e vittoria che ogni razza possiede grazie a una tecnologia collegata
## (positivo = numero pieno, perso se la tecnologia si scollega; negativo = numero vuoto, guadagnato)
const TEC_RP := [[1, 2, 1, 0, 4, 0], [0, 0, 1, 10, 0, 2], [6, 2, 4, 2, 2, 4], [0, 0, 1, 0, 0, 14], [8, 0, 2, 4, 0, 0], [2, 8, 2, 0, 2, 0], [0, 0, 2, 0, 5, 0]]
const TEC_PV := [[0, 2, 1, 0, 5, 0], [0, 0, 0, 5, 0, 0], [3, 0, 3, 1, 0, 2], [0, 0, 0, 0, 0, 0], [4, 0, 3, 1, 0, 1], [1, 5, 1, 0, 2, 1], [0, 0, 2, 0, 5, 0]]

## Eventi: zona, costo per alterarli, effetti su RP e PV (positivo = pieno, negativo = vuoto)
const EVENTI := {
	"black_hole": {"nome": "Energia dei Buchi Neri", "breve": "Buchi Neri", "sub": "1b", "costo": 15,
		"rp": [0, 8, 2, 1, 2, 0], "pv": [0, 5, 2, 1, -8, 0]},
	"bur_civil": {"nome": "Guerra Civile Buralti", "breve": "Guerra Civ. B.", "sub": "6b", "costo": 5,
		"rp": [-6, 0, 1, 0, 0, 0], "pv": [-3, 0, 1, 1, 0, 2]},
	"bur_exp": {"nome": "Espansione Buralti", "breve": "Espans. Bur.", "sub": "2b", "costo": 20,
		"rp": [2, 0, -2, 0, 0, 0], "pv": [3, -1, -3, -2, -1, -2]},
	"cloning": {"nome": "Clonazione", "breve": "Clonazione", "sub": "7a", "costo": 15,
		"rp": [0, 0, 1, 6, 2, 0], "pv": [0, 0, 1, 4, 0, 0]},
	"destroyed": {"nome": "Mondi Distrutti", "breve": "Mondi Distr.", "sub": "4b", "costo": 10,
		"rp": [0, 4, 0, 0, 0, -4], "pv": [2, 3, 0, 0, 0, -4]},
	"ethercom": {"nome": "EtherCom", "breve": "EtherCom", "sub": "6a", "costo": 20,
		"rp": [4, 0, 1, 1, 0, 0], "pv": [5, -5, 1, 2, 3, 1]},
	"fiolli_all": {"nome": "Alleanza Fiolli", "breve": "All. Fiolli", "sub": "1a", "costo": 5,
		"rp": [0, -8, 0, 0, 0, 0], "pv": [2, -2, 1, 4, -2, -2]},
	"free_traders": {"nome": "Liberi Mercanti", "breve": "Lib. Mercanti", "sub": "5a", "costo": 15,
		"rp": [0, 1, 5, 1, 1, -4], "pv": [1, 1, 3, 1, 1, -5]},
	"plague": {"nome": "Grande Piaga", "breve": "Grande Piaga", "sub": "4a", "costo": 5,
		"rp": [0, 0, 0, -6, -4, -2], "pv": [5, 0, 1, -5, -2, -2]},
	"hb_war": {"nome": "Guerra Umani-Buralti", "breve": "Guerra U-B", "sub": "5b", "costo": 15,
		"rp": [2, 0, -6, 0, 0, 0], "pv": [1, 0, -5, 1, 0, 0]},
	"human_limits": {"nome": "Limiti agli Umani", "breve": "Limiti Umani", "sub": "2b", "costo": 25,
		"rp": [1, 0, -10, 0, 0, 0], "pv": [2, 0, -7, 2, 0, 1]},
	"kyril_amb": {"nome": "Imboscata Kyril", "breve": "Imbosc. Kyril", "sub": "7b", "costo": 5,
		"rp": [-6, -2, 4, -4, -2, -1], "pv": [-3, -2, 5, -2, -1, -1]},
	"kyril_def": {"nome": "Sconfitta Kyril", "breve": "Sconf. Kyril", "sub": "4c", "costo": 25,
		"rp": [4, -2, -2, 0, 0, -2], "pv": [3, -5, -1, 2, 1, -1]},
	"robots": {"nome": "Robot Autoreplicanti", "breve": "Robot Autorepl.", "sub": "3a", "costo": 25,
		"rp": [0, 6, 2, -3, 1, 0], "pv": [0, 7, 2, -4, 1, 0]},
	"rb_war1": {"nome": "Guerra Roo-Buralti I", "breve": "G. Roo-Bur. I", "sub": "4a", "costo": 5,
		"rp": [4, 0, 0, -6, -1, 0], "pv": [3, 0, -1, -3, 0, -1]},
	"rb_war2": {"nome": "Guerra Roo-Buralti II", "breve": "G. Roo-Bur. II", "sub": "4b", "costo": 10,
		"rp": [2, 0, 0, -4, 0, 0], "pv": [2, 0, -1, -3, 0, -1]},
	"sentient": {"nome": "IA Senzienti", "breve": "IA Senzienti", "sub": "3b", "costo": 10,
		"rp": [0, 0, 1, 0, 0, 0], "pv": [0, -3, 1, 0, 4, 0]},
	"servants": {"nome": "Rivolta dei Servitori", "breve": "Riv. Servitori", "sub": "2a", "costo": 15,
		"rp": [2, 0, 0, -6, 0, -2], "pv": [5, 0, 0, -5, 5, -2]},
	"talki": {"nome": "Supernova di Talki", "breve": "Supernova", "sub": "1a", "costo": 5,
		"rp": [-3, 2, 0, 0, 0, 0], "pv": [-3, 2, 0, 0, 0, 0]},
	"veneb_phil": {"nome": "Filosofia Veneb", "breve": "Filos. Veneb", "sub": "6a", "costo": 10,
		"rp": [0, 0, 0, 0, -15, 0], "pv": [1, -3, 1, 1, 8, 1]},
	"zb_war1": {"nome": "Guerra Zytal-Buralti I", "breve": "G. Zyt-Bur. I", "sub": "4a", "costo": 5,
		"rp": [2, 0, 0, 0, 1, -8], "pv": [2, 0, -1, 0, 0, -8]},
	"zb_war2": {"nome": "Guerra Zytal-Buralti II", "breve": "G. Zyt-Bur. II", "sub": "4b", "costo": 10,
		"rp": [4, 2, 0, 0, 0, -10], "pv": [3, 2, -2, 0, 0, -8]},
	"zb_war3": {"nome": "Guerra Zytal-Buralti III", "breve": "G. Zyt-Bur. III", "sub": "4c", "costo": 15,
		"rp": [1, 0, 0, 0, 0, -6], "pv": [1, 0, 0, 0, 0, -3]},
}

## Scenari per meno di sei giocatori: razze di ogni giocatore
const SCENARI := {
	"6": {"nome": "Sei giocatori", "giocatori": [[0], [1], [2], [3], [4], [5]]},
	"5A": {"nome": "Cinque giocatori A: senza Buralti", "giocatori": [[1], [2], [3], [4], [5]]},
	"5B": {"nome": "Cinque giocatori B: senza Zytal", "giocatori": [[0], [1], [2], [3], [4]]},
	"5C": {"nome": "Cinque giocatori C: senza Umani (consigliato ai nuovi)", "giocatori": [[0], [1], [3], [4], [5]]},
	"4A": {"nome": "Quattro giocatori A: senza Buralti e Roo", "giocatori": [[1], [2], [4], [5]]},
	"4B": {"nome": "Quattro giocatori B: senza Fiolli e Umani (consigliato ai nuovi)", "giocatori": [[0], [3], [4], [5]]},
	"3": {"nome": "Tre giocatori: Buralti/Veneb, Fiolli/Umani, Roo/Zytal", "giocatori": [[0, 4], [1, 2], [3, 5]]},
	"2": {"nome": "Due giocatori: Buralti/Veneb/Fiolli contro Umani/Roo/Zytal", "giocatori": [[0, 4, 1], [2, 3, 5]]},
}
const ORDINE_SCENARI := ["6", "5C", "5A", "5B", "4B", "4A", "3", "2"]

## Testi delle razze (dalle carte d'informazione razziale)
const STORIA := [
	"Attuali padroni della galassia, eravate un tempo i guerrieri geneticamente creati al servizio dei Roo. Dopo la Grande Piaga (4a) avete guidato la Rivolta dei Servitori (2a), seguita da una serie di guerre vinte contro i vecchi padroni (Guerre Roo-Buralti I e II, 4a e 4b) e contro i loro alleati Zytal (Guerre Zytal-Buralti I, II e III, 4a, 4b, 4c).\nCon l'Iperguida e la Fusione Fredda, oltre a EtherCom (6a) e all'Alleanza Fiolli (1a), avete tessuto un impero vasto e lontano, difeso contro i Kyril (Sconfitta Kyril, 4c) e contro gli Umani in espansione (Guerra Umani-Buralti e Limiti agli Umani, 5b e 2b).\nIl Viaggio nel Tempo vi permette di annullare le poche battute d'arresto del passato, come la Guerra Civile Buralti (6b) e l'Imboscata Kyril (7b). Ma dà anche ai vostri nemici il modo di riscrivere la storia e di cancellare la vostra ascesa...",
	"Razza fatta di pura energia, che si nutre di stelle e mondi che esplodono, avevate poco a che fare con le forme di vita biologiche finché non avete catturato e modificato i Robot Autoreplicanti (3a), nati per esplorare nuovi sistemi stellari. Con loro come servitori materiali avete imparato a usare i Campi di Forza per innescare novae e attingere all'Energia dei Buchi Neri (1b).\nDopo aver distrutto mondi Buralti nella Supernova di Talki (1a), avete evitato di perdere i vostri servitori robotici davanti alla forza armata Buralti concludendo l'Alleanza Fiolli (1a). In cambio dell'aiuto ai Buralti nella seconda Guerra Zytal-Buralti (4b) avete potuto nutrirvi dei Mondi Distrutti degli Zytal (4b).\nOra la vostra fame di energia è frenata da quella vecchia alleanza. Il Viaggio nel Tempo vi offre il modo di annullare quel trattato e molto altro: invertendo la Sconfitta Kyril (4c) ed EtherCom (6a) e sconvolgendo l'Iperguida e la Fusione Fredda potete gettare le altre razze nel caos e dominarle.",
	"Ultimi arrivati fra le razze che viaggiano fra le stelle, avete visto la vostra espansione bloccata dalle razze più antiche. La prima colonizzazione è passata inosservata mentre le razze anziane erano distratte dall'Imboscata Kyril (7b) e dalla guerra che ne seguì. Poi però vi sono stati imposti limiti severi dopo la sconfitta nella Guerra Umani-Buralti (5b).\nAstuti e adattabili, sfruttate ogni tecnologia galattica che riuscite a ottenere, aiutati dai contatti con i Liberi Mercanti (5a). Il Viaggio nel Tempo è l'occasione per togliere le barriere alla vostra crescita (Limiti agli Umani, 2b) riscrivendo la storia recente, purché lo facciate con discrezione, senza attirare l'ira delle razze più antiche.",
	"Un tempo percorrevate la galassia da padroni dell'Arte Genetica, elevando altre razze alla coscienza perché vi servissero in cambio di questo dono inestimabile. Dopo la Grande Piaga (4a), la Rivolta dei Servitori (2a) e le sconfitte subite dai vostri ex clienti, i Buralti (Guerre Roo-Buralti I e II, 4a e 4b), il vostro potere è andato in frantumi.\nL'uso esteso della Clonazione (7a) e dell'Arte Genetica vi ha permesso di sopravvivere, ma i Robot Autoreplicanti (3a) hanno reso le vostre arti meno importanti per le altre razze.\nNella ricerca senza fine di mondi intatti e di nuovo materiale genetico avete sopportato il peso maggiore dell'Imboscata Kyril (7b), ma siete stati ricompensati trovando una razza oscura con limitate capacità di viaggiare nel tempo. Sviluppando questa tecnologia avete scoperto che i vostri antichi alleati, gli Zytal, quasi estinti, stavano già cominciando a rimodellare il passato...",
	"Un tempo i clienti più dotati e scientifici dei Roo, avete sofferto molto per la Grande Piaga (4a). Liberati dalla Rivolta dei Servitori (2a), avete scelto una strada diversa da quella dei bellicosi Buralti: il ritiro contemplativo, seguendo l'ascesa della Filosofia Veneb (6a). Con l'Antigravità e il Ringiovanimento vi siete ritirati nei buchi neri a meditare sui misteri della vita e dell'universo, con l'aiuto delle IA Senzienti (3b) e di EtherCom (6a).\nDavanti alla minaccia di distruzione dei vostri ritiri per mano dei Fiolli, padroni dell'Energia dei Buchi Neri (1b), avete pensato di usare la vostra recente scoperta del Viaggio nel Tempo per invertire quell'evento. Anzi, alcuni Veneb propongono un piano ancora più audace e paradossale: invertire l'ascesa della Filosofia Veneb (6a) per ottenere un grande potere, usarlo per rimodellare il passato a piacimento dei Veneb e infine ripristinare con il Viaggio nel Tempo la Filosofia Veneb!",
	"Il Viaggio nel Tempo è la vostra ultima occasione per riportare la vostra razza alla gloria di un tempo. Eravate i signori del commercio intergalattico e governavate la galassia con i vostri alleati Roo. Ora siete quasi estinti: i vostri mondi sono gusci senza vita intorno a stelle morte, svuotati da Buralti e Fiolli, e il vostro ruolo di mercanti galattici è passato ai Liberi Mercanti (5a).\nRidotti a saccheggiare il passato per sopravvivere, la vostra unica speranza è invertire le Guerre Zytal-Buralti (4a, 4b, 4c), annullare l'Alleanza Fiolli (1a), salvare i vostri Mondi Distrutti (4b) e impedire l'ascesa dei Liberi Mercanti (5a). Nel farlo dovete fare in modo che il Viaggio nel Tempo resti attivo abbastanza a lungo da riprendervi il posto che vi spetta nella galassia.",
]

## Eventi «altalena» di ogni razza (dalle note del giocatore)
const ALTALENA := [["bur_exp", "plague", "kyril_def", "servants"], ["ethercom", "veneb_phil"], ["kyril_amb"],
	["fiolli_all", "robots"], ["veneb_phil", "black_hole"], ["free_traders", "destroyed"]]

static func valori(razza: int, tipo: int) -> Array:
	return AGENTE[razza] if tipo == 0 else SQUADRA[razza]

## etichetta di una pedina: il nome del tema (Marty...) oppure «Agente»/«Squadra»
static func etichetta(u: Dictionary) -> String:
	var n := Tema.nome_pedina(u)
	return n if n != "" else ("Agente" if int(u["t"]) == 0 else "Squadra")

## pedina nel diario: il nome del tema oppure «un agente»/«una squadra»
static func chi(u: Dictionary) -> String:
	var n := Tema.nome_pedina(u)
	if n == "":
		return "un agente" if int(u["t"]) == 0 else "una squadra"
	# a metà frase l'articolo va minuscolo: «manda la banda di Biff»
	for a in ["Il ", "Lo ", "La ", "I ", "Gli ", "Le ", "L'"]:
		if n.begins_with(a):
			return n.left(1).to_lower() + n.substr(1)
	return n

static func nome_unita(tipo: int) -> String:
	return "agente" if tipo == 0 else "squadra"
