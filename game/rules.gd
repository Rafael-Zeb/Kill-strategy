extends RefCounted

const SIDE = ["Панки","Скинхеды"]
const NAMES = [
	["Рабочий","Дебошир","Граффитчик","Амбал","Рокер"],
	["Рабочий","Боец","Метатель","Тяжеловес","Индустриал"]
]
const ROLES = ["Добыча и стройка","Ближний бой","Дальний бой","Танк","Долгая атака"]
const SKILL = [
	["","+25% урона при HP цели ниже 30%","Замедление на 20% на 1,2 с","Дальний урон −20%","Две соседние цели получают 40% урона"],
	["","+1 HP за каждую третью атаку","Каждая четвёртая атака наносит ещё 2 урона","Ближний урон −15%","От 4 до 7 урона в секунду за 4 с"]
]
# Cash, HP, damage per hit, reach, speed, training seconds, minimum HQ, interval.
const WORK_TRANSFER_SPEED=1.15
const WORKER=[50,16,0,0,1.9,10,1,1]
const MEN = [
	[WORKER,[40,31,5,1,2.875,12,1,1.0],[55,21,4,4.5,2.3,15,1,1.2],[85,80,6,1,1.15,22,2,1.5],[110,26,2,6,1.15,26,3,0.5]],
	[WORKER,[45,36,6,1,2.10,13,1,1.2],[60,25,6,5,1.65,17,1,1.4],[90,96,7,1,1.08,24,2,1.8],[120,30,2,6,1.0,29,3,0.5]]
]
const CAPTAINS=["Эхо","Бастион"]
const CALLS=["Смена фланга","Стойка"]
const COUNTERS=["Пропустите рывок и прикройте фланг","Отойдите до конца стойки"]
const CAPTAIN_PRICE=80
const REJOIN=70.0
const RECAST=42.0
const DURATION=6.0
const SQUAD_RADIUS=5.5
const SQUAD_LIMIT=5
const CHORUS_SPEED=1.48
const BRACE_DAMAGE=0.82
const START_CASH=130
const START_SCRAP=80
const POP=[1,1,1,2,2]
const CREW_LIMIT=12
const LIMIT=48
const SQUAT=[0,6,10,14]
const BASE_CAP=[0,8,10,12]
const CARGO=[10,8]
const YIELD_PCT=[100,100,100,75,50,25]
const DEPOT_PCT=[0,20,35,50]
const COMBAT_RATE=1.30
const CLUB_RATE=1.20
const TRAIN_PCT=[0,100,80,65]
const LEVEL_PCT=[0,100,115,130]
const TECH=[[75,50,25],[140,100,40]]
const SECOND_BARRACKS=[90,90]
const TOWER_DMG=[0,1,2,3]
const TOWER_INTERVAL=2.5
# The rooftop spotter starts firing with HQ II. The separate, destructible
# lookout tower remains a tier-III addition with its own radius/cooldown.
static func staffed_roof(kind:int,level:int) -> bool:
	return kind==6 or (kind==0 and level>=2)

static func lookout_anchor(kind:int,level:int) -> Vector3:
	if kind==6: return Vector3(0,4.05+0.44*(level-1),0)
	return Vector3(-1.22,2.85+0.44*(level-1),1.20)

# Visual effect origin in spotter-local coordinates, shared by the prop and ray.
const LOOKOUT_TIP=Vector3(0,1.14,0.94)

const BASE_RADIUS=13.0
const VISION=11
const ALERT=8.5
const STRUCTURE_DAMAGE=0.21
# Name, cash, scrap, health, seconds, radius, minimum HQ, description.
const BUILD = [
	["Штаб",0,0,95,0,2.4,1,"Рабочие и технологии · снайпер со II уровня"],
	["Сквот",20,45,35,12,1.3,1,"Жильё для рабочих и бойцов"],
	["Переработка",35,60,40,16,1.5,1,"Принимает лом с бонусом"],
	["Обменник",50,60,40,16,1.5,1,"Бонус ко всем сдачам баксов"],
	["Казарма",60,60,65,20,1.8,1,"Подготовка бойцов"],
	["Гараж",90,100,55,25,1.6,2,"Улучшения классов"],
	["Вышка",55,80,55,20,1.1,3,"Снайпер · радиус 8 · раз в 2,5 с"]
]
const BUILD_HP=[[95,130,170],[35,49,69],[40,56,78],[40,56,78],[65,80,95],[55,77,108],[55,77,108]]
# Upgrade costs and duration indexed by current tier minus one.
const UPGRADES=[
	[[100,80,30],[220,170,50]], [[20,35,10],[30,45,14]],
	[[55,55,20],[100,95,30]], [[55,55,20],[100,95,30]],
	[[60,50,15],[120,100,25]], [[90,100,25],[180,200,50]],
	[[55,80,20],[110,160,40]]
]

