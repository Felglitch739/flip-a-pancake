--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataService = require(script.Parent.DataService)
local RebirthContract = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RebirthContract"))

local FORBIDDEN_KEYS: { [string]: boolean } = {
	Syrup = true, Cost = true, Price = true, Rebirth = true, TargetRebirth = true,
	UnlockZone = true, UnlockedZones = true, Force = true, Upgrades = true,
	Critters = true, Pets = true, Admin = true, Bypass = true, Free = true,
}

local P = require(ReplicatedStorage.Shared.ProgressionContract)
local RebirthService = {}
local connections: { RBXScriptConnection } = {}
local lastRebirthAt: { [Player]: number } = {}
local inFlight: { [Player]: boolean } = {}
local initialized = false

local function copyZones(zones: { [string]: boolean }): { [string]: boolean }
	local out: { [string]: boolean } = {}
	for key, val in zones do
		if val == true then out[key] = true end
	end
	return out
end

local function buildState(data: DataService.ProfileData?, accepted: boolean?, reason: string?, action: string?): RebirthContract.RebirthStatePayload
	local rebirth = if data then math.max(0, math.floor(data.Rebirth)) else 0
	local syrup = if data and data.Syrup == data.Syrup then data.Syrup else 0
	local nextTier = RebirthContract.GetNextTier(rebirth)
	return {
		Accepted = accepted,
		Reason = reason,
		Action = action,
		Rebirth = rebirth,
		Syrup = syrup,
		NextTier = if nextTier then nextTier.Tier else nil,
		NextCost = if nextTier then nextTier.Cost else nil,
		NextUnlockZone = if nextTier then nextTier.UnlockZone else nil,
		NextIsPlaceholder = if nextTier then nextTier.IsPlaceholder else nil,
		CanRebirth = RebirthContract.CanAffordNextRebirth(rebirth, syrup),
		UnlockedZones = if data then copyZones(data.UnlockedZones) else { Breakfast = true },
	}
end

local function validatePayload(payload: unknown): (string?, string?)
	if typeof(payload) ~= "table" then return nil, "InvalidPayload" end
	local tbl = payload :: { [any]: any }
	for key in tbl do
		if typeof(key) ~= "string" then return nil, "InvalidPayload" end
		if FORBIDDEN_KEYS[key] then return nil, "ForbiddenPayloadKey" end
		if key ~= "Action" then return nil, "InvalidPayload" end
	end
	local action = tbl.Action
	if action ~= "Rebirth" and action ~= "Sync" then return nil, "InvalidAction" end
	return action, nil
end

function RebirthService.ProcessIntent(
	player: Player,
	payload: unknown,
	profileOverride: DataService.PlayerProfile?,
	clockOverride: (() -> number)?
): RebirthContract.RebirthStatePayload
	local profile = profileOverride or DataService.GetProfile(player)
	if not profile then return buildState(nil, false, "NoProfile", nil) end
	local data = profile.Data

	local action, err = validatePayload(payload)
	if err or not action then return buildState(data, false, err or "InvalidPayload", nil) end
	if action == "Sync" then return buildState(data, nil, nil, "Sync") end

	if inFlight[player] then return buildState(data, false, "RebirthInProgress", "Rebirth") end
	local now = if clockOverride then clockOverride() else os.clock()
	local prev = lastRebirthAt[player]
	if prev and (now - prev) < RebirthContract.REBIRTH_COOLDOWN_SECONDS then
		return buildState(data, false, "RebirthCooldown", "Rebirth")
	end

	inFlight[player] = true
	local currentRebirth = data.Rebirth
	local nextTier = RebirthContract.GetNextTier(currentRebirth)
	if not nextTier then
		inFlight[player] = nil
		return buildState(data, false, "InvalidRebirth", "Rebirth")
	end
	if not RebirthContract.CanAffordNextRebirth(currentRebirth, data.Syrup) then
		inFlight[player] = nil
		return buildState(data, false, "InsufficientSyrup", "Rebirth")
	end

	-- Atomic reset + rebirth increment + zone unlock (zero yields).
	-- Keeps: Critters, EquippedCritters, Upgrades.Slots, Pets, EquippedPets, Purchases, UnlockedZones, Pity, Rewards, Obby.
	data.Syrup -= nextTier.Cost
	data.Force = 0
	data.Upgrades.Pan -= data.Upgrades.Pan % P.Interval
	data.Upgrades.Batter -= data.Upgrades.Batter % P.Interval
	P.ResolvePan(data.Gear, data.Force)
	data.Rebirth = nextTier.Tier
	data.UnlockedZones.Breakfast = true
	if nextTier.UnlockZone then data.UnlockedZones[nextTier.UnlockZone] = true end
	lastRebirthAt[player] = now
	inFlight[player] = nil

	return buildState(data, true, nil, "Rebirth")
end

function RebirthService.Init(): ()
	if initialized then return end
	initialized = true
	local remotes = RebirthContract.GetRemotes()
	table.insert(connections, remotes.RebirthIntent.OnServerEvent:Connect(function(player: Player, payload: unknown)
		local state = RebirthService.ProcessIntent(player, payload)
		remotes.RebirthState:FireClient(player, state)
	end))
	table.insert(connections, Players.PlayerRemoving:Connect(function(player: Player)
		lastRebirthAt[player] = nil
		inFlight[player] = nil
	end))
end

function RebirthService.Destroy(): ()
	for _, conn in connections do conn:Disconnect() end
	table.clear(connections)
	table.clear(lastRebirthAt)
	table.clear(inFlight)
	initialized = false
end

return RebirthService
