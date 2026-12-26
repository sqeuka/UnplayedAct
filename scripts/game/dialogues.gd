class_name UADialogues
extends RefCounted
## Ветвящиеся разговоры с ключевыми людьми. Возвращают VN-сцену или пустой словарь:
## если для пары «день + персонаж» сцены нет, main играет обычные страницы.

const C: GDScript = preload("res://scripts/game/cinematics.gd")


static func talk_scene(day: int, npc: String, state: UAState) -> Dictionary:
	match day:
		3:
			if npc == "Marina":
				return _marina_d3()
			if npc == "Alina":
				return _alina_d3(state)
		4:
			if npc == "Denis":
				return _denis_d4()
			if npc == "Pavel":
				return _pavel_d4()
			if npc == "Gushchin":
				return _gushchin_d4()
			if npc == "Tamara":
				return _tamara_d4()
			if npc == "Nadezhda":
				return _nadezhda_d4()
		5:
			if npc == "Viktor":
				return _viktor_d5()
			if npc == "Elena":
				return _elena_d5()
			if npc == "Lvov":
				return _lvov_d5()
			if npc == "Marina":
				return _marina_d5()
		6:
			if npc == "Vorontsov":
				return _vorontsov_d6(state)
			if npc == "Chistov":
				return _chistov_d6()
		7:
			if npc == "Marina":
				return _marina_d7()
			if npc == "Vorontsov":
				return _vorontsov_d7()
	return {}


# ---------- день 3 ----------

static func _marina_d3() -> Dictionary:
	var L: Array = []
	L.append(C._n("Марина ждёт меня у своего стола. На столе — тонкая папка и чашка с остывшим чаем."))
	L.append(C._l("marina", "soft", "Как ты? Голова не кружится?"))
	L.append(C._l("egor", "neutral", "Почти. Почему в ведомости уже стояло моё имя, а теперь ещё и подпись?"))
	L.append(C._l("marina", "neutral", "Формы иногда готовят заранее. Я думала, ты это видел."))
	L.append(C._l("egor", "serious", "А подпись?"))
	L.append(C._l("marina", "serious", "Подписи я не ставила."))
	L.append(C._n("Она не сказала «я не знаю». Она сказала «я не ставила»."))
	L.append(C._choice("Марина ждёт, что ты скажешь.", [
		C._opt("fact", "«Дайте копию DA-07. Я сверю сам.»", "fact", "copy", [], "", true),
		C._opt("empathy", "«Вы хотите мне помочь или закрыть тему?»", "empathy", "empathy", [C._trust("marina", 1)], ""),
		C._opt("press", "«Вы знали, что лист с моим именем заберут?»", "press", "press", [C._trust("marina", -1)], "Марина отодвигает чашку."),
	], {"timeout": "fact"}))
	L.append(C._label("press"))
	L.append(C._l("marina", "serious", "Я знаю, что ты не подписывал. И знаю, что тебе не отдали всё."))
	L.append(C._l("egor", "serious", "Тогда отдайте сейчас."))
	L.append(C._l("marina", "neutral", "Сейчас у меня нет всего. Есть то, что я успела снять для себя."))
	L.append(C._l("egor", "neutral", "Она сказала «для себя». Значит, копия существует не только для меня."))
	L.append(C._goto("give"))
	L.append(C._label("empathy"))
	L.append(C._l("marina", "soft", "Я хочу, чтобы ты ушёл отсюда целым. Остальное — не моё дело."))
	L.append(C._l("egor", "neutral", "А если я уйду не целым?"))
	L.append(C._l("marina", "serious", "Тогда я тем более не хочу, чтобы ты читал это один."))
	L.append(C._l("egor", "neutral", "Она боится не за меня. Она боится того, что я могу найти."))
	L.append(C._goto("give"))
	L.append(C._label("copy"))
	L.append(C._l("marina", "neutral", "Вот. Шесть страниц. Приложения 02–07."))
	L.append(C._n("Она кладёт папку на стол. Я раскрываю: титульного листа нет."))
	L.append(C._l("egor", "neutral", "А первый лист?"))
	L.append(C._l("marina", "neutral", "Это всё, что у меня осталось."))
	L.append(C._goto("end"))
	L.append(C._label("give"))
	L.append(C._n("Она вынимает из стола тонкую папку. Шесть страниц."))
	L.append(C._l("marina", "neutral", "Вот. Это всё, что я могу тебе дать."))
	L.append(C._l("egor", "neutral", "А первый лист?"))
	L.append(C._l("marina", "serious", "Это всё, что у меня осталось."))
	L.append(C._label("end"))
	L.append(C._n("Она берёт чашку и не пьёт. Я забираю папку."))
	L.append(C._l("egor", "neutral", "Она не призналась. Но и не сказала, что я ошибаюсь."))
	return C._scene("archive", "Архивная · день", ["egor", "marina"], L)


# ---------- день 4 ----------

