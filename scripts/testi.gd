class_name Testi
extends RefCounted
## Testi in italiano: regolamento completo (tradotto da Rules of Play and Reference, Galactic Guide e Player's
## Notes di Time Agent, 1992), schede di eventi e tecnologie, tutorial guidato.

const EVENTO_TESTO := {
	"black_hole": "Un modo per ricavare energia dai buchi neri: questa tecnologia minaccia i ritiri filosofici dei Veneb ed è di enorme interesse per i Fiolli.",
	"bur_civil": "Verso la fine della corsa dei Buralti al potere galattico scoppiò fra loro una guerra civile, che diede respiro agli Zytal e ai Roo sconfitti e rallentò l'espansione Buralti.",
	"bur_exp": "I Buralti, oltre a consolidare il loro dominio sul nucleo galattico, hanno perseguito una politica di espansione continua, che limita le occasioni delle altre razze.",
	"cloning": "La capacità di clonare organismi adulti completi permise ai Roo di sopravvivere alle conseguenze della Grande Piaga.",
	"destroyed": "In cambio dell'aiuto ai Buralti nella seconda Guerra Zytal-Buralti, i Fiolli ottennero il diritto di distruggere i mondi Zytal sconfitti e di nutrirsi delle rare emissioni e dell'energia che ne derivavano.",
	"ethercom": "Indispensabile ai Buralti per mantenere la presa sul potere galattico: è la comunicazione istantanea a distanze di anni luce, usata da tutte le grandi razze tranne i Fiolli, che comunicano con trasmissioni di tachioni da stelle che esplodono.",
	"fiolli_all": "Il patto fra Fiolli e Buralti evitò un conflitto e portò alla distruzione dei mondi Zytal. Sembrava vantaggioso, ma si è rivelato troppo restrittivo per i Fiolli, perché protegge dalla distruzione tutti i mondi non Zytal. Così i Fiolli, con grande angoscia dei Veneb, hanno cercato altri modi per placare la loro sete di energia, come nutrirsi dei buchi neri.",
	"free_traders": "Navigatori nomadi senza fedeltà a mondi o razze. Nati dopo la prima Guerra Zytal-Buralti, hanno preso agli Zytal il ruolo di principali mercanti della galassia. Gli Umani contano sui Liberi Mercanti come fonte al mercato nero di molte tecnologie galattiche.",
	"plague": "La piaga che quasi distrusse i Roo e indebolì gravemente Veneb e Zytal. Preparò la Rivolta dei Servitori e la successiva ascesa dei Buralti.",
	"hb_war": "Dopo la sconfitta dei Kyril, l'espansione umana fu fermata da questa guerra breve e rapida.",
	"human_limits": "Limiti imposti all'espansione umana dopo la Guerra Umani-Buralti. Voluti soprattutto dai Buralti, sono stati sostenuti da molte razze che temono i disegni degli Umani sui loro mondi.",
	"kyril_amb": "I Kyril, razza xenofoba dei margini della galassia, sondarono in segreto per generazioni i mondi delle razze stellari prima di sferrare un attacco improvviso che quasi riuscì a conquistare la galassia prima che si capisse di essere in guerra. Durante la guerra Kyril gli Umani, lontani dai fronti principali, poterono espandersi senza essere notati.",
	"kyril_def": "La recente sconfitta dei Kyril ha consolidato il controllo Buralti sulla galassia, rafforzando i loro sforzi per perseguitare i superstiti Zytal, frenare la crescita degli Umani emergenti e costringere i Fiolli a rispettare i limiti dell'Alleanza Fiolli.",
	"robots": "Chiave dell'esplorazione della vasta galassia, le sonde robotiche autoreplicanti furono catturate dai Fiolli e trasformate nei loro servitori corporei. Questo accrebbe molto la capacità dei Fiolli di interagire e competere con le altre razze. I robot competono anche con le creature dell'Arte Genetica nei compiti specializzati, riducendone il valore.",
	"rb_war1": "Già devastati dalla Grande Piaga e dalla Rivolta dei Servitori, i Roo videro con questa sconfitta la fine effettiva del loro dominio militare.",
	"rb_war2": "Ultimo, disperato tentativo dei Roo di riprendere il potere: la guerra finì con i Buralti padroni della maggior parte dei mondi Roo.",
	"sentient": "Recente sviluppo umano, le IA senzienti capaci di pensiero davvero indipendente sono di grande interesse filosofico per i Veneb. I Fiolli preferirebbero che questo evento non fosse mai accaduto, perché il rinnovato interesse filosofico conferma il ritiro dei Veneb nei buchi neri.",
	"servants": "I Buralti guidarono questa rivolta delle razze clienti, elevate alla coscienza dai Roo, contro i Roo. Insieme alla Grande Piaga portò al declino dei Roo e all'ascesa dei Buralti come padroni della galassia.",
	"talki": "La distruzione del sistema Talki e delle stelle vicine fu provocata dai Fiolli e li portò all'attenzione dei Buralti, che abitavano diversi mondi della regione di Talki.",
	"veneb_phil": "Liberati dalla Rivolta dei Servitori, i Veneb si divisero in due fazioni: una voleva usare la scienza Veneb per ottenere potere, l'altra un programma di contemplazione filosofica. Vinse la seconda e i Veneb uscirono dalla lotta per il potere fra Roo, Zytal e Buralti. I Fiolli, che desiderano i buchi neri in cui i Veneb si sono ritirati, preferirebbero che avesse vinto la prima.",
	"zb_war1": "Questa guerra oppose i Buralti, appena diventati potenti dopo la Rivolta dei Servitori e la Guerra Roo-Buralti I, agli Zytal indeboliti dalla Grande Piaga, per decidere chi sarebbe succeduto ai Roo. Dopo una battaglia spaziale decisiva i Buralti vinsero di misura; il ruolo di mercanti galattici degli Zytal fu compromesso, anche se possedevano ancora molti mondi.",
	"zb_war2": "La seconda guerra fra Zytal e Buralti vide di nuovo una vittoria di misura dei Buralti, con l'aiuto dei Fiolli dopo l'Alleanza Fiolli. Seguirono la conquista e la distruzione di gran parte del vecchio impero Zytal da parte di Buralti e Fiolli.",
	"zb_war3": "L'ultima guerra fra Zytal e Buralti fu una facile vittoria Buralti, culminata con l'assedio e la distruzione dei mondi natali Zytal.",
}

const TEC_TESTO := [
	"Zone 1 e 2, invenzione secondaria in zona 1a. L'antigravità serve ai Veneb per mantenere i loro ritiri filosofici nei buchi neri e ai Fiolli per attingere all'energia delle stelle.",
	"Zone 1, 2 e 3, invenzione secondaria in zona 2a. L'Arte Genetica è la specialità dei Roo, che hanno elevato molte razze alla coscienza modificando geneticamente altre razze per compiti specializzati. Gli Zytal l'hanno usata per mantenere la varietà della specie davanti al drastico calo del loro numero.",
	"Zone 3 e 4, invenzione secondaria in zona 3a. Dà energia abbondante e a buon mercato in piccole quantità: è vitale per tutte le razze espansioniste. I Fiolli non possono assorbirne direttamente le emissioni, ma con essa alimentano i robot replicanti.",
	"Tutte le zone, invenzioni secondarie in zona 2a e 6a. Possibilità speculativa studiata da molte razze, gli Zytal furono i primi a perfezionarla e la usano sistematicamente per saccheggiare risorse dal passato. Le due invenzioni secondarie ricordano le ricerche dei Veneb insieme ai Campi di Forza e la scoperta, da parte dei Roo, di una razza biologicamente capace di un limitato controllo del tempo.",
	"Zone 4 e 5, invenzione secondaria in zona 5a. Viaggiare più veloci della luce è essenziale ai Buralti per tenere il controllo militare della galassia ed è prezioso per ogni razza votata all'espansione.",
	"Zone 5, 6 e 7, invenzione secondaria in zona 6a. I campi di forza hanno molti usi in combattimento e sono particolarmente importanti per i Fiolli, che li usano per distruggere stelle e mondi e nutrirsi delle emissioni di energia.",
	"Zone 6 e 7, invenzione secondaria in zona 7a. Le tecniche di ringiovanimento interessano molto sia gli Umani, dalla vita relativamente breve, sia i Veneb, che le usano per prolungare la vita dei loro più grandi filosofi.",
]

