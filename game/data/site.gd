extends RefCounted
# method, template, width, height, structure, protection, portable
const DESIGN={
	"500":["STORAGE","vault",1,1,1,"",true],
	"012":["STORAGE","vault",1,1,1,"cognitive",false],
	"018":["STANDARD","safe",1,1,2,"lock",false],
	"914":["SPECIALIZED","safe",3,2,2,"",false],
	"871":["STANDARD","safe",2,1,1,"bio",false]
}
const GROUPS={
	"admin": [
		"office",
		"control",
		"isd",
		"holding",
		"interrogation",
		"raisa",
		"server",
		"archive",
		"training"
	],
	"lab": [
		"research",
		"lab",
		"testlab"
	],
	"safe": [
		"containment",
		"safe",
		"vault"
	],
	"post": [
		"post",
		"barracks",
		"armory",
		"checkpoint",
		"shelter"
	],
	"clinic": [
		"medical",
		"clinic",
		"ward",
		"quarantine",
		"morgue"
	],
	"shop": [
		"engineering",
		"shop",
		"generator",
		"vent"
	],
	"dorm": [
		"dorm",
		"canteen",
		"lounge",
		"janitor",
		"warehouse"
	],
	"block": [
		"block",
		"solitary"
	],
	"hall": [
		"hall",
		"stairs",
		"lift",
		"gate"
	]
}
const TITLES={
	"office": "Administrative Office",
	"control": "Control Center",
	"isd": "Internal Security Office",
	"holding": "Holding Cell",
	"interrogation": "Interrogation Room",
	"raisa": "RAISA Office",
	"server": "Server Room",
	"archive": "Secure Archive",
	"training": "Training Center",
	"research": "Research Office",
	"lab": "Laboratory",
	"testlab": "Testing Chamber",
	"containment": "Containment Office",
	"safe": "Containment Chamber",
	"vault": "Anomalous Item Storage",
	"post": "Security Office",
	"barracks": "TRT Barracks",
	"armory": "Armory",
	"checkpoint": "Security Checkpoint",
	"shelter": "Emergency Bunker",
	"medical": "Medical Office",
	"clinic": "Medical Bay",
	"ward": "Hospital Ward",
	"quarantine": "Quarantine Room",
	"morgue": "Morgue",
	"engineering": "Engineering Office",
	"shop": "Workshop",
	"generator": "Generator Room",
	"vent": "Ventilation Room",
	"dorm": "Dormitory",
	"canteen": "Cafeteria",
	"lounge": "Recreation Room",
	"janitor": "Janitorial Room",
	"warehouse": "Warehouse",
	"block": "Class-D Cell Block",
	"solitary": "Solitary Confinement"
}
const DEPT={
	"admin": [
		"AD",
		"Administrative Officer",
		"office"
	],
	"science": [
		"RSC",
		"Researcher",
		"research"
	],
	"keeper": [
		"CNT",
		"Containment Specialist",
		"containment"
	],
	"doctor": [
		"MD",
		"Medical Officer",
		"medical"
	],
	"guard": [
		"SECR",
		"Security Officer",
		"post"
	],
	"engineer": [
		"ETSD",
		"Engineer",
		"engineering"
	],
	"service": [
		"JMD",
		"Janitorial Staff",
		"janitor"
	],
	"rapid": [
		"TRT",
		"Tactical Response Officer",
		"barracks"
	],
	"isd": [
		"ISD",
		"Internal Security Agent",
		"isd"
	],
	"raisa": [
		"RAISA",
		"RAISA Officer",
		"raisa"
	]
}
const SECTIONS={"admin":"Администрация","lab":"Исследования","safe":"Содержание","post":"Безопасность","clinic":"Медицина","shop":"Техника","dorm":"Быт и склад","block":"Класс D","hall":"Транспорт"}

static func home(m,role):
	if m.s.get("v2",false) and role in DEPT: return DEPT[role][2]
	return m.C.STAFF[role][1]
