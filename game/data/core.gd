extends RefCounted
const SKINS={"stairs":"hall","office":"control","testlab":"lab","vault":"safe","monitor":"control","response":"post","ward":"clinic","quarantine":"clinic","generator":"shop","backup":"shop","dorm":"shelter","canteen":"block","lounge":"lab","wash":"hall"}
const NAMES=["Ирина","Сергей","Вера","Максим","Мария","Олег","Анна","Денис","Юлия","Вадим","Рита","Павел"]
const CLEARANCE={"d":0,"service":1,"science":3,"keeper":3,"admin":2,"rapid":3,"mtf":4}
const NEEDS={"hunger":["canteen","Обед",42,3],"fatigue":["dorm","Сон",68,8],"stress":["lounge","Отдых",45,5],"hygiene":["wash","Гигиена",58,2]}
const INTAKE=4.0
const BUILD_TIME=4.0
const EXPAND=[0,5,15]
const POWER={"generator":-46,"backup":-18,"entry":0,"stairs":0,"hall":0,"shop":0,"gate":1,"lift":3,"lab":4,"testlab":6,"safe":1,"euclid":5,"keter":8,"clinic":4,"vault":2}
const REWARD=550
const GRANT=8000
const BONUS=250
const DEADLINE=180
const TRUST=70
const SUPPLY={"500":["vault",1,1,0,"Запертая ячейка","Контроль выдачи"],"914":["safe",2,1,0,"Два сотрудника СБ","Блокировка привода"],"018":["euclid",1,1,1,"Гелевая оболочка","Двойной гаситель"],"012":["euclid",1,1,1,"Светозащита","Аварийный экран"],"871":["keter",1,1,1,"Ежесуточная смена D","Резервная изоляция"]}
const GRACE={"500":22,"914":30,"018":10,"012":8,"871":12}
