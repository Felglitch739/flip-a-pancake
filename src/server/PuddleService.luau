--!strict
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataService = require(script.Parent.DataService)
local ZoneService = require(script.Parent.ZoneService)
local TowerContract = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TowerContract") :: any)
type ActivePuddle = {
	Id: string,
	Zone: TowerContract.ZoneId,
	ExpiresAt: number,
	Reward: number,
	Claimed: boolean,
	Part: Part,
	Touch: RBXScriptConnection?,
}
local CLAIM_RANGE = 6
local rng = Random.new()
local PuddleService = {}
local activePuddles: { [string]: ActivePuddle } = {}
local connections: { RBXScriptConnection } = {}
local initialized = false
local clockFn: () -> number = os.time
local remotes: TowerContract.Remotes? = nil

local function removePickup(puddle: ActivePuddle)
	if puddle.Touch then
		puddle.Touch:Disconnect()
		puddle.Touch = nil
	end
	puddle.Part:Destroy()
end

local function pruneExpired(now: number): boolean
	local changed = false
	for id, puddle in activePuddles do
		if now >= puddle.ExpiresAt then
			removePickup(puddle)
			activePuddles[id] = nil
			changed = true
		end
	end
	return changed
end
local function getActiveSnapshot(now: number): { TowerContract.PuddleInfo }
	local list: { TowerContract.PuddleInfo } = {}
	for _, puddle in activePuddles do
		if not puddle.Claimed and now < puddle.ExpiresAt then
			table.insert(list, { Id = puddle.Id, Zone = puddle.Zone, ExpiresAt = puddle.ExpiresAt, Reward = puddle.Reward })
		end
	end
	return list
end
local function hasUnclaimedInZone(zone: TowerContract.ZoneId, now: number): boolean
	for _, puddle in activePuddles do
		if puddle.Zone == zone and not puddle.Claimed and now < puddle.ExpiresAt then return true end
	end
	return false
end
local function broadcastSnapshot(excludePlayer: Player?)
	if not remotes then return end
	local payload: TowerContract.PuddleStatePayload = { ActivePuddles = getActiveSnapshot(clockFn()) }
	if not excludePlayer then
		remotes.PuddleState:FireAllClients(payload)
		return
	end
	for _, other in Players:GetPlayers() do
		if other ~= excludePlayer then remotes.PuddleState:FireClient(other, payload) end
	end