static func _denis_d4() -> Dictionary:
	var L: Array = []
	L.append(C._n("Денис стоит у левого края сцены. Он смотрит туда, где должно быть освещение."))
	L.append(C._l("denis", "neutral", "Я помнил, что свет проверяли ещё до того, как мы ушли. Теперь не уверен."))
	L.append(C._l("egor", "neutral", "Что изменилось?"))
	L.append(C._l("denis", "neutral", "Ты показал журнал. Там отмечен наш выход девятнадцатого, а проверка света стоит уже в записи за двадцатое. А у меня в голове они стояли наоборот."))
	L.append(C._l("egor", "neutral", "Значит, ты ошибся?"))
	L.append(C._l("denis", "soft", "В порядке событий — возможно. Но я не хочу подгонять память под бумагу. И бумагу под память тоже."))
	L.append(C._choice("Что важно вытащить из его памяти?", [
		C._opt("fact", "«Что именно ты видел в тот вечер?»", "fact", "fact", [], "", true),
		C._opt("support", "«Ты скучаешь по сцене?»", "support", "support", [C._trust("denis", 1)], "Денис улыбается, но не поднимает глаз."),
		C._opt("press", "«Тебя не подговаривали так сказать?»", "press", "press", [C._trust("denis", -1)], "Денис резко выпрямляется."),
	], {"timeout": "fact"}))
	L.append(C._label("fact"))
	L.append(C._l("denis", "neutral", "Стул у левого края. Боковой свет. В зале были трое. Это я помню."))
	L.append(C._l("egor", "neutral", "А кто вошёл после вашего выхода?"))
	L.append(C._l("denis", "neutral", "Не знаю. Я уже ушёл. Если в журнале есть другие фамилии, это не мои свидетели."))
	L.append(C._goto("merge"))
	L.append(C._label("support"))
	L.append(C._l("denis", "soft", "Скучаю. Я не актёр. Я просто приходил, когда было куда."))
	L.append(C._l("egor", "neutral", "Значит, было куда."))
	L.append(C._l("denis", "soft", "Было."))
	L.append(C._goto("merge"))
	L.append(C._label("press"))
	L.append(C._l("denis", "serious", "Меня не подговаривали. Я сам пришёл. И сам ушёл."))
	L.append(C._l("egor", "neutral", "Кажется, я только что потерял свидетеля."))
	L.append(C._label("merge"))
	L.append(C._l("denis", "neutral", "Для бумаги я смогу повторить только то, что видел сам. Про тех, кто пришёл позже, спрашивай в журнале."))
	L.append(C._n("Он уходит за кулисы. Я записываю отдельно: «Денис помнит троих в зале и боковой свет; после своего ухода ничего не видел»."))
	return C._scene("stage", "Сцена · день", ["egor", "denis"], L)


static func _pavel_d4() -> Dictionary:
	var L: Array = []
	L.append(C._n("Павел сидит на верстаке. В руках — отвёртка, которую он не крутит."))
	L.append(C._l("egor", "neutral", "В журнале работы написано, что проверка была до акта. Но в акте дата раньше."))
	L.append(C._l("pavel", "neutral", "Так бывает, когда бумаги догоняют работу."))
	L.append(C._l("egor", "neutral", "Здесь работа догнала бумаги или бумаги работу?"))
	L.append(C._l("pavel", "neutral", "Я сводил журнал. Мне сказали привести записи в соответствие с актом."))
	L.append(C._l("egor", "neutral", "Ты проверил, что работа действительно закончена к этой дате?"))
	L.append(C._l("pavel", "serious", "Нет. Я видел, что часть проверки ещё не сделана. Решил, что подрядчик закончит и бумаги просто догонят работу."))
	L.append(C._l("egor", "neutral", "А если не доделал?"))
	L.append(C._l("pavel", "serious", "Тогда это уже не «потом». Тогда это на мне тоже."))
	L.append(C._choice("Павел смотрит на отвёртку.", [
		C._opt("guilt", "«Ты думаешь о Нестерове?»", "empathy", "guilt", [C._trust("pavel", 1)], "Павел сжимает отвёртку."),
		C._opt("fact", "«Мне нужна копия журнала.»", "fact", "fact", [], "", true),
		C._opt("press", "«Ты понимал, что подписываешь чужую ложь?»", "press", "press", [C._trust("pavel", -1)], "Павел откладывает отвёртку."),
	], {"timeout": "fact"}))
	L.append(C._label("guilt"))
	L.append(C._l("pavel", "soft", "Он бы остановил работу и заставил перепроверить. А я переписал строки."))
	L.append(C._l("egor", "neutral", "Поэтому ты и хранишь копию."))
	L.append(C._l("pavel", "neutral", "Поэтому."))
	L.append(C._goto("give"))
	L.append(C._label("fact"))
	L.append(C._l("pavel", "neutral", "Копия есть. В ней видно время первоначальной записи и время поздней правки. Но по одному листу нельзя понять, кто распорядился её сделать."))
	L.append(C._goto("give"))
	L.append(C._label("press"))
	L.append(C._l("pavel", "serious", "Акт я не подписывал. Я сводил журнал — и переписал строки. Разница есть, но от ответственности она не освобождает."))
	L.append(C._l("egor", "neutral", "Для него — есть. Для Нестерова — уже нет."))
	L.append(C._l("pavel", "soft", "На, сам читай."))
	L.append(C._goto("give"))
	L.append(C._label("give"))
	L.append(C._n("Он отдаёт листок. Руки у него сухие и очень тёплые."))
	L.append(C._l("egor", "neutral", "Это не просто опечатка в дате. Из-за неё кажется, будто проверка была закончена раньше, чем на самом деле."))
	L.append(C._l("pavel", "serious", "Понимаю. Но не проси меня назвать того, кто приказал. Я этого не слышал."))
	L.append(C._n("Я убираю листок в папку. Павел снова берёт отвёртку."))
	return C._scene("corridor", "Мастерская", ["egor", "pavel"], L)