# Training, housing and economic buildings remain usable throughout a siege.
static func protected_building(e):
	return e.kind=="house" and e.k not in [0,6]

static func health(side,k,lvl):
	return roundi(MEN[side][k][1]*LEVEL_PCT[lvl]/100.0)

static func power(side,k,lvl):
	return MEN[side][k][2]*LEVEL_PCT[lvl]/100.0

static func training(side,k,lvl):
	if not k: return float(WORKER[5])
	return MEN[side][k][5]/COMBAT_RATE*TRAIN_PCT[lvl]/100.0

static func job_rate(b,kind,club_owner):
	if kind=="tech": return 1.0+0.2*(b.level-1)
	if kind=="train" and b.k==4 and club_owner==b.team: return CLUB_RATE
	return 1.0

# Insert five traversable rows at each approach, just outside the original
# game's central district. The central 27 rows translate together by +5;
# the northern local base stays put and the southern one translates by +10.
const SIZE = Vector2i(60,82)
const MID = 41
const CITY_END = SIZE.y-5
const BASE = [Vector2(30,70),Vector2(30,12)]
# The street blocks close off the sides. Leave three entrances facing the crossing.
const FRONT=[60,22]
const TOWER_SITE=[Vector2(35,62),Vector2(35,20)]
const GATES=[20,30,40]
const PANEL_HP=35.0
const PANELS=[Vector2i(15,18),Vector2i(19,21),Vector2i(22,25),Vector2i(26,28),Vector2i(29,31),
	Vector2i(32,35),Vector2i(36,38),Vector2i(39,41),Vector2i(42,45)]
static func fence_runs(level):
	if level<2: return []
	var extra=1 if level==3 else 0
	return [Vector2i(15,18),Vector2i(23-extra,28),Vector2i(32,37+extra),Vector2i(42,45)]

# The same integer footprints drive collision, architecture, and the radar.
const LANES = [Vector2(19,50),Vector2(30,50),Vector2(41,50)]
const LOCATIONS = ["Рынок","Радио","Клуб"]
const CONDITIONS=["Классика","Эфир","Подполье"]
const PREVIEW=["Два банка у Рынка. Три обычных улицы.","Дополнительные банки на подходах к Радио.","Дополнительные банки у Клуба, лом у Радио."]
const DISTRICTS = [Vector2(19,MID),Vector2(30,MID),Vector2(41,MID)]
const BENEFITS = ["+$20 в минуту","+3 к обзору отрядов","+20% к скорости найма бойцов"]
const ZONE_RADIUS=3.0
const CAPTURE=15.0
const CONTROL_TIME=120.0
const TERRAIN = [
	Rect2i(0,0,15,82),Rect2i(46,0,14,82),
	Rect2i(15,0,31,5),Rect2i(15,78,31,4),
	Rect2i(22,39,5,5),Rect2i(34,39,5,5),
	Rect2i(23,30,4,6),Rect2i(34,30,5,6),
	Rect2i(23,47,4,6),Rect2i(34,47,5,6),
	Rect2i(15,14,4,8),Rect2i(42,61,4,8),
	Rect2i(15,61,5,6),Rect2i(41,16,5,6),
	Rect2i(15,73,6,5),Rect2i(40,5,6,5),
	Rect2i(40,73,6,5),Rect2i(15,5,6,5)
]
const GATE = Vector2(30,MID)
# Ramps across the inner blocks, flat lots at the bases.
static func altitude(z:float) -> float:
	return clampf(14.5-absf(z-MID),0.0,9.0)*0.32

static func route(index:int,team:int) -> Array:
	var x=LANES[index].x
	var path=[Vector2(x,59),Vector2(x,54),Vector2(x,46),DISTRICTS[index],Vector2(x,36),Vector2(x,28),Vector2(x,23)]
	if index==1: path=[Vector2(30,51),GATE,Vector2(30,31)]
	if team: path.reverse()
	path.append(BASE[1-team])
	return path

static func title(e):
	match e.kind:
		"man": return CAPTAINS[e.side] if e.get("captain",false) else NAMES[e.side][e.k]
		"wall": return "Ворота" if e.gate else "Ограда"
		"house": return BUILD[e.k][0]
		_: return ["Банк","Свалка"][e.k]

static func clock(t):
	return "%02d:%02d" % [int(t/60),int(t)%60]