const CAPITOLI := [
	["1. Il gioco in breve", """[b]Time Agent[/b] è un gioco di viaggi nel tempo per 2-6 giocatori, ambientato in un universo immaginario. Ogni giocatore guida una o più delle sei razze galattiche, che cercano di alterare eventi del passato per rimodellare il presente a proprio vantaggio. La partita finisce quando la tecnologia [b]Viaggio nel Tempo[/b] viene distrutta (scollegata): vince il giocatore con più [b]punti vittoria[/b] (PV).

[b]Il tabellone.[/b] Il «cono del tempo» rappresenta il passato: 95 tessere esagonali che raccontano la diffusione delle tecnologie lungo il tempo vengono messe coperte all'inizio. Durante la partita i giocatori muovono agenti e squadre per esplorarle e controllarle. Il cono è diviso in 7 zone (e 15 sottozone di preparazione, come 4a, 4b, 4c): le tessere di ogni sottozona vengono mescolate e piazzate coperte sui suoi esagoni. Dalla parte del passato ci sono le sette [b]invenzioni originali[/b], dalla parte del presente gli [b]indicatori di stato[/b] delle tecnologie. A lato di ogni colonna è scritto il costo del viaggio dal presente.

[b]Le sette tecnologie[/b] (Antigravità, Arte Genetica, Fusione Fredda, Viaggio nel Tempo, Iperguida, Campi di Forza, Ringiovanimento) si diffondono lungo il tempo attraverso [b]flussi temporali[/b] colorati disegnati sulle tessere. Le razze guadagnano e perdono punti risorsa (RP) e PV quando le tecnologie si collegano o scollegano al presente.

[b]Gli eventi[/b] sono 23 grandi fatti della storia galattica (guerre, alleanze, scoperte) stampati su alcune tessere. Mandando operativi nel passato si possono invertire (e ripristinare): ogni volta cambiano RP e PV delle razze, secondo la loro scheda.

[b]Gli operativi.[/b] Ogni razza ha due tipi di operativi da mandare nel passato: gli [b]agenti[/b], bravi a restare nascosti, e le [b]squadre[/b], brave a cercare e attaccare gli operativi delle altre razze, che costano di più da mandare indietro. Ogni operativo ha quattro valori: ricerca e nascondersi (in alto), attacco e difesa (in basso).

[b]Macchine del tempo e crediti.[/b] Ogni razza comincia con una o più macchine del tempo e ne può comprare altre. Ogni turno ogni macchina serve una volta: per [b]mantenere[/b] un operativo già nel passato, per [b]mandarne uno[/b] nel passato o per [b]ricercare[/b] (guardare) fino a tre tessere coperte. Ogni turno ogni razza riceve in crediti galattici quanto i suoi RP attuali: i crediti servono a comprare, viaggiare e alterare il passato."""],
	["2. Preparazione e scenari", """Le tessere di ogni sottozona si mescolano e si piazzano coperte sui suoi esagoni (l'orientamento delle tessere coperte non conta: verrà deciso dal dado quando si girano).

Ogni razza comincia senza crediti, con i suoi RP e PV iniziali e con:
[b]Buralti[/b]: 1 macchina del tempo, 1 agente; 45 RP, 49 PV.
[b]Fiolli[/b]: 1 macchina, 1 agente; 35 RP, 27 PV.
[b]Umani[/b]: 1 macchina, 1 agente; 30 RP, 29 PV.
[b]Roo[/b]: 2 macchine, 1 agente; 25 RP, 26 PV.
[b]Veneb[/b]: 2 macchine, 1 agente; 20 RP, 35 PV.
[b]Zytal[/b]: 3 macchine, 1 agente e 1 squadra; 20 RP, 9 PV.
Gli operativi cominciano nel presente (la base di ogni razza sulla piattaforma davanti al cono).

[b]Scenari per meno di sei giocatori[/b] (quelli con l'asterisco sono consigliati ai nuovi):
5 giocatori: 5A senza Buralti; 5B senza Zytal; 5C* senza Umani.
4 giocatori: 4A senza Buralti e Roo; 4B* senza Fiolli e Umani.
3 giocatori: coppie Buralti/Veneb, Fiolli/Umani, Roo/Zytal.
2 giocatori: Buralti/Veneb/Fiolli contro Umani/Roo/Zytal.
Con 2 e 3 giocatori ognuno gioca più razze, ciascuna con il proprio tesoro e il proprio turno nell'ordine di gioco; le informazioni che una razza ottiene ricercando il passato valgono anche per le altre razze dello stesso giocatore. Alla fine vince chi ha il totale di PV più alto sommando le sue razze. Le razze non in gioco non hanno operativi, ma gli eventi e le tecnologie restano tutti sul tabellone.

Nella versione digitale puoi assegnare ogni giocatore a te (su questo schermo), al computer o a un amico online da casa."""],
	["3. Sequenza di gioco", """Time Agent si gioca a turni. Ogni turno ha 5 fasi:
[b]1. Entrate[/b]: ogni razza riceve crediti pari ai suoi RP attuali, che si sommano a quelli avanzati.
[b]2. Macchine del tempo[/b]: tutte le macchine tornano disponibili.
[b]3. Ordine di gioco[/b]: a partire dalla razza con [b]meno PV[/b], ognuna sceglie la sua posizione nell'ordine del turno (a parità di PV decide il dado). Al primo turno l'ordine è fisso, per PV decrescenti: Buralti, Veneb, Umani, Fiolli, Roo, Zytal.
[b]4. Quartier generale[/b], razza per razza nell'ordine: mantenere o richiamare gli operativi, acquisti, ricerca nel passato.
[b]5. Turni delle razze[/b], nell'ordine: movimento; dichiarazione di opposizione; ricerca; combattimento; modifiche a eventi e flussi; controllo dei percorsi delle tecnologie; aggiornamento di PV e RP.

Quando tutti hanno giocato comincia un nuovo turno. Ma se il Viaggio nel Tempo si scollega, la partita si ferma [b]subito[/b].

[b]Entrate.[/b] I crediti non si guadagnano né si perdono quando gli RP cambiano durante un turno: le variazioni contano solo per le entrate future."""],
	["4. Il quartier generale", """Nell'ordine di gioco, ogni razza fa tre cose (la versione digitale le mostra tutte insieme nel pannello a destra):

[b]Mantenere o richiamare.[/b] Per ogni agente o squadra nel passato bisogna scegliere: lo si [b]richiama[/b] nel presente, oppure lo si [b]mantiene[/b] nel passato usando una macchina del tempo. Serve una macchina per ogni operativo mantenuto, anche se sono nella stessa tessera. Mantenere non costa crediti. Si può richiamare un operativo da qualunque punto del passato, comprese le invenzioni originali. Nella versione digitale gli operativi vengono mantenuti finché ci sono macchine libere: tocca «Richiama agente» o «Richiama squadra» per farli tornare nel presente, «Mantieni» per tenerli di nuovo nel passato.

[b]Acquisti.[/b] Si possono comprare macchine del tempo (25 crediti), agenti (3) e squadre (5). Non c'è costo di mantenimento e non si possono rivendere.

[b]Ricerca nel passato.[/b] Ogni macchina del tempo usata per la ricerca permette di guardare fino a tre tessere coperte, pagando 1 credito per tessera. Le tessere si pagano e si guardano una alla volta. La macchina usata per la ricerca non serve ad altro in quel turno. Nella versione digitale basta toccare una tessera coperta: la tessera resta coperta per gli altri, ma tu vedrai scritto sopra che cosa contiene."""],
	["5. Il movimento", """Nel suo turno la razza attiva può muovere i suoi operativi in due modi. Ogni operativo può fare un solo tipo di movimento per turno, ma la razza può alternare i due tipi con operativi diversi. Tutti i movimenti vanno fatti prima di ogni altra cosa.

[b]Verso il passato (viaggio nel tempo).[/b] Si usa una macchina del tempo libera, si paga il costo della colonna di destinazione (scritto ai lati del cono: da 5 vicino al presente a 75 nel passato più remoto) e si mette l'operativo su una tessera. Le squadre pagano [b]5 crediti in più[/b]. Si parte solo dal presente e non si può andare direttamente su un'invenzione originale. Se la tessera è coperta la si gira e la si orienta con il dado (il bordo nero va sul numero uscito della guida di orientamento).

[b]Nel passato (lungo i flussi).[/b] Un operativo che era già nel passato all'inizio del movimento può spostarsi gratis da tessera a tessera seguendo i flussi temporali di [b]una sola tecnologia[/b], scelta per quel movimento. Per [b]uscire[/b] da una tessera, la tecnologia deve essere presente sul lato da cui si esce; per [b]attraversare[/b] una tessera deve essere presente sia sul lato d'entrata sia su quello d'uscita. Si può sempre [b]entrare[/b] nella tessera vicina, anche se lì il flusso non arriva. Entrando in una tessera coperta la si gira e il movimento finisce.
I flussi bianchi non contano. Una tecnologia scollegata si può usare lo stesso per muoversi. Non si può entrare negli indicatori di stato del presente.
Si può entrare (ma non attraversare) in un'invenzione originale solo partendo, all'inizio del movimento, da una tessera vicina; da lì si riparte poi lungo il flusso di quella tecnologia.

Gli operativi delle altre razze non bloccano il movimento. Girare una tessera può aprire nuove strade agli altri operativi; non si può però ruotare una tessera per far passare altri operativi nello stesso turno.

Nella versione digitale tocca il tuo operativo: le mete possibili si illuminano (azzurre per il viaggio dal presente, del colore della tecnologia per i movimenti nel passato), poi tocca la meta."""],
	["6. Opposizione, ricerca e combattimento", """[b]Opposizione.[/b] Prima di alterare un evento o ruotare una tessera, la razza attiva deve eliminare tutti gli operativi che [b]le si oppongono[/b] in quella tessera. In ogni tessera dove la razza attiva ha operativi, chi ha operativi lì dichiara se si oppone (sì o no). La risposta vale per tutti i suoi operativi in quella tessera e va rispettata. La dichiarazione vale sia per alterare l'evento sia per ruotare la tessera.

[b]Ricerca.[/b] Con [b]ogni[/b] suo operativo nella tessera la razza attiva può cercare [b]ogni[/b] operativo delle altre razze presente, che si opponga o no. Si tira un dado e si somma il valore di ricerca; il difensore tira un dado e somma il valore di nascondersi. Se il cercatore fa [b]più o uguale[/b], il bersaglio è trovato da tutti gli operativi della razza attiva in quella tessera. Un operativo trovato resta scoperto solo per il resto del turno. Solo la razza attiva cerca.

[b]Combattimento.[/b] Ogni operativo della razza attiva può attaccare [b]ogni[/b] operativo scoperto nella sua tessera, uno alla volta e nell'ordine che si vuole. Attacco + dado contro difesa + dado: se l'attaccante fa di più il difensore è eliminato; se pareggia, sono eliminati [b]entrambi[/b]; se fa di meno, non succede nulla. Non si possono sommare attacchi o difese. Attaccare è facoltativo e non dipende dall'opposizione.

[b]Valori[/b] (ricerca, nascondersi, attacco, difesa):
Buralti: agente 5-2-0-2, squadra 0-0-5-3.
Fiolli: agente 1-1-1-4, squadra 4-0-2-4.
Umani: agente 2-3-2-1, squadra 3-1-3-2.
Roo: agente 0-5-0-0, squadra 3-2-4-1.
Veneb: agente 1-4-0-2, squadra 3-2-2-3.
Zytal: agente 3-4-1-1, squadra 4-2-3-2.
Come regola pratica servono almeno due squadre (o una coppia agente e squadra Buralti) per avere dal 60 al 90% di probabilità di eliminare un operativo che si oppone."""],
	["7. Modifiche, percorsi e punti", """[b]Alterare eventi e flussi.[/b] In ogni tessera dove ha operativi e non restano operativi che si oppongono, la razza attiva può pagare per [b]invertire[/b] l'evento o l'invenzione della tessera (o ripristinarlo, se è già invertito: stesso costo) e/o per [b]ruotare[/b] la tessera di quanti lati vuole (3 crediti), cambiando i collegamenti dei flussi. Il costo dell'evento è stampato sulla tessera. Sulla tessera si mette un disco rosso di inversione. Lo stesso vale per le invenzioni originali, dove si arriva solo dalle tessere vicine.
[i]Regola facoltativa (9.52), non usata nella versione digitale: i giocatori con operativi non opposti nella stessa tessera possono dividersi i costi.[/i]

[b]Percorsi delle tecnologie.[/b] Ogni tecnologia è sempre [b]collegata[/b] o [b]scollegata[/b]. È collegata se si può seguire un percorso di flussi di quella tecnologia da almeno una sua invenzione [b]scoperta e non invertita[/b] (l'originale stampata sul tabellone o la secondaria su una tessera) fino a un suo indicatore di stato nel presente. Il Viaggio nel Tempo ha sette indicatori e basta raggiungerne uno. Nel seguire i percorsi, ogni [b]tessera coperta[/b] si considera collegata per le tecnologie che si diffondono nella sua zona: per questo una tecnologia «presunta» collegata può rivelarsi scollegata quando le tessere vengono girate, e viceversa. Le zone di diffusione sono: Antigravità 1-2, Arte Genetica 1-3, Fusione Fredda 3-4, Viaggio nel Tempo tutte, Iperguida 4-5, Campi di Forza 5-7, Ringiovanimento 6-7. Sul tabellone i flussi che stanno sul [b]percorso collegato[/b], da un'invenzione attiva fino a un indicatore del presente, sono sollevati e pulsano dal passato verso il presente; quelli uniti a un'invenzione ma fuori dal percorso (rami morti o tecnologia che non arriva al presente) restano colorati ma fermi; gli altri sono [b]spenti[/b], bassi e grigi; nella barra in alto «presunta» indica una tecnologia collegata solo grazie a tessere ancora coperte. Ogni evento scoperto è un [b]gettone[/b] che fluttua sopra la sua tessera: se l'evento è [b]in vigore[/b] (la storia è andata così) la gemma al centro della tessera è accesa e il gettone gira in un verso; se è stato [b]invertito[/b] (non è mai accaduto) la gemma e il gettone diventano grigi e il gettone gira al contrario. [b]Gli eventi non dipendono dai collegamenti[/b]: si possono invertire, e le tessere ruotare, in qualunque tessera dove si ha un operativo senza oppositori (9.5); cambiano solo i flussi e quindi, forse, lo stato delle tecnologie.

[b]Aggiornamento di PV e RP.[/b] Alla fine del turno di ogni razza si aggiornano i punti: per un evento invertito o una tecnologia scollegata si [b]tolgono[/b] i numeri pieni e si [b]aggiungono[/b] quelli vuoti (contornati); per un evento ripristinato o una tecnologia ricollegata si fa il contrario. Nella versione digitale lo fa il computer (e la scheda di ogni evento mostra l'effetto razza per razza).

[b]Fine della partita.[/b] Se il Viaggio nel Tempo risulta scollegato (presunto), si girano e orientano subito tutte le tessere ancora coperte: se è ancora collegato si continua, altrimenti la partita si ferma subito. Si calcola lo stato vero di ogni tecnologia, si aggiornano i PV e vince il giocatore con più PV (somma delle sue razze). In caso di parità vincono tutti i pari.

[b]Etichetta.[/b] Tesoro, RP, PV, operativi e macchine sono pubblici. Le tessere ricercate no. Gli accordi fra giocatori sono permessi ma non vincolanti; crediti e macchine non si possono cedere."""],
	["8. Consigli dei giocatori", """[b]Time Agent è un gioco di tempismo.[/b] Per vincere bisogna riuscire a tagliare il Viaggio nel Tempo proprio mentre si è in testa.

[b]Tagliare il Viaggio nel Tempo[/b] di solito richiede più turni, e il dilemma è come avvicinare la fine senza spianare la strada a un altro. Le tecniche sono quattro:
- [b]Mantenere un grande vantaggio[/b] in PV: chi è molto avanti non teme che altri taglino il tempo. Ma il primo è un bersaglio evidente. Variante: un vantaggio sottile, con agenti a guardia degli eventi «altalena» degli altri.
- [b]Vincere dimostrando le proprie tecnologie[/b]: all'inizio ogni tecnologia (tranne il Viaggio nel Tempo) ha circa il 50% di probabilità di essere davvero collegata, e mentre si taglia il tempo le probabilità scendono al 10-30%. Fiolli, Roo e Veneb, che dipendono da poche tecnologie, possono mandare operativi a creare percorsi certi e restare appena dietro ai primi, per scavalcarli alla fine.
- [b]Controllare i collegamenti del Viaggio nel Tempo[/b]: si può tagliare invertendo le invenzioni, ruotando le tessere vicino all'invenzione originale (4a) o quelle vicino al presente dove il flusso «esce». Tenere operativi sulle tessere d'uscita permette di tagliare quando si vuole e di impedirlo agli altri.
- [b]Tagliare in modo inatteso[/b]: sei delle nove tessere d'uscita (zone 1-3 e 5-7) si ruotano facilmente; le tre vicino all'indicatore di 4c sono più difficili. Si può anche invertire l'invenzione originale (costosa ma possibile) o ruotare le tre tessere d'entrata in 4a.

[b]Eventi «altalena»[/b]: quelli che aiutano una razza e danneggiano molto le altre. Alterarli presto è spesso uno spreco (qualcuno li rimette a posto), ma alterarne uno subito prima di tagliare il tempo può far vincere. Buralti: Espansione Buralti, Grande Piaga, Sconfitta Kyril, Rivolta dei Servitori (dopo che altri li hanno invertiti). Fiolli: EtherCom (e Filosofia Veneb). Umani: Imboscata Kyril. Roo: Alleanza Fiolli e Robot Autoreplicanti. Veneb: Filosofia Veneb e Energia dei Buchi Neri. Zytal: Liberi Mercanti e Mondi Distrutti.

[b]Il tabellone.[/b] Mandare operativi lontano nel passato costa caro (spesso 70-150 crediti per ripulire una tessera e invertire un evento chiave): i percorsi di flussi scoperti vicino al presente sono preziosi per raggiungere in fretta il passato remoto. Le «autostrade del tempo» in zona 4 aiutano Roo e Zytal, ma possono essere sfruttate da altri.

[b]Agenti e squadre.[/b] Gli agenti difendono una tessera restando nascosti; le squadre ripuliscono le tessere. Buralti: agenti che cercano e squadre che distruggono, insieme fortissimi. Fiolli: ottima difesa, squadre migliori, comprale. Umani: buona potenza di fuoco ma poco nascosti, stai all'attacco. Roo: agenti quasi introvabili, squadre ottime negli attacchi. Veneb: difficili da trovare ma deboli in attacco, servono 2-3 squadre. Zytal: i migliori agenti, ma conta sulle squadre per cercare e distruggere.

[b]Ordine di gioco.[/b] All'inizio conviene giocare tardi; quando scoppia il conflitto o qualcuno sta per vincere conta molto. Chi gioca per primo può eliminare gli operativi mantenuti dagli altri prima che agiscano; chi gioca per ultimo vede le mosse altrui. Chi è vicino alla vittoria e riesce sia a tagliare il tempo sia ad alterare abbastanza eventi altalena per diventare primo, scegliendo di giocare per primo vince prima che gli altri reagiscano."""],
	["9. Le razze", """[b]Buralti, Guerrieri dell'Iperspazio.[/b] Padroni attuali della galassia, ex guerrieri al servizio dei Roo: difendono le conquiste (Espansione Buralti, Sconfitta Kyril, Guerre contro Roo e Zytal) e vorrebbero annullare la Guerra Civile Buralti e l'Imboscata Kyril.

[b]Fiolli, Vampiri Interstellari.[/b] Esseri di energia che si nutrono di stelle e mondi: vogliono annullare l'Alleanza Fiolli, la Sconfitta Kyril ed EtherCom e sconvolgere Iperguida e Fusione Fredda.

[b]Umani, Nuovi Arrivati Galattici.[/b] Bloccati dalle razze antiche: vogliono togliere i Limiti agli Umani e la Guerra Umani-Buralti senza attirare l'ira delle altre razze.

[b]Roo, Artefici Genetici.[/b] Antichi padroni decaduti: vogliono annullare Grande Piaga, Rivolta dei Servitori e Guerre Roo-Buralti, e contano sull'Arte Genetica e sulla Clonazione.

[b]Veneb, Filosofi dei Buchi Neri.[/b] Ritirati nei buchi neri: temono l'Energia dei Buchi Neri dei Fiolli e hanno un piano paradossale sulla Filosofia Veneb.

[b]Zytal, Banditi del Tempo.[/b] Quasi estinti: vogliono annullare le Guerre Zytal-Buralti, l'Alleanza Fiolli, i Mondi Distrutti e i Liberi Mercanti, tenendo vivo il Viaggio nel Tempo abbastanza a lungo.

Tocca il ritratto di una razza nel pannello di sinistra per vedere la sua scheda completa."""],
	["10. La versione digitale", """[b]Il tavolo 3D.[/b] Il passato è lontano, il presente è vicino: davanti al cono c'è la piattaforma del presente con le basi delle razze (operativi nel presente e macchine del tempo: anelli accesi = libere). Le invenzioni originali sono le sfere dalla parte del passato, gli indicatori di stato i piloni dalla parte del presente (accesi se la tecnologia li raggiunge). Ogni tessera scoperta mostra i flussi come scie luminose: due strisce del colore della tecnologia, con la striscia rossa centrale se c'è anche il Viaggio nel Tempo. Il nodo di cristallo al centro porta il nome dell'evento o dell'invenzione e il costo; l'anello rosso indica un evento invertito.

[b]Comandi.[/b] Mouse: trascina con il tasto sinistro per spostare, con il destro (o Maiusc + sinistro) per ruotare e inclinare, rotella per lo zoom. iPad e telefoni: un dito sposta, due dita pizzicano per lo zoom, ruotano la mappa nel verso delle dita e, salendo o scendendo insieme, la inclinano. Eventi fermi e Flussi fermi fermano la rotazione dei gettoni e il pulsare dei flussi. I flussi del percorso collegato al presente sono pieni e pulsanti, i rami morti sollevati e tenui, gli altri bassi e appena colorati; toccando una tessera scoperta, nel pannello a destra compare la sua anteprima con i colori e la rotazione. A fine partita, La storia riscritta racconta come è cambiato il passato. Il pulsante Vista alterna vista normale, dall'alto e sul presente.

[b]Pannelli.[/b] A sinistra le razze nell'ordine di gioco (PV, RP, crediti, macchine libere, operativi), con la scheda completa a un tocco. In alto lo stato delle sette tecnologie (presunto, contando le tessere coperte come collegate nelle loro zone). A destra le azioni della fase e la scheda della tessera scelta. In basso il diario e i dadi.

[b]Consiglio.[/b] Il pulsante Consiglio dice che cosa farebbe il computer al tuo posto.

[b]Online.[/b] Nella nuova partita imposta uno o più giocatori «Online da casa» e crea la stanza: manda il link agli amici. La partita si salva da sola (anche su Firebase) e si riprende dal menu. Alla fine c'è il replay continuo di tutta la partita."""],
	["11. Linea del tempo galattica", """Le date sono contate a ritroso dal presente (FP).

circa -5000 FP: apogeo della Federazione Galattica. Roo e Zytal governano insieme la galassia, serviti da Veneb e Buralti.
-49?? FP: primi esperimenti di Viaggio nel Tempo.
-4800/-4600 FP: perfezionate Iperguida e Fusione Fredda. Viaggi galattici e area colonizzata crescono molto.
-4545/-4541 FP: la Grande Piaga dilaga nella galassia.
-4492/-4481 FP: Rivolta dei Servitori. Gran parte dell'Arte Genetica dei Roo va perduta.
-4492/-4432 FP: perfezionati EtherCom, Clonazione e Campi di Forza.
-4423/-4419 FP: la Guerra Roo-Buralti I finisce con la vittoria Buralti.
-4406/-4367 FP: la Guerra Zytal-Buralti I finisce con la sconfitta Zytal. I Buralti cominciano a consolidare il potere.
-4388/-4100 FP: ascesa dei Liberi Mercanti.
-4326 FP a oggi: uso dei Robot Autoreplicanti per esplorare la galassia.
-4200/-4100 FP: i Roo ricostruiscono l'Arte Genetica.
-4150/-4000 FP: ascesa della Filosofia Veneb e inizio del ritiro nei buchi neri.
-4138/-4107 FP: la Guerra Roo-Buralti II finisce con la sconfitta Roo.
-4000/-3500 FP: i Veneb studiano Ringiovanimento e Antigravità.
-38?? FP: i Fiolli scoprono e modificano le sonde robotiche.
-3761 FP: comincia la Guerra Zytal-Buralti II.
-3722 FP: esplode la Supernova di Talki; i Buralti scoprono i Fiolli.
-3716 FP: Alleanza Fiolli.
-3715/-3685 FP: distruzione dei mondi Zytal.
-3691 FP: finisce la Guerra Zytal-Buralti II.
-3620/-2420 FP: l'Espansione Buralti non ha freni.
-3109/-3082 FP: la Guerra Zytal-Buralti III finisce con la sconfitta totale degli Zytal.
-2420/-1931 FP: Guerra Civile Buralti; l'espansione Buralti rallenta.
-1671 FP: l'Imboscata Kyril dà inizio alla Guerra Galattica Kyril.
-1137 FP: prima dimostrazione dell'Energia dei Buchi Neri.
-327 FP: comincia l'espansione umana, inosservata a causa della guerra Kyril.
-22 FP: i Kyril sono sconfitti.
-20 FP: la Guerra Umani-Buralti finisce con la sconfitta umana.
-18 FP: imposti i Limiti agli Umani.
-9 FP: IA Senzienti cedute ai Veneb in cambio di aiuto tecnologico.
-3 FP: gli Zytal cominciano a rimodellare il passato con il Viaggio nel Tempo..."""],
	["12. Crediti", """Time Agent: gioco, grafica e regole di Tom Lehmann (Fun and Game Design), pubblicato da Prism Games / TimJim nel 1992. Ritratti originali di Carolyn Wales, copertina di Armand Cabrera.

Versione digitale Reborn per la ludoteca: tessere trascritte dalle foto dell'edizione originale, illustrazioni Reborn delle razze, degli eventi, delle tecnologie e della linea del tempo, tavolo 3D, giocatori del computer, partite online e tutorial."""],
]

