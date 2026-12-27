-- Runs on a real Roblox server: python3 tools/roblox.py test
-- Starts every service, checks a DataStore round trip and builds every mesh of MeshData.
local RS, SSS = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService")
local out = { errors = {} }
local LogService = game:GetService("LogService")
local logs = {}
LogService.MessageOut:Connect(function(m, t)
	if t ~= Enum.MessageType.MessageOutput and #logs < 40 then
		table.insert(logs, t.Name .. ": " .. m)
	end
end)
-- whole server
local S = SSS.Server.Services
local loaded = {}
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
for _, n in ORDER do
	loaded[n] = require(S[n])
end
for _, n in ORDER do
	if loaded[n].start then
		local done, ok, e = false, true, nil
		local th = task.spawn(function()
			ok, e = pcall(loaded[n].start)
			done = true
		end)
		local t = os.clock()
		while not done and os.clock() - t < 5 do
			task.wait()
		end
		if not done then
			table.insert(out.errors, n .. " start did not return")
		elseif not ok then
			table.insert(out.errors, n .. ": " .. tostring(e))
		end
	end
end
-- data store round trip on a separate test store
local ok, e = pcall(function()
	local s = game:GetService("DataStoreService"):GetDataStore("SelfTest")
	s:UpdateAsync("k", function(v)
		return { data = require(RS.Shared.ProfileTemplate)(), n = ((v and v.n) or 0) + 1 }
	end)
	out.stored = s:GetAsync("k").n
	s:RemoveAsync("k")
end)
if not ok then
	table.insert(out.errors, "datastore: " .. tostring(e))
end
-- geometry
local AssetService, Enc = game:GetService("AssetService"), game:GetService("EncodingService")
local Index = require(RS.Shared.MeshIndex)
local parts, fails, t0, tris = 0, {}, os.clock(), 0
local allowed, reason = pcall(function()
	local mesh = AssetService:CreateEditableMesh()
	mesh:AddVertex(Vector3.zero)
	mesh:Destroy()
end)
if not allowed then
	table.insert(fails, tostring(reason))
end
for name, asset in if allowed then Index.Assets else {} do
	local mod = RS.Shared.MeshData:FindFirstChild(asset.pack) and RS.Shared.MeshData[asset.pack]:FindFirstChild(name)
	if not mod then
		table.insert(fails, name .. " no data")
		continue
	end
	local data = require(mod)
	for _, info in asset.parts do
		local ok, err = pcall(function()
			local size = Vector3.new(info[3][1], info[3][2], info[3][3])
			local mesh = AssetService:CreateEditableMesh()
			local d = Enc:Base64Decode(buffer.fromstring(data[info[1]]))
			local v, t = buffer.readu16(d, 0), buffer.readu16(d, 2)
			local ids, ns = {}, {}
			for i = 0, v - 1 do
				local at = 4 + i * 9
				ids[i + 1] =
					mesh:AddVertex(Vector3.new(buffer.readi16(d, at) / 65534 * size.X, buffer.readi16(d, at + 2) / 65534 * size.Y, buffer.readi16(d, at + 4) / 65534 * size.Z))
				ns[i + 1] = mesh:AddNormal(Vector3.new(buffer.readi8(d, at + 6), buffer.readi8(d, at + 7), buffer.readi8(d, at + 8)).Unit)
			end
			local base = 4 + v * 9
			for i = 0, t - 1 do
				local at = base + i * 6
				local a, b, c = buffer.readu16(d, at) + 1, buffer.readu16(d, at + 2) + 1, buffer.readu16(d, at + 4) + 1
				mesh:SetFaceNormals(mesh:AddTriangle(ids[a], ids[b], ids[c]), { ns[a], ns[b], ns[c] })
			end
			local part =
				AssetService:CreateMeshPartAsync(Content.fromObject(mesh), { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
			local diff = (part.MeshSize - size).Magnitude
			if diff > 0.05 * size.Magnitude then
				error(`size {part.MeshSize} instead of {size}`)
			end
			tris += t
			part:Destroy()
			mesh:Destroy()
		end)
		parts += 1
		if not ok and #fails < 6 then
			table.insert(fails, name .. "/" .. info[1] .. ": " .. tostring(err))
		end
	end
	if os.clock() - t0 > 35 then
		out.meshTimeout = true
		break
	end
end
out.meshes, out.meshFails, out.triangles, out.meshSeconds = parts, fails, tris, os.clock() - t0
out.logs = logs
return out
