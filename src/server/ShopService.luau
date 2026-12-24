--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataService = require(script.Parent.DataService)
local ShopContract = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ShopContract") :: any)

local FORBIDDEN_KEYS: { string } = { "Syrup", "Price", "Cost", "Tier", "Level", "Force", "Multiplier", "Gain", "Accepted", "Upgrades", "Pan", "Batter", "Slots", "Training" }

local ShopService = {}
local connections: { RBXScriptConnection } = {}
local initialized = false

local function isFiniteNumber(value: unknown): boolean
	return typeof(value) == "number" and value == value and math.abs(value) ~= math.huge
end
local function isFiniteInt(value: unknown): boolean
	return isFiniteNumber(value) and value == math.floor(value :: number)
end

local function buildState(data: DataService.ProfileData, accepted: boolean?, reason: string?, category: ShopContract.UpgradeCategory?, newTier: number?, pricePaid: number?): ShopContract.ShopStatePayload
	local upgrades: ShopContract.UpgradesSnapshot = { Pan = data.Upgrades.Pan, Batter = data.Upgrades.Batter, Slots = data.Upgrades.Slots, Training = data.Upgrades.Training }
	local nextPrices: { [ShopContract.UpgradeCategory]: number? } = {}
	for _, cat in ShopContract.CATEGORIES do
		local _, maxTier = ShopContract.GetBounds(cat)
		local current = (upgrades :: any)[cat]
		nextPrices[cat] = if isFiniteInt(current) and current < maxTier then ShopContract.GetUpgradePrice(cat, current + 1) else nil
	end
	local nextPanReq = if isFiniteInt(upgrades.Pan) and upgrades.Pan < ShopContract.MAX_PAN_TIER then ShopContract.GetRequiredForceForPan(upgrades.Pan + 1) else nil
	return { Accepted = accepted, Reason = reason, Category = category, NewTier = newTier, PricePaid = pricePaid, Syrup = data.Syrup, Force = data.Force, Upgrades = upgrades, NextPrices = nextPrices, NextPanRequiredForce = nextPanReq }
end

local function reject(profile: DataService.PlayerProfile?, reason: string): ShopContract.ShopStatePayload
	if profile then return buildState(profile.Data, false, reason, nil, nil, nil) end
	return { Accepted = false, Reason = reason, Syrup = 0, Force = 0, Upgrades = { Pan = ShopContract.MIN_PAN_TIER, Batter = ShopContract.MIN_BATTER_TIER, Slots = ShopContract.MIN_SLOTS, Training = ShopContract.MIN_TRAINING_TIER }, NextPrices = {}, NextPanRequiredForce = ShopContract.GetRequiredForceForPan(2) }
end

function ShopService.ProcessBuyIntent(player: Player, rawPayload: unknown, profileOverride: DataService.PlayerProfile?): ShopContract.ShopStatePayload
	local profile = profileOverride or DataService.GetProfile(player)
	if typeof(rawPayload) ~= "table" then return reject(profile, "InvalidPayload") end
	local payload = rawPayload :: { [string]: unknown }
	for _, key in FORBIDDEN_KEYS do
		if payload[key] ~= nil then return reject(profile, "InvalidPayload") end
	end
	if not profile then return reject(nil, "NoProfile") end

	local data = profile.Data
	if payload.Action == "Sync" then return buildState(data, true, nil, nil, nil, nil) end
	if payload.Action ~= nil and payload.Action ~= "Buy" then return reject(profile, "InvalidAction") end
	if not ShopContract.IsValidCategory(payload.Category) then return reject(profile, "InvalidCategory") end

	local category = payload.Category :: ShopContract.UpgradeCategory
	local minTier, maxTier = ShopContract.GetBounds(category)
	local upgrades = data.Upgrades :: any
	local current = upgrades[category]
	if not isFiniteInt(current) or current < minTier or current > maxTier then return reject(profile, "InvalidState") end

	if payload.TargetTier ~= nil then
		if not isFiniteInt(payload.TargetTier) then return reject(profile, "InvalidTargetTier") end
		local targetTier = payload.TargetTier :: number
		if targetTier > maxTier then return reject(profile, "ExceedsMax") end
		if targetTier ~= current + 1 then return reject(profile, "TierSkipped") end
	end
	if current >= maxTier then return reject(profile, "MaxTier") end

	local nextTier = current + 1
	if category == "Pan" and (not isFiniteNumber(data.Force) or data.Force < ShopContract.GetRequiredForceForPan(nextTier)) then
		return reject(profile, "InsufficientForce")
	end

	local price = ShopContract.GetUpgradePrice(category, nextTier)
	if not isFiniteNumber(price) or (price :: number) < 0 then return reject(profile, "Unavailable") end
	if not isFiniteNumber(data.Syrup) or data.Syrup < (price :: number) then return reject(profile, "InsufficientSyrup") end

	data.Syrup -= price :: number
	upgrades[category] = nextTier
	return buildState(data, true, nil, category, nextTier, price)
end

local function onPlayerJoined(player: Player, remotes: ShopContract.Remotes)
	task.spawn(function()
		while initialized and player.Parent == Players do
			local profile = DataService.GetProfile(player)
			if profile then remotes.ShopState:FireClient(player, buildState(profile.Data, true, nil, nil, nil, nil)); return end
			task.wait(0.1)
		end
	end)
end

function ShopService.Init(): ()
	if initialized then return end
	initialized = true
	local remotes = ShopContract.GetRemotes()
	table.insert(connections, remotes.ShopBuyIntent.OnServerEvent:Connect(function(player: Player, rawPayload: unknown)
		remotes.ShopState:FireClient(player, ShopService.ProcessBuyIntent(player, rawPayload))
	end))
	table.insert(connections, Players.PlayerAdded:Connect(function(player: Player) onPlayerJoined(player, remotes) end))
	for _, player in Players:GetPlayers() do onPlayerJoined(player, remotes) end
end

function ShopService.Destroy(): ()
	initialized = false
	for _, conn in connections do conn:Disconnect() end
	table.clear(connections)
end

return ShopService