const TUTORIAL_INTRO := [
	["BENVENUTO, AGENTE", """Sei a capo degli [b]Zytal, i Banditi del Tempo[/b]: un tempo signori del commercio galattico, ora quasi estinti. Hai solo 9 punti vittoria contro i 49 dei Buralti, ma hai un vantaggio: sei la razza con più macchine del tempo (3) e cominci con un agente e una squadra.

Lo scopo è semplice da dire: mandare operativi nel passato per [b]invertire gli eventi[/b] che ti hanno rovinato (le tre Guerre Zytal-Buralti, i Mondi Distrutti, l'Alleanza Fiolli, i Liberi Mercanti) e trovarti in testa quando il [b]Viaggio nel Tempo[/b] si spezza, perché in quel momento la storia si ferma e vince chi ha più punti vittoria.

In questo tutorial giochi una partita vera contro cinque razze guidate dal computer. Ti spiegherò ogni fase la prima volta che arriva. Puoi aprire il [b]Regolamento[/b] e chiedere un [b]Consiglio[/b] in qualunque momento."""],
	["IL CONO DEL TEMPO", """Il tavolo che vedrai è il [b]passato[/b]. In fondo, lontano, c'è il passato più remoto; vicino a te la linea luminosa del [b]presente[/b], con la piattaforma dove stanno le basi delle sei razze.

Le 95 [b]tessere esagonali[/b] sono ancora coperte (viola scuro, con la sigla della sottozona, ad esempio 4a). Ogni sottozona contiene eventi precisi: la Planning Map originale li elenca, e nel gioco li vedi toccando una tessera coperta.

Ai lati del cono sono scritti i [b]costi del viaggio[/b] per colonna: 5 crediti accanto al presente, fino a 75 nel passato più remoto. Le squadre pagano 5 in più. Vicino al presente si arriva per poco!"""],
	["I FLUSSI TEMPORALI", """Quando una tessera si gira compaiono i suoi [b]flussi temporali[/b]: scie luminose che partono dal nodo di cristallo al centro verso i sei lati. Ogni scia è di una tecnologia (due strisce dello stesso colore) e può avere al centro la striscia rossa del [b]Viaggio nel Tempo[/b].

Le sette tecnologie nascono dalle [b]invenzioni originali[/b] (le sfere dalla parte del passato) e da alcune [b]invenzioni secondarie[/b] su tessere. Una tecnologia è [b]collegata[/b] se i suoi flussi formano un percorso continuo da un'invenzione intatta fino a un suo [b]indicatore[/b] nel presente (i piloni davanti al cono). Le tessere coperte si considerano collegate nelle zone dove la tecnologia si diffonde.

In alto vedi lo stato delle sette tecnologie. Le razze guadagnano o perdono PV e RP quando una tecnologia si collega o si scollega. Se si scollega il [b]Viaggio nel Tempo[/b], la partita finisce."""],
	["OPERATIVI E MACCHINE", """Ogni turno ricevi [b]crediti[/b] pari ai tuoi punti risorsa (RP). Ogni [b]macchina del tempo[/b] serve una volta per turno: per mantenere un operativo nel passato, per mandarne uno, o per guardare fino a tre tessere coperte (1 credito l'una).

Gli [b]agenti[/b] sono bravi a nascondersi, le [b]squadre[/b] a cercare e combattere. I tuoi Zytal: agente ricerca 3, nascondersi 4, attacco 1, difesa 1; squadra 4-2-3-2.

Quando sei in una tessera con operativi di altre razze, quelle dichiarano se [b]si oppongono[/b]: per alterare l'evento o ruotare la tessera devi prima trovarli ([b]ricerca[/b]: tuo valore + dado contro il loro nascondersi + dado) ed eliminarli ([b]attacco[/b] + dado contro [b]difesa[/b] + dado; il pareggio elimina entrambi).

Pronto? Al primo turno l'ordine è fisso: tu (Zytal) giochi per ultimo. Guarda come cominciano gli altri, poi tocca a te."""],
]

