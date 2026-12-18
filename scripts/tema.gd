class_name Tema
extends RefCounted
## Interruttori dei temi. Nel gioco base è tutto spento; una versione a tema (copia privata del
## progetto) riscrive questo file al momento della pubblicazione con tema/applica.py.

## Foto di famiglia che sbiadisce: i ritratti delle razze si dissolvono quando i PV calano
const FOTO := false
## PV con cui la foto è del tutto nitida
const FOTO_PIENA := 40.0
