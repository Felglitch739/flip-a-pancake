--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ZoneContract = require(ReplicatedStorage:WaitForChild("Shared").ZoneContract)

export type Map = { Model: Model, Plots: { Model } }

local ZoneMap = {}
local World = require(script.Parent.WorldArt)

local CREAM = Color3.fromRGB(255, 230, 182)
local BROWN = Color3.fromRGB(111, 68, 48)
local ROAD = Color3.fromRGB(255, 221, 163)
local GREEN = Color3.fromRGB(140, 212, 83)
local PLOT = Color3.fromRGB(138, 202, 85)
local GRIDDLE = Color3.fromRGB(76, 62, 59)
local PAD = Color3.fromRGB(246, 119, 89)
local STRAW = Color3.fromRGB(233, 208, 143)

local function block(
	parent: Instance, name: string, size: Vector3, frame: CFrame, color: Color3, solid: boolean?
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = frame
	part.Color = color
	part.Anchored = true
	part.CanCollide = solid ~= false
	part.CanTouch = false
	part.CanQuery = solid ~= false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function slab(parent: Instance, name: string, center: Vector3, width: number, depth: number, color: Color3): Part
	return block(parent, name, Vector3.new(width, 0.5, depth), CFrame.new(center - Vector3.yAxis * 0.25), color)
end

local function path(parent: Instance, name: string, start: Vector3, finish: Vector3, width: number)
	local center = (start + finish) / 2
	block(parent, name, Vector3.new(width, 0.25, (finish - start).Magnitude),
		CFrame.lookAt(center, finish) - Vector3.yAxis * 0.125, ROAD, false)
end

local function label(part: BasePart, caption: string, distance: number, height: number): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Name = "Sign"
	gui.Size = UDim2.fromOffset(130, 28)
	gui.StudsOffsetWorldSpace = Vector3.yAxis * height
	gui.MaxDistance = distance
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundColor3 = BROWN
	text.TextColor3 = CREAM
	text.Font = Enum.Font.FredokaOne
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0,12)
	corner.Parent = text
	text.TextScaled = true
	text.Text = caption
	text.Parent = gui
	gui.Parent = part
	return text
end

local function anchor(parent: Instance, name: string, frame: CFrame): Part
	local part = block(parent, name, Vector3.one, frame, CREAM, false)
	part.Transparency = 1
	return part
end

local function griddle(parent: Instance, name: string, frame: CFrame)
	block(parent, name, Vector3.new(6, 2, 4), frame + Vector3.yAxis, GRIDDLE)
end

