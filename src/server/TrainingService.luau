--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataService = require(script.Parent.DataService)
local ZoneService = require(script.Parent.ZoneService)
local ShopContract = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ShopContract") :: any)

local FORBIDDEN_KEYS: { string } = { "Force", "Amount", "Gain", "Cooldown", "Training", "TrainingTier", "Syrup", "Accepted", "Upgrades" }

local TRAINING_RANGE = 7
local TrainingService = {}
local lastTrainAt: { [Player]: number } = {}
local connections: { RBXScriptConnection } = {}
local initialized = false
local clockFn: () -> number = os.clock

local function isFiniteNumber(value: unknown): boolean
	return typeof(value) == "number" and value == value and math.abs(value) ~= math.huge
end
local function isFiniteInt(value: unknown): boolean
	return isFiniteNumber(value) and value == math.floor(value :: number)
end

local function buildState(accepted: boolean?, reason: string?, force: number, gain: number?, trainingTier: number, remainingCooldown: number?): ShopContract.TrainForceStatePayload
	return { Accepted = accepted, Reason = reason, Force = force, Gain = gain, TrainingTier = trainingTier, Cooldown = ShopContract.TRAINING_COOLDOWN_SECONDS, RemainingCooldown = remainingCooldown }
end

local function getRemainingCooldown(player: Player, now: number): number
	local prev = lastTrainAt[player]
	if not prev then return 0 end
	return math.max(0, ShopContract.TRAINING_COOLDOWN_SECONDS - (now - prev))
end

function TrainingService.SetClock(fn: (() -> number)?): ()
	clockFn = fn or os.clock
end

function TrainingService.ProcessTrainIntent(player: Player, rawPayload: unknown, profileOverride: DataService.PlayerProfile?): ShopContract.TrainForceStatePayload
	local profile = profileOverride or DataService.GetProfile(player)
	local fallbackForce = if profile and isFiniteNumber(profile.Data.Force) then profile.Data.Force else 0
	local fallbackTier = if profile and isFiniteInt(profile.Data.Upgrades.Training) then profile.Data.Upgrades.Training else ShopContract.MIN_TRAINING_TIER

	if typeof(rawPayload) ~= "table" then return buildState(false, "InvalidPayload", fallbackForce, nil, fallbackTier, nil) end
	local payload = rawPayload :: { [string]: unknown }
	for _, key in FORBIDDEN_KEYS do
		if payload[key] ~= nil then return buildState(false, "InvalidPayload", fallbackForce, nil, fallbackTier, nil) end
	end
	if not profile then return buildState(false, "NoProfile", 0, nil, ShopContract.MIN_TRAINING_TIER, nil) end

	local data = profile.Data
	local trainingTier = data.Upgrades.Training
	if not isFiniteInt(trainingTier) or trainingTier < ShopContract.MIN_TRAINING_TIER or trainingTier > ShopContract.MAX_TRAINING_TIER then
		return buildState(false, "InvalidTrainingTier", fallbackForce, nil, ShopContract.MIN_TRAINING_TIER, nil)
	end

	local now = clockFn()
	if payload.Action == "Sync" then
		return buildState(true, nil, fallbackForce, 0, trainingTier, getRemainingCooldown(player, now))
	end
	if payload.Action ~= nil and payload.Action ~= "Train" then
		return buildState(false, "InvalidAction", fallbackForce, nil, trainingTier, nil)
	end

	local plot = ZoneService.GetPlot(player)
	local station = if plot then plot:FindFirstChild("TrainingAnchor") else nil
	local position = ZoneService.GetPlayerPosition(player)
	if not station or not station:IsA("BasePart") or not position
		or not ((position - station.Position).Magnitude <= TRAINING_RANGE) then
		return buildState(false, "TooFarFromTraining", fallbackForce, nil, trainingTier, nil)
	end
	local remaining = getRemainingCooldown(player, now)
	if remaining > 0 then
		return buildState(false, "Cooldown", fallbackForce, nil, trainingTier, remaining)
	end

	if not isFiniteNumber(data.Force) then
		return buildState(false, "InvalidForce", 0, nil, trainingTier, nil)
	end

	lastTrainAt[player] = now
	local gain = ShopContract.GetForceGain(trainingTier)
	data.Force += gain
	return buildState(true, nil, data.Force, gain, trainingTier, ShopContract.TRAINING_COOLDOWN_SECONDS)
end

local function onPlayerJoined(player: Player, remotes: ShopContract.Remotes)
	task.spawn(function()
		while initialized and player.Parent == Players do
			local profile = DataService.GetProfile(player)
			if profile then
				remotes.TrainForceState:FireClient(player, buildState(true, nil, profile.Data.Force, 0, profile.Data.Upgrades.Training, getRemainingCooldown(player, clockFn())))
				return
			end
			task.wait(0.1)
		end
	end)
end

function TrainingService.Init(): ()
	if initialized then return end
	initialized = true
	local remotes = ShopContract.GetRemotes()
	table.insert(connections, remotes.TrainForceIntent.OnServerEvent:Connect(function(player: Player, rawPayload: unknown)
		remotes.TrainForceState:FireClient(player, TrainingService.ProcessTrainIntent(player, rawPayload))
	end))
	table.insert(connections, Players.PlayerAdded:Connect(function(player: Player) onPlayerJoined(player, remotes) end))
	table.insert(connections, Players.PlayerRemoving:Connect(function(player: Player) lastTrainAt[player] = nil end))
	for _, player in Players:GetPlayers() do onPlayerJoined(player, remotes) end
end

function TrainingService.Destroy(): ()
	initialized = false
	for _, conn in connections do conn:Disconnect() end
	table.clear(connections)
	table.clear(lastTrainAt)
	clockFn = os.clock
end

return TrainingService