end
function PuddleService.SetClock(fn: (() -> number)?): () clockFn = fn or os.time end
function PuddleService.SpawnPuddle(zone: TowerContract.ZoneId): TowerContract.PuddleInfo?
	local reward = TowerContract.PUDDLE_REWARDS_BY_ZONE[zone]
	local district = ZoneService.GetDistrict(zone)
	local now = clockFn()
	if not reward or not district or hasUnclaimedInZone(zone, now) then return nil end
	pruneExpired(now)

	local points: { BasePart } = {}
	for _, child in district:GetChildren() do
		if child:IsA("BasePart") and child.Name:match("^PuddlePoint%d+$") then
			table.insert(points, child)
		end
	end
	if #points == 0 then return nil end

	local point = points[rng:NextInteger(1, #points)]
	local id = HttpService:GenerateGUID(false)
	local expiresAt = now + TowerContract.PUDDLE_LIFETIME_SECONDS
	local part = Instance.new("Part")
	part.Name = "SyrupPuddle"
	part.Shape = Enum.PartType.Cylinder
	part.Size = Vector3.new(0.24, 4.5, 4.5)
	part.CFrame = CFrame.new(point.Position + Vector3.yAxis * 0.14) * CFrame.Angles(0, 0, math.pi / 2)
	part.Color = Color3.fromRGB(187, 110, 38)
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part:SetAttribute("PuddleId", id)
	local puddle: ActivePuddle = { Id = id, Zone = zone, ExpiresAt = expiresAt, Reward = reward, Claimed = false, Part = part }
	activePuddles[id] = puddle
	puddle.Touch = part.Touched:Connect(function(hit)
		local character = hit:FindFirstAncestorOfClass("Model")
		local player = if character then Players:GetPlayerFromCharacter(character) else nil
		if not player then return end
		local result = PuddleService.ProcessClaimIntent(player, { Action = "Claim", PuddleId = id })
		local activeRemotes = remotes
		if result.Accepted and activeRemotes then
			activeRemotes.PuddleState:FireClient(player, result)
		end
	end)
	part.Parent = district
	broadcastSnapshot(nil)
	return { Id = id, Zone = zone, ExpiresAt = expiresAt, Reward = reward }
end
function PuddleService.ProcessClaimIntent(player: Player, rawPayload: unknown, profileOverride: DataService.PlayerProfile?): TowerContract.PuddleStatePayload
	local now = clockFn()
	local function reject(reason: string): TowerContract.PuddleStatePayload
		return { Accepted = false, Reason = reason, ActivePuddles = getActiveSnapshot(now) }
	end
	if typeof(rawPayload) ~= "table" then return reject("InvalidPayload") end
	local payload = rawPayload :: { [string]: unknown }
	for key in payload do
		if key ~= "Action" and key ~= "PuddleId" then return reject("InvalidPayload") end
	end
	if payload.Action == "Sync" then
		if payload.PuddleId ~= nil then return reject("InvalidPayload") end
		return { Accepted = true, ActivePuddles = getActiveSnapshot(now) }
	end
	if payload.Action ~= nil and payload.Action ~= "Claim" then return reject("InvalidPayload") end
	local puddleId = payload.PuddleId
	if typeof(puddleId) ~= "string" or puddleId == "" then return reject("InvalidPuddleId") end
	local profile = profileOverride or DataService.GetProfile(player)
	if not profile then return reject("NoProfile") end
	local puddle = activePuddles[puddleId]
	if not puddle then return reject("NotFound") end
	if puddle.Claimed then return reject("AlreadyClaimed") end
	if now >= puddle.ExpiresAt then
		removePickup(puddle)
		activePuddles[puddleId] = nil
		return reject("Expired")
	end
	if profile.Data.UnlockedZones[puddle.Zone] ~= true then return reject("ZoneLocked") end
	local position = ZoneService.GetPlayerPosition(player)
	if not position or not ((position - puddle.Part.Position).Magnitude <= CLAIM_RANGE) then
		return reject("TooFarFromPuddle")
	end
	puddle.Claimed = true
	removePickup(puddle)
	profile.Data.Syrup += puddle.Reward
	local snapshot = getActiveSnapshot(now)
	broadcastSnapshot(player)
	return { Accepted = true, ClaimedId = puddleId, Reward = puddle.Reward, Syrup = profile.Data.Syrup, ActivePuddles = snapshot }
end
function PuddleService.Init(): ()
	if initialized then return end
	initialized = true
	local activeRemotes = TowerContract.GetRemotes()
	remotes = activeRemotes
	for _, zone in TowerContract.ZONE_ORDER do PuddleService.SpawnPuddle(zone) end
	table.insert(connections, activeRemotes.PuddleClaimIntent.OnServerEvent:Connect(function(player: Player, rawPayload: unknown)
		activeRemotes.PuddleState:FireClient(player, PuddleService.ProcessClaimIntent(player, rawPayload))
	end))
	table.insert(connections, Players.PlayerAdded:Connect(function(player: Player)
		activeRemotes.PuddleState:FireClient(player, { ActivePuddles = getActiveSnapshot(clockFn()) })
	end))
	task.spawn(function()
		local nextSpawnAt = clockFn() + TowerContract.PUDDLE_SPAWN_INTERVAL_SECONDS
		while remotes == activeRemotes and initialized do
			task.wait(1)
			if remotes ~= activeRemotes or not initialized then break end
			local now = clockFn()
			if pruneExpired(now) then broadcastSnapshot(nil) end
			if now >= nextSpawnAt then
				nextSpawnAt = now + TowerContract.PUDDLE_SPAWN_INTERVAL_SECONDS
				for _, zone in TowerContract.ZONE_ORDER do PuddleService.SpawnPuddle(zone) end
			end
		end
	end)
end
function PuddleService.Destroy(): ()
	initialized = false
	for _, conn in connections do conn:Disconnect() end
	table.clear(connections)
	for _, puddle in activePuddles do removePickup(puddle) end
	table.clear(activePuddles)
	clockFn, remotes = os.time, nil
end
return PuddleService
