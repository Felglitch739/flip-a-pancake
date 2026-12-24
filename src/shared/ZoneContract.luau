--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FlipContract = require(script.Parent.FlipContract)

export type ZoneId = FlipContract.ZoneId
export type Destination = ZoneId | "Home" | "Plaza"
export type District = {
	Name: string,
	Center: Vector3,
	Color: Color3,
	RequiredRebirth: number,
}
export type Portal = {
	Position: Vector3,
	Destination: Destination,
	SourceZone: ZoneId?,
	TargetZone: ZoneId?,
}
export type State = {
	Ready: boolean,
	UnlockedZones: { [string]: boolean },
	PlotIndex: number?,
	Accepted: boolean?,
	Reason: string?,
}
export type Remotes = { ZoneTeleportIntent: RemoteEvent, ZoneState: RemoteEvent }

local ZoneContract = {}

ZoneContract.MAP_SIZE = 400
ZoneContract.PLAZA_SIZE = 30
ZoneContract.PLOT_COUNT = 8
ZoneContract.PLOT_SIZE = 24
ZoneContract.PLOT_RADIUS = 70
ZoneContract.DISTRICT_WIDTH = 80
ZoneContract.DISTRICT_DEPTH = 60
ZoneContract.PORTAL_RANGE = 9
ZoneContract.TELEPORT_COOLDOWN = 1

ZoneContract.PLAZA_ARRIVAL = CFrame.new(0, 4, 4)
ZoneContract.SHOP = CFrame.new(-109, 0, 0)
ZoneContract.GYM = CFrame.new(109, 0, 0)
ZoneContract.OBBY = CFrame.new(0, 0, 109)
ZoneContract.DISTRICT_ORDER = FlipContract.ZONE_ORDER
ZoneContract.DISTRICTS = {
	Breakfast = { Name = "Breakfast", Center = Vector3.new(-94, 0, -145), Color = Color3.fromRGB(255, 191, 89), RequiredRebirth = 0 },
	Brunch = { Name = "Brunch", Center = Vector3.new(0, 0, -145), Color = Color3.fromRGB(112, 214, 177), RequiredRebirth = 1 },
	DessertBar = { Name = "Dessert Bar", Center = Vector3.new(94, 0, -145), Color = Color3.fromRGB(239, 149, 188), RequiredRebirth = 2 },
} :: { [ZoneId]: District }

ZoneContract.PLOT_TOWER_OFFSET = CFrame.new(0, 0, 7)
ZoneContract.PLOT_GRIDDLE_OFFSET = CFrame.new(-7, 0, -3)
ZoneContract.PLOT_TRAINING_OFFSET = CFrame.new(7, 0, -3)

function ZoneContract.GetPlotFrame(index: number): CFrame
	-- Offset the ring so the main north/south and east/west paths stay clear.
	local angle = (index - 0.5) * (2 * math.pi / ZoneContract.PLOT_COUNT)
	local center = Vector3.new(math.cos(angle), 0, math.sin(angle)) * ZoneContract.PLOT_RADIUS
	return CFrame.lookAt(center, Vector3.zero)
end

local portals: { [string]: Portal } = {
	MyPlot = { Position = Vector3.new(0, 0, 11), Destination = "Home" },
}
for _, zoneId in ZoneContract.DISTRICT_ORDER do
	local center = ZoneContract.DISTRICTS[zoneId].Center
	portals["Enter" .. zoneId] = {
		Position = center + Vector3.new(0, 0, ZoneContract.DISTRICT_DEPTH / 2 + 9),
		Destination = zoneId,
		TargetZone = zoneId,
	}
	portals["Leave" .. zoneId] = {
		Position = center + Vector3.new(26, 0, ZoneContract.DISTRICT_DEPTH / 2 - 8),
		Destination = "Plaza",
		SourceZone = zoneId,
	}
end
ZoneContract.PORTALS = portals

function ZoneContract.GetDistrictAt(position: Vector3): ZoneId?
	for _, zoneId in ZoneContract.DISTRICT_ORDER do
		local offset = position - ZoneContract.DISTRICTS[zoneId].Center
		if math.abs(offset.X) <= ZoneContract.DISTRICT_WIDTH / 2
			and math.abs(offset.Z) <= ZoneContract.DISTRICT_DEPTH / 2 then
			return zoneId
		end
	end
	return nil
end

function ZoneContract.GetNearbyPortal(position: Vector3): (string?, Portal?)
	local closestId: string?, closestPortal: Portal?
	local closestDistance = ZoneContract.PORTAL_RANGE
	for portalId, portal in portals do
		local distance = (position - portal.Position).Magnitude
		if distance <= closestDistance then
			closestId, closestPortal, closestDistance = portalId, portal, distance
		end
	end
	return closestId, closestPortal
end

function ZoneContract.GetRemotes(): Remotes
	local name = FlipContract.REMOTES_FOLDER_NAME
	local folder = ReplicatedStorage:FindFirstChild(name)
	if not folder and RunService:IsServer() then
		local created = Instance.new("Folder")
		created.Name = name
		created.Parent = ReplicatedStorage
		folder = created
	end
	local remoteFolder = folder or ReplicatedStorage:WaitForChild(name)
	local function resolve(remoteName: string): RemoteEvent
		local existing = remoteFolder:FindFirstChild(remoteName)
		if not existing and RunService:IsServer() then
			local created = Instance.new("RemoteEvent")
			created.Name = remoteName
			created.Parent = remoteFolder
			return created
		end
		local remote = existing or remoteFolder:WaitForChild(remoteName)
		assert(remote:IsA("RemoteEvent"), remoteName .. " must be a RemoteEvent")
		return remote
	end
	return {
		ZoneTeleportIntent = resolve("ZoneTeleportIntent"),
		ZoneState = resolve("ZoneState"),
	}
end

return ZoneContract
