class_name UACinematics
extends RefCounted
## Кинематографические сцены UNPLAYED ACT: открытия дней, вечерние крючки,
## запись разговора, погоня, скрытая касса и «Второй акт».
## Сцены собираются кодом, чтобы ветки и реплики зависели от состояния игры.

# ---------- мини-конструктор VN-сцены ----------

static func _n(text: String, extra: Dictionary = {}) -> Dictionary:
	var d: Dictionary = {"who": "", "text": text}
	if not extra.is_empty():
		d.merge(extra, true)
	return d


static func _l(who: String, emotion: String, text: String, extra: Dictionary = {}) -> Dictionary:
	var d: Dictionary = {"who": who, "emotion": emotion, "text": text}
	if not extra.is_empty():
		d.merge(extra, true)
	return d


static func _choice(prompt: String, options: Array, extra: Dictionary = {}) -> Dictionary:
	var d: Dictionary = {"choice": options, "prompt": prompt}
	if not extra.is_empty():
		d.merge(extra, true)
	return d


static func _opt(id: String, text: String, tone: String = "", goto: String = "", actions: Array = [], reaction: String = "", is_default: bool = false) -> Dictionary:
	var o: Dictionary = {"id": id, "text": text}
	if tone != "":
		o["tone"] = tone
	if goto != "":
		o["goto"] = goto
	if not actions.is_empty():
		o["actions"] = actions
	if reaction != "":
		o["reaction"] = reaction
	if is_default:
		o["default"] = true
	return o


static func _label(name: String) -> Dictionary:
	return {"label": name}


static func _goto(name: String) -> Dictionary:
	return {"goto": name}


static func _banner(kicker: String, title: String, subtitle: String, duration: float = 1.6, sfx: String = "") -> Dictionary:
	var d: Dictionary = {"banner": {"kicker": kicker, "title": title, "subtitle": subtitle, "duration": duration}}
	if sfx != "":
		d["sfx"] = sfx
	return d


static func _trust(who: String, delta: int) -> Dictionary:
	return {"type": "trust", "who": who, "delta": delta}


static func _flag(key: String, value: Variant = true) -> Dictionary:
	return {"type": "set_flag", "key": key, "value": value}


static func _bg(name: String) -> Dictionary:
	return {"bg": name}


static func _cast(ids: Array) -> Dictionary:
	return {"cast": ids}


static func _scene(bg: String, place: String, cast_ids: Array, lines: Array) -> Dictionary:
	return {"bg": bg, "place": place, "cast": cast_ids, "lines": lines}


# ---------- открытия дней ----------

static func day_intro(day: int, _state: UAState) -> Dictionary:
	match day:
		2:
			return _day2_intro()
		3:
			return _day3_intro()
		4:
			return _day4_intro()
		5:
			return _day5_intro()
		6:
			return _day6_intro()
		7:
			return _day7_intro()
		_:
			return {}


static func _day2_intro() -> Dictionary:
	var L: Array = []
	L.append(_banner("24 ДЕКАБРЯ", "ЗАПИСЬ", "До 14:00 — сверка. Потом — всё остальное."))
	L.append(_n("Архивная. Марина стоит у стола сверки. На нём — раскрытая папка DA-07."))
	L.append(_l("marina", "neutral", "Доброе утро. DA-07 на столе. До двух надо закончить."))
	L.append(_l("egor", "neutral", "Доброе. Вы просили не подписывать итоговую строку."))
	L.append(_l("marina", "serious", "Писала. В прошлой редакции приложений было больше, чем в этой. Я не хочу, чтобы ты подписал то, чего не видел."))
	L.append(_l("egor", "neutral", "А Воронцов хочет, чтобы я подписал?"))
	L.append(_l("marina", "neutral", "Воронцов хочет, чтобы сегодня всё уехало."))
	L.append(_l("egor", "neutral", "Она стоит между мной и его сроками. И почему-то боится не его, а моего вопроса."))
	L.append(_choice("Марина ждёт, с чего ты начнёшь.", [
		_opt("fact", "«Хорошо. Начну с описи и вернусь с вопросами.»", "fact", "branch_fact", [], "", true),
		_opt("empathy", "«Вы делаете это, чтобы меня предупредить?»", "empathy", "branch_empathy", [_trust("marina", 1)], "Марина на секунду отводит взгляд."),
		_opt("press", "«Вы уже знаете, что в папке не хватает листа?»", "press", "branch_press", [_trust("marina", -1)], "Марина сжимает край папки."),
	], {"timeout": "fact"}))
	L.append(_label("branch_fact"))
	L.append(_l("marina", "neutral", "Вот и правильно. Сначала опись. Потом вопросы."))
	L.append(_goto("merge"))
	L.append(_label("branch_empathy"))
	L.append(_l("marina", "soft", "Я делаю это, потому что завтра будет поздно. И потому что однажды уже промолчала."))
	L.append(_l("egor", "neutral", "Она не говорит, о ком. Но смотрит на пустой стол у стены."))
	L.append(_goto("merge"))
	L.append(_label("branch_press"))
	L.append(_l("marina", "serious", "Я знаю только, что приложений должно быть больше. Остальное — не моё."))
	L.append(_l("egor", "neutral", "Она отвечает на другой вопрос. И я это запоминаю."))
	L.append(_label("merge"))
	L.append(_l("marina", "neutral", "Если что-то не сойдётся — скажи мне до двух. Не Воронцову. И не подписывай итог."))
	L.append(_l("egor", "neutral", "Понял."))
	L.append(_n("Она возвращается к столу. На её столе — семь страниц. У меня перед глазами — опись, даты и вопросы."))
	return _scene("archive", "Архивная · утро", ["egor", "marina"], L)


