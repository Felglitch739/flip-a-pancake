--!strict
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataService = require(script.Parent.DataService)
local TowerContract = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TowerContract") :: any)
type ActivePuddle = { Id: string, Zone: TowerContract.ZoneId, ExpiresAt: number, Reward: number, Claimed: boolean }
local FORBIDDEN_KEYS: { string } = { "Reward", "Syrup", "Zone", "Accepted", "ActivePuddles", "ClaimedId" }
local PuddleService = {}
local activePuddles: { [string]: ActivePuddle } = {}
local connections: { RBXScriptConnection } = {}
local initialized = false
local clockFn: () -> number = os.time
local remotes: TowerContract.Remotes? = nil

local function pruneExpired(now: number): boolean
	local changed = false
	for id, puddle in activePuddles do
		if now >= puddle.ExpiresAt then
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
	if not reward then return nil end
	local now, id = clockFn(), HttpService:GenerateGUID(false)
	local expiresAt = now + TowerContract.PUDDLE_LIFETIME_SECONDS
	-- TODO (M06): assign physical puddle position inside zone bounds
	activePuddles[id] = { Id = id, Zone = zone, ExpiresAt = expiresAt, Reward = reward, Claimed = false }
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
	for _, key in FORBIDDEN_KEYS do
		if payload[key] ~= nil then return reject("InvalidPayload") end
	end
	if payload.Action == "Sync" then return { Accepted = true, ActivePuddles = getActiveSnapshot(now) } end
	local puddleId = payload.PuddleId
	if typeof(puddleId) ~= "string" or puddleId == "" then return reject("InvalidPuddleId") end
	local profile = profileOverride or DataService.GetProfile(player)
	if not profile then return reject("NoProfile") end
	local puddle = activePuddles[puddleId]
	if not puddle then return reject("NotFound") end
	if puddle.Claimed then return reject("AlreadyClaimed") end
	if now >= puddle.ExpiresAt then
		activePuddles[puddleId] = nil
		return reject("Expired")
	end
	if profile.Data.UnlockedZones[puddle.Zone] ~= true then return reject("ZoneLocked") end
	-- TODO (M06): validate player proximity to physical puddle position
	puddle.Claimed = true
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
		while initialized do
			task.wait(TowerContract.PUDDLE_SPAWN_INTERVAL_SECONDS)
			if not initialized then break end
			local now = clockFn()
			local changed = pruneExpired(now)
			for _, zone in TowerContract.ZONE_ORDER do
				if not hasUnclaimedInZone(zone, now) then
					PuddleService.SpawnPuddle(zone)
					changed = false
				end
			end
			if changed then broadcastSnapshot(nil) end
		end
	end)
end
function PuddleService.Destroy(): ()
	initialized = false
	for _, conn in connections do conn:Disconnect() end
	table.clear(connections)
	table.clear(activePuddles)
	clockFn, remotes = os.time, nil
end
return PuddleService