static func _gushchin_d4() -> Dictionary:
	var L: Array = []
	L.append(C._n("Гущин сидит за постом. На столе — журнал, кружка и связка ключей."))
	L.append(C._l("egor", "neutral", "Вы говорили, что в октябре приходила внешняя группа?"))
	L.append(C._l("gushchin", "neutral", "По журналу — девятнадцатого октября. Приходила внешняя группа. Я записал организацию и время. Один попросил не вносить его фамилию."))
	L.append(C._l("egor", "neutral", "Вы согласились?"))
	L.append(C._l("gushchin", "neutral", "В журнале осталась организация, но не его фамилия. Тогда мне показалось, что это обычная просьба представителя группы."))
	L.append(C._choice("Гущин крутит ключи на связке.", [
		C._opt("fact", "«Что ещё было в журнале?»", "fact", "fact", [], "", true),
		C._opt("empathy", "«Вы не хотите в это лезть. Понимаю.»", "empathy", "empathy", [C._trust("gushchin", 1)], "Гущин чуть расслабляет плечи."),
		C._opt("press", "«Вы обязаны были записать фамилию.»", "press", "press", [C._trust("gushchin", -1)], "Гущин перестаёт крутить ключи."),
	], {"timeout": "fact"}))
	L.append(C._label("fact"))
	L.append(C._l("gushchin", "neutral", "Время и организацию. Всё, что я тогда внёс. Фамилии одного человека в журнале нет."))
	L.append(C._goto("merge"))
	L.append(C._label("empathy"))
	L.append(C._l("gushchin", "soft", "Не хочу. У меня пенсия через год. Мне только без ЧП дожить."))
	L.append(C._l("egor", "neutral", "Понимаю."))
	L.append(C._goto("merge"))
	L.append(C._label("press"))
	L.append(C._l("gushchin", "serious", "Обязан. Только я не полиция. И вы не следователь."))
	L.append(C._goto("merge"))
	L.append(C._label("merge"))
	L.append(C._l("egor", "neutral", "Вы помните его лицо или хотя бы должность?"))
	L.append(C._l("gushchin", "neutral", "Лицо — смутно. Имя не назвал. Чистов? Не знаю. Не буду гадать."))
	L.append(C._l("egor", "neutral", "Спасибо."))
	L.append(C._l("gushchin", "neutral", "И это... если спросят — я тебе ничего не говорил. Я просто журнал вёл."))
	return C._scene("entrance", "Пост охраны", ["egor", "gushchin"], L)


# ---------- день 5 ----------

static func _viktor_d5() -> Dictionary:
	var L: Array = []
	L.append(C._l("egor", "neutral", "Вы написали, что спектакль не состоялся."))
	L.append(C._l("viktor", "neutral", "Публичная премьера не состоялась."))
	L.append(C._l("egor", "neutral", "Но закрытый прогон был."))
	L.append(C._l("viktor", "neutral", "Да. Это разные вещи. Я считал, что сводка это различает."))
	L.append(C._l("egor", "neutral", "А частный осмотр после прогона?"))
	L.append(C._l("viktor", "neutral", "Какой осмотр?"))
	L.append(C._n("Я показываю лист доступа."))
	L.append(C._l("viktor", "serious", "Это не мой документ. Я не знал, что после прогона в здание заходили люди по административному пропуску. И не подписывал."))
	L.append(C._l("egor", "neutral", "Вы не знали, что после нас кто-то оставался?"))
	L.append(C._l("viktor", "neutral", "Нет. И не буду говорить, что знал, только потому, что теперь это кажется важным."))
	L.append(C._choice("Виктор смотрит на папку с пьесой.", [
		C._opt("play", "«Расскажите, что было во втором акте.»", "empathy", "play", [C._trust("viktor", 1)], ""),
		C._opt("fact", "«Кто решил играть только первый акт?»", "fact", "fact", [], "", true),
		C._opt("press", "«Вы просто не хотели в это влезать.»", "press", "press", [C._trust("viktor", -1)], "Виктор медленно закрывает папку."),
	], {"timeout": "fact"}))
	L.append(C._label("play"))
	L.append(C._l("viktor", "soft", "Там было утро после продажи. Дом стоит. Сын не ушёл. Мать не подписала. Они разговаривают — впервые за всю пьесу."))
	L.append(C._l("egor", "neutral", "И чем заканчивается?"))
	L.append(C._l("viktor", "soft", "Ничем. Он не окончен. Поэтому его и не играли."))
	L.append(C._goto("merge"))
	L.append(C._label("fact"))
	L.append(C._l("viktor", "neutral", "Никто не решал. После отмены премьеры играть его было не для кого. Администрация сказала: довольно."))
	L.append(C._l("egor", "neutral", "И вы согласились."))
	L.append(C._l("viktor", "serious", "Я устал спорить."))
	L.append(C._goto("merge"))
	L.append(C._label("press"))
	L.append(C._l("viktor", "serious", "Я не хотел. Я не умею воевать с теми, кто держит ключи. И вы, если доживёте до моих лет, тоже не захотите."))
	L.append(C._l("egor", "neutral", "Может быть. Но пока я не он."))
	L.append(C._label("merge"))
	L.append(C._l("viktor", "soft", "Если найдёте экземпляр — прочитайте. Это не улика. Это всё, что осталось."))
	L.append(C._n("Он встаёт и уходит к окну. Я остаюсь с листом доступа в руке."))
	return C._scene("stage", "Сцена · день", ["egor", "viktor"], L)


