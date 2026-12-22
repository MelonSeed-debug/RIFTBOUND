--!strict
-- Server-owned region detection for baked maps, independent of WorldBuilder.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local World = require(ReplicatedStorage.Riftbound.Shared.WorldConfig)
local Zones = {}
local started = false

-- Resolve against the current baked origin, not a cached character flag.
-- If the map or rig is unavailable, fail closed for player combat.
function Zones.Resolve(character)
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then return "Unknown", true end
	local folder = Workspace:FindFirstChild(World.WorldName)
	local x = folder and folder:GetAttribute("SpawnX")
	local z = folder and folder:GetAttribute("SpawnZ")
	if type(x) ~= "number" or type(z) ~= "number" then
		local spawn = Workspace:FindFirstChildWhichIsA("SpawnLocation", true)
		if not spawn then return "Unknown", true end
		x, z = spawn.Position.X, spawn.Position.Z
	end
	local zone, safe = World.GetZoneAt(Vector3.new(root.Position.X - x, 0, root.Position.Z - z))
	return zone, safe == true
end

function Zones.IsProtected(character)
	local _, safe = Zones.Resolve(character)
	return safe
end

function Zones.Update(player)
	local character = player.Character
	if not character then return end
	local zone, safe = Zones.Resolve(character)
	if character:GetAttribute("RiftSafeZone") ~= safe then
		character:SetAttribute("RiftSafeZone", safe)
	end
	if player:GetAttribute("RiftZone") ~= zone then
		local config = zone == World.Hub.Id and World.Hub or World.ZoneById(zone)
		-- Set supporting display attributes before emitting the zone change.
		player:SetAttribute("RiftZoneName", config and config.Name or (safe and "UNKNOWN" or "WILDERNESS"))
		player:SetAttribute("RiftZoneEnteredAt", Workspace:GetServerTimeNow())
		player:SetAttribute("RiftZone", zone)
	end
end

function Zones.Start()
	if started then return end
	started = true
	local function watch(player)
		player.CharacterAdded:Connect(function() task.defer(Zones.Update, player) end)
		Zones.Update(player)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do watch(player) end
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do Zones.Update(player) end
			task.wait(0.2)
		end
	end)
	print("[RIFTBOUND Zones] Safe-zone tracker ready; open-world PvP outside protected regions.")
end

return Zones
