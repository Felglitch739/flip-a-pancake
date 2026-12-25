--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataService = require(script.Parent.DataService)
local ShopContract = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ShopContract") :: any)

local P = require(ReplicatedStorage.Shared.ProgressionContract)
local Flip = require(ReplicatedStorage.Shared.FlipContract)
local lastRequest: {[Player]: number} = {}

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
	local upgrades = table.clone(data.Upgrades)
	local cap = P.Cap(data.Rebirth)
	local nextPrices: { [ShopContract.UpgradeCategory]: number? } = {}
	for _, cat in ShopContract.CATEGORIES do
		local _, maxTier = ShopContract.GetBounds(cat)
		local current = (upgrades :: any)[cat]
		nextPrices[cat] = if isFiniteInt(current) and current < maxTier and (cat == "Slots" or current < cap) then ShopContract.GetUpgradePrice(cat, current + 1) else nil
	end
	return { Accepted = accepted, Reason = reason, Category = category, NewTier = newTier, PricePaid = pricePaid, Syrup = data.Syrup, Force = data.Force, Upgrades = upgrades, NextPrices = nextPrices, Gear = table.clone(data.Gear), Cap = cap }
end

local function reject(profile: DataService.PlayerProfile?, reason: string): ShopContract.ShopStatePayload
	if profile then return buildState(profile.Data, false, reason, nil, nil, nil) end
	return { Accepted = false, Reason = reason, Syrup = 0, Force = 0, Upgrades = { Pan = 0, Griddle = 0, Batter = 0, Slots = 3, Training = 0 }, NextPrices = {}, Gear = P.DefaultGear(), Cap = 0 }
end

function ShopService.ProcessBuyIntent(player: Player, rawPayload: unknown, profileOverride: DataService.PlayerProfile?): ShopContract.ShopStatePayload
	local profile = profileOverride or DataService.GetProfile(player)
	if typeof(rawPayload) ~= "table" then return reject(profile, "InvalidPayload") end
	local payload = rawPayload :: { [string]: unknown }
	for key in payload do
		if key == "Action" then continue end
		if key == "Category" and (payload.Action == "Buy" or payload.Action == "Equip") then continue end
		if key == "Model" and payload.Action == "Equip" then continue end
		if key == "TargetTier" and payload.Action == "Buy" then continue end
		return reject(profile, "InvalidPayload")
	end
	if not profile then return reject(nil, "NoProfile") end

	local data = profile.Data
	if payload.Action == "Sync" then return buildState(data, true, nil, nil, nil, nil) end
	if payload.Action ~= "Equip" and payload.Action ~= "Buy" then return reject(profile, "InvalidAction") end
	if not ShopContract.IsValidCategory(payload.Category) then return reject(profile, "InvalidCategory") end

	local category = payload.Category :: ShopContract.UpgradeCategory
	if payload.Action == "Equip" then
		if typeof(payload.Model) ~= "string" then return reject(profile, "InvalidModel") end
		local item = P.Find(category, payload.Model)
		if not item or (data.Gear :: any)[category][item.Id] ~= true then return reject(profile, "NotOwned") end
		if category == "Pan" then
			if not isFiniteNumber(data.Force) or data.Force < Flip.GetRequiredForceForPan(item.Tier) then
				return reject(profile, "InsufficientForce")
			end
			data.Gear.PreferredPan = item.Id
			P.ResolvePan(data.Gear, data.Force)
		else
			data.Gear.ActiveGriddle = item.Id
		end
		return buildState(data, true, nil, category, nil, nil)
	end
	local minTier, maxTier = ShopContract.GetBounds(category)
	local upgrades = data.Upgrades :: any
	local current = upgrades[category]
	if not isFiniteInt(current) or current < minTier or current > maxTier then return reject(profile, "InvalidState") end

	if payload.TargetTier == nil then return reject(profile, "MissingTarget") else
		if not isFiniteInt(payload.TargetTier) then return reject(profile, "InvalidTargetTier") end
		local targetTier = payload.TargetTier :: number
		if targetTier > maxTier then return reject(profile, "ExceedsMax") end
		if targetTier ~= current + 1 then return reject(profile, "TierSkipped") end
	end
	if current >= maxTier then return reject(profile, "MaxTier") end

	local nextTier = current + 1
	if category ~= "Slots" and nextTier > P.Cap(data.Rebirth) then return reject(profile, "RebirthRequired") end
	local price = ShopContract.GetUpgradePrice(category, nextTier)
	if not isFiniteNumber(price) or (price :: number) < 0 then return reject(profile, "Unavailable") end
	if not isFiniteNumber(data.Syrup) or data.Syrup < (price :: number) then return reject(profile, "InsufficientSyrup") end

	data.Syrup -= price :: number
	upgrades[category] = nextTier
	P.Unlock(data.Gear, data.Upgrades)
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
		local now = os.clock()
		if now - (lastRequest[player] or -math.huge) < 0.08 then return end
		lastRequest[player] = now
		remotes.ShopState:FireClient(player, ShopService.ProcessBuyIntent(player, rawPayload))
	end))
	table.insert(connections, Players.PlayerRemoving:Connect(function(player) lastRequest[player] = nil end))
	table.insert(connections, Players.PlayerAdded:Connect(function(player: Player) onPlayerJoined(player, remotes) end))
	for _, player in Players:GetPlayers() do onPlayerJoined(player, remotes) end
end

function ShopService.Destroy(): ()
	initialized = false
	for _, conn in connections do conn:Disconnect() end
	table.clear(connections)
	table.clear(lastRequest)
end

return ShopService