static func _elena_d5() -> Dictionary:
	var L: Array = []
	L.append(C._n("Музейная комната. Елена перебирает программки. На столе — тонкая папка."))
	L.append(C._l("elena", "neutral", "Корнеев отказался подписывать итоговый акт ремонта. Он видел расхождения."))
	L.append(C._l("egor", "neutral", "Вы можете это подтвердить?"))
	L.append(C._l("elena", "serious", "Подтвердить — да. Отдать личное — нет."))
	L.append(C._n("Она кладёт на стол копию служебного письма и старый план."))
	L.append(C._l("elena", "neutral", "Вот письмо. Вот план. За стендом объявлений в коридоре — кассовое помещение. Дверь там, где по плану."))
	L.append(C._l("egor", "neutral", "Почему вы показываете это мне?"))
	L.append(C._l("elena", "soft", "Потому что вы спросили. И потому что я устала молчать."))
	L.append(C._l("egor", "neutral", "Вы после его ухода хоть что-нибудь о нём слышали?"))
	L.append(C._l("elena", "serious", "Почему спрашиваешь?"))
	L.append(C._l("egor", "neutral", "Не адрес. Я не собираюсь его искать. Просто хочу понять: он тогда был жив?"))
	L.append(C._l("elena", "serious", "Он просил не передавать его контакты. И я не собираюсь это нарушать."))
	L.append(C._choice("Елена убирает папку. Но не уходит.", [
		C._opt("gentle", "«Я не прошу контакты. Скажите только: он был жив?»", "empathy", "gentle", [C._trust("elena", 1), C._flag("elena_trust", true), {"type": "evidence", "id": "KORNEEV-POST-0211"}], "", true),
		C._opt("harsh", "«Мне нужен его адрес. Это для проверки.»", "press", "harsh", [C._trust("elena", -1), C._flag("elena_offended", true)], "Елена закрывает папку."),
	], {"timeout": "gentle"}))
	L.append(C._label("gentle"))
	L.append(C._n("Она молчит. Потом достаёт из личной папки открытку и конверт со штемпелем 02.11.2026."))
	L.append(C._l("elena", "soft", "Это пришло после того, как он ушёл. Почерк его. И он упомянул вещь, о которой знали только мы двое."))
	L.append(C._l("egor", "neutral", "Почему вы никому не сказали?"))
	L.append(C._l("elena", "neutral", "Потому что он попросил не говорить. И потому что впервые за долгое время кто-то попросил меня не решать за него, что ему нужно."))
	L.append(C._l("elena", "serious", "Адреса я не покажу. Дату — запишите."))
	L.append(C._goto("merge"))
	L.append(C._label("harsh"))
	L.append(C._l("elena", "serious", "Я не собираюсь это нарушать."))
	L.append(C._l("egor", "neutral", "Я не пытаюсь вас заставить."))
	L.append(C._l("elena", "neutral", "Пытаетесь. Просто вежливо."))
	L.append(C._label("merge"))
	L.append(C._n("Она убирает папку в ящик. Разговор окончен."))
	return C._scene("office", "Музейная комната", ["egor", "elena"], L)


static func _lvov_d5() -> Dictionary:
	var L: Array = []
	L.append(C._n("Бухгалтерия. Лев перелистывает реестр, будто не замечает меня."))
	L.append(C._l("lvov", "neutral", "Я подписал получение запечатанного конверта. Позже выяснилось, что внутри были документы."))
	L.append(C._l("egor", "neutral", "Что именно вы подписывали?"))
	L.append(C._l("lvov", "neutral", "Квитанцию. Время, вес, номер. Не содержимое."))
	L.append(C._l("egor", "neutral", "Вы знали, что в конверте?"))
	L.append(C._l("lvov", "serious", "Нет. И это самое неприятное."))
	L.append(C._choice("Лев поправляет очки.", [
		C._opt("fact", "«Что ещё было в конверте, кроме бумаг?»", "fact", "fact", [], "", true),
		C._opt("empathy", "«Вы боитесь, что подпись сделает вас соучастником?»", "empathy", "empathy", [C._trust("lvov", 1)], "Лев отводит взгляд."),
		C._opt("press", "«Вы понимали, что подписываете что-то незаконное?»", "press", "press", [C._trust("lvov", -1)], "Лев захлопывает реестр."),
	], {"timeout": "fact"}))
	L.append(C._label("fact"))
	L.append(C._l("lvov", "neutral", "Бумаги. Печать. Больше ничего, что я мог бы подтвердить."))
	L.append(C._goto("merge"))
	L.append(C._label("empathy"))
	L.append(C._l("lvov", "soft", "Боюсь. Я тридцать лет подписываю бумаги и впервые не знаю, за что."))
	L.append(C._l("egor", "neutral", "Поэтому у вас есть копия."))
	L.append(C._l("lvov", "neutral", "Поэтому."))
	L.append(C._goto("merge"))
	L.append(C._label("press"))
	L.append(C._l("lvov", "serious", "Я не знал, что внутри. И не подписывал содержимое."))
	L.append(C._l("egor", "neutral", "Но конверт приняли вы."))
	L.append(C._l("lvov", "neutral", "Принял. И копию оставил. Вот квитанция."))
	L.append(C._label("merge"))
	L.append(C._l("lvov", "neutral", "Есть копия части финансового пакета. Отдам только её — остальное не моё."))
	L.append(C._l("lvov", "serious", "Подпись подтверждает получение. Что в конверте и верны ли цифры — нет. Вот квитанция: время, вес."))
	L.append(C._n("Он кладёт на стойку затрёпанный листок."))
	return C._scene("office", "Бухгалтерия", ["egor", "lvov"], L)


