--!strict
-- ServerScriptService.Server.Main — starts the services in order.
local Players = game:GetService("Players")

-- Characters appear only after the profile is loaded and a base is assigned (BaseService).
Players.CharacterAutoLoads = false

local Services = script.Parent.Services
local ORDER = {
	"ModelPackService",
	"Router",
	"DataService",
	"EconomyService",
	"RocketService",
	"WorldService",
	"PetService",
	"QuestService",
	"RebirthService",
	"BaseService",
	"EventService",
	"LaunchService",
	"LeaderboardService",
}

local loaded: { [string]: any } = {}
for _, name in ORDER do
	loaded[name] = (require :: any)(Services:WaitForChild(name))
end
for _, name in ORDER do
	-- EconomyService only has functions, there is nothing to start in it.
	local start: (() -> ())? = loaded[name].start
	if start then
		start()
	end
end
-- DataService begins accepting players once every service has subscribed to it.
loaded.DataService.open()
print("[RocketEscape] server is ready")
