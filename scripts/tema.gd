class_name Tema
extends RefCounted
## Interruttori dei temi. Nel gioco base è tutto spento; una versione a tema (copia privata del
## progetto) riscrive questo file al momento della pubblicazione con tema/applica.py.

## Foto di famiglia che sbiadisce: i ritratti delle razze si dissolvono quando i PV calano
const FOTO := false
## PV con cui la foto è del tutto nitida
const FOTO_PIENA := 40.0
## Varianti del tema (per esempio l'anno del presente): [{"nome", "presente", "anni": 15 etichette}]
const VARIANTI := []
## Nomi dei luoghi delle 7 zone (indice = zona - 1)
const LUOGHI := []
## Nomi delle pedine: per ogni razza [[agenti], [squadre]], usati nell'ordine di acquisto
const NOMI := []

## nome di una pedina nel tema ("" se il tema non ne ha)
static func nome_pedina(u: Dictionary) -> String:
	if NOMI.is_empty():
		return ""
	var l: Array = NOMI[int(u["r"])][int(u["t"])]
	var n := int(u.get("n", int(u["id"])))
	if l.is_empty():
		return ""
	return str(l[n % l.size()]) + ("" if n < l.size() else " " + ["II", "III", "IV", "V"][mini(n / l.size() - 1, 3)])

## variante scelta nella partita
static func variante(S: Dictionary) -> Dictionary:
	if VARIANTI.is_empty():
		return {}
	return VARIANTI[clampi(int(S.get("var", 0)), 0, VARIANTI.size() - 1)]
## Invenzioni in 3D come medaglioni esagonali con l'illustrazione (al posto dei modelli 3D)
const MEDAGLIONI_TEC := false
## Pedine 3D come standee (sagome di cartone in piedi su una basetta) al posto dei modelli 3D;
## le immagini sono in assets/img/standee/<razza>_<agente|squadra>.webp
const STANDEE := false
