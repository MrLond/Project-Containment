extends RefCounted

# Daily base, initial confidence, external activity %, construction %, relief %.
const MODES={"Easy":[2700,88,60,80,150],"Standard":[2200,70,100,100,100],"Hard":[1660,52,145,120,60],"Custom":[2200,70,100,100,100]}
const POOL=["500","012"]
const DUTY=["science","science","keeper","doctor","guard","guard","d"]
const EXTENSIONS=[[-6,0,"control"],[-7,0,"research"],[-8,0,"lab"],[-9,0,"containment"],[-10,0,"gate"],[-11,0,"vault"],[6,0,"medical"],[7,0,"clinic"],[8,0,"lounge"],[9,0,"gate"],[10,0,"block"],[11,0,"canteen"],[12,0,"lounge"],[3,1,"vent"],[4,1,"generator"],[5,1,"dorm"],[6,1,"shelter"]]
const ACCESS={"d":[0,0],"admin":[1,3],"service":[1,1],"science":[2,3],"keeper":[2,3],"doctor":[1,3],"guard":[2,3],"engineer":[1,3],"rapid":[3,3],"isd":[2,4],"raisa":[2,4],"mtf":[3,4]}
# maintenance, guards, experiment, dossier, minimum scientist qualification
const RIGHTS={"500":[2,2,4,4,2],"914":[2,2,3,3,2],"018":[2,2,2,3,1],"012":[2,2,3,4,2],"871":[3,2,3,4,2]}
const TRAITS=[["Трудолюбие","Лень"],["Храбрость","Трусость"],["Общительность","Замкнутость"],["Безрассудство","Осторожность"],["Эмпатия","Хладнокровие","Амбициозность","Любознательность"]]
const TRAIT_GAIN=0.12
const SHIFT=30
const REVIEW=90
const RESEARCH_TIME=90
const PERMIT_TIME=150
const D_QUOTA=6
const WAR_DELAY=60
const TRANSPORT=12
const ROLES={"Наука":["research","lab","science"],"Содержание":["containment","vault","keeper"],"Безопасность":["control","post","guard"],"Медицина":["medical","clinic","doctor"],"Инфраструктура":["generator","vent","engineer"],"Защита информации":["isd","raisa","raisa"]}
