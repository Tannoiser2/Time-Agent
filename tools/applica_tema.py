#!/usr/bin/env python3
"""Applica un tema (tema/tema.json) a una copia del progetto, prima dell'esportazione.

Il motore e i numeri restano quelli di Time Agent: cambiano solo nomi, testi e (se ci sono)
immagini e modelli. Le chiavi interne (buralti, zytal, black_hole...) non cambiano, così
salvataggi, partite online e file delle immagini restano compatibili.

Uso:  python3 tools/applica_tema.py [cartella_progetto]

- tema/tema.json      nomi e testi (razze, eventi, tecnologie, frasi da sostituire)
- tema/img/...        immagini che sostituiscono quelle in assets/img/ (stesso nome)
- tema/modelli/...    modelli che sostituiscono quelli in assets/modelli/ (stesso nome)

Le sostituzioni avvengono solo dentro le stringhe dei file .gd, mai nel codice.
"""
import json
import os
import re
import shutil
import sys

RADICE = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), ".."))
T = json.load(open(os.path.join(RADICE, "tema", "tema.json"), encoding="utf-8"))


def leggi(p):
    return open(os.path.join(RADICE, p), encoding="utf-8").read()


def scrivi(p, s):
    open(os.path.join(RADICE, p), "w", encoding="utf-8").write(s)


def gd(s):
    """Stringa GDScript tra virgolette doppie."""
    return json.dumps(s, ensure_ascii=False)


def lista(v):
    return "[" + ", ".join(gd(x) for x in v) + "]"


def sostituisci_const(s, nome, valore):
    """Riscrive `const NOME := [...]` (anche su più righe)."""
    m = re.search(r"const %s := \[" % nome, s)
    assert m, nome
    i = m.end()
    prof, in_str, esc = 1, None, False
    while prof:
        c = s[i]
        if in_str:
            if esc:
                esc = False
            elif c == "\\":
                esc = True
            elif c == in_str:
                in_str = None
        elif c == '"':
            in_str = c
        elif c == "[":
            prof += 1
        elif c == "]":
            prof -= 1
        i += 1
    return s[:m.start()] + "const %s := %s" % (nome, valore) + s[i:]


# ------------------------------------------------------------ dati.gd: nomi
razze = T["razze"]
dati = leggi("scripts/dati.gd")
vecchi_nomi = json.loads(re.search(r"const NOME_RAZZA := (\[.*?\])", dati).group(1))
vecchie_tec = json.loads(re.search(r"const TEC_NOME := (\[.*?\])", dati).group(1))
vecchie_brevi = json.loads(re.search(r"const TEC_BREVE := (\[.*?\])", dati).group(1))
vecchi_eventi = {}
for k, ev in T["eventi"].items():
    m = re.search(r'("%s": \{"nome": )"([^"]*)", "breve": "([^"]*)"' % k, dati)
    assert m, k
    vecchi_eventi[k] = m.group(2)
    dati = dati.replace(m.group(0), '%s%s, "breve": %s' % (m.group(1), gd(ev["nome"]), gd(ev["breve"])))
dati = sostituisci_const(dati, "NOME_RAZZA", lista([r["nome"] for r in razze]))
dati = sostituisci_const(dati, "TITOLO_RAZZA", lista([r["titolo"] for r in razze]))
dati = sostituisci_const(dati, "SIGLA", lista([r["sigla"] for r in razze]))
dati = sostituisci_const(dati, "TEC_NOME", lista([t["nome"] for t in T["tecnologie"]]))
dati = sostituisci_const(dati, "TEC_BREVE", lista([t["breve"] for t in T["tecnologie"]]))
dati = sostituisci_const(dati, "STORIA", "[\n\t" + ",\n\t".join(gd(r["storia"]) for r in razze) + ",\n]")
scrivi("scripts/dati.gd", dati)

# ------------------------------------------------------------ testi.gd: schede e capitolo delle razze
testi = leggi("scripts/testi.gd")
for k, ev in T["eventi"].items():
    m = re.search(r'\n\t"%s": ".*?(?<!\\)",?\n' % k, testi)
    assert m, k
    testi = testi.replace(m.group(0), '\n\t"%s": %s,\n' % (k, gd(ev["testo"])), 1)
testi = sostituisci_const(testi, "TEC_TESTO", "[\n\t" + ",\n\t".join(gd(t["testo"]) for t in T["tecnologie"]) + ",\n]")
if all("annullato" in ev for ev in T["eventi"].values()):
    testi = sostituisci_const(testi, "CRONACA_ANNULLATO", "[\n\t" + ",\n\t".join("[%s, %s]" % (gd(k), gd(ev["annullato"])) for k, ev in T["eventi"].items()) + ",\n]")
if all("persa" in t for t in T["tecnologie"]):
    testi = sostituisci_const(testi, "CRONACA_TEC", "[\n\t" + ",\n\t".join(gd(t["persa"]) for t in T["tecnologie"]) + ",\n]")
