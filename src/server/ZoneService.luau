--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local shared = ReplicatedStorage:WaitForChild("Shared")
local ZoneContract = require(shared.ZoneContract)
local FlipContract = require(shared.FlipContract)
local DataService = require(script.Parent.DataService)
local ZoneMap = require(script.Parent.ZoneMap)
local PlotRenderer = require(script.Parent.PlotRenderer)

type ProfileView = { Data: { UnlockedZones: { [string]: boolean } } }

local GRIDDLE_RANGE = 8
local GUARD_INTERVAL = 0.15
local REQUEST_INTERVAL = 0.15
local FORBIDDEN_KEYS: { [string]: boolean } = {
	Position = true, CFrame = true, Zone = true, Destination = true, PlotIndex = true,
	UserId = true, UnlockedZones = true, Rebirth = true, Bypass = true, profileOverride = true,
}

local ZoneService = {}
local connections: { RBXScriptConnection } = {}
local plotsByPlayer: { [Player]: number } = {}
local ownersByPlot: { [number]: Player } = {}
local lastRequest: { [Player]: number } = {}
local lastTeleport: { [Player]: number } = {}
local lastState: { [Player]: ZoneContract.State } = {}
local map: ZoneMap.Map?

local function readUnlocks(player: Player, profileOverride: ProfileView?): { [string]: boolean }?
	if profileOverride then return profileOverride.Data.UnlockedZones end
	local profile = DataService.GetProfile(player)
	return if profile then profile.Data.UnlockedZones else nil
end

local function getState(player: Player, unlocks: { [string]: boolean }?): ZoneContract.State
	local known: { [string]: boolean } = {}
	for _, zoneId in ZoneContract.DISTRICT_ORDER do
		known[zoneId] = unlocks ~= nil and unlocks[zoneId] == true
	end
	return { Ready = unlocks ~= nil, UnlockedZones = known, PlotIndex = plotsByPlayer[player] }
end

local function publishIfChanged(player: Player, remotes: ZoneContract.Remotes, unlocks: { [string]: boolean }?)
	local state = getState(player, unlocks)
	local previous = lastState[player]
	if previous and previous.Ready == state.Ready and previous.PlotIndex == state.PlotIndex then
		local same = true
		for _, zoneId in ZoneContract.DISTRICT_ORDER do
			if previous.UnlockedZones[zoneId] ~= state.UnlockedZones[zoneId] then
				same = false
				break
			end
		end
		if same then return end
	end

	lastState[player] = state
	remotes.ZoneState:FireClient(player, state)
end

local function assignPlot(player: Player)
	local currentMap = map
	if not currentMap or plotsByPlayer[player] then return end
	for index, plot in currentMap.Plots do
		if not ownersByPlot[index] then
			ownersByPlot[index] = player
			plotsByPlayer[player] = index
			plot:SetAttribute("OwnerUserId", player.UserId)
			return
		end
	end
end

local function releasePlayer(player: Player)
	local index = plotsByPlayer[player]
	plotsByPlayer[player] = nil
	lastRequest[player] = nil
	lastTeleport[player] = nil
	lastState[player] = nil
	local currentMap = map
	if index and currentMap then
		ownersByPlot[index] = nil
		PlotRenderer.Clear(currentMap.Plots[index])
		currentMap.Plots[index]:SetAttribute("OwnerUserId", nil)
		for _, waitingPlayer in Players:GetPlayers() do
			if waitingPlayer ~= player and not plotsByPlayer[waitingPlayer] then
				assignPlot(waitingPlayer)
				break
			end
		end
	end
end

local function getAvatar(player: Player): (Model?, BasePart?)
	local character = player.Character
	if not character or not character:IsDescendantOf(workspace) then return nil, nil end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return nil, nil
	end
	return character, root
end

function ZoneService.GetPlot(player: Player): Model?
	local currentMap, index = map, plotsByPlayer[player]
	return if currentMap and index then currentMap.Plots[index] else nil
end

function ZoneService.GetDistrict(zone: ZoneContract.ZoneId): Model?
	local currentMap = map
	local district = if currentMap then currentMap.Model:FindFirstChild(zone) else nil
	return if district and district:IsA("Model") then district else nil
end

function ZoneService.GetPlayerPosition(player: Player): Vector3?
	local _, root = getAvatar(player)
	return if root then root.Position else nil
end

function ZoneService.GetGriddleContext(player: Player): (FlipContract.GriddleContext?, ZoneContract.ZoneId?, BasePart?)
	local position = ZoneService.GetPlayerPosition(player)
	if not position then return nil, nil, nil end

	local plot = ZoneService.GetPlot(player)
	local home = if plot then plot:FindFirstChild("HomeGriddle") else nil
	if home and home:IsA("BasePart") and (position - home.Position).Magnitude <= GRIDDLE_RANGE then
		return "Home", nil, home
	end

	local zone = ZoneContract.GetDistrictAt(position)
	local district = if zone then ZoneService.GetDistrict(zone) else nil
	if district then
		for _, part in district:GetChildren() do
			if part:IsA("BasePart") and part.Name:match("^PublicGriddle%d+$")
				and (position - part.Position).Magnitude <= GRIDDLE_RANGE then
				return "Public", zone, part
			end
		end
	end
	return nil, nil, nil