static func _marina_d5() -> Dictionary:
	var L: Array = []
	L.append(C._l("egor", "serious", "В журнале сканирования семь страниц: титул 01 и приложения 02–07. В копии, которую вы мне передали, только 02–07."))
	L.append(C._l("marina", "neutral", "Там мог быть другой комплект."))
	L.append(C._l("egor", "serious", "Ведомость выдачи подтверждает, что полный комплект передали вам на сверку."))
	L.append(C._l("marina", "neutral", "Я не помню каждый документ, который проходил через кабинет."))
	L.append(C._l("egor", "serious", "Сканирование прошло под вашей учётной записью."))
	L.append(C._l("marina", "serious", "Это не значит, что вы знаете, кто сидел за компьютером."))
	L.append(C._l("egor", "neutral", "Верно. Но вы передали мне неполную копию и сказали, что это всё."))
	L.append(C._l("marina", "neutral", "Это всё, что я вам передала."))
	L.append(C._l("egor", "serious", "Где титульный лист 01?"))
	L.append(C._l("marina", "serious", "Я не буду обсуждать внутренние документы без Воронцова."))
	L.append(C._n("Она переводит взгляд на коробки и выравнивает угол бирки."))
	L.append(C._choice("Она не смотрит на меня.", [
		C._opt("fact", "«Семь страниц. Шесть в копии. Ваша учётная запись.»", "fact", "fact", [], "", true),
		C._opt("empathy", "«Вы боитесь за работу?»", "empathy", "empathy", [C._trust("marina", 1)], ""),
		C._opt("press", "«Вы знали, что я не подписывал. И молчали.»", "press", "press", [C._trust("marina", -1)], "Марина сильнее сжимает край бирки."),
	], {"timeout": "fact"}))
	L.append(C._label("fact"))
	L.append(C._l("marina", "neutral", "Тогда вам не нужен мой ответ."))
	L.append(C._l("egor", "neutral", "Нужен. Просто скажите, что вы не уничтожали лист."))
	L.append(C._l("marina", "neutral", "Я не уничтожала лист."))
	L.append(C._l("egor", "neutral", "Она ответила на другой вопрос. И я это услышал."))
	L.append(C._goto("merge"))
	L.append(C._label("empathy"))
	L.append(C._l("marina", "soft", "У меня мать. И работа, которую я делала двадцать лет. Вы хотите, чтобы я за одну неделю поставила на них крест?"))
	L.append(C._l("egor", "neutral", "Я хочу, чтобы вы сказали правду."))
	L.append(C._l("marina", "serious", "Правда не всегда кормит."))
	L.append(C._goto("merge"))
	L.append(C._label("press"))
	L.append(C._l("marina", "serious", "Я знаю только то, что вижу. А вижу я человека, который уже решил, что я виновата."))
	L.append(C._l("egor", "neutral", "Я ничего не решил. Я спрашиваю."))
	L.append(C._l("marina", "neutral", "Тогда спросите себя, почему вы всё ещё здесь."))
	L.append(C._label("merge"))
	L.append(C._l("egor", "neutral", "Я не уйду."))
	L.append(C._l("marina", "neutral", "Я знаю."))
	L.append(C._n("Она отворачивается к коробкам."))
	return C._scene("archive", "Архивная · день", ["egor", "marina"], L)


# ---------- день 6 ----------

static func _vorontsov_d6(state: UAState) -> Dictionary:
	var L: Array = []
	var rec: String = str(state.get_flag("rec_action", ""))
	var recording: bool = rec == "alina" or rec == "notes" or state.has_flag("alina_copy")
	L.append(C._l("vorontsov", "neutral", "Вы продолжаете работать с пакетом, хотя ваш договор практически закрыт."))
	L.append(C._l("egor", "neutral", "Потому что в нём моя подпись под тем, чего я не принимал."))
	L.append(C._l("vorontsov", "neutral", "Есть предварительная и итоговая формы. Вы могли не заметить, что подписываете."))
	L.append(C._l("egor", "serious", "Я подписывал получение ключа. Вот моя подпись. А вот подпись под приёмом всего архива. Я её не ставил."))
	L.append(C._l("vorontsov", "neutral", "Внешнее сходство подписи ещё не устанавливает происхождение документа."))
	L.append(C._l("egor", "serious", "В журнале версий есть запись от двадцать пятого: вы утвердили INV-CLOSE-28-B со статусом полного приёма. Сам файл DA-07-R зарегистрирован только двадцать седьмого."))
	L.append(C._l("vorontsov", "neutral", "Я утвердил закрывающий лист INV-CLOSE-28-B. Сборку DA-07-R завершили позже. Это разные административные действия."))
	L.append(C._l("egor", "serious", "Но двадцать пятого архив ещё не передали."))
	L.append(C._l("vorontsov", "neutral", "Физическая передача — отдельная процедура."))
	L.append(C._n("Он говорит ровно. Не повышает голос. Просто ждёт, когда я устану."))
	var opts: Array = [
		C._opt("fact", "«Вы знали, что я не принимал комплект?»", "fact", "fact", [], "", true),
		C._opt("press", "«В предварительной форме я уже был хранителем. Это тоже формальность?»", "press", "press", [], ""),
		C._opt("empathy", "«Вы хотите закрыть смену. Но чужое я подписать не могу.»", "empathy", "empathy", [], ""),
	]
	if recording:
		opts.append(C._opt("recording", "«У меня есть запись вашего разговора с Чистовым.»", "bluff", "recording", [], "Воронцов впервые смотрит прямо в глаза."))
	L.append(C._choice("О чём спросить?", opts, {"timeout": "fact"}))
	L.append(C._label("fact"))
	L.append(C._l("vorontsov", "neutral", "Я знал, что у вас были вопросы к отдельным листам. Я не знал, что вы откажетесь от всей процедуры."))
	L.append(C._goto("continue"))
	L.append(C._label("press"))
	L.append(C._l("vorontsov", "neutral", "В предварительной форме вы указаны как планируемый хранитель. Это не приём."))
	L.append(C._l("egor", "serious", "Планируемый — кем? Я на тот момент ещё не был трудоустроен."))
	L.append(C._l("vorontsov", "neutral", "Форму готовили заранее. Я не вижу здесь подлога."))
	L.append(C._goto("continue"))
	L.append(C._label("empathy"))
	L.append(C._l("vorontsov", "soft", "Тогда у нас общая проблема. Я не могу закрыть смену без подписи."))
	L.append(C._l("egor", "neutral", "Значит, проблема не во мне."))
	L.append(C._goto("continue"))
	L.append(C._label("recording"))
	L.append(C._l("vorontsov", "serious", "Разговор — не документ. Там про пакеты и про плановую строку. Кто снимал — я не знаю."))
	L.append(C._l("egor", "serious", "Зато я знаю, что вы обсуждали временного работника до того, как я увидел эту форму."))
	L.append(C._l("vorontsov", "neutral", "И что это меняет?"))
	L.append(C._l("egor", "neutral", "Пока — только то, что я не всё придумал."))
	L.append(C._label("continue"))
	L.append(C._l("vorontsov", "neutral", "Вы понимаете, что подобные заявления задерживают передачу?"))
	L.append(C._l("egor", "neutral", "Да. Поэтому я и говорю об этом до передачи."))
	L.append(C._l("vorontsov", "neutral", "Вы можете получить оплату и не превращать временную работу в спор."))
	L.append(C._l("egor", "neutral", "Я не превращал. Я просто не хочу, чтобы мне приписали чужую коробку."))
	L.append(C._l("vorontsov", "soft", "Вы хотите быть правым. Я понимаю. Но правым быть неудобно."))
	L.append(C._n("Он не угрожает. Он просто даёт мне время, которого у меня нет."))
	return C._scene("foyer", "Фойе · площадка передачи", ["egor", "vorontsov"], L)