m = re.search(r'(\["9\. [^"]*", """)(.*?)(""")', testi, re.S)
assert m
testi = testi[:m.start(2)] + T["capitolo_razze"] + testi[m.end(2):]
scrivi("scripts/testi.gd", testi)

# ------------------------------------------------------------ sostituzioni dentro le stringhe
coppie = []
for k, vecchio in sorted(vecchi_eventi.items(), key=lambda x: -len(x[1])):
    coppie.append((vecchio, T["eventi"][k]["nome"]))
for v, n in sorted(zip(vecchie_tec, [t["nome"] for t in T["tecnologie"]]), key=lambda x: -len(x[0])):
    coppie.append((v, n))
for v, n in zip(vecchie_brevi, [t["breve"] for t in T["tecnologie"]]):
    if v not in vecchie_tec:
        coppie.append((v, n))
ARTICOLI = [("Gli", "I"), ("gli", "i"), ("agli", "ai"), ("degli", "dei"), ("dagli", "dai"),
            ("negli", "nei"), ("sugli", "sui"), ("cogli", "coi")]
for v, r in zip(vecchi_nomi, razze):
    for a, b in ARTICOLI:
        coppie.append((a + " " + v, b + " " + r["nome"]))
for v, r in zip(vecchi_nomi, razze):
    coppie.append((v, r["nome"]))
if T.get("nemico"):
    for a, b in ARTICOLI:
        coppie.append((a + " " + T["nemico"][0], b + " " + T["nemico"][1]))
    coppie.append(tuple(T["nemico"]))
coppie += [tuple(c) for c in T.get("frasi", [])]


def tema_stringa(testo):
    for v, n in coppie:
        # le parole tutte minuscole e senza spazi sono anche chiavi interne: solo nelle frasi
        if v.islower() and " " not in v and " " not in testo:
            continue
        testo = testo.replace(v, n)
    return testo


STRINGA = re.compile(r'"""(?:.|\n)*?"""|"(?:\\.|[^"\\\n])*"|\'(?:\\.|[^\'\\\n])*\'|#[^\n]*')


def tema_file(p):
    s = leggi(p)

    def f(m):
        t = m.group(0)
        if t.startswith("#"):
            return t
        if t.startswith('"""'):
            return '"""' + tema_stringa(t[3:-3]) + '"""'
        return t[0] + tema_stringa(t[1:-1]) + t[-1]

    scrivi(p, STRINGA.sub(f, s))


for nome in sorted(os.listdir(os.path.join(RADICE, "scripts"))):
    if nome.endswith(".gd") and nome != "tema.gd":
        tema_file("scripts/" + nome)

# ------------------------------------------------------------ interruttori, titolo, immagini
scrivi("scripts/tema.gd", leggi("scripts/tema.gd")
       .replace("const FOTO := false", "const FOTO := %s" % ("true" if T.get("foto") else "false"))
       .replace("const FOTO_PIENA := 40.0", "const FOTO_PIENA := %.1f" % float(T.get("foto_piena", 40))))
tg = leggi("scripts/tema.gd")
for chiave, const in (("varianti", "VARIANTI"), ("luoghi", "LUOGHI"), ("nomi_pedine", "NOMI")):
    if T.get(chiave):
        tg = tg.replace("const %s := []" % const, "const %s := %s" % (const, json.dumps(T[chiave], ensure_ascii=False)))
if T.get("standee"):
    tg = tg.replace("const STANDEE := false", "const STANDEE := true")
if T.get("medaglioni_tec"):
    tg = tg.replace("const MEDAGLIONI_TEC := false", "const MEDAGLIONI_TEC := true")
scrivi("scripts/tema.gd", tg)
pg = leggi("project.godot")
scrivi("project.godot", re.sub(r'config/name="[^"]*"', 'config/name=%s' % gd(T["titolo"]), pg))
sh = leggi("web/shell.html")
sh = re.sub(r"<title>[^<]*</title>", "<title>%s</title>" % T["titolo"], sh)
sh = re.sub(r"<h1>[^<]*</h1>", "<h1>%s</h1>" % T["titolo_maiuscolo"], sh)
scrivi("web/shell.html", sh)
if T.get("scheda"):
    os.makedirs(os.path.join(RADICE, "ludoteca"), exist_ok=True)
    scrivi("ludoteca/scheda.json", json.dumps(T["scheda"], ensure_ascii=False, indent=2) + "\n")
copiati = 0
for sorg, dest in (("tema/img", "assets/img"), ("tema/modelli", "assets/modelli")):
    base = os.path.join(RADICE, sorg)
    for cart, _, files in os.walk(base):
        for f in files:
            if f.startswith("."):
                continue
            rel = os.path.relpath(os.path.join(cart, f), base)
            d = os.path.join(RADICE, dest, rel)
            os.makedirs(os.path.dirname(d), exist_ok=True)
            shutil.copyfile(os.path.join(cart, f), d)
            copiati += 1
print("Tema «%s» applicato: %d razze, %d eventi, %d tecnologie, %d file grafici." % (
    T["titolo"], len(razze), len(T["eventi"]), len(T["tecnologie"]), copiati))
