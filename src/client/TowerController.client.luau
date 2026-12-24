--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local TowerContract = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TowerContract") :: any)

local BASE_LAYER_HEIGHT = 1.0
local BASE_LAYER_DIAMETER = 4.2
local LAYER_GAP = 0.04
local PLATE_HEIGHT = 0.5
local PLATE_DIAMETER = 8.5

-- TODO: finalize Size visual scales and Skin colors with M09 assets / M08 VFX
local SIZE_SCALES: { [string]: number } = {
	Normal = 1.0, Big = 1.15, Large = 1.3, Huge = 1.45, Immense = 1.6, Abyssal = 1.8,
}
local SKIN_COLORS: { [string]: Color3 } = {
	Normal = Color3.fromRGB(232, 179, 102),
	Gold = Color3.fromRGB(255, 206, 54),
	Emerald = Color3.fromRGB(62, 201, 110),
	Ruby = Color3.fromRGB(224, 58, 76),
	Diamond = Color3.fromRGB(98, 220, 255),
	Toxic = Color3.fromRGB(142, 245, 48),
	Rainbow = Color3.fromRGB(255, 110, 214),
	Secret = Color3.fromRGB(130, 74, 232),
}

local localPlayer = Players.LocalPlayer
local remotes = TowerContract.GetRemotes()

local towerModel = Instance.new("Model")
towerModel.Name = "PlayerTower_" .. tostring(localPlayer.UserId)

local function getTowerAnchor(): Vector3
	-- TODO (M06): bind tower anchor to player's assigned home plot
	local spawnLocation = Workspace:FindFirstChildWhichIsA("SpawnLocation", true)
	local baseX = if spawnLocation then spawnLocation.Position.X + 10 else 10
	local baseZ = if spawnLocation then spawnLocation.Position.Z else 0
	local baseY = if spawnLocation then spawnLocation.Position.Y else 0
	local fallbackY = if spawnLocation then spawnLocation.Position.Y - spawnLocation.Size.Y * 0.5 else 0

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local exclude: { Instance } = { towerModel }
	if localPlayer.Character then table.insert(exclude, localPlayer.Character) end
	params.FilterDescendantsInstances = exclude

	local hit = Workspace:Raycast(Vector3.new(baseX, baseY + 20, baseZ), Vector3.new(0, -100, 0), params)
	local groundY = if hit then hit.Position.Y else fallbackY
	return Vector3.new(baseX, groundY, baseZ)
end

local anchor = getTowerAnchor()

local plate = Instance.new("Part")
plate.Name = "Plate"
plate.Shape = Enum.PartType.Cylinder
plate.Size = Vector3.new(PLATE_HEIGHT, PLATE_DIAMETER, PLATE_DIAMETER)
plate.CFrame = CFrame.new(anchor.X, anchor.Y + PLATE_HEIGHT * 0.5, anchor.Z) * CFrame.Angles(0, 0, math.rad(90))
plate.Color = Color3.fromRGB(246, 242, 234)
plate.Material = Enum.Material.SmoothPlastic
plate.Anchored = true
plate.CanCollide = true
plate.Parent = towerModel

towerModel.PrimaryPart = plate
towerModel.Parent = Workspace

local layersFolder: Folder? = nil
local connections: { RBXScriptConnection } = {}
local cleaned = false

local function renderTower(state: TowerContract.TowerStatePayload)
	if cleaned or typeof(state) ~= "table" or typeof(state.Equipped) ~= "table" then return end
	if layersFolder then
		layersFolder:Destroy()
		layersFolder = nil
	end

	local folder = Instance.new("Folder")
	folder.Name = "Layers"

	local currentTopY = anchor.Y + PLATE_HEIGHT
	for i, layer in state.Equipped do
		local scale = SIZE_SCALES[layer.Size] or 1.0
		local height = BASE_LAYER_HEIGHT * scale
		local diameter = BASE_LAYER_DIAMETER * scale
		local centerY = currentTopY + LAYER_GAP + height * 0.5
		currentTopY += LAYER_GAP + height

		local part = Instance.new("Part")
		part.Name = string.format("Layer_%d_%s_%s_%s", i, layer.Id, layer.Size, layer.Skin)
		part.Shape = Enum.PartType.Cylinder
		part.Size = Vector3.new(height, diameter, diameter)
		part.CFrame = CFrame.new(anchor.X, centerY, anchor.Z) * CFrame.Angles(0, 0, math.rad(90))
		part.Color = SKIN_COLORS[layer.Skin] or SKIN_COLORS.Normal
		part.Material = Enum.Material.SmoothPlastic
		part.Anchored = true
		part.CanCollide = false
		part:SetAttribute("Uid", layer.Uid)
		part:SetAttribute("CritterId", layer.Id)
		part:SetAttribute("Size", layer.Size)
		part:SetAttribute("Skin", layer.Skin)
		part:SetAttribute("SyrupPerSec", layer.SyrupPerSec)
		part.Parent = folder
	end

	folder.Parent = towerModel
	layersFolder = folder

	towerModel:SetAttribute("EquippedCount", #state.Equipped)
	towerModel:SetAttribute("MaxSlots", state.MaxSlots)
	towerModel:SetAttribute("SyrupPerSec", state.SyrupPerSec)
	towerModel:SetAttribute("Syrup", state.Syrup)
end

local function cleanup()
	if cleaned then return end
	cleaned = true
	for _, conn in connections do conn:Disconnect() end
	table.clear(connections)
	if towerModel.Parent then towerModel:Destroy() end
end

table.insert(connections, remotes.TowerState.OnClientEvent:Connect(renderTower))
table.insert(connections, script.Destroying:Connect(cleanup))
table.insert(connections, localPlayer.AncestryChanged:Connect(function(_, parent)
	if parent == nil then cleanup() end
end))

remotes.TowerEquipIntent:FireServer({ Action = "Sync" })
