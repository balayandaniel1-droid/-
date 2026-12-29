--!strict
-- The story: all stars went out, and the guardian of every world but Earth keeps one spark.
-- Bolt the robot tells it in short scenes, see client/World/Cinema. A line may hold %d: the number of sparks in the game.
export type Line = { en: string, ru: string }

local Story = {
	Intro = {
		{ en = "One night all the stars went out.", ru = "Однажды ночью погасли все звёзды." },
		{
			en = "Only %d sparks were left. The guardians hid them in distant worlds.",
			ru = "Осталось только %d искр. Стражи спрятали их в далёких мирах.",
		},
		{ en = "I am Bolt. I can fix rockets, but I cannot reach the lever.", ru = "Я Болт. Ракеты чинить умею, а до рычага не достаю." },
		{
			en = "So you fly! Bring the sparks, and we will light the First Star.",
			ru = "Так что летишь ты! Соберём искры и зажжём Первую Звезду.",
		},
	} :: { Line },
	Final = {
		{ en = "All %d sparks. Every single one.", ru = "Все %d искр. Ни одной не потеряли." },
		{ en = "Step back. No, better two steps.", ru = "Отойди на шаг. Нет, лучше на два." },
		{ en = "The stars are back! That was you.", ru = "Звёзды снова горят! Это твоя работа." },
		{ en = "One more flight? Just for fun.", ru = "Полетаем ещё? Просто так, для радости." },
	} :: { Line },
	-- on arrival: about the place, about the spark
	Worlds = {
		Moon = {
			{ en = "The Moon! There is more dust here than under my bed.", ru = "Луна! Пыли тут больше, чем у меня под кроватью." },
			{ en = "The guardian was waiting for us. Our first spark!", ru = "Страж ждал нас. Вот и первая искра!" },
		},
		Mars = {
			{ en = "Mars is hot, but parking is free.", ru = "Марс горячий, зато парковка бесплатная." },
			{ en = "The guardian checked the rocket and gave us the spark.", ru = "Страж осмотрел ракету и отдал искру." },
		},
		Crystal = {
			{ en = "Everything rings here. Even I ring a little.", ru = "Здесь всё звенит. Даже я немного звеню." },
			{ en = "The spark was hidden in the biggest crystal.", ru = "Искра пряталась в самом большом кристалле." },
		},
		Ice = {
			{ en = "Minus a hundred. Good thing I am made of metal.", ru = "Минус сто. Хорошо, что я железный." },
			{ en = "The spark froze into the ice. The guardian cut it out.", ru = "Искра вмёрзла в лёд, страж её вырубил." },
		},
		Golden = {
			{ en = "Do not try to bite the walls. I already did.", ru = "Не пытайся откусить стену. Я уже пробовал." },
			{ en = "The guardian does not need gold. Courage was enough.", ru = "Стражу не нужно золото. Хватило твоей смелости." },
		},
		Toxic = {
			{ en = "Do not sniff anything. I mean it.", ru = "Ничего не нюхай. Серьёзно." },
			{ en = "The spark shone at the bottom of the swamp.", ru = "Искра светилась на самом дне болота." },
		},
		Candy = {
			{ en = "The floor is a biscuit and the rain is syrup.", ru = "Пол из печенья, дождь из сиропа." },
			{ en = "The guardian almost ate the spark. Just in time!", ru = "Страж чуть не съел искру. Успели!" },
		},
		Coral = {
			{ en = "Rockets do not fly under water. This one does.", ru = "Под водой ракеты не летают. А эта летает." },
			{ en = "The guardian kept the spark in a shell.", ru = "Страж хранил искру в ракушке." },
		},
		Volcano = {
			{ en = "Plenty of sparks here. We need the special one.", ru = "Искр тут полно. Нам нужна одна, особенная." },
			{ en = "The guardian pulled it right out of the lava.", ru = "Страж достал её прямо из лавы." },
		},
		Jungle = {
			{ en = "Hear the drums? They are for us.", ru = "Слышишь барабаны? Это нас встречают." },
			{ en = "It lay in the temple for a thousand years.", ru = "Искра пролежала в храме тысячу лет." },
		},
		Mecha = {
			{ en = "My relatives! That one looks like my grandpa.", ru = "Мои родственники! Вон тот похож на дедушку." },
			{ en = "The guardian unscrewed the spark from its own chest.", ru = "Страж выкрутил искру из своей груди." },
		},
		Storm = {
			{ en = "An umbrella will not help. I checked.", ru = "Зонт не поможет, я проверял." },
			{ en = "The guardian caught a lightning bolt. The spark was inside.", ru = "Страж поймал молнию, а в ней была искра." },
		},
		Shadow = {
			{ en = "Dark. Stay close, I glow.", ru = "Темно. Держись рядом, я свечусь." },
			{ en = "The guardian of shadows was tired of the dark too.", ru = "Стражу теней темнота и самому надоела." },
		},
		Cloud = {
			{ en = "Step on the white parts only. Blue is the sky.", ru = "Наступай только на белое. Синее это небо." },
			{ en = "The guardian kept the spark above all the clouds.", ru = "Страж держал искру выше всех облаков." },
		},
		Ruby = {
			{ en = "Everything is red, and everything is expensive.", ru = "Всё красное, и всё дорогое." },
			{ en = "A million rubies and only one spark among them.", ru = "Миллион рубинов, и только одна искра среди них." },
		},
		Neon = {
			{ en = "A city where nobody sleeps. The signs are too bright.", ru = "Город, где никто не спит. Вывески мешают." },
			{ en = "The guardian switched off a sign and took the spark out.", ru = "Страж выключил вывеску и вынул из неё искру." },
		},
		Dragon = {
			{ en = "Whisper. The dragons are having a nap.", ru = "Говори шёпотом. У драконов тихий час." },
			{ en = "The spark lay in the nest, under the biggest egg.", ru = "Искра лежала в гнезде, под самым большим яйцом." },
		},
		Time = {
			{ en = "We arrived yesterday. Or tomorrow.", ru = "Мы прилетели вчера. Или завтра." },
			{ en = "The guardian knew you would come. It saw it a hundred times.", ru = "Страж знал про нас. Он видел это уже сто раз." },
		},
		Void = {
			{ en = "There is nothing here. And it is looking at us.", ru = "Здесь ничего нет. И это ничего смотрит на нас." },
			{ en = "The guardian let the spark go. My map ends here!", ru = "Страж отпустил искру. Дальше карты у меня нет!" },
		},
		Sakura = {
			{ en = "Off the map, and it smells of cherries.", ru = "Мы за краем карты, и тут пахнет вишней." },
			{ en = "The guardian bowed and held out the spark with both hands.", ru = "Страж поклонился и протянул искру двумя руками." },
		},
		Pirate = {
			{ en = "Pirate Bay. Hold on to your wallet.", ru = "Пиратская бухта. Держи кошелёк крепче." },
			{ en = "The captain lost the spark at dice. Fair and square!", ru = "Капитан проиграл искру в кости. Всё честно!" },
		},
		Spore = {
			{ en = "Mushrooms taller than houses. What a soup!", ru = "Грибы выше домов. Вот это будет суп!" },
			{ en = "The king of mushrooms had it under his cap.", ru = "Король грибов прятал искру под шляпкой." },
		},
		Toy = {
			{ en = "All made of bricks. Do not step on one!", ru = "Всё из кубиков. Только не наступи!" },
			{ en = "The spark was in the lowest box, as always.", ru = "Искра была в самой нижней коробке, как всегда." },
		},
		Phantom = {
			{ en = "The lighthouse shines. Its keeper left 300 years ago.", ru = "Маяк горит, а смотритель ушёл триста лет назад." },
			{ en = "The guardian kept the spark so that ships find home.", ru = "Страж берёг искру, чтобы корабли находили дорогу." },
		},
		Olympus = {
			{ en = "Gods live here. Wipe your feet.", ru = "Тут живут боги. Вытри ноги." },
			{ en = "Gods never share their fire. You are an exception.", ru = "Боги огнём не делятся. Для тебя сделали исключение." },
		},
		Circus = {
			{ en = "No tickets needed, today we are the show!", ru = "Билеты не нужны, сегодня мы артисты!" },
			{ en = "It was in the third of three hats.", ru = "Искра была в третьей шляпе из трёх." },
		},
		Aurora = {
			{ en = "The sky dances here every night.", ru = "Небо здесь танцует каждую ночь." },
			{ en = "The guardian took the spark from the edge of the lights.", ru = "Страж снял искру с самого края сияния." },
		},
		Quasar = {
			{ en = "It cannot get hotter. My paint is peeling.", ru = "Горячее не бывает. С меня уже краска слезла." },
			{ en = "The guardian eats stars. This one it saved for us.", ru = "Страж ест звёзды, а эту искру приберёг для нас." },
		},
		Origin = {
			{ en = "Here it is, the First Star. Cold and dark.", ru = "Вот она, Первая Звезда. Холодная и тёмная." },
			{ en = "The last spark! One more flight, to the very top.", ru = "Последняя искра! Остался один полёт, до самого верха." },
		},
	} :: { [string]: { Line } },
}

return Story
