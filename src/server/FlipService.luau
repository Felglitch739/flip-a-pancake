--!strict

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataService = require(script.Parent.DataService)
local ZoneService = require(script.Parent.ZoneService)
local TowerService = require(script.Parent.TowerService)
local FlipContract = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FlipContract") :: any)

local P = require(ReplicatedStorage.Shared.ProgressionContract)
local FlipService = {}

local readyAt: { [Player]: number } = {}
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
	for key in payload do
		if key ~= "Timing" then return reject("InvalidPayload") end
	end

	local timing = payload.Timing
	if typeof(timing) ~= "number" or timing ~= timing or math.abs(timing) == math.huge or timing < 0 or timing > 1 then
		return reject("InvalidTiming")
	end

	local profile = DataService.GetProfile(player)
	if not profile then return reject("NoProfile") end

	local now = os.clock()
	if now < (readyAt[player] or 0) then return reject("Cooldown") end

	local griddle, publicZone, station = ZoneService.GetGriddleContext(player)
	if not griddle then return reject("TooFarFromGriddle") end

	local zone = if griddle == "Home"
		then FlipContract.GetHighestUnlockedZone(profile.Data.UnlockedZones)
		else publicZone
	if not zone or profile.Data.UnlockedZones[zone] ~= true then return reject("ZoneLocked") end

	local gear = profile.Data.Gear
	local pan = P.Find("Pan", gear.ActivePan)
	if not pan or not gear.Pan[pan.Id] then return reject("InvalidPan") end
	if not gear.Griddle[gear.ActiveGriddle] or not P.Find("Griddle", gear.ActiveGriddle) then return reject("InvalidGriddle") end
	local force = profile.Data.Force
	if typeof(force) ~= "number" or force ~= force or force == math.huge or force < FlipContract.GetRequiredForceForPan(pan.Tier) then
		return reject("InsufficientForce")
	end

	local latency = math.clamp(player:GetNetworkPing(), 0, FlipContract.MAX_LATENCY)
	local expected = FlipContract.TimingAt(workspace:GetServerTimeNow() - latency)
	if math.abs(timing - expected) > FlipContract.JITTER_ALLOWANCE * FlipContract.BAR_SWEEP_SPEED then
		return reject("TimingMismatch")
	end
	local quality: FlipContract.FlipQuality = FlipContract.EvaluateTiming(timing, force)
	local streak = if quality == "Perfect" then (perfectStreaks[player] or 0) + 1 else 0
	perfectStreaks[player] = streak

	local height,band,flightTime=FlipContract.Flight(force,quality,zone,griddle=="Home")
	local cooldown=math.max(FlipContract.FLIP_COOLDOWN_SECONDS,FlipContract.PICKUP_TIME+flightTime+FlipContract.REVEAL_TIME)
	readyAt[player]=now+cooldown
	local critterResult: FlipContract.CritterResult? = nil
	if quality ~= "Burnt" then
		local speciesMult, sizeMult, skinMult = P.Multipliers(gear, profile.Data.Upgrades, griddle == "Home", quality == "Perfect")
		-- TODO: apply server-side Pity once thresholds exist in DECISIONS.md
		local eligible: {FlipContract.WeightedEntry}={}
		for i=1,band do table.insert(eligible,FlipContract.CRITTER_POOL[i]) end
		local species = rollWeighted(eligible, speciesMult)
		local size = rollWeighted(FlipContract.SIZE_TIERS, sizeMult)
		local skin = rollWeighted(FlipContract.SKIN_TIERS, skinMult)
		local uid = HttpService:GenerateGUID(false)
		profile.Data.Critters[uid] = { Id = species.Id, Size = size.Id, Skin = skin.Id }
		critterResult = { Uid = uid, Id = species.Id, Rarity = species.Rarity or "Common", Size = size.Id, Skin = skin.Id }
	end

	return {
		Accepted = true,
		Quality = quality,
		Zone = zone,
		Griddle = griddle,
		Station = station,
		Pan = pan.Id,
		Critter = critterResult,
		Cooldown = cooldown,
		Height=height, Band=band, FlightTime=flightTime,
		PerfectStreak = streak,
	}
end

function FlipService.Init(): ()
	if initialized then return end
	initialized = true
	local remotes = FlipContract.GetRemotes()
	table.insert(connections, remotes.FlipIntent.OnServerEvent:Connect(function(player: Player, rawPayload: unknown)
		local result = FlipService.ProcessIntent(player, rawPayload)
		remotes.FlipResult:FireClient(player, result)
		if result.Accepted then
			local c = result.Critter
			-- Presentation only. Keep inventory UIDs private.
			remotes.FlipPresentation:FireAllClients({
				UserId = player.UserId, Station = result.Station, Pan = result.Pan,
				Quality = result.Quality, Streak = result.PerfectStreak,
				Height=result.Height, Band=result.Band, FlightTime=result.FlightTime, Zone=result.Zone,
				Reveal = if c then {Id = c.Id, Rarity = c.Rarity, Size = c.Size, Skin = c.Skin} else nil,
			})
			-- Wait for the reveal to end so the pen does not spoil it.
			if c then
				task.delay(result.Cooldown, function()
					if player.Parent == Players then TowerService.WelcomeCritter(player, c.Uid) end
				end)
			end
		end
	end))
	table.insert(connections, Players.PlayerRemoving:Connect(function(player: Player)
		readyAt[player] = nil
		perfectStreaks[player] = nil
	end))
end

function FlipService.Destroy(): ()
	for _, conn in connections do conn:Disconnect() end
	table.clear(connections)
	table.clear(readyAt)
	table.clear(perfectStreaks)
	initialized = false
end

return FlipService