end

local function moveAvatar(character: Model, root: BasePart, destination: CFrame)
	character:PivotTo(destination)
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
end

local function getDestination(player: Player, portal: ZoneContract.Portal): CFrame?
	if portal.Destination == "Plaza" then return ZoneContract.PLAZA_ARRIVAL end
	if portal.Destination == "Home" then
		local index = plotsByPlayer[player]
		return if index then ZoneContract.GetPlotFrame(index) * CFrame.new(0, 4, -7) * CFrame.Angles(0, math.pi, 0)
			else nil
	end
	local center = ZoneContract.DISTRICTS[portal.Destination].Center
	return CFrame.new(center + Vector3.new(0, 4, ZoneContract.DISTRICT_DEPTH / 2 - 7))
end

function ZoneService.ProcessIntent(
	player: Player, payload: unknown, profileOverride: ProfileView?
): ZoneContract.State
	local unlocks = readUnlocks(player, profileOverride)
	local state = getState(player, unlocks)
	local function reject(reason: string): ZoneContract.State
		state.Accepted, state.Reason = false, reason
		return state
	end

	if typeof(payload) ~= "table" then return reject("InvalidPayload") end
	local request = payload :: { [any]: any }
	for key in request do
		if typeof(key) ~= "string" then return reject("InvalidPayload") end
		if FORBIDDEN_KEYS[key] then return reject("ForbiddenPayloadKey") end
		if key ~= "Action" and key ~= "PortalId" then return reject("InvalidPayload") end
	end
	if request.Action == "Sync" and request.PortalId == nil then return state end
	if request.Action ~= "Teleport" or typeof(request.PortalId) ~= "string" then
		return reject("InvalidPayload")
	end
	local portal = ZoneContract.PORTALS[request.PortalId]
	if not portal then return reject("UnknownPortal") end
	if not unlocks then return reject("NoProfile") end
	local guardedZone = portal.TargetZone or portal.SourceZone
	if guardedZone and unlocks[guardedZone] ~= true then return reject("ZoneLocked") end
	local character, root = getAvatar(player)
	if not character or not root then return reject("NoCharacter") end
	if not ((root.Position - portal.Position).Magnitude <= ZoneContract.PORTAL_RANGE) then
		return reject("TooFarFromPad")
	end
	local now = os.clock()
	local previous = lastTeleport[player]
	if previous and now - previous < ZoneContract.TELEPORT_COOLDOWN then return reject("TeleportCooldown") end
	local destination = getDestination(player, portal)
	if not destination then return reject("NoPlot") end

	lastTeleport[player] = now
	moveAvatar(character, root, destination)
	state.Accepted = true
	return state
end

function ZoneService.Init(): ()
	if map then return end
	map = ZoneMap.Build()
	local remotes = ZoneContract.GetRemotes()
	table.insert(connections, Players.PlayerAdded:Connect(assignPlot))
	table.insert(connections, Players.PlayerRemoving:Connect(releasePlayer))
	for _, player in Players:GetPlayers() do assignPlot(player) end

	table.insert(connections, remotes.ZoneTeleportIntent.OnServerEvent:Connect(function(player, request)
		local now = os.clock()
		local previous = lastRequest[player]
		if previous and now - previous < REQUEST_INTERVAL then return end
		lastRequest[player] = now
		remotes.ZoneState:FireClient(player, ZoneService.ProcessIntent(player, request))
	end))

	local elapsed = 0
	table.insert(connections, RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < GUARD_INTERVAL then return end
		elapsed = 0
		for _, player in Players:GetPlayers() do
			local unlocks = readUnlocks(player, nil)
			publishIfChanged(player, remotes, unlocks)
			local profile, plot = DataService.GetProfile(player), ZoneService.GetPlot(player)
			if profile and plot then PlotRenderer.Sync(plot, player, profile.Data) end
			local character, root = getAvatar(player)
			if character and root then
				local zone = ZoneContract.GetDistrictAt(root.Position)
				if zone and (not unlocks or unlocks[zone] ~= true) then
					moveAvatar(character, root, ZoneContract.PLAZA_ARRIVAL)
				end
			end
		end
	end))
end

function ZoneService.Destroy(): ()
	for _, connection in connections do connection:Disconnect() end
	table.clear(connections)
	table.clear(ownersByPlot)
	table.clear(plotsByPlayer)
	table.clear(lastState)
	table.clear(lastRequest)
	table.clear(lastTeleport)
	local currentMap = map
	map = nil
	if currentMap then currentMap.Model:Destroy() end
end

return ZoneService