static func _day3_intro() -> Dictionary:
	var L: Array = []
	L.append(_banner("25 ДЕКАБРЯ", "ЧУЖАЯ ПОДПИСЬ", "Ночь у Алины. Утром — в театр, по согласованному визиту."))
	L.append(_n("Кухня в старом доме. Коробки стоят вдоль стены. Алина не спала."))
	L.append(_l("alina", "serious", "Ты не сказал, что тебя ударили."))
	L.append(_l("egor", "neutral", "Я не помню, как это было. Помню, что шли двое."))
	L.append(_l("alina", "serious", "Вчера ты сказал, что упал. Врач не подтвердил эту версию."))
	L.append(_l("egor", "neutral", "Я не хотел тебя пугать."))
	L.append(_l("alina", "serious", "Ты уже напугал. Теперь скажи нормально: что происходит в этом театре?"))
	L.append(_choice("Что сказать Алине?", [
		_opt("truth", "«Запись. Подпись. И ещё один временный работник до меня.»", "empathy", "truth", [_trust("alina", 1)], ""),
		_opt("half", "«Рабочая проверка. Но не всё так просто.»", "evade", "half", [], "Алина поджимает губы."),
		_opt("joke", "«Театр, как всегда, полон драмы.»", "bluff", "joke", [_trust("alina", -1)], "Алина не улыбается."),
	], {"timeout": "half"}))
	L.append(_label("truth"))
	L.append(_l("alina", "soft", "Хорошо. Тогда слушай, что мы делаем: сначала запросим копию, потом прочитаем и оспорим подпись. Потом еда. И без геройства."))
	L.append(_l("egor", "soft", "Мы?"))
	L.append(_l("alina", "soft", "Мы."))
	L.append(_goto("merge"))
	L.append(_label("half"))
	L.append(_l("alina", "serious", "Ты врёшь половиной. Ладно. Но если завтра ты не ответишь — я поеду сама."))
	L.append(_l("egor", "neutral", "Она не повышает голос. Это хуже, чем если бы повысила."))
	L.append(_goto("merge"))
	L.append(_label("joke"))
	L.append(_l("alina", "serious", "Не сейчас. Я тебя спрашиваю по-человечески."))
	L.append(_l("egor", "neutral", "Прости."))
	L.append(_l("alina", "neutral", "Ладно. Поехали."))
	L.append(_label("merge"))
	L.append(_n("Она везёт меня в театр. По дороге мы молчим. Дорога и ожидание у входа занимают время: к 10:20 Марина подтверждает согласованный визит. Алина остаётся у гардероба. Сначала я запрошу копию, потом смогу оспорить то, что в ней написано."))
	L.append(_flag("incident_reported", true))
	L.append(_flag("visit_agreed", true))
	return _scene("home", "Дом Лавровых · кухня", ["egor", "alina"], L)


static func _day4_intro() -> Dictionary:
	var L: Array = []
	L.append(_banner("26 ДЕКАБРЯ", "ПОВТОРЕНИЕ", "Один и тот же номер. Один и тот же хранитель."))
	L.append(_n("Сцена. Одна лампа. У левого края стоит Денис и смотрит в пустой зал."))
	L.append(_l("denis", "soft", "«Ты уже подписал?» — Нет. — «Ты не читал». — Нет. — «Ты не дала». — Нет..."))
	L.append(_l("egor", "neutral", "Денис?"))
	L.append(_l("denis", "neutral", "Я не репетирую. Я вспоминаю. Тут был стул. Свет шёл отсюда. А потом мы выходили."))
	L.append(_l("egor", "neutral", "А второй акт?"))
	L.append(_l("denis", "serious", "Второй акт мы не сыграли. Только читка была. Виктор говорил: «Потом»."))
	L.append(_l("egor", "neutral", "Что в нём?"))
	L.append(_l("denis", "soft", "То же самое. Только на следующее утро. Сын уже ушёл, мать уже подписала, а дом всё ещё стоит."))
	L.append(_choice("Денис смотрит на меня, будто я могу что-то решить.", [
		_opt("fact", "«Когда именно был прогон?»", "fact", "fact", [], ""),
		_opt("support", "«Ты хочешь его сыграть?»", "support", "support", [_trust("denis", 1)], "Денис впервые улыбается."),
		_opt("press", "«Ты уверен, что не путаешь?»", "press", "press", [_trust("denis", -1)], "Денис отворачивается к залу."),
	], {"timeout": "fact"}))
	L.append(_label("fact"))
	L.append(_l("denis", "neutral", "Девятнадцатое. Или двадцатое? Вот тут я всегда путаюсь. Но стул был мой."))
	L.append(_goto("merge"))
	L.append(_label("support"))
	L.append(_l("denis", "soft", "Хочу. Только кто теперь даст сцену?"))
	L.append(_l("egor", "neutral", "Может, никто. Но сыграть всё равно можно."))
	L.append(_goto("merge"))
	L.append(_label("press"))
	L.append(_l("denis", "serious", "Я не путаю сам выход. Я путаю день. Это разные вещи."))
	L.append(_label("merge"))
	L.append(_l("denis", "soft", "Режиссёрский экземпляр в реквизитной. Если найдёшь — прочитай. Мне было бы важно."))
	L.append(_n("Он уходит за кулисы. Я остаюсь с лампой и чужим текстом в голове."))
	return _scene("stage", "Сцена · «Дом на краю»", ["egor", "denis"], L)