const TUTORIAL_FASI := {
	"attesa_qg": "Le razze del computer stanno facendo il loro [b]quartier generale[/b]: comprano operativi e macchine, guardano tessere coperte, decidono chi tenere nel passato. Guarda il pannello di sinistra: crediti e macchine cambiano. Fra poco tocca a te.",
	"qg:mantieni": "È il tuo [b]quartier generale[/b]. Hai i crediti del turno (pari ai tuoi RP). Idee per cominciare: guarda qualche tessera coperta della zona [b]4a[/b] o [b]4b[/b], dove ci sono le Guerre Zytal-Buralti e i Mondi Distrutti (tocca la tessera: costa 1 credito, e una macchina ne guarda fino a tre). Tieni almeno una macchina libera per ogni operativo che vuoi mandare nel passato, e crediti per il viaggio e per l'alterazione. Poi premi [b]Fine quartier generale[/b].",
	"attesa_gioco": "Ora le razze giocano il loro turno nell'ordine: mandano operativi nel passato (li vedi volare dalla piattaforma del presente alle tessere), cercano e combattono, alterano eventi. Il diario in basso racconta tutto.",
	"gioco:movimento": "Il tuo [b]movimento[/b]. Tocca il tuo agente o la tua squadra sulla base Zytal: si illuminano le tessere dove puoi mandarlo con i crediti che hai. Il costo dipende dalla colonna. Se la tessera è coperta, si gira. Un buon inizio: una tessera della sottozona dove sai (o speri) che ci sia un evento da invertire, e che costi poco. Quando hai finito, premi [b]Fine movimento[/b].",
	"opposizione": "Un'altra razza è arrivata in una tessera dove ci sei anche tu: devi dichiarare se ti [b]opponi[/b]. Se ti opponi, non potrà alterare l'evento né ruotare la tessera finché non ti avrà eliminato. Opporsi conviene quando quella modifica ti danneggerebbe (la scheda della tessera mostra gli effetti).",
	"gioco:scontri": "[b]Ricerca e combattimento[/b]. Nelle tessere dove ci sono operativi di altre razze puoi cercarli e poi attaccarli. Le probabilità di successo sono scritte sui pulsanti. Ricorda: chi si oppone blocca le tue modifiche in quella tessera, quindi va eliminato. Se non c'è nessuno, passa oltre.",
	"gioco:modifiche": "[b]Modifiche[/b]: nelle tessere dove sei e nessuno si oppone puoi [b]invertire l'evento[/b] (il costo è sulla tessera) e/o [b]ruotare la tessera[/b] (3 crediti) per collegare o scollegare le tecnologie. Il pannello mostra in anteprima che cosa succede ai PV e alle tecnologie. Gli Zytal guadagnano molto invertendo le Guerre Zytal-Buralti! Poi premi [b]Fine turno[/b]: i punti si aggiornano.",
	"posto": "Inizia un nuovo turno e scegli la tua [b]posizione nell'ordine di gioco[/b]: sceglie per prima la razza con meno PV. Di solito conviene giocare tardi, per vedere che cosa fanno gli altri e rispondere.",
	"fine": "La partita è finita: il Viaggio nel Tempo si è spezzato e la storia si è fermata. Guarda i risultati e il replay continuo di tutta la partita. Ora conosci il gioco: prova una partita normale, magari con amici online!",
}