function ZoneMap.Build(): Map
	assert(not workspace:FindFirstChild("M06Blockout"), "Workspace already contains M06Blockout")
	local model = Instance.new("Model")
	model.Name = "M06Blockout"
	slab(model, "Island", Vector3.new(0, -0.5, 0), ZoneContract.MAP_SIZE, ZoneContract.MAP_SIZE, GREEN)
	slab(model, "Plaza", Vector3.zero, ZoneContract.PLAZA_SIZE, ZoneContract.PLAZA_SIZE, CREAM)

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "PlazaSpawn"
	spawn.Size = Vector3.new(8, 0.25, 8)
	spawn.CFrame = CFrame.new(0, 0.125, 0)
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Transparency = 1
	spawn.Parent = model

	path(model, "NorthPath", Vector3.new(0, 0, -15), Vector3.new(0, 0, -106), 10)
	path(model, "DistrictPath", Vector3.new(-94, 0, -106), Vector3.new(94, 0, -106), 8)
	for _, item in {
		{ Name = "Shop", Frame = ZoneContract.SHOP, Color = Color3.fromRGB(230, 162, 94) },
		{ Name = "Gym", Frame = ZoneContract.GYM, Color = Color3.fromRGB(151, 185, 224) },
		{ Name = "MiniObby", Frame = ZoneContract.OBBY, Color = Color3.fromRGB(191, 169, 222) },
	} do
		local center = item.Frame.Position
		path(model, item.Name .. "Path", center.Unit * 15, center, 9)
		local platform = slab(model, item.Name .. "Platform", center, 24, 18, item.Color)
		anchor(model, item.Name .. "Anchor", item.Frame)
		label(platform, if item.Name == "MiniObby" then "Mini Obby" else item.Name, 32, 3)
	end

	local plots: { Model } = {}
	for index = 1, ZoneContract.PLOT_COUNT do
		local plot = Instance.new("Model")
		plot.Name = "Plot" .. index
		plot:SetAttribute("PlotIndex", index)
		local frame = ZoneContract.GetPlotFrame(index)
		block(plot, "Floor", Vector3.new(ZoneContract.PLOT_SIZE, 0.5, ZoneContract.PLOT_SIZE),
			frame - Vector3.yAxis * 0.25, PLOT)
		path(model, "PlotPath" .. index, frame.Position.Unit * 16, (frame * CFrame.new(0, 0, -12)).Position, 4)
		local towerFrame = frame * ZoneContract.PLOT_TOWER_OFFSET
		block(plot, "PenFloor", Vector3.new(22.4, 0.1, 9.9), towerFrame * CFrame.new(0, 0.05, -0.55), STRAW, false)
		anchor(plot, "TowerAnchor", towerFrame)
		local trainingFrame = frame * ZoneContract.PLOT_TRAINING_OFFSET
		block(plot, "TrainingMat", Vector3.new(5, 0.2, 5), trainingFrame + Vector3.yAxis * 0.1, Color3.fromRGB(132, 234, 186))
		anchor(plot, "TrainingAnchor", trainingFrame)
		griddle(plot, "HomeGriddle", frame * ZoneContract.PLOT_GRIDDLE_OFFSET)
		local post = block(plot, "PlotSign", Vector3.new(1, 4, 1), frame * CFrame.new(9, 2, -10), BROWN)
		label(post, "Plot " .. index, 22, 3)
		plot.Parent = model
		plots[index] = plot
	end

	for _, zoneId in ZoneContract.DISTRICT_ORDER do
		local district = ZoneContract.DISTRICTS[zoneId]
		local center = district.Center
		local zone = Instance.new("Model")
		zone.Name = zoneId
		slab(zone, "DistrictFloor", center, ZoneContract.DISTRICT_WIDTH, ZoneContract.DISTRICT_DEPTH, district.Color)
		local gate = center + Vector3.new(0, 0, ZoneContract.DISTRICT_DEPTH / 2)
		path(model, zoneId .. "Path", ZoneContract.PORTALS["Enter" .. zoneId].Position, gate, 8)
		for _, x in { -7, 7 } do
			block(zone, "ArchPost", Vector3.new(3, 9, 3), CFrame.new(gate + Vector3.new(x, 4.5, 0)), district.Color)
		end
		local beam = block(zone, "ArchTop", Vector3.new(17, 2.5, 3), CFrame.new(gate + Vector3.yAxis * 9),
			district.Color)
		label(beam, district.Name, 128, 3)
		for index, x in { -20, 0, 20 } do
			griddle(zone, "PublicGriddle" .. index, CFrame.new(center + Vector3.new(x, 0, -14)))
		end
		for index, x in { -23, 0, 23 } do
			anchor(zone, "PuddlePoint" .. index, CFrame.new(center + Vector3.new(x, 0, 8)))
		end
		zone.Parent = model
	end

	for portalId, portal in ZoneContract.PORTALS do
		local pad = slab(model, portalId .. "Pad", portal.Position + Vector3.yAxis * 0.2, 7, 7, PAD)
		local caption = if portal.TargetZone then ZoneContract.DISTRICTS[portal.TargetZone].Name
			elseif portal.Destination == "Home" then "My Plot" else "Plaza"
		label(pad, caption, 32, 2.5)
	end

	World.Build(model)
	model.Parent = workspace
	return { Model = model, Plots = plots }
end

return ZoneMap