static func _day5_intro() -> Dictionary:
	var L: Array = []
	L.append(_banner("27 ДЕКАБРЯ", "ЛИСТ, КОТОРОГО НЕТ", "Семь страниц. Шесть на руках. Одна — где-то ещё."))
	L.append(_n("Сцена пустая. Виктор стоит в центре с папкой, будто ждёт, что занавес поднимется сам."))
	L.append(_l("viktor", "serious", "Вы пришли к Марине за листом. А попали ко мне."))
	L.append(_l("egor", "neutral", "Вы знали, что я приду?"))
	L.append(_l("viktor", "neutral", "Я знаю, что вы читаете всё, что лежит на столе. Это редкость."))
	L.append(_l("egor", "neutral", "Что в папке?"))
	L.append(_l("viktor", "soft", "«Дом на краю». Второй акт. Его не сыграли. Не успели. Потом отменили премьеру. Потом стали передавать здание."))
	L.append(_l("egor", "neutral", "И что там происходит?"))
	L.append(_l("viktor", "soft", "То же, что и у вас. Только на другое утро."))
	L.append(_choice("Виктор протягивает папку.", [
		_opt("read", "«Я прочитаю.»", "fact", "read", [_trust("viktor", 1)], ""),
		_opt("why", "«Почему вы его не сыграли?»", "empathy", "why", [_trust("viktor", 1)], ""),
		_opt("later", "«Мне сейчас не до пьесы.»", "evade", "later", [_trust("viktor", -1)], "Виктор медленно опускает руку."),
	], {"timeout": "read"}))
	L.append(_label("read"))
	L.append(_l("viktor", "soft", "Он в реквизитной. Режиссёрский экземпляр. Возьмите, если хотите понять, зачем мы вообще что-то делали."))
	L.append(_goto("merge"))
	L.append(_label("why"))
	L.append(_l("viktor", "serious", "Потому что после отмены премьеры играть его было не для кого. Администрация сказала: довольно."))
	L.append(_l("egor", "neutral", "И вы согласились."))
	L.append(_l("viktor", "neutral", "Я устал спорить."))
	L.append(_goto("merge"))
	L.append(_label("later"))
	L.append(_l("viktor", "serious", "Тогда не читайте. Но потом не говорите, что вам не дали."))
	L.append(_label("merge"))
	L.append(_l("egor", "neutral", "Я возьму."))
	L.append(_l("viktor", "neutral", "Возьмите. Только не превращайте в улику. Это всё-таки пьеса."))
	L.append(_l("viktor", "soft", "И ещё. Когда будете читать — не ищите там виноватых. Их там нет."))
	L.append(_n("Он кивает в сторону реквизитной. Там, среди старого реквизита, лежит папка."))
	return _scene("stage", "Сцена · утро", ["egor", "viktor"], L)


static func _day6_intro() -> Dictionary:
	var L: Array = []
	L.append(_banner("28 ДЕКАБРЯ", "НОВАЯ РЕДАКЦИЯ", "Пять страниц вместо семи. И ни одной лишней."))
	L.append(_n("Фойе пахнет скотчем и морозом. Коробки стоят в три ряда. На каждой — новая бирка."))
	L.append(_l("vorontsov", "neutral", "...Пятая, шестая. Где седьмая?"))
	L.append(_l("chistov", "neutral", "Седьмую упаковали отдельно. Как договаривались."))
	L.append(_l("vorontsov", "neutral", "Хорошо. Сегодня всё должно уехать до шестнадцати."))
	L.append(_l("chistov", "neutral", "А если мальчик опять придёт с вопросами?"))
	L.append(_l("vorontsov", "neutral", "Он придёт. Он всегда приходит. Вопрос в том, с чем он уйдёт."))
	L.append(_n("Они замечают меня. Воронцов кивает, будто мы виделись вчера."))
	L.append(_l("vorontsov", "neutral", "Егор. Вы вовремя. Новая редакция — на столе. Старая уедет вместе с коробками."))
	L.append(_n("Чистов смотрит на мои руки. Не на лицо. На руки."))
	L.append(_choice("Воронцов ждёт ответа.", [
		_opt("fact", "«Я сверю новую редакцию.»", "fact", "fact", [], ""),
		_opt("press", "«А старую я уже сверил.»", "press", "press", [], "Чистов перестаёт улыбаться."),
		_opt("evade", "«Я посмотрю, что осталось.»", "evade", "evade", [], ""),
	], {"timeout": "fact"}))
	L.append(_label("fact"))
	L.append(_l("vorontsov", "neutral", "Вот и хорошо. Сверка — сегодня."))
	L.append(_goto("merge"))
	L.append(_label("press"))
	L.append(_l("vorontsov", "neutral", "Тогда вы знаете, что в ней искать."))
	L.append(_l("chistov", "neutral", "И чего не искать."))
	L.append(_goto("merge"))
	L.append(_label("evade"))
	L.append(_l("vorontsov", "neutral", "Смотрите. Но до шестнадцати."))
	L.append(_label("merge"))
	L.append(_n("Они возвращаются к коробкам. Я иду к столу сверки."))
	return _scene("foyer", "Фойе · площадка передачи", ["egor", "vorontsov", "chistov"], L)


