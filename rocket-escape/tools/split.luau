-- lune run tools/split file.rbxm ... : writes every model of the files to assets/models/<Name>.rbxm
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

for _, path in process.args do
	for _, model in roblox.deserializeModel(fs.readFile(path)) do
		fs.writeFile(`assets/models/{model.Name}.rbxm`, roblox.serializeModel({ model }))
	end
end