## Tutorial guidato: una partita vera con gli Zytal, seguita passo passo.
## Ogni passo vale in un turno e in una fase in cui decidi tu; «compito» elenca le azioni che lo completano
## (vuoto: si va avanti con il pulsante). «consiglio»: la guida mostra la mossa suggerita e la evidenzia.
const TUTORIAL_PASSI := [
	{"t": 1, "f": "qg:mantieni", "tit": "Il tuo quartier generale",
	"testo": "Tocca a te. Hai [b]20 crediti[/b]: ogni turno ne ricevi quanti sono i tuoi [b]RP[/b] (punti risorsa). Hai [b]3 macchine del tempo[/b], ognuna utilizzabile una volta per turno, un [b]agente[/b] e una [b]squadra[/b] pronti sulla tua base nel presente.\nNel quartier generale fai tre cose, in quest'ordine: decidi chi resta nel passato (ora nessuno), compri (macchina 25, agente 3, squadra 5) e [b]ricerchi il passato[/b].", "compito": ""},
	{"t": 1, "f": "qg:mantieni", "tit": "Strategia: quali eventi ti servono",
	"testo": "Gli Zytal sono stati rovinati dalle tre [b]Guerre Zytal-Buralti[/b]. Invertirle vale moltissimo: la III (zona [b]4c[/b], costo 15) ti dà +3 PV e +6 RP; la II (4b, costo 10) +8 PV e +10 RP; la I (4a, costo 5) +8 PV e +8 RP, e tolgono punti ai Buralti, che sono in testa. Sono eventi «altalena»: ti alzano e abbassano il primo, il doppio dell'effetto sulla classifica.\nTocca una tessera e premi [b]Scheda[/b] per vedere chi guadagna e chi perde.", "compito": ""},
	{"t": 1, "f": "qg:mantieni", "tit": "Ricerca nel passato",
	"testo": "Prima di viaggiare conviene [b]sapere dove si trova un evento[/b]: in ogni sottozona le tessere sono mescolate. Una macchina può guardare fino a [b]3 tessere coperte[/b], 1 credito l'una, ma poi non viaggia più in questo turno.\n[color=#ffd36b]Ora tocca a te:[/color] tocca una tessera coperta della zona [b]4c[/b], la più vicina al presente: lì c'è la Guerra Zytal-Buralti III e il viaggio costa poco.", "compito": "ricerca", "consiglio": true},
	{"t": 1, "f": "qg:mantieni", "tit": "Finisci il quartier generale",
	"testo": "Le tessere che hai visto sono segnate solo per te, con il nome in giallo: gli altri non le conoscono (le scoprono se ci vai). Puoi guardarne altre due con la stessa macchina, se vuoi.\nTieni due macchine libere: una per l'agente e una per la squadra. Non comprare altro: ti servono crediti per viaggiare e per invertire.\n[color=#ffd36b]Ora tocca a te:[/color] premi [b]Fine quartier generale[/b].", "compito": "fine_qg"},
	{"t": 1, "f": "gioco:movimento", "tit": "Viaggiare nel passato",
	"testo": "Ogni tessera costa quanto è scritto ai lati della sua colonna: [b]5 crediti[/b] accanto al presente, fino a [b]75[/b] nel passato più remoto; la squadra paga [b]5 in più[/b]. Ogni viaggio usa una macchina libera.\nSe arrivi su una [b]tessera coperta[/b], la giri: un dado ne decide l'orientamento, e i suoi flussi possono collegare o scollegare le tecnologie per tutti.", "compito": ""},
	{"t": 1, "f": "gioco:movimento", "tit": "Manda il primo operativo",
	"testo": "[color=#ffd36b]Ora tocca a te:[/color] tocca il tuo [b]agente[/b] sulla base Zytal, poi la tessera illuminata dove vuoi andare. Se hai trovato la Guerra Zytal-Buralti III, vai lì; altrimenti segui il consiglio qui sotto.\nL'agente è bravo a [b]nascondersi[/b] (4): resta più facilmente vivo se arriva qualcuno. Le squadre invece [b]cercano e combattono[/b] (Zytal: ricerca 4, attacco 3).", "compito": "invia", "consiglio": true},
	{"t": 1, "f": "gioco:movimento", "tit": "Il secondo viaggio",
	"testo": "Puoi mandare anche la squadra: in una tessera dove ci sono avversari serve per cercarli e combatterli. Oppure tienila nel presente e risparmia i crediti per invertire l'evento il prossimo turno.\nRicorda: per invertire servono i crediti scritti sulla tessera, [b]dopo[/b] aver pagato il viaggio.\n[color=#ffd36b]Ora tocca a te:[/color] manda la squadra o premi [b]Fine movimento[/b].", "compito": "invia,fine_mov", "consiglio": true},
	{"t": 1, "f": "gioco:scontri", "tit": "Ricerca e combattimento",
	"testo": "Se nella tua tessera ci sono operativi di altre razze, prima li [b]cerchi[/b]: tuo valore di ricerca + un dado contro il loro nascondersi + un dado; se arrivi almeno al loro totale, li trovi. Poi puoi [b]attaccarli[/b]: attacco + dado contro difesa + dado; vince il più alto, con il pareggio muoiono entrambi.\nChi si oppone ti impedisce di invertire l'evento finché è vivo.\n[color=#ffd36b]Ora tocca a te:[/color] se non ci sono avversari, premi [b]Fine ricerca e scontri[/b] nel pannello a destra.", "compito": "cerca,attacca,fine_scontri"},
	{"t": 1, "f": "gioco:modifiche", "tit": "Cambiare il passato",
	"testo": "Nelle tessere dove sei e nessuno si oppone puoi [b]invertire l'evento[/b] (paghi il costo scritto) e/o [b]ruotare la tessera[/b] (3 crediti) per cambiare i flussi delle tecnologie. Il pannello ti mostra in anticipo come cambiano i punti di tutti.\nI punti si aggiornano [b]alla fine del tuo turno[/b]. Attenzione al [b]Viaggio nel Tempo[/b] (rosso): se lo scolleghi la partita finisce subito, e vince chi è in testa.", "compito": ""},
	{"t": 1, "f": "gioco:modifiche", "tit": "Chiudi il turno",
	"testo": "[color=#ffd36b]Ora tocca a te:[/color] se ti bastano i crediti, inverti l'evento; altrimenti premi [b]Fine turno[/b]: il tuo operativo resterà nel passato se lo manterrai nel prossimo quartier generale, e potrai invertirlo con i crediti del turno dopo.", "compito": "altera,ruota,fine_turno", "consiglio": true},
	{"t": 2, "f": "posto", "tit": "L'ordine di gioco",
	"testo": "Dal secondo turno l'ordine si sceglie: comincia a scegliere la razza con [b]meno PV[/b], e tu sei la più povera. Giocare [b]tardi[/b] ti fa vedere cosa fanno gli altri e reagire; giocare [b]presto[/b] serve per invertire un evento prima che arrivi qualcuno a opporsi o per chiudere la partita in testa.\n[color=#ffd36b]Ora tocca a te:[/color] scegli la posizione.", "compito": "posto", "consiglio": true},
	{"t": 2, "f": "qg:mantieni", "tit": "Mantenere gli operativi",
	"testo": "Gli operativi nel passato restano lì solo se li [b]mantieni[/b]: ognuno occupa una macchina del tempo per tutto il turno. Quelli che non mantieni tornano gratis nel presente. Il gioco li ha già mantenuti per te: toccali nel pannello se vuoi richiamarli.\nUn operativo mantenuto non paga un nuovo viaggio, e nel passato si muove gratis lungo i flussi.", "compito": ""},
	{"t": 2, "f": "qg:mantieni", "tit": "Economia del tempo",
	"testo": "Con i crediti di questo turno pensa a cosa ti serve: invertire l'evento dove sei, un nuovo viaggio, una ricerca. Comprare una [b]macchina[/b] (25) conviene solo se hai più operativi che macchine. Gli eventi che danno [b]RP[/b] aumentano le entrate di tutti i turni seguenti: invertili presto.\n[color=#ffd36b]Ora tocca a te:[/color] fai i tuoi acquisti e premi [b]Fine quartier generale[/b].", "compito": "fine_qg", "consiglio": true},
	{"t": 2, "f": "gioco:movimento", "tit": "Muoversi nel passato",
	"testo": "Un operativo già nel passato si muove [b]gratis[/b] lungo i flussi di [b]una sola tecnologia[/b]: deve uscire da un lato che ha il colore di quella tecnologia, e può proseguire finché anche le tessere dopo hanno quel flusso. Entrando in una tessera coperta la gira e si ferma. Le sfere delle invenzioni si raggiungono solo da una tessera vicina.\nToccando un tuo operativo si illuminano le destinazioni.", "compito": ""},
	{"t": 2, "f": "gioco:movimento", "tit": "Le tue mosse",
	"testo": "[color=#ffd36b]Ora tocca a te:[/color] sposta o manda i tuoi operativi verso gli eventi che vuoi invertire, poi premi [b]Fine movimento[/b]. Se hai dubbi chiedi il consiglio qui sotto: il computer ti dice cosa farebbe al tuo posto.", "compito": "fine_mov", "consiglio": true},
	{"t": 2, "f": "gioco:modifiche", "tit": "Tecnologie collegate",
	"testo": "Le sette tecnologie in alto sono [b]collegate[/b] se i loro flussi vanno da un'invenzione a un indicatore del presente: quei flussi pulsano dal passato verso il presente. [b]Presunta[/b] vuol dire collegata solo grazie a tessere ancora coperte. Ogni tecnologia che si scollega o si ricollega cambia PV e RP: tocca la sua scheda per vedere chi ci guadagna.\nInvertire un'invenzione o ruotare una tessera può staccarne una.", "compito": ""},
	{"t": 2, "f": "gioco:modifiche", "tit": "Inverti!",
	"testo": "[color=#ffd36b]Ora tocca a te:[/color] se sei sulla Guerra Zytal-Buralti e nessuno si oppone, invertila: la gemma e il gettone diventano grigi e il gettone gira al contrario, perché quella guerra non è mai avvenuta. Poi premi [b]Fine turno[/b] e guarda i punti aggiornarsi.", "compito": "fine_turno", "consiglio": true},
	{"t": 3, "f": "posto", "tit": "Come si vince",
	"testo": "La partita finisce quando il [b]Viaggio nel Tempo[/b] si scollega davvero (per presunzione si girano prima tutte le tessere coperte). Vince chi ha [b]più PV[/b] in quel momento. Per questo chi è in testa cerca di spezzarlo, girando o ruotando le tessere d'uscita, e chi insegue lo protegge e si oppone.\nIl consiglio delle Note del giocatore: inverti gli eventi altalena, difendi con gli agenti nascosti, chiudi quando sei primo.", "compito": ""},
	{"t": 3, "f": "posto", "tit": "Ora giochi da solo",
	"testo": "Hai visto tutto il turno. Da qui la guida interviene solo quando succede qualcosa di nuovo (un'opposizione, un combattimento, una tecnologia che si scollega). Il pulsante [b]Consiglio[/b] in alto è sempre a disposizione, e il [b]Regolamento[/b] spiega ogni regola nel dettaglio.\nBuon viaggio nel tempo, agente.", "compito": "posto"},
]