static func _day7_intro() -> Dictionary:
	var L: Array = []
	L.append(_banner("29 ДЕКАБРЯ", "ЧТО ПОДПИСАТЬ", "Приёмная временного хранения. Последний день смены."))
	L.append(_n("Приёмная временного хранения. Коробки уже переданы. На столе — папка, два листа и ручка."))
	L.append(_n("Телефон вибрирует. Алина: «Сегодня 29-е. Завтра переезд. Просто скажи: ты приедешь?»", {"fx": "tremble"}))
	L.append(_l("egor", "neutral", "Я смотрю на сообщение. Ответить можно одним словом. Но сначала — подпись."))
	return _scene("storage", "Приёмная временного хранения", ["egor"], L)


# ---------- вечерние крючки ----------

static func day_outro(day: int, state: UAState) -> Dictionary:
	match day:
		3:
			return _day3_outro(state)
		4:
			return _day4_outro(state)
		5:
			return _day5_outro(state)
		6:
			return _day6_outro(state)
		_:
			return {}


static func _day3_outro(state: UAState) -> Dictionary:
	var L: Array = []
	var at: int = state.trust_of("alina", 3)
	L.append(_n("Дом Лавровых. Вечер. На столе — коробки, скотч и две чашки."))
	L.append(_l("alina", "neutral" if at <= 2 else "soft", "Телефон звонил. Незнакомый номер. Я не взяла."))
	L.append(_l("egor", "neutral", "Что-нибудь передали?"))
	L.append(_l("alina", "serious", "Сообщение. «Ведомость закрыта. Не порти себе неделю»."))
	L.append(_l("egor", "neutral", "Номер не определяется. Написано без ошибок. Кто-то знает, что я был у Марины."))
	L.append(_choice("Что сделать с сообщением?", [
		_opt("save", "Сфотографировать и сохранить", "fact", "save", [_flag("threat_saved", true)], ""),
		_opt("delete", "Удалить, чтобы не видеть", "evade", "delete", [], "Рука не поднимается нажать «удалить»."),
	], {"timeout": "save"}))
	L.append(_label("save"))
	L.append(_n("Алина сохраняет снимок экрана: время, номер, текст. Она кладёт свой телефон экраном вниз."))
	L.append(_goto("merge"))
	L.append(_label("delete"))
	L.append(_n("Алина не удаляет сообщение. Просто закрывает экран."))
	L.append(_label("merge"))
	L.append(_l("alina", "soft" if at >= 4 else "serious", "Ты знаешь, кто это?"))
	L.append(_l("egor", "neutral", "Кажется. Но пока не скажу."))
	L.append(_l("alina", "neutral", "Тогда хотя бы поешь."))
	L.append(_n("Ночь. Я лежу и слышу, как в соседней комнате Алина заклеивает коробку. Скотч трещит, как лёд."))
	return _scene("home", "Дом Лавровых · вечер", ["egor", "alina"], L)


static func _day4_outro(_state: UAState) -> Dictionary:
	var L: Array = []
	L.append(_n("Служебный двор. Я уже у двери, когда из тумана выходит знакомая фигура."))
	L.append(_l("chistov", "soft", "Егор? Не ожидал. Вы поздно."))
	L.append(_l("egor", "neutral", "Вы тоже."))
	L.append(_l("chistov", "neutral", "Я по работе. Забирал тару. А вы, смотрю, всё читаете?"))
	L.append(_l("egor", "neutral", "Читаю."))
	L.append(_l("chistov", "soft", "Это полезно. Иногда в бумагах больше жизни, чем в людях. Вам куда? Могу подбросить. Мороз."))
	L.append(_choice("Чистов ждёт. Машина стоит у ворот.", [
		_opt("refuse", "«Нет, спасибо. Я дойду.»", "fact", "refuse", [_flag("chistov_contact", "refused")], "", true),
		_opt("ask", "«Зачем вы пришли на самом деле?»", "press", "ask", [_flag("chistov_contact", "asked")], "Чистов улыбается одними губами."),
		_opt("ride", "«А поедем.»", "bluff", "ride", [_flag("chistov_contact", "rode")], ""),
	], {"timer": 14.0, "timeout": "refuse"}))
	L.append(_label("refuse"))
	L.append(_l("chistov", "neutral", "Как хотите. Только шапку наденьте. Ветер."))
	L.append(_n("Он уезжает. Я стою ещё минуту, чтобы руки перестали дрожать."))
	L.append(_goto("end"))
	L.append(_label("ask"))
	L.append(_l("chistov", "soft", "Проверить, как вы. Вы же вчера... упали."))
	L.append(_l("egor", "serious", "Я не падал."))
	L.append(_l("chistov", "neutral", "Тем более. До завтра, Егор."))
	L.append(_n("Он уходит в туман. Я не слышу шагов."))
	L.append(_goto("end"))
	L.append(_label("ride"))
	L.append(_n("Мы едем молча. В машине пахнет бензином и мятой."))
	L.append(_l("chistov", "soft", "Вы смелый. Или очень устали."))
	L.append(_l("egor", "neutral", "Скорее второе."))
	L.append(_l("chistov", "neutral", "Это проходит. Особенно к пенсии."))
	L.append(_n("Он высаживает меня у дома. Я не помню, где именно мы сворачивали."))
	L.append(_label("end"))
	return _scene("yard", "Служебный двор · вечер", ["egor", "chistov"], L)


