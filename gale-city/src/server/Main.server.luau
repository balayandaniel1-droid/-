--!strict
-- ServerScriptService.Server.Main — starts the services in order.
local Players = game:GetService("Players")

-- Characters appear only after the profile is loaded (CarService).
Players.CharacterAutoLoads = false

local Services = script.Parent.Services
local ORDER = { "Router", "DataService", "EconomyService", "StoryService", "CarService", "JobService", "GarageService", "ReportService" }

local loaded: { [string]: any } = {}
for _, name in ORDER do
	loaded[name] = (require :: any)(Services:WaitForChild(name))
end
for _, name in ORDER do
	local start: (() -> ())? = loaded[name].start
	if start then
		start()
	end
end
-- DataService begins accepting players once every service has subscribed to it.
loaded.DataService.open()
print("[GaleCity] server is ready")