## spiegazioni che compaiono la prima volta che succede qualcosa (la partita si ferma finché non premi Continua)
const TUTORIAL_SPUNTI := {
	"qg_ia": "Le razze del computer giocano prima di te: ora fanno il loro [b]quartier generale[/b]. Guarda il pannello a sinistra: crediti e macchine cambiano mentre comprano e ricercano.",
	"viaggio_ia": "%s ha mandato un operativo nel passato (zona %s). I viaggi verso il passato remoto costano molto: chi va lontano punta a un evento importante.",
	"gira": "Si è girata una tessera in zona %s: %s. Il dado ne ha deciso l'orientamento e i suoi flussi ora fanno parte della rete: guarda se qualche tecnologia in alto ha cambiato stato.",
	"altera_ia": "%s ha cambiato %s. La tessera si accende se l'evento è di nuovo in vigore, si spegne se non è mai accaduto. I punti di tutti si aggiornano alla fine del suo turno.",
	"punti": "I punti sono stati aggiornati: %s. Guarda nel pannello a sinistra PV e RP delle razze: chi guadagna RP avrà più crediti da ora in poi.",
	"cerca": "Ricerca: %s. Un operativo trovato può essere attaccato in questo stesso turno; uno nascosto è al sicuro fino al prossimo tentativo.",
	"attacco": "Combattimento: %s. Con il pareggio vengono eliminati entrambi: attaccare una squadra forte con un agente è quasi sempre una perdita.",
	"opposizione": "Un'altra razza è arrivata dove sei tu: ora dichiari se ti [b]opponi[/b]. Se ti opponi non potrà invertire l'evento né ruotare la tessera finché non avrà eliminato i tuoi operativi; ma lei può cercarti e attaccarti. Opporsi conviene quando la sua modifica ti farebbe male.",
	"girate_tutte": "Il Viaggio nel Tempo sembrava scollegato: si girano tutte le tessere ancora coperte. Se resta scollegato anche così, la partita finisce subito.",
}