static func _day5_outro(state: UAState) -> Dictionary:
	var L: Array = []
	L.append(_n("Коридор перед выходом. Я уже в пальто, когда в конце коридора открывается дверь кабинета."))
	L.append(_l("vorontsov", "neutral", "Егор. Завтра в десять. Возьмите паспорт."))
	L.append(_l("egor", "neutral", "Зачем?"))
	L.append(_l("vorontsov", "neutral", "Чтобы закрыть вашу смену."))
	if state.has_flag("hidden_room_found"):
		L.append(_l("vorontsov", "soft", "И ещё. Старая касса — не лучшее место для прогулок. Завтра мы просто закроем дверь."))
	else:
		L.append(_l("vorontsov", "neutral", "Вы весь день что-то искали. Надеюсь, нашли то, что искали."))
	L.append(_n("Он не спрашивает, где я был. Он и так знает. Я выхожу на мороз.", {"fx": "tremble"}))
	return _scene("corridor", "Коридор · вечер", ["egor", "vorontsov"], L)


static func _day6_outro(state: UAState) -> Dictionary:
	var L: Array = []
	var at: int = state.trust_of("alina", 3)
	L.append(_n("Дом Лавровых. Поздний вечер. На кухне горит одна лампа. Алина сидит над коробкой с посудой."))
	L.append(_l("alina", "neutral", "Завтра двадцать девятое."))
	L.append(_l("egor", "neutral", "Я помню."))
	L.append(_l("alina", "serious", "Ты обещал дать ответ до двадцать четвёртого."))
	if at <= 1:
		L.append(_l("alina", "serious", "Я уже не ждала, если честно. Но спрошу ещё раз."))
	else:
		L.append(_l("egor", "neutral", "Я не успел."))
	L.append(_l("alina", "neutral", "Я не прошу бросать работу. Я прошу сказать: второго числа ты будешь?"))
	L.append(_choice("Ответить Алине сейчас?", [
		_opt("yes", "«Буду. Я приеду.»", "support", "yes", [_trust("alina", 1), _flag("sister_plan", "yes_confirmed")], ""),
		_opt("no", "«Нет. Боюсь, не смогу.»", "fact", "no", [_trust("alina", -1), _flag("sister_plan", "no_declined")], "Алина кивает, не поднимая глаз."),
		_opt("honest", "«Не знаю. Но завтра скажу честно.»", "evade", "honest", [_flag("sister_plan", "late_unconfirmed")], ""),
	], {"timeout": "honest"}))
	L.append(_label("yes"))
	L.append(_l("alina", "soft", "Хорошо. Тогда я рассчитываю на тебя."))
	L.append(_l("egor", "soft", "Рассчитывай."))
	L.append(_goto("end"))
	L.append(_label("no"))
	L.append(_l("alina", "neutral", "Ладно. Я найму кого-нибудь."))
	L.append(_l("egor", "neutral", "Она не спорит. Это хуже."))
	L.append(_goto("end"))
	L.append(_label("honest"))
	L.append(_l("alina", "neutral", "Завтра, так завтра. Но если не придёшь, я не буду ждать до ночи."))
	L.append(_label("end"))
	L.append(_n("Я выхожу на крыльцо. Небо ясное, звёзды острые. Завтра — последний день."))
	return _scene("home", "Дом Лавровых · вечер", ["egor", "alina"], L)


# ---------- ключевые катсцены ----------