static func _chistov_d6() -> Dictionary:
	var L: Array = []
	L.append(C._n("Чистов упаковывает возвратную тару. Рядом с ним — коробки с новыми бирками."))
	L.append(C._l("chistov", "soft", "Материалы хорошие. Не переживайте."))
	L.append(C._n("Он смотрит на мои руки. Не на глаза. На руки."))
	L.append(C._l("chistov", "neutral", "Телефон не потеряли?"))
	L.append(C._l("egor", "neutral", "Нет."))
	L.append(C._l("chistov", "soft", "Это хорошо. Сейчас всё теряется."))
	L.append(C._choice("Он улыбается одними губами.", [
		C._opt("fact", "«Вы были в театре двадцать четвёртого.»", "fact", "fact", [], "", true),
		C._opt("empathy", "«Вы просто делаете работу. Я тоже.»", "empathy", "empathy", [], ""),
		C._opt("press", "«Это вы послали тех двоих?»", "press", "press", [], "Улыбка Чистова становится тоньше."),
	], {"timeout": "fact"}))
	L.append(C._label("fact"))
	L.append(C._l("chistov", "neutral", "Я много где был по работе. Двадцать четвёртое — не самый интересный день."))
	L.append(C._goto("merge"))
	L.append(C._label("empathy"))
	L.append(C._l("chistov", "soft", "Вот именно. Только у меня работа такая, что за неё не благодарят."))
	L.append(C._goto("merge"))
	L.append(C._label("press"))
	L.append(C._l("chistov", "soft", "Я не знаю, о чём вы. И вам не советую знать."))
	L.append(C._goto("merge"))
	L.append(C._label("merge"))
	L.append(C._l("chistov", "neutral", "Удачи, Егор. Не подписывайте лишнего."))
	L.append(C._n("Он берёт коробку и уходит к выходу. Я смотрю на его руки — чистые, без перчаток."))
	return C._scene("foyer", "Фойе · площадка передачи", ["egor", "chistov"], L)


# ---------- день 7 ----------

static func _marina_d7() -> Dictionary:
	var L: Array = []
	L.append(C._l("egor", "neutral", "Вы могли хотя бы сказать, что в ведомости уже стояло моё имя."))
	L.append(C._l("marina", "serious", "Я не собираюсь обсуждать это так, будто вы уже всё доказали."))
	L.append(C._l("egor", "serious", "Я доказал, что не подписывал приём полного архива. И что копия, которую вы дали, неполная."))
	L.append(C._l("marina", "neutral", "Тогда передайте это официально."))
	L.append(C._l("egor", "serious", "Вы знали, что в копии нет титульного листа 01."))
	L.append(C._l("marina", "serious", "Вы не знаете, что я знала."))
	L.append(C._choice("Она уже держит сумку в руках.", [
		C._opt("fact", "«Семь страниц. Шесть в копии. Ваша учётная запись.»", "fact", "fact", [], "", true),
		C._opt("empathy", "«Я не хочу вас ломать. Я хочу уйти без чужой строки.»", "empathy", "empathy", [C._trust("marina", 1)], ""),
		C._opt("press", "«Тогда скажите, что знали.»", "press", "press", [C._trust("marina", -1)], "Марина крепче сжимает ручку сумки."),
	], {"timeout": "fact"}))
	L.append(C._label("fact"))
	L.append(C._l("marina", "neutral", "Тогда у вас есть всё, чтобы не спрашивать меня."))
	L.append(C._goto("merge"))
	L.append(C._label("empathy"))
	L.append(C._l("marina", "neutral", "Тогда уходите. Без строки."))
	L.append(C._n("Она уже отворачивается, но останавливается."))
	L.append(C._l("marina", "soft", "И не подписывайте у него в кабинете. Подпишите там, где есть свидетели."))
	L.append(C._l("egor", "neutral", "Она не просит прощения. Она впервые говорит со мной как с человеком."))
	L.append(C._goto("merge"))
	L.append(C._label("press"))
	L.append(C._l("marina", "serious", "Я скажу только то, что уже сказала."))
	L.append(C._l("egor", "neutral", "Вы даже сейчас выбираете, что удобнее."))
	L.append(C._label("merge"))
	L.append(C._l("egor", "neutral", "Вы могли хотя бы показать лист."))
	L.append(C._l("marina", "neutral", "Вы уже передали свои материалы. Дальше разбирайтесь с теми, кто принимает решения."))
	L.append(C._n("Она убирает папку в сумку и переводит взгляд на коробки. Выравнивает край бирки."))
	return C._scene("foyer", "Приёмная временного хранения", ["egor", "marina"], L)


