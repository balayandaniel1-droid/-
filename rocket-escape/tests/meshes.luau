-- lune run tests/meshes : builds every model with the game's own code and checks the geometry:
-- indices, sizes, and that faces look the same way as their normals (otherwise they are invisible in Roblox).
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Mock = require("./mock")
local Loader = require("./loader")

Loader.meshes = true
Mock.boot()
Mock.meshes = true
Mock.side = "client"
Mock.services.ReplicatedStorage.Extra = { Shared = Mock.shared }
local context = Loader.context(Mock.globals)
local client = Loader.tree("src/client", "Client")
local meshes = {}
Mock.onMesh = function(mesh)
	table.insert(meshes, mesh)
end
local Models = context.require(client.Core.Models)
local Index = context.require(Mock.shared.MeshIndex)
local names = {}
for name in Index.Assets do
	table.insert(names, name)
end
table.sort(names)
-- `lune run tests/meshes 2 4` checks the second quarter only.
local part, parts = tonumber(process.args[1]) or 1, tonumber(process.args[2]) or 1
local bad, count, faces, wrong = 0, 0, 0, 0
for i, name in names do
	if i % parts == part - 1 then
		table.clear(meshes)
		local done = false
		Models.whenReady(name, function()
			done = true
		end)
		Mock.run(0.2)
		local expected = Index.Assets[name].parts
		if not done or #meshes ~= #expected then
			bad += 1
			print(`{name}: built {#meshes} of {#expected}`)
			continue
		end
		for k, mesh in meshes do
			count += 1
			local size = roblox.Vector3.new(table.unpack(expected[k][3]))
			local flipped, reach = 0, roblox.Vector3.zero
			for _, p in mesh.vertices do
				reach = roblox.Vector3.new(math.max(reach.X, math.abs(p.X)), math.max(reach.Y, math.abs(p.Y)), math.max(reach.Z, math.abs(p.Z)))
			end
			for f, face in mesh.faces do
				local a, b, c = mesh.vertices[face[1]], mesh.vertices[face[2]], mesh.vertices[face[3]]
				local normal = (b - a):Cross(c - a)
				local n = mesh.faceNormals[f]
				local mean = mesh.normals[n[1]] + mesh.normals[n[2]] + mesh.normals[n[3]]
				faces += 1
				if normal.Magnitude > 1e-4 and normal.Unit:Dot(mean) < 0 then
					flipped += 1
				end
			end
			wrong += flipped
			local off = (reach * 2 - size)
			if flipped > #mesh.faces * 0.02 or math.max(math.abs(off.X), math.abs(off.Y), math.abs(off.Z)) > 0.06 then
				bad += 1
				print(`{name}/{expected[k][1]}: {flipped} of {#mesh.faces} faces look inside, size is off by {off}`)
			end
		end
	end
end
for _, text in Mock.errors do
	bad += 1
	print(text)
end
for _, text in Mock.warnings do
	bad += 1
	print(text)
end
print(`{count} meshes, {faces} triangles, {wrong} turned inside, {bad} problems`)
process.exit(if bad == 0 then 0 else 1)
