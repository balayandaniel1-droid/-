--!strict
-- id: sound uploaded to the creator's account (assets/audio/<name>.ogg), 0 = not uploaded yet.
-- fallback: file shipped with every Roblox client, used while id is 0. "" = stay silent.
local FX = "rbxasset://sounds/"

return {
	click = { id = 0, fallback = FX .. "volume_slider.ogg", volume = 0.35, speed = 1.5 },
	open = { id = 0, fallback = FX .. "volume_slider.ogg", volume = 0.35, speed = 1.1 },
	coin = { id = 0, fallback = FX .. "volume_slider.ogg", volume = 0.35, speed = 2 },
	buy = { id = 0, fallback = FX .. "action_jump_land.mp3", volume = 0.5, speed = 1.6 },
	reward = { id = 0, fallback = FX .. "action_get_up.mp3", volume = 0.5, speed = 1.4 },
	rare = { id = 0, fallback = FX .. "action_get_up.mp3", volume = 0.6, speed = 0.9 },
	error = { id = 0, fallback = FX .. "volume_slider.ogg", volume = 0.5, speed = 0.6 },
	beep = { id = 0, fallback = FX .. "volume_slider.ogg", volume = 0.7, speed = 0.9 },
	ignition = { id = 0, fallback = FX .. "impact_explosion_03.mp3", volume = 0.7, speed = 0.8 },
	engine = { id = 0, fallback = FX .. "action_falling.ogg", volume = 0.5, speed = 0.55, looped = true },
	boost = { id = 0, fallback = FX .. "action_swim.mp3", volume = 0.6, speed = 1.6 },
	ring = { id = 0, fallback = FX .. "volume_slider.ogg", volume = 0.6, speed = 1.3 },
	hit = { id = 0, fallback = FX .. "impact_explosion_03.mp3", volume = 0.45, speed = 1.7 },
	world = { id = 0, fallback = FX .. "action_get_up.mp3", volume = 0.6, speed = 0.7 },
	rebirth = { id = 0, fallback = FX .. "impact_explosion_03.mp3", volume = 0.5, speed = 0.5 },
	music = { id = 0, fallback = "", volume = 0.25, speed = 1, looped = true },
	flightMusic = { id = 0, fallback = "", volume = 0.28, speed = 1, looped = true },
} :: { [string]: { id: number, fallback: string, volume: number, speed: number, looped: boolean? } }