static func _vorontsov_d7() -> Dictionary:
	var L: Array = []
	L.append(C._l("vorontsov", "neutral", "Вы можете получить оплату и не превращать временную работу в спор."))
	L.append(C._l("egor", "neutral", "Я не превращал. Я просто не хочу, чтобы мне приписали чужую коробку."))
	L.append(C._l("vorontsov", "serious", "Тогда подпишите новую ведомость — или объяснитесь с теми, кто будет проверять."))
	L.append(C._n("Он впервые раздражается. Голос не повышает."))
	L.append(C._choice("Он ждёт, что я возьму ручку.", [
		C._opt("fact", "«Завтра я приду не подписывать. Я приду говорить.»", "fact", "fact", [], "", true),
		C._opt("empathy", "«Вы ведь тоже хотели, чтобы театр просто работал.»", "empathy", "empathy", [], ""),
		C._opt("press", "«Вы уже знаете, что я не подпишу.»", "press", "press", [], ""),
	], {"timeout": "fact"}))
	L.append(C._label("fact"))
	L.append(C._l("vorontsov", "neutral", "Приходите. В двенадцать. Я оставлю вам время."))
	L.append(C._goto("merge"))
	L.append(C._label("empathy"))
	L.append(C._l("vorontsov", "neutral", "Театр не работает. Театр выживает. Разница в том, кто платит."))
	L.append(C._goto("merge"))
	L.append(C._label("press"))
	L.append(C._l("vorontsov", "neutral", "Я знаю, что вы упрямы. Это не одно и то же."))
	L.append(C._label("merge"))
	L.append(C._l("egor", "neutral", "До завтра."))
	L.append(C._l("vorontsov", "neutral", "До завтра, Егор."))
	L.append(C._n("Он уходит первым. Я остаюсь один среди коробок."))
	return C._scene("foyer", "Приёмная временного хранения", ["egor", "vorontsov"], L)


# ---------- Алина, Тамара, Надежда: личные сцены ----------

static func _alina_d3(state: UAState) -> Dictionary:
	var L: Array = []
	var has_copy: bool = state.has_flag("alina_copy") or str(state.get_flag("rec_action", "")) == "alina"
	L.append(C._n("Алина ждёт у гардероба. В руках — термос и мой шарф."))
	L.append(C._l("alina", "neutral", "Документы, адрес, зарядка, деньги — всё с собой?"))
	L.append(C._l("egor", "neutral", "Всё. Ты правда приехала."))
	L.append(C._l("alina", "serious", "Ты вчера не всё рассказал. Я хочу знать, с кем ты здесь говоришь."))
	L.append(C._l("egor", "neutral", "С Мариной. Она дала копию. Неполную."))
	if has_copy:
		L.append(C._l("alina", "neutral", "А запись? Она у меня. Я не смотрела."))
		L.append(C._l("egor", "soft", "Спасибо. Пусть пока побудет у тебя."))
	else:
		L.append(C._l("alina", "serious", "А запись?"))
		L.append(C._l("egor", "neutral", "Записи больше нет. Только то, что я помню."))
		L.append(C._l("alina", "soft", "Тогда помни осторожнее."))
	if has_copy:
		L.append(C._choice("Что попросить у Алины?", [
			C._opt("save", "«Сохрани копию. И никому не показывай.»", "fact", "save", [], "", true),
			C._opt("truth", "«Мне страшно. Но я хочу дойти до конца.»", "empathy", "truth", [C._trust("alina", 1)], ""),
			C._opt("brave", "«Всё под контролем. Не переживай.»", "bluff", "brave", [C._trust("alina", -1)], "Алина смотрит на меня так, будто я только что соврал."),
		], {"timeout": "save"}))
	else:
		L.append(C._choice("Что сказать Алине?", [
			C._opt("truth", "«Мне страшно. Но я хочу дойти до конца.»", "empathy", "truth", [C._trust("alina", 1)], "", true),
			C._opt("ask", "«Побудь рядом до вечера. Мне так спокойнее.»", "support", "ask", [C._trust("alina", 1)], ""),
			C._opt("brave", "«Всё под контролем. Не переживай.»", "bluff", "brave", [C._trust("alina", -1)], "Алина смотрит на меня так, будто я только что соврал."),
		], {"timeout": "truth"}))
	L.append(C._label("save"))
	L.append(C._l("alina", "soft", "Хорошо. Но если станет совсем плохо — ты скажешь мне. Не будешь геройствовать молча."))
	L.append(C._l("egor", "neutral", "Скажу."))
	L.append(C._goto("merge"))
	L.append(C._label("truth"))
	L.append(C._l("alina", "soft", "Спасибо, что сказал честно. Тогда и я скажу: я боюсь. Но я рядом."))
	L.append(C._l("egor", "soft", "Рядом."))
	L.append(C._goto("merge"))
	L.append(C._label("ask"))
	L.append(C._l("alina", "soft", "Я побуду. Только не заставляй меня сидеть тут до ночи."))
	L.append(C._l("egor", "neutral", "До вечера. Обещаю."))
	L.append(C._goto("merge"))
	L.append(C._label("brave"))
	L.append(C._l("alina", "serious", "Не надо со мной так. Я не ребенок."))
	L.append(C._l("egor", "neutral", "Прости."))
	L.append(C._label("merge"))
	L.append(C._n("Она поправляет мне шарф. Я иду к лестнице."))
	return C._scene("entrance", "Вестибюль · гардероб", ["egor", "alina"], L)