## Storia riscritta (fine partita): che cosa succede se un evento viene annullato
const CRONACA_ANNULLATO := [
	["black_hole", "i Fiolli non hanno mai imparato a nutrirsi dei buchi neri e i ritiri dei Veneb sono rimasti in pace."],
	["bur_civil", "i Buralti non si sono mai divisi in una guerra civile: la loro corsa al potere non ha avuto battute d'arresto."],
	["bur_exp", "l'espansione dei Buralti non è mai avvenuta: il loro impero è rimasto piccolo e gli Umani hanno trovato spazio."],
	["cloning", "senza la Clonazione i Roo non hanno avuto il modo di sopravvivere alla loro decadenza."],
	["destroyed", "i mondi degli Zytal non sono mai stati distrutti, e i Fiolli sono rimasti a digiuno."],
	["ethercom", "EtherCom non è mai nata: senza comunicazioni istantanee l'impero dei Buralti è più fragile e i Fiolli ne approfittano."],
	["fiolli_all", "l'Alleanza Fiolli non è mai stata firmata: i Fiolli sono liberi, e i Roo e gli Zytal respirano."],
	["free_traders", "i Liberi Mercanti non sono mai comparsi: gli Zytal sono rimasti i mercanti della galassia."],
	["plague", "la Grande Piaga non c'è mai stata: i Roo e i loro servitori non sono mai caduti."],
	["hb_war", "la guerra fra Umani e Buralti non è mai scoppiata: gli Umani hanno potuto espandersi."],
	["human_limits", "nessuno ha mai imposto limiti agli Umani: i nuovi arrivati sono cresciuti liberamente."],
	["kyril_amb", "l'Imboscata Kyril non è mai avvenuta: le razze anziane non sono state colte di sorpresa e gli Umani hanno perso la loro occasione."],
	["kyril_def", "i Kyril non sono mai stati sconfitti dai Buralti, che hanno perso il merito di aver salvato la galassia."],
	["robots", "i Robot Autoreplicanti non sono mai esistiti: i Fiolli hanno perso i loro servitori e l'Arte Genetica dei Roo è tornata preziosa."],
	["rb_war1", "la prima guerra fra Roo e Buralti non è mai avvenuta: i Roo hanno conservato il loro potere."],
	["rb_war2", "la seconda guerra fra Roo e Buralti non c'è stata: i vecchi padroni hanno resistito."],
	["sentient", "le IA Senzienti non sono mai nate: i Veneb hanno perso i loro compagni di meditazione."],
	["servants", "la Rivolta dei Servitori non è mai scoppiata: i Roo sono rimasti padroni e i Buralti servitori."],
	["talki", "la supernova di Talki non è mai esplosa: i mondi dei Buralti sono salvi."],
	["veneb_phil", "la Filosofia Veneb non è mai nata: i Veneb sono rimasti una razza come le altre, ricca e attiva."],
	["zb_war1", "la prima guerra fra Zytal e Buralti non è mai avvenuta: gli Zytal hanno conservato i loro mondi."],
	["zb_war2", "la seconda guerra fra Zytal e Buralti non c'è stata: gli Zytal sono rimasti una potenza."],
	["zb_war3", "la terza guerra fra Zytal e Buralti non è mai scoppiata: gli Zytal non sono stati ridotti alla fame."],
]
## Storia riscritta: che cosa succede se una tecnologia non arriva più al presente
const CRONACA_TEC := [
	"l'Antigravità non arriva più al presente: i ritiri dei Veneb e le stelle dei Fiolli ne soffrono.",
	"l'Arte Genetica si è persa lungo il tempo: i Roo non hanno più la loro arte.",
	"la Fusione Fredda non arriva più al presente: l'energia a buon mercato è finita.",
	"il Viaggio nel Tempo si è scollegato: nessuno può più cambiare il passato.",
	"l'Iperguida non arriva più al presente: l'impero dei Buralti ha perso le sue rotte.",
	"i Campi di Forza non arrivano più al presente: i Fiolli hanno perso il loro strumento.",
	"il Ringiovanimento si è perso: i grandi filosofi Veneb invecchiano.",
]
