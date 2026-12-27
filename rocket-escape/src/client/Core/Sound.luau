--!strict
-- Sounds from Config/Sounds. Groups live in SoundService: Music and Effects.
local ContentProvider = game:GetService("ContentProvider")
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
local broken: { [string]: boolean } = {} -- names whose asset did not load

local function content(id: number): string
	return "rbxassetid://" .. id
end

local function create(name: string): Sound?
	local config = Sounds[name]
	if not config then
		return nil
	end
	local id = if config.id and not broken[name] then content(config.id) else config.spare
	if not id then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = id
	sound.Volume = config.volume
	sound.PlaybackSpeed = config.speed or 1
	sound.Looped = config.looped == true
	sound.SoundGroup = effects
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

---------------------------------------------------------------- music
local playing: Sound? = nil
local theme: string? = nil
local places: { [string]: number } = {} -- number of the track in every list

local function fade(sound: Sound, volume: number, seconds: number)
	TweenService:Create(sound, TweenInfo.new(seconds), { Volume = volume }):Play()
end

local function track(name: string)
	local config = Sounds[name]
	local list = config and config.tracks
	if theme ~= name or not list then
		return
	end
	local place = (places[name] or 0) % #list + 1
	places[name] = place
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = content(list[place])
	sound.Volume = 0
	sound.SoundGroup = music
	sound.Parent = SoundService
	playing = sound
	sound.Ended:Once(function()
		sound:Destroy()
		if playing == sound then
			track(name)
		end
	end)
	sound:Play()
	fade(sound, config.volume, 1.5)
	task.delay(15, function()
		if playing == sound and not sound.IsLoaded then
			sound:Destroy()
			track(name)
		end
	end)
end

-- Starts the list of tracks called name; the old one fades out.
function Sound.music(name: string)
	if theme == name then
		return
	end
	theme = name
	local old = playing
	playing = nil
	if old then
		fade(old, 0, 1)
		task.delay(1.1, function()
			old:Destroy()
		end)
	end
	track(name)
end

-- Files are fetched before they are needed; a broken one is replaced by its spare.
local function fetch()
	local names: { [string]: string } = {}
	local list = {}
	for name, config in Sounds do
		if config.id then
			local sound = create(name)
			if sound then
				names[sound.SoundId] = name
				table.insert(list, sound)
			end
		end
	end
	ContentProvider:PreloadAsync(list :: { any }, function(id: string, status: Enum.AssetFetchStatus)
		local name = names[id]
		if name and status == Enum.AssetFetchStatus.Failure then
			broken[name] = true
			warn(`[Client] sound {name} did not load`)
		end
	end)
	for _, sound in list do
		sound:Destroy()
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
	task.spawn(fetch)
	Sound.music("music")
end

return Sound
