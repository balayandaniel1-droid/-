--!strict
-- id: sound of the Creator Store made by Roblox itself or by the libraries it licenses for every game.
-- spare: file shipped with every Roblox client, played when the asset does not load. nil = silence.
-- tracks: music, one after another.
local FX = "rbxasset://sounds/"

export type Entry = { id: number?, tracks: { number }?, spare: string?, volume: number, speed: number?, looped: boolean? }

return {
	click = { id = 15675059323, spare = FX .. "volume_slider.ogg", volume = 0.45 },
	tab = { id = 17208408337, volume = 0.45 },
	open = { id = 15675012262, spare = FX .. "volume_slider.ogg", volume = 0.4 },
	coin = { id = 17208319162, spare = FX .. "volume_slider.ogg", volume = 0.45 },
	buy = { id = 17208380755, spare = FX .. "action_jump_land.mp3", volume = 0.6 },
	equip = { id = 17208323435, spare = FX .. "action_jump_land.mp3", volume = 0.55 },
	reward = { id = 9126073001, spare = FX .. "action_get_up.mp3", volume = 0.45 },
	error = { id = 17208353912, spare = FX .. "volume_slider.ogg", volume = 0.5 },
	door = { id = 17208323435, spare = FX .. "action_jump_land.mp3", volume = 0.5, speed = 0.7 },
	hit = { id = 12221984, spare = FX .. "impact_explosion_03.mp3", volume = 0.6 }, -- collide.wav
	land = { spare = FX .. "action_jump_land.mp3", volume = 0.8, speed = 0.7 },
	engine = { id = 12222095, spare = FX .. "action_falling.ogg", volume = 0.25, speed = 0.6, looped = true }, -- Rocket whoosh 01.wav, played slowly
	tyres = { spare = FX .. "action_falling.ogg", volume = 0, speed = 1.9, looped = true },
	siren = { id = 12221990, spare = FX .. "volume_slider.ogg", volume = 0.35, speed = 0.75, looped = true }, -- electronicpingshort.wav
	horn = { id = 12221990, volume = 0.3, speed = 0.45 },
	camera = { id = 15675059323, spare = FX .. "volume_slider.ogg", volume = 0.7, speed = 1.4 },
	caught = { id = 17208353912, spare = FX .. "volume_slider.ogg", volume = 0.7, speed = 0.7 },
	music = { tracks = { 1843404009, 1842976958 }, volume = 0.24 }, -- Happy Song, Arcade Weekend
	chase = { tracks = { 1842597135 }, volume = 0.3 }, -- Space Race
} :: { [string]: Entry }