static func _tamara_d4() -> Dictionary:
	var L: Array = []
	L.append(C._n("Кухня. Тамара Петровна ставит передо мной тарелку."))
	L.append(C._l("tamara", "neutral", "Ешь хоть немного. За эту неделю ты почти всё оставляешь нетронутым, а день ещё длинный."))
	L.append(C._l("egor", "neutral", "Спасибо. Я не голоден."))
	L.append(C._l("tamara", "serious", "Это не ответ. Ешь."))
	L.append(C._n("Я беру ложку. Она садится напротив."))
	L.append(C._l("tamara", "neutral", "Воронцов сказал, расчёт будет после передачи. Все ждут."))
	L.append(C._l("egor", "neutral", "А если передача задержится?"))
	L.append(C._l("tamara", "serious", "Тогда у людей декабрь без денег. Ты ведь там что-то выясняешь. Я не спрашиваю, что. Я одно скажу: тут работают люди. Не все виноваты, что наверху решили."))
	L.append(C._choice("Она смотрит на меня поверх чашки.", [
		C._opt("promise", "«Я постараюсь разобраться, почему задерживают расчёт.»", "support", "promise", [C._trust("tamara", 1)], "", true),
		C._opt("ask", "«Вы знаете, что в архиве не хватает двух листов?»", "fact", "ask", [], ""),
		C._opt("silent", "«Я не знаю, чем это закончится.»", "silent", "silent", [C._trust("tamara", -1)], ""),
	], {"timeout": "promise"}))
	L.append(C._label("promise"))
	L.append(C._l("tamara", "soft", "Вот это можешь. Только не обещай, что решишь за Воронцова."))
	L.append(C._l("egor", "neutral", "Хорошо."))
	L.append(C._goto("merge"))
	L.append(C._label("ask"))
	L.append(C._l("tamara", "neutral", "Я в бумагах не разбираюсь. Я знаю, что если передача встанет — расчёт отложат."))
	L.append(C._l("egor", "neutral", "Значит, вы всё понимаете."))
	L.append(C._l("tamara", "serious", "Я понимаю, что люди хотят есть. Остальное — не по моей части."))
	L.append(C._goto("merge"))
	L.append(C._label("silent"))
	L.append(C._l("tamara", "neutral", "Вот и я не знаю. Ешь."))
	L.append(C._label("merge"))
	L.append(C._n("Она накрывает крышкой контейнер и ставит его передо мной."))
	L.append(C._l("tamara", "soft", "Возьми с собой. И не геройствуй. Герои потом не едят."))
	return C._scene("kitchen", "Кухня", ["egor", "tamara"], L)


static func _nadezhda_d4() -> Dictionary:
	var L: Array = []
	L.append(C._n("Надежда Григорьевна моет пол у стены. Ведро и швабра — как всегда."))
	L.append(C._l("egor", "neutral", "Вы давно здесь работаете?"))
	L.append(C._l("nadezhda", "neutral", "Двадцать второй год в этом здании. При трёх директорах."))
	L.append(C._l("egor", "neutral", "И не боитесь, что театр закроют?"))
	L.append(C._l("nadezhda", "serious", "Боюсь. Только не театра. Я боюсь, что скажут: «Надежда, ты тут последняя, подпиши»."))
	L.append(C._l("egor", "neutral", "Вас тоже просили подписать?"))
	L.append(C._l("nadezhda", "neutral", "Мне дали акт уборки в конце смены. Я подписала, что мой участок убран. Технические приложения к нему я не видела."))
	L.append(C._choice("Она выжимает тряпку.", [
		C._opt("empathy", "«Я не хочу, чтобы вы из-за меня попали под проверку.»", "empathy", "empathy", [C._trust("nadezhda", 1)], "", true),
		C._opt("fact", "«Кто ещё подписывал такие акты?»", "fact", "fact", [], ""),
		C._opt("press", "«Вы понимаете, что ваша подпись тоже что-то значит?»", "press", "press", [C._trust("nadezhda", -1)], ""),
	], {"timeout": "empathy"}))
	L.append(C._label("empathy"))
	L.append(C._l("nadezhda", "soft", "Тогда не называй меня. Я тебе ничего не говорила."))
	L.append(C._l("egor", "neutral", "Не назову."))
	L.append(C._goto("merge"))
	L.append(C._label("fact"))
	L.append(C._l("nadezhda", "neutral", "Не знаю фамилий. Я видела только, что такие листы приносили и другим сменам. Кто именно и что подписывал — не спрашивала."))
	L.append(C._goto("merge"))
	L.append(C._label("press"))
	L.append(C._l("nadezhda", "serious", "Я двадцать два года сдаю уборку по журналу. Не надо делать вид, будто я не понимаю, что подпись значит."))
	L.append(C._l("egor", "neutral", "Простите."))
	L.append(C._label("merge"))
	L.append(C._l("nadezhda", "neutral", "Иди. И под ноги смотри, я помыла."))
	return C._scene("corridor", "Коридор", ["egor", "nadezhda"], L)
