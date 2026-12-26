extends RefCounted
const DEPTS={"admin":"Администрация","lab":"Исследования","contain":"Содержание","block":"Блок D","post":"Безопасность","clinic":"Медицина","shop":"Техническая служба","dorm":"Быт"}
const TYPES={"isd":"admin","holding":"admin","interrogation":"admin","raisa":"admin","server":"admin","archive":"admin","training":"admin","research":"lab","containment":"contain","armory":"post","checkpoint":"post","medical":"clinic","morgue":"clinic","engineering":"shop","vent":"shop","janitor":"dorm","warehouse":"dorm","solitary":"block","generator":"shop","backup":"shop","testlab":"lab","monitor":"post","response":"post","ward":"clinic","quarantine":"clinic","dorm":"dorm","canteen":"dorm","wash":"dorm","lounge":"dorm","lab":"lab","block":"block","post":"post","barracks":"post","shelter":"post","clinic":"clinic","shop":"shop","gate":"post"}
const HEALTH=["Мёртв","Критическое","Тяжёлое ранение","Лёгкое ранение","Здоров"]
const WEAR=["Исправно","Повреждено","Неисправно","Уничтожено"]
const CRITICAL=0.20
const HEAVY=0.50
const HEAL=12
const BLEED=0.45
const REPAIR_TIME=3.0
const SERVICE=240
const ESCAPE=0.20
const TIMEOUT=90
const RETRY=12
const DAMAGE=18
const SEVERE_RISK=0.08
const CONVOY_SPEED=0.65
const LIFT_SPEED=1.1
const DOOR_TIME=0.3
const EXIT_TIME=1.0
const BOARD_TIME=0.6
const LOG_SIZE=60
const ALARMS={"alert":"Общая тревога","breach":"Побег SCP","raid":"Нападение на базу"}
const PRIORITY={"delivery":68,"tech":49,"exit":102,"detain":93,"issue":43,"transfer":41,"support":41,"course":42,"feeding":45,"arrival":110,"needs":35,"project":55,"shift":20,"rescue":100,"escort":90,"evac":85,"care":75,"patient":75,"repair":65,"test":50,"return":40,"wait":10}

# Scientists, guards, class D, equipment room, remote, prep, run, record, points, injury risk, minimum chamber level, result.
const PROTOCOLS={
	"500":[1,0,0,"lab",false,1.5,12,1,6,0.0,1,"Инвентаризация сверена"],
	"914":[1,1,1,"lab",false,3,12,2,14,0.2,1,"Серия преобразований описана"],
	"018":[1,1,0,"post",false,3,10,2,12,0.12,1,"Траектории измерены"],
	"012":[1,0,0,"control",true,2,14,2,10,0.0,1,"ИК-наблюдение завершено"],
	"871":[2,1,1,"clinic",false,4,16,2,22,0.4,1,"Цикл воспроизводства подтверждён"]
}
const STAGES=["Сбор группы","Группа идёт на тест","Подготовка","Испытание","Запись данных","Возврат группы","Отчёт"]

const SCORE={"base":80,"success":3,"failed":2,"deaths":3,"sanctioned":2,"violations":5,"escape":8,"breach":2,"wear":1,"profit":5}
const EQUIPMENT={"post":"Защитный стенд","lab":"Измерительный стол","control":"ИК-терминал","clinic":"Медицинский контроль"}
