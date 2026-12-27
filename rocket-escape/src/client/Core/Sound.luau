--!strict
-- Sounds from Config/Sounds. Groups live in SoundService: Music and Effects.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Sounds = require(ReplicatedStorage.Shared.Config.Sounds)
local State = require(script.Parent.State)
local Settings = require(script.Parent.Settings)

local Sound = {}

local function group(name: string): SoundGroup
	local item = Instance.new("SoundGroup")
	item.Name = name
	item.Parent = SoundService
	return item
end
local music, effects = group("Music"), group("Effects")

local function create(name: string): Sound?
	local config = Sounds[name]
	if not config then
		return nil
	end
	local id = if config.id ~= 0 then "rbxassetid://" .. config.id else config.fallback
	if id == "" then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = id
	sound.Volume = config.volume
	-- Fallback files are re-pitched to fit; the uploaded originals already sound right.
	sound.PlaybackSpeed = if config.id ~= 0 then 1 else config.speed
	sound.Looped = config.looped == true
	sound.SoundGroup = if name == "music" or name == "flightMusic" then music else effects
	return sound
end

-- pitch: extra speed factor, useful for a rising series of coins.
function Sound.play(name: string, pitch: number?)
	local sound = create(name)
	if not sound then
		return
	end
	sound.PlaybackSpeed *= pitch or 1
	sound.Parent = SoundService
	sound.Ended:Once(function()
		sound:Destroy()
	end)
	sound:Play()
	-- A file that failed to load never ends.
	task.delay(8, function()
		if sound.Parent then
			sound:Destroy()
		end
	end)
end

-- Looped sound; the caller changes its volume and destroys it.
function Sound.loop(name: string, parent: Instance?): Sound?
	local sound = create(name)
	if sound then
		sound.Parent = parent or SoundService
		sound:Play()
	end
	return sound
end

local track: Sound? = nil
function Sound.music(name: string)
	local old = track
	if old and old.Name == name then
		return
	end
	if old then
		TweenService:Create(old, TweenInfo.new(1), { Volume = 0 }):Play()
		task.delay(1.1, function()
			old:Destroy()
		end)
	end
	local new = Sound.loop(name)
	track = new
	if new then
		local volume = new.Volume
		new.Volume = 0
		TweenService:Create(new, TweenInfo.new(1.5), { Volume = volume }):Play()
	end
end

function Sound.start()
	local function apply()
		music.Volume = Settings.get("music") or 0.6
		effects.Volume = Settings.get("sounds") or 0.8
	end
	State.changed:connect(function(fields)
		if fields.settings then
			apply()
		end
	end)
	apply()
	Sound.music("music")
end

return Sound
