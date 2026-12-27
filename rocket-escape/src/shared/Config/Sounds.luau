--!strict
-- id: sound of the Creator Store made by Roblox itself or by the libraries it licenses for every game
--     (Pro Sound Effects, APM Music).
-- spare: file shipped with every Roblox client, played when the asset does not load. nil = silence.
-- tracks: music, one after another.
local FX = "rbxasset://sounds/"

export type Entry = { id: number?, tracks: { number }?, spare: string?, volume: number, speed: number?, looped: boolean? }

return {
	click = { id = 15675059323, spare = FX .. "volume_slider.ogg", volume = 0.45 }, -- Roblox_UI_Bright_Click
	tab = { id = 17208408337, volume = 0.45 }, -- Roblox GUI - Tab
	open = { id = 15675012262, spare = FX .. "volume_slider.ogg", volume = 0.4 }, -- Roblox_UI_Whoosh_04
	coin = { id = 17208319162, spare = FX .. "volume_slider.ogg", volume = 0.4 }, -- Roblox GUI - Pickup
	buy = { id = 17208380755, spare = FX .. "action_jump_land.mp3", volume = 0.6 }, -- Roblox GUI - Purchase
	equip = { id = 17208323435, spare = FX .. "action_jump_land.mp3", volume = 0.55 }, -- Roblox GUI - Equip
	reward = { id = 9126073001, spare = FX .. "action_get_up.mp3", volume = 0.45 }, -- Synth Sparkle Tone
	rare = { id = 12222253, spare = FX .. "action_get_up.mp3", volume = 0.5 }, -- victory.wav
	error = { id = 17208353912, spare = FX .. "volume_slider.ogg", volume = 0.5 }, -- Roblox GUI - Negative
	beep = { id = 12221990, spare = FX .. "volume_slider.ogg", volume = 0.45 }, -- electronicpingshort.wav
	ignition = { id = 12222065, spare = FX .. "impact_explosion_03.mp3", volume = 0.8 }, -- Launching rocket.wav
	engine = { id = 12222095, spare = FX .. "action_falling.ogg", volume = 0.5, looped = true }, -- Rocket whoosh 01.wav
	boost = { id = 9125648149, spare = FX .. "action_swim.mp3", volume = 0.55 }, -- Magic Zoom Up
	ring = { id = 9116394545, spare = FX .. "volume_slider.ogg", volume = 0.6 }, -- Magic Glows Soft Clusters Of Chiming Hits
	hit = { id = 12221984, spare = FX .. "impact_explosion_03.mp3", volume = 0.6 }, -- collide.wav
	world = { id = 9126228631, spare = FX .. "action_get_up.mp3", volume = 0.5 }, -- Whoosh Back Zoom Swoosh
	rebirth = { id = 9125635426, spare = FX .. "impact_explosion_03.mp3", volume = 0.6 }, -- Magical Exit Sparkling Pass Bys
	music = { tracks = { 1841647093, 1843404009, 1842976958 }, volume = 0.3 }, -- Life in an Elevator, Happy Song, Arcade Weekend
	flightMusic = { tracks = { 1835662728, 1842597135 }, volume = 0.34 }, -- Flying To Space, Space Race
} :: { [string]: Entry }
