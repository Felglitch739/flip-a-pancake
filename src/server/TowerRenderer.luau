--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local faceTemplate = game:GetService("ServerStorage"):WaitForChild("PlotKit"):WaitForChild("CritterFace")
local TowerContract = require(ReplicatedStorage:WaitForChild("Shared").TowerContract)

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

type Tower = { Model: Model, Layers: Folder, Anchor: BasePart }
local towers: { [Player]: Tower } = {}
local TowerRenderer = {}

local function cylinder(name: string, anchor: Vector3, y: number, height: number, diameter: number, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = Enum.PartType.Cylinder
	part.Size = Vector3.new(height, diameter, diameter)
	part.CFrame = CFrame.new(anchor + Vector3.yAxis * y) * CFrame.Angles(0, 0, math.pi / 2)
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	return part
end

function TowerRenderer.Remove(player: Player)
	local tower = towers[player]
	if not tower then return end
	towers[player] = nil
	tower.Model:Destroy()
end

local function updateLayers(tower: Tower, layers: { TowerContract.EquippedLayer })
	local same = #tower.Layers:GetChildren() == #layers
	if same then
		for index, layer in layers do
			local part = tower.Layers:FindFirstChild("Layer" .. index)
			if not part or part:GetAttribute("CritterId") ~= layer.Id or part:GetAttribute("Size") ~= layer.Size
				or part:GetAttribute("Skin") ~= layer.Skin then
				same = false
				break
			end
		end
	end
	if same then return end

	tower.Layers:ClearAllChildren()
	local top = PLATE_HEIGHT
	for index, layer in layers do
		local scale = SIZE_SCALES[layer.Size] or 1
		local height = BASE_LAYER_HEIGHT * scale
		local part = cylinder("Layer" .. index, tower.Anchor.Position, top + LAYER_GAP + height / 2,
			height, BASE_LAYER_DIAMETER * scale, SKIN_COLORS[layer.Skin] or SKIN_COLORS.Normal)
		part:SetAttribute("CritterId", layer.Id)
		part:SetAttribute("Size", layer.Size)
		part:SetAttribute("Skin", layer.Skin)
		local face = faceTemplate:Clone()
		for _, piece in face:GetChildren() do
			if piece:IsA("BasePart") then
				piece.Size *= scale
				piece.CFrame = CFrame.new(part.Position) * tower.Anchor.CFrame.Rotation
					* CFrame.new(piece.Position * scale) * piece.CFrame.Rotation
				if piece.Name=="Frosting" then
					piece.Color = Color3.fromHex(if layer.Id=="BerryBear" then "d571d2"
						elseif layer.Id=="BaconDragon" then "eb6343" elseif layer.Id=="GoldenSyrupTitan" then "ffb90e" else "c16a25")
				end
			end
		end
		face.Parent = part
		part.Parent = tower.Layers
		top += LAYER_GAP + height
	end
end

function TowerRenderer.Sync(player: Player, plot: Model?, layers: { TowerContract.EquippedLayer })
	local anchor = if plot then plot:FindFirstChild("TowerAnchor") else nil
	if not plot or not anchor or not anchor:IsA("BasePart") then
		TowerRenderer.Remove(player)
		return
	end

	local tower = towers[player]
	if not tower or tower.Anchor ~= anchor or tower.Model.Parent ~= plot then
		TowerRenderer.Remove(player)
		local model = Instance.new("Model")
		model.Name = "CritterTower"
		model:SetAttribute("OwnerUserId", player.UserId)
		local plate = cylinder("Plate", anchor.Position, PLATE_HEIGHT / 2, PLATE_HEIGHT, PLATE_DIAMETER, Color3.fromRGB(246, 242, 234))
		plate.Parent = model
		local folder = Instance.new("Folder")
		folder.Name = "Layers"
		folder.Parent = model
		tower = { Model = model, Layers = folder, Anchor = anchor }
		towers[player] = tower
		updateLayers(tower, layers)
		model.Parent = plot
		return
	end

	updateLayers(tower, layers)
end

function TowerRenderer.Clear()
	for player in towers do TowerRenderer.Remove(player) end
end

return TowerRenderer