## Запись разговора Воронцова и Чистова (день 2). Оба в кадре; игрок слышит всё.
static func recording_scene() -> Dictionary:
	var L: Array = []
	L.append(_n("Пора вернуть дежурный ключ Гущину. У административной слышны голоса. Дверь прикрыта неплотно. Воронцов и Чистов.", {"fx": "tremble"}))
	L.append(_n("На столе — распечатанный проект новой редакции DA-07. Четыре приложения. Без даты утверждения."))
	L.append(_n("Телефон в кармане. Я нажимаю «запись». Экран гаснет, но индикатор горит красным.", {"sfx": "blip"}))
	L.append(_l("vorontsov", "serious", "Мне нужна одна версия, которую можно передать дальше. Не три исправления и не объяснение, почему старые листы не совпадают."))
	L.append(_l("chistov", "neutral", "Старые листы совпадали, пока их не начали сводить."))
	L.append(_l("vorontsov", "neutral", "Я не просил тебя оценивать работу архива."))
	L.append(_l("chistov", "neutral", "А я не оцениваю. Я говорю, что в старом пакете шесть приложений и отдельный титульный лист. Скан — семь страниц, это сходится. Но в проекте новой редакции уже осталось только четыре приложения. Если этот макет утвердят, вопрос останется."))
	L.append(_l("vorontsov", "neutral", "Вопрос останется у того, кто принимал коробку."))
	L.append(_l("chistov", "neutral", "Ты уже вписал человека?"))
	L.append(_l("vorontsov", "neutral", "Есть временный работник. До конца недели он закрывает перечень."))
	L.append(_l("chistov", "neutral", "Ты уверен, что он подпишет?"))
	L.append(_l("vorontsov", "soft", "Он пришёл на короткую работу. Ему заплатят за короткую работу. Не усложняй."))
	L.append(_l("chistov", "neutral", "А сумма по ремонту?"))
	L.append(_l("vorontsov", "neutral", "В приложении. Не здесь."))
	L.append(_l("chistov", "neutral", "Два миллиона четыреста шестьдесят?"))
	L.append(_l("vorontsov", "serious", "Это сумма по одному пакету. Она уже внутри общей. Не складывай её второй раз."))
	L.append(_l("chistov", "neutral", "По двум позициям акты всё ещё раньше проверки."))
	L.append(_l("vorontsov", "neutral", "Они будут приведены в порядок."))
	L.append(_l("chistov", "neutral", "Ты это уже говорил."))
	L.append(_l("vorontsov", "neutral", "А ты уже получил оплату за прошлую поставку."))
	L.append(_n("Пауза. Чистов поворачивает голову к двери. Я успеваю отвести телефон.", {"fx": "heartbeat"}))
	L.append(_l("chistov", "serious", "У двери был человек с временным пропуском.", {"closeup": true}))
	L.append(_l("vorontsov", "serious", "Лицо видел?"))
	L.append(_l("chistov", "neutral", "Нет. Только пропуск. Похоже, новый временный работник."))
	L.append(_l("vorontsov", "neutral", "Сегодня такой один."))
	L.append(_l("chistov", "neutral", "Значит, он?"))
	L.append(_l("vorontsov", "serious", "Не додумывай. Сначала устройство. Если запись есть, её нужно вернуть."))
	L.append(_l("chistov", "neutral", "А тот ноябрьский парень?"))
	L.append(_l("vorontsov", "neutral", "Его нет в графике. Это не одно и то же, что закрыть вопрос."))
	L.append(_l("chistov", "neutral", "Из новой редакции исчезли журнал доступа и отказ Корнеева."))
	L.append(_l("vorontsov", "serious", "Эти листы не должны задерживать закрытие."))
	L.append(_l("chistov", "neutral", "Последний хранитель уже есть?"))
	L.append(_l("vorontsov", "neutral", "Форма подготовлена. Подтверждение — после сверки."))
	L.append(_l("chistov", "neutral", "Он знает?"))
	L.append(_l("vorontsov", "soft", "Он сортирует коробки. Не надо делать из него участника совещания."))
	L.append(_l("chistov", "neutral", "Тогда закрой это до перевозки."))
	L.append(_l("vorontsov", "neutral", "До перевозки. И без новых версий."))
	L.append(_n("Я отхожу от двери. В записи — оба голоса и весь разговор. 2,46 млн — часть общего пакета 3,6 млн, не отдельная выплата. Про нападение — ни слова."))
	return _scene("office", "Административная · за дверью", ["vorontsov", "chistov"], L)


