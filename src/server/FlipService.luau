--!strict

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataService = require(script.Parent.DataService)
local FlipContract = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FlipContract") :: any)

local FORBIDDEN_KEYS: { string } = { "Quality", "Critter", "Rarity", "Force", "Pan", "Result", "Accepted" }

local FlipService = {}

local lastFlipAt: { [Player]: number } = {}
local perfectStreaks: { [Player]: number } = {}
local connections: { RBXScriptConnection } = {}
local initialized = false
local rng = Random.new()

local function reject(reason: string): FlipContract.FlipResultPayload
	return { Accepted = false, Reason = reason }
end

local function rollWeighted(entries: { FlipContract.WeightedEntry }, rareMultiplier: number): FlipContract.WeightedEntry
	local total = 0
	for i, entry in entries do
		total += if i == 1 then entry.Weight else entry.Weight * rareMultiplier
	end
	local pick = rng:NextNumber() * total
	local cumulative = 0
	for i, entry in entries do
		cumulative += if i == 1 then entry.Weight else entry.Weight * rareMultiplier
		if pick <= cumulative then return entry end
	end
	return entries[1]
end

function FlipService.ProcessIntent(player: Player, rawPayload: unknown): FlipContract.FlipResultPayload
	if typeof(rawPayload) ~= "table" then return reject("InvalidPayload") end
	local payload = rawPayload :: { [string]: unknown }
	for _, key in FORBIDDEN_KEYS do
		if payload[key] ~= nil then return reject("InvalidPayload") end
	end

	local timing = payload.Timing
	if typeof(timing) ~= "number" or timing ~= timing or math.abs(timing) == math.huge or timing < 0 or timing > 1 then
		return reject("InvalidTiming")
	end

	local profile = DataService.GetProfile(player)
	if not profile then return reject("NoProfile") end

	local now = os.clock()
	local prev = lastFlipAt[player]
	if prev and (now - prev) < FlipContract.FLIP_COOLDOWN_SECONDS then return reject("Cooldown") end

	local griddle = if payload.Griddle == nil then "Home" else payload.Griddle
	if griddle ~= "Home" and griddle ~= "Public" then return reject("InvalidGriddle") end
	-- TODO (M06): validate player proximity to physical griddle

	if payload.Zone ~= nil then
		if not FlipContract.IsValidZone(payload.Zone) or profile.Data.UnlockedZones[payload.Zone :: string] ~= true then
			return reject("ZoneLocked")
		end
	end
	local zone: FlipContract.ZoneId = if griddle == "Home"
		then FlipContract.GetHighestUnlockedZone(profile.Data.UnlockedZones)
		else (payload.Zone or "Breakfast") :: FlipContract.ZoneId
	if profile.Data.UnlockedZones[zone] ~= true then return reject("ZoneLocked") end

	local panTier = profile.Data.Upgrades.Pan
	if typeof(panTier) ~= "number" or panTier ~= math.floor(panTier) or panTier < 1 or panTier > FlipContract.MAX_PAN_TIER then
		return reject("InvalidPan")
	end
	local force = profile.Data.Force
	if typeof(force) ~= "number" or force ~= force or force < FlipContract.GetRequiredForceForPan(panTier) then
		return reject("InsufficientForce")
	end

	lastFlipAt[player] = now
	local quality: FlipContract.FlipQuality = FlipContract.EvaluateTiming(timing, force)
	local streak = if quality == "Perfect" then (perfectStreaks[player] or 0) + 1 else 0
	perfectStreaks[player] = streak

	local critterResult: FlipContract.CritterResult? = nil
	if quality ~= "Burnt" then
		local rareMult = (if griddle == "Home" then FlipContract.HOME_RATE_MULTIPLIER else 1)
			* (if quality == "Perfect" then FlipContract.PERFECT_RARE_BOOST else 1)
		-- TODO: apply server-side Pity once thresholds exist in DECISIONS.md
		local species = rollWeighted(FlipContract.CRITTER_POOL, rareMult)
		local size = rollWeighted(FlipContract.SIZE_TIERS, rareMult)
		local skin = rollWeighted(FlipContract.SKIN_TIERS, rareMult)
		local uid = HttpService:GenerateGUID(false)
		profile.Data.Critters[uid] = { Id = species.Id, Size = size.Id, Skin = skin.Id }
		critterResult = { Uid = uid, Id = species.Id, Rarity = species.Rarity or "Common", Size = size.Id, Skin = skin.Id }
	end

	return {
		Accepted = true,
		Quality = quality,
		Zone = zone,
		Griddle = griddle :: FlipContract.GriddleContext,
		Critter = critterResult,
		Cooldown = FlipContract.FLIP_COOLDOWN_SECONDS,
		PerfectStreak = streak,
	}
end

function FlipService.Init(): ()
	if initialized then return end
	initialized = true
	local remotes = FlipContract.GetRemotes()
	table.insert(connections, remotes.FlipIntent.OnServerEvent:Connect(function(player: Player, rawPayload: unknown)
		remotes.FlipResult:FireClient(player, FlipService.ProcessIntent(player, rawPayload))
	end))
	table.insert(connections, Players.PlayerRemoving:Connect(function(player: Player)
		lastFlipAt[player] = nil
		perfectStreaks[player] = nil
	end))
end

function FlipService.Destroy(): ()
	for _, conn in connections do conn:Disconnect() end
	table.clear(connections)
	table.clear(lastFlipAt)
	table.clear(perfectStreaks)
	initialized = false
end

return FlipService
