# Time Agent Reborn

Versione digitale di **Time Agent** (Tom Lehmann, 1992) in Godot 4.7: sei razze galattiche mandano agenti e squadre nel passato per alterare gli eventi e riscrivere il presente. La partita finisce quando il Viaggio nel Tempo si scollega.

- Cono del tempo in 3D con le 95 tessere originali (trascritte dalle foto dell'edizione 1992) e i flussi temporali come scie luminose.
- Grafica Reborn: schede delle razze, illustrazioni di eventi e tecnologie, linea del tempo galattica.
- Regole complete: quartier generale, viaggi nel tempo, movimento lungo i flussi, opposizione, ricerca, combattimento, inversione di eventi e invenzioni, rotazione delle tessere, percorsi presunti e reali delle tecnologie, fine partita.
- Scenari da 2 a 6 giocatori, giocatori del computer (basati sulle note del giocatore del regolamento), partita online con Firebase e salvataggi.
- Tutorial guidato, consigli, regolamento completo in italiano, replay finale continuo.

## Struttura

- `scripts/regole.gd`: motore delle regole (stato in JSON, azioni serializzate).
- `scripts/ia.gd`: giocatore del computer.
- `scripts/dati.gd`, `scripts/dati_tessere.gd`: dati di razze, eventi, tecnologie, tessere e geometria (generati da `tools/genera_dati.py`).
- `scripts/tavolo3d.gd`: tavolo 3D. `scripts/main.gd`: interfaccia. `scripts/testi.gd`: regolamento e tutorial.
- `web/`: pagina, ponte JavaScript con Firebase (radice `timeagent`), suoni.

## Prove

- `godot --headless -s tests/sim.gd -- 2 6`: partite automatiche fra giocatori del computer.
- `tools/foto.sh partita 1600x1000 foto.png`: screenshot.
- `python3 tools/controlla_glifi.py`: controlla che i font abbiano tutti i caratteri usati.

## Pubblicazione

Si pubblica a mano (Actions → Pubblica → Run workflow) o con un commit che contiene `[pubblica]`. La ludoteca privata su Cloudflare prende la build da sola.