## Погоня (день 2): выбранное направление + срочный выбор в тумане, затем пробуждение.
static func chase_scene(direction: String) -> Dictionary:
	var L: Array = []
	L.append(_n("Я уже во дворе. Туман. За спиной — шаги. Один. Второй."))
	match direction:
		"lamp":
			L.append(_n("Сворачиваю к тамбуру. Наружный фонарь гаснет раньше, чем я берусь за ручку."))
		"yard":
			L.append(_n("Срезаю через двор к воротам. Туман смыкается за спиной."))
		_:
			L.append(_n("Бегу к посту. Двор сегодня длиннее, чем днём. Фонарь у поста не горит."))
	L.append(_l("egor", "serious", "Не оборачиваться. До поста — тридцать метров. До ворот — больше. До тамбура — двадцать.", {"fx": "heartbeat"}))
	L.append(_n("Шаги ускоряются.", {"sfx": "step_1"}))
	L.append(_choice("Куда?", [
		_opt("post", "К посту — там Гущин", "fact", "post", [], "", true),
		_opt("gate", "К воротам — там темно", "bluff", "gate", [], ""),
		_opt("hide", "За погрузочную рампу — переждать", "evade", "hide", [], ""),
	], {"timer": 8.0, "timeout": "post"}))
	L.append(_label("post"))
	L.append(_n("Я успеваю сделать десять шагов. Свет фонаря выхватывает силуэт. Это не Гущин."))
	L.append(_l("egor", "serious", "Свет слева. Ещё один справа. Я не слышу, как они подходят."))
	L.append(_goto("last_choice"))
	L.append(_label("gate"))
	L.append(_n("Ворота ближе, но туман плотнее. За спиной — дыхание. Я не успеваю его посчитать."))
	L.append(_l("egor", "serious", "Шаг влево. Шаг вправо. Лёд под ногами не держит."))
	L.append(_goto("last_choice"))
	L.append(_label("hide"))
	L.append(_n("Рампа. За ней — ниша. Я вжимаюсь в стену и считаю до трёх."))
	L.append(_l("egor", "serious", "Один. Два. На счёт «три» шаги слышны с двух сторон."))
	L.append(_goto("last_choice"))
	L.append(_label("last_choice"))
	L.append(_choice("Что делать?", [
		_opt("cry", "Крикнуть", "press", "cry", [], ""),
		_opt("run", "Рвануть в сторону", "bluff", "run", [], "Ноги сами выбирают направление."),
		_opt("freeze", "Замереть", "evade", "freeze", [], "", true),
	], {"timer": 6.0, "timeout": "freeze"}))
	L.append(_label("cry"))
	L.append(_n("Я открываю рот. Ветер забивает звук. Меня слышит только туман."))
	L.append(_l("egor", "serious", "Шаги совсем рядом."))
	L.append(_goto("fade"))
	L.append(_label("run"))
	L.append(_n("Я бегу. Двор уходит вбок. Лёд предательски ровный, как стекло."))
	L.append(_l("egor", "serious", "Шаги сзади не отстают."))
	L.append(_goto("fade"))
	L.append(_label("freeze"))
	L.append(_n("Я замираю. В тумане — две тени. Они не спешат."))
	L.append(_l("egor", "serious", "Я не успеваю сделать вдох."))
	L.append(_label("fade"))
	L.append(_n("Темнота.", {"fx": "flash"}))
	L.append(_banner("", "ТЕМНОТА", "Звук уходит.", 1.2))
	L.append(_bg("corridor"))
	L.append(_cast(["nadezhda", "gushchin"]))
	L.append(_n("Служебный тамбур. Я лежу у стены. Надо мной — Надежда Григорьевна.", {"sfx": "heartbeat"}))
	L.append(_l("nadezhda", "serious", "Геннадий! Иди сюда. Быстро."))
	L.append(_l("gushchin", "neutral", "Ну что, лёд опять выиграл?"))
	L.append(_l("nadezhda", "serious", "Геннадий, он не отвечает нормально."))
	L.append(_l("gushchin", "serious", "Егор? Эй. Слышишь? Не двигайся пока. Надежда, вызывай помощь. Я рядом."))
	L.append(_n("После медицинского осмотра."))
	L.append(_l("gushchin", "neutral", "Я сначала решил, что ты опять решил срезать дорогу. Тут все думают, что знают, где лёд. Никто не знает."))
	L.append(_l("egor", "serious", "Я не падал."))
	L.append(_l("gushchin", "serious", "Понял. Тогда так и скажешь тем, кто будет спрашивать. Я подтвержу только, где тебя нашли. Остального я не видел."))
	L.append(_n("Проверяю карман. Телефона нет."))
	L.append(_l("nadezhda", "neutral", "Я в ту сторону не смотрела. Увидела тебя, Геннадия позвала."))
	L.append(_l("gushchin", "neutral", "Время обнаружения записал. Вызов тоже. Сейчас ещё раз наберу."))
	L.append(_n("Гущин даёт мне свой телефон, чтобы я позвонил Алине."))
	L.append(_cast(["egor", "alina"]))
	L.append(_l("alina", "serious", "Егор? Что случилось?"))
	L.append(_l("egor", "neutral", "Поскользнулся у тамбура. Уже осмотрели. Всё нормально. Только телефон пропал."))
	L.append(_l("alina", "serious", "Я приеду."))
	L.append(_l("egor", "neutral", "Не надо. Я сам доберусь. Завтра поговорим."))
	L.append(_n("Я возвращаю телефон Гущину."))
	L.append(_bg("home"))
	L.append(_cast(["egor", "alina"]))
	L.append(_n("Дома Алина читает выписку. Я всё равно не рассказываю, что за мной шли двое. Со стороны всё похоже на падение. Я помню, что это было не падение."))
	return _scene("yard", "Служебный двор → тамбур → дом Лавровых · вечер", [], L)


