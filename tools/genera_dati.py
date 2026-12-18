# Genera scripts/dati_tessere.gd dalle trascrizioni delle tessere e dalla geometria della Planning Map
import json
TEC = "AGCTHFJ"   # 0 Antigravità, 1 Ing. genetica, 2 Fusione fredda, 3 Viaggio nel tempo, 4 Iperguida, 5 Campi di forza, 6 Ringiovanimento
DIRS = ["E","SE","SW","W","NW","NE"]
righe = {
 1:[(6,'1a'),(8,'1a'),(10,'1b'),(12,'1b'),(14,'1b')],
 2:[(5,'1a'),(7,'1a'),(9,'1a'),(11,'1b'),(13,'1b')],
 3:[(4,'2a'),(6,'2a'),(8,'2a'),(10,'2b'),(12,'2b'),(14,'2b')],
 4:[(3,'2a'),(5,'2a'),(7,'2a'),(9,'2b'),(11,'2b'),(13,'2b')],
 5:[(2,'3a'),(4,'3a'),(6,'3a'),(8,'3b'),(10,'3b'),(12,'3b'),(14,'3b')],
 6:[(1,'3a'),(3,'3a'),(5,'3a'),(7,'3a'),(9,'3b'),(11,'3b'),(13,'3b')],
 7:[(0,'4a'),(2,'4a'),(4,'4a'),(6,'4b'),(8,'4b'),(10,'4c'),(12,'4c'),(14,'4c')],
 8:[(1,'4a'),(3,'4a'),(5,'4b'),(7,'4b'),(9,'4b'),(11,'4c'),(13,'4c')],
 9:[(0,'4a'),(2,'4a'),(4,'4a'),(6,'4b'),(8,'4b'),(10,'4c'),(12,'4c'),(14,'4c')],
 10:[(1,'5a'),(3,'5a'),(5,'5a'),(7,'5a'),(9,'5b'),(11,'5b'),(13,'5b')],
 11:[(2,'5a'),(4,'5a'),(6,'5a'),(8,'5b'),(10,'5b'),(12,'5b'),(14,'5b')],
 12:[(3,'6a'),(5,'6a'),(7,'6a'),(9,'6b'),(11,'6b'),(13,'6b')],
 13:[(4,'6a'),(6,'6a'),(8,'6a'),(10,'6b'),(12,'6b'),(14,'6b')],
 14:[(5,'7a'),(7,'7a'),(9,'7a'),(11,'7b'),(13,'7b')],
 15:[(6,'7a'),(8,'7a'),(10,'7b'),(12,'7b'),(14,'7b')],
}
esa=[]
for r in sorted(righe):
    for k,s in righe[r]: esa.append({"r":r,"k":k,"sub":s,"z":int(s[0])})
idx={(e["r"],e["k"]):i for i,e in enumerate(esa)}
# conteggi
from collections import Counter
cnt=Counter(e["sub"] for e in esa)
tess=[]
for line in open("tools/tessere.txt"):
    line=line.strip()
    if not line or line.startswith("#"): continue
    nid,nome,sp,nero=line.split("|")
    sub=nid.split("-")[0]
    m=[]
    for s in sp.split(","):
        v=0
        for ch in s:
            if ch=='t': v|=1<<3
            else: v|=1<<TEC.index(ch)
        m.append(v)
    tess.append({"id":nid,"sub":sub,"cosa":nome,"raggi":m,"nero":DIRS.index(nero)})
ct=Counter(t["sub"] for t in tess)
assert ct==cnt,(ct,cnt)
DIRN=[(0,2),(1,1),(1,-1),(0,-2),(-1,-1),(-1,1)]
vic=[]
for e in esa:
    v=[]
    for dr,dk in DIRN: v.append(idx.get((e["r"]+dr,e["k"]+dk),-1))
    vic.append(v)
def P(r,k,d): return [idx[(r,k)],DIRS.index(d)]
porte_inv={
 0:[P(1,6,'W'),P(2,5,'NW'),P(2,5,'W'),P(3,4,'NW')],
 1:[P(3,4,'W'),P(4,3,'NW'),P(4,3,'W'),P(5,2,'NW')],
 2:[P(5,2,'W'),P(6,1,'NW'),P(6,1,'W'),P(7,0,'NW')],
 3:[P(7,0,'SW'),P(7,0,'W'),P(8,1,'W'),P(9,0,'NW'),P(9,0,'W')],
 4:[P(11,2,'W'),P(10,1,'SW'),P(10,1,'W'),P(9,0,'SW')],
 5:[P(13,4,'W'),P(12,3,'SW'),P(12,3,'W'),P(11,2,'SW')],
 6:[P(15,6,'W'),P(14,5,'SW'),P(14,5,'W'),P(13,4,'SW')],
}
# indicatori di stato: lista di [tecnologia, zona, porte]
stato=[
 [3,1,[P(1,14,'E')]],
 [0,1,[P(1,14,'SE'),P(2,13,'E'),P(3,14,'NE')]],
 [3,2,[P(3,14,'E')]],
 [1,2,[P(3,14,'SE'),P(4,13,'E'),P(5,14,'NE')]],
 [3,3,[P(5,14,'E')]],
 [2,3,[P(5,14,'SE'),P(6,13,'E'),P(7,14,'NE')]],
 [3,4,[P(7,14,'SE'),P(7,14,'E'),P(8,13,'E'),P(9,14,'NE'),P(9,14,'E')]],
 [4,5,[P(9,14,'SE'),P(10,13,'E'),P(11,14,'NE')]],
 [3,5,[P(11,14,'E')]],
 [5,6,[P(11,14,'SE'),P(12,13,'E'),P(13,14,'NE')]],
 [3,6,[P(13,14,'E')]],
 [6,7,[P(13,14,'SE'),P(14,13,'E'),P(15,14,'NE')]],
 [3,7,[P(15,14,'E')]],
]
# controlli: le porte sono sui bordi esterni
for t,ps in porte_inv.items():
    for h,d in ps: assert vic[h][d]==-1,(t,h,d)
for t,z,ps in stato:
    for h,d in ps: assert vic[h][d]==-1,(t,h,d)
out=["# Generato da genera_dati.py: geometria del cono del tempo e trascrizione delle 95 tessere originali.",
"# Direzioni: 0 E (verso il presente), 1 SE, 2 SW, 3 W (verso il passato), 4 NW, 5 NE.",
"# Raggi: maschera di bit per tecnologia (bit 0 Antigravità, 1 Ing. genetica, 2 Fusione fredda, 3 Viaggio nel tempo, 4 Iperguida, 5 Campi di forza, 6 Ringiovanimento).",
"class_name DatiTessere","extends RefCounted",""]
out.append("const ESAGONI := "+json.dumps(esa))
out.append("const VICINI := "+json.dumps(vic))
out.append("const TESSERE := "+json.dumps(tess))
out.append("const PORTE_INVENZIONI := "+json.dumps({str(k):v for k,v in porte_inv.items()}))
out.append("const INDICATORI := "+json.dumps(stato))
open("scripts/dati_tessere.gd","w").write("\n".join(out)+"\n")
print(len(esa), len(tess), cnt)
