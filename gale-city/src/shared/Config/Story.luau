--!strict
-- First chapter: Mira, who runs Kite Cabs, teaches the new driver. kind: what is counted, count: how much, coins: reward.
export type Task = { id: string, kind: string, count: number, coins: number, text: { [string]: string }, say: { [string]: string } }

return {
	{
		id = "drive",
		kind = "enter",
		count = 1,
		coins = 100,
		text = { en = "Get into your car", ru = "Сядь в свою машину" },
		say = {
			en = "Welcome to Gale City! I'm Mira, Kite Cabs is mine. That little Breeze over there is yours now. Hop in!",
			ru = "Добро пожаловать в Город ветров! Я Мира, хозяйка такси «Воздушный змей». Вон тот маленький «Бриз» теперь твой. Садись!",
		},
	},
	{
		id = "first",
		kind = "ride",
		count = 1,
		coins = 200,
		text = { en = "Take a taxi order and drive the passenger", ru = "Возьми заказ такси и довези пассажира" },
		say = {
			en = "Somebody is waiting already. Press Taxi, follow the yellow line and stop inside the circle.",
			ru = "Тебя уже ждут. Нажми «Такси», езжай по жёлтой линии и остановись в круге.",
		},
	},
	{
		id = "jump",
		kind = "jump",
		count = 1,
		coins = 250,
		text = { en = "Jump from a yellow ramp", ru = "Прыгни с жёлтого трамплина" },
		say = {
			en = "The wind likes brave people. There are ramps in Wind Field, right next to the turbines. Try one!",
			ru = "Ветер любит смелых. На Поле ветряков, рядом с турбинами, стоят трамплины. Попробуй!",
		},
	},
	{
		id = "three",
		kind = "ride",
		count = 3,
		coins = 400,
		text = { en = "Drive 3 more passengers", ru = "Довези ещё 3 пассажиров" },
		say = {
			en = "People talk about you! Be quick and don't bump into walls, then the pay gets better with every ride.",
			ru = "О тебе уже говорят! Вози быстро и не бейся о стены, тогда с каждой поездкой платят больше.",
		},
	},
	{
		id = "tune",
		kind = "upgrade",
		count = 2,
		coins = 350,
		text = { en = "Buy 2 upgrades in the garage", ru = "Купи 2 улучшения в гараже" },
		say = {
			en = "Time for some tuning. Open the garage, I'll give you a good price.",
			ru = "Пора заняться машиной. Открой гараж, для тебя цены хорошие.",
		},
	},
	{
		id = "parcel",
		kind = "parcel",
		count = 1,
		coins = 700,
		text = { en = "Deliver an urgent parcel", ru = "Доставь срочную посылку" },
		say = {
			en = "The lighthouse needs a new lamp before the storm. No time for speed limits, the patrol will not like that. Lose them!",
			ru = "Маяку нужна новая лампа до бури. Соблюдать скорость некогда, и патрулю это не понравится. Оторвись от него!",
		},
	},
	{
		id = "escape",
		kind = "escape",
		count = 2,
		coins = 800,
		text = { en = "Get away from the patrol 2 times", ru = "Оторвись от патруля 2 раза" },
		say = {
			en = "They still can't believe that you got away. Show them that it was no luck.",
			ru = "Они до сих пор не верят, что ты от них ушёл. Покажи, что это не везение.",
		},
	},
	{
		id = "second",
		kind = "car",
		count = 1,
		coins = 1500,
		text = { en = "Buy a second car", ru = "Купи вторую машину" },
		say = {
			en = "The bridge to the Upper City opens soon. The Breeze won't do there: get yourself something stronger.",
			ru = "Скоро откроют мост в Верхний город. «Бриза» там мало: возьми машину посильнее.",
		},
	},
	{
		id = "legend",
		kind = "ride",
		count = 15,
		coins = 3000,
		text = { en = "Drive 15 passengers", ru = "Довези 15 пассажиров" },
		say = {
			en = "One more step and the whole Old Harbour knows your name.",
			ru = "Ещё немного, и твоё имя узнает весь Старый порт.",
		},
	},
} :: { Task }