## Скрытая касса (день 5): Гущин, старый план, ключ с биркой «касса».
static func hidden_room_scene() -> Dictionary:
	var L: Array = []
	L.append(_n("Гущин держит фонарь, пока я отодвигаю стенд. За ним — дверь, которой нет на новых планах."))
	L.append(_l("gushchin", "neutral", "Надо же. А я думал, тут стена."))
	L.append(_l("egor", "neutral", "Старая касса."))
	L.append(_l("gushchin", "serious", "Я туда не заходил. И ты не заходил. Понял?"))
	L.append(_l("egor", "neutral", "Понял."))
	L.append(_n("Внутри холодно и пахнет старой бумагой. На полке — финансовый регистр, копии актов, ранняя ведомость. И письмо Корнеева."))
	L.append(_choice("С чего начать?", [
		_opt("letter", "С письма Корнеева", "", "letter", [], ""),
		_opt("ledger", "С финансового регистра", "", "ledger", [], ""),
		_opt("all", "Сфотографировать всё", "", "all", [], "", true),
	], {"timeout": "all"}))
	L.append(_label("letter"))
	L.append(_l("egor", "neutral", "«Я не подписываю акт, пока не увижу, что сделано». Дальше — про неполную проверку и отказ."))
	L.append(_n("Бумага сухая, чернила выцвели. Он писал это до того, как исчез."))
	L.append(_goto("merge"))
	L.append(_label("ledger"))
	L.append(_l("egor", "neutral", "Дубликаты регистра. Те же суммы, что в актах, но с пометками карандашом."))
	L.append(_n("На полях — даты, которые не совпадают с датами проверок."))
	L.append(_goto("merge"))
	L.append(_label("all"))
	L.append(_n("Я фотографирую полку за полкой. Свет фонаря дрожит на бумаге."))
	L.append(_label("merge"))
	L.append(_l("gushchin", "neutral", "Только ничего не выноси. И меня не поминай."))
	L.append(_l("egor", "neutral", "Не буду."))
	L.append(_n("Я закрываю папку. Дверь за спиной остаётся открытой."))
	return _scene("corridor", "Коридор · старый стенд", ["egor", "gushchin"], L)


## Тайный финал «Второй акт»: после правды — читка пьесы. Не спектакль, не суд, не чудо.
static func secret_coda_scene(state: UAState) -> Dictionary:
	var L: Array = []
	L.append(_banner("ВТОРОЙ АКТ", "ДОМ НА КРАЮ", "Режиссёрский экземпляр. Закрытое чтение.", 1.8, "ending"))
	L.append(_n("Тот же вечер. Здание почти пустое. Гущин открывает служебный вход. На сцене — одна лампа и стол. В зале — Алина. Больше никого."))
	L.append(_n("Виктор читает Мать. Денис — Сына. Елена — ремарки. Я стою у стены. Я не играю."))
	L.append(_l("viktor", "soft", "Ты подписал?", {"as": "Мать", "agenda": "", "closeup": true}))
	L.append(_l("denis", "neutral", "Я не знал, что там.", {"as": "Сын", "agenda": ""}))
	L.append(_l("viktor", "serious", "Ты не читал.", {"as": "Мать", "agenda": ""}))
	L.append(_l("denis", "neutral", "Ты не дала.", {"as": "Сын", "agenda": ""}))
	L.append(_l("viktor", "neutral", "Я дала.", {"as": "Мать", "agenda": ""}))
	L.append(_l("denis", "neutral", "Ты дала. А я не читал.", {"as": "Сын", "agenda": ""}))
	L.append(_l("viktor", "neutral", "Теперь?", {"as": "Мать", "agenda": ""}))
	L.append(_l("denis", "soft", "Теперь прочитал.", {"as": "Сын", "agenda": ""}))
	L.append(_l("viktor", "neutral", "И что там?", {"as": "Мать", "agenda": ""}))
	L.append(_l("denis", "serious", "Что мы уже ушли.", {"as": "Сын", "agenda": ""}))
	L.append(_l("viktor", "neutral", "А дом?", {"as": "Мать", "agenda": ""}))
	L.append(_l("denis", "soft", "А дом остался.", {"as": "Сын", "agenda": ""}))
	L.append(_l("viktor", "neutral", "А мы?", {"as": "Мать", "agenda": ""}))
	L.append(_l("denis", "soft", "А мы будем жить.", {"as": "Сын", "agenda": "", "closeup": true}))
	L.append(_n("Пауза. Никто не двигается."))
	L.append(_n("Свет. Занавес."))
	L.append(_n("Лампа гаснет. В зале темно. Слышно, как Алина выдыхает."))
	L.append(_cast(["egor", "alina"]))
	L.append(_l("egor", "soft", "Я не подписал. Я прочитал."))
	L.append(_l("alina", "soft", "Это был второй акт?"))
	L.append(_l("egor", "soft", "Это был второй акт."))
	var plan: String = str(state.get_flag("sister_plan", "undecided"))
	if plan == "no_declined":
		L.append(_l("alina", "neutral", "Завтра переезд. Я справлюсь сама."))
		L.append(_l("egor", "soft", "Я приеду. Не знаю, как, но приеду."))
		L.append(_l("alina", "neutral", "Посмотрим."))
	elif plan == "yes_confirmed":
		L.append(_l("alina", "soft", "Завтра переезд."))
		L.append(_l("egor", "soft", "Я помню. Я приеду."))
	else:
		L.append(_l("alina", "neutral", "Ты так и не ответил."))
		L.append(_l("egor", "soft", "Отвечу. Завтра."))
		L.append(_l("alina", "soft", "Ладно."))
	L.append(_n("Она выходит первой. Я задерживаюсь на секунду у лампы. Потом иду за ней."))
	return _scene("stage", "Сцена · тот же вечер", ["viktor", "denis", "elena"], L)
