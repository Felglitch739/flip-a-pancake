--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FlipContract = require(script.Parent.FlipContract)

export type UpgradeCategory = "Pan" | "Batter" | "Slots" | "Training"
export type UpgradesSnapshot = { Pan: number, Batter: number, Slots: number, Training: number }
export type ShopBuyIntentPayload = { Action: ("Buy" | "Sync")?, Category: UpgradeCategory?, TargetTier: number? }
export type ShopStatePayload = { Accepted: boolean?, Reason: string?, Category: UpgradeCategory?, NewTier: number?, PricePaid: number?, Syrup: number, Force: number, Upgrades: UpgradesSnapshot, NextPrices: { [UpgradeCategory]: number? }, NextPanRequiredForce: number? }
export type TrainForceIntentPayload = { Action: ("Train" | "Sync")? }
export type TrainForceStatePayload = { Accepted: boolean?, Reason: string?, Force: number, Gain: number?, TrainingTier: number, Cooldown: number, RemainingCooldown: number? }
export type Remotes = { ShopBuyIntent: RemoteEvent, ShopState: RemoteEvent, TrainForceIntent: RemoteEvent, TrainForceState: RemoteEvent }

local ShopContract = {}
ShopContract.REMOTES_FOLDER_NAME = "Remotes"
ShopContract.REMOTE_NAMES = { "ShopBuyIntent", "ShopState", "TrainForceIntent", "TrainForceState" }
ShopContract.CATEGORIES = { "Pan", "Batter", "Slots", "Training" } :: { UpgradeCategory }
ShopContract.MIN_PAN_TIER, ShopContract.MAX_PAN_TIER = 1, FlipContract.MAX_PAN_TIER
ShopContract.MIN_BATTER_TIER, ShopContract.MAX_BATTER_TIER = 1, 3
ShopContract.MIN_SLOTS, ShopContract.MAX_SLOTS = 3, 8
ShopContract.MIN_TRAINING_TIER, ShopContract.MAX_TRAINING_TIER = 1, 3
ShopContract.TRAINING_STATION_NAMES = { [1] = "Dumbbell", [2] = "Bar", [3] = "Machine" } :: { [number]: string }

-- TODO: replace placeholder prices, Batter multipliers, cooldown, and Force gains from PRD
ShopContract.PAN_PRICES = { [2] = 25, [3] = 100 } :: { [number]: number } -- TODO: finalize Pan prices from PRD
ShopContract.BATTER_PRICES = { [2] = 25, [3] = 100 } :: { [number]: number } -- TODO: finalize Batter prices from PRD
ShopContract.SLOTS_PRICES = { [4] = 20, [5] = 40, [6] = 80, [7] = 160, [8] = 320 } :: { [number]: number } -- TODO: finalize Slot prices from PRD
ShopContract.TRAINING_PRICES = { [2] = 30, [3] = 120 } :: { [number]: number } -- TODO: finalize Training station prices from PRD
ShopContract.BATTER_MULTIPLIERS = { [1] = 1, [2] = 1.5, [3] = 2 } :: { [number]: number } -- TODO: finalize Batter multipliers from PRD
ShopContract.TRAINING_COOLDOWN_SECONDS = 0.75 -- TODO: finalize Force training cooldown
ShopContract.FORCE_GAIN_BY_TRAINING_TIER = { [1] = 1, [2] = 3, [3] = 6 } :: { [number]: number } -- TODO: finalize Force gain per training tier

function ShopContract.IsValidCategory(category: unknown): boolean
	return category == "Pan" or category == "Batter" or category == "Slots" or category == "Training"
end
function ShopContract.GetBounds(category: UpgradeCategory): (number, number)
	if category == "Pan" then return ShopContract.MIN_PAN_TIER, ShopContract.MAX_PAN_TIER end
	if category == "Batter" then return ShopContract.MIN_BATTER_TIER, ShopContract.MAX_BATTER_TIER end
	if category == "Slots" then return ShopContract.MIN_SLOTS, ShopContract.MAX_SLOTS end
	return ShopContract.MIN_TRAINING_TIER, ShopContract.MAX_TRAINING_TIER
end
function ShopContract.GetUpgradePrice(category: UpgradeCategory, targetTier: number): number?
	if category == "Pan" then return ShopContract.PAN_PRICES[targetTier] end
	if category == "Batter" then return ShopContract.BATTER_PRICES[targetTier] end
	if category == "Slots" then return ShopContract.SLOTS_PRICES[targetTier] end
	if category == "Training" then return ShopContract.TRAINING_PRICES[targetTier] end
	return nil
end
function ShopContract.GetBatterMultiplier(batterTier: number): number
	return ShopContract.BATTER_MULTIPLIERS[batterTier] or 1
end
function ShopContract.GetForceGain(trainingTier: number): number
	return ShopContract.FORCE_GAIN_BY_TRAINING_TIER[trainingTier] or 0
end
function ShopContract.GetRequiredForceForPan(panTier: number): number
	return FlipContract.GetRequiredForceForPan(panTier)
end
function ShopContract.GetRemotes(): Remotes
	local result: { [string]: RemoteEvent } = {}
	if RunService:IsServer() then
		local folder = ReplicatedStorage:FindFirstChild(ShopContract.REMOTES_FOLDER_NAME)
		if not folder then
			local created = Instance.new("Folder")
			created.Name = ShopContract.REMOTES_FOLDER_NAME
			created.Parent = ReplicatedStorage
			folder = created
		end
		for _, name in ShopContract.REMOTE_NAMES do
			local ev = folder:FindFirstChild(name)
			if not (ev and ev:IsA("RemoteEvent")) then
				local createdEv = Instance.new("RemoteEvent")
				createdEv.Name = name
				createdEv.Parent = folder
				ev = createdEv
			end
			result[name] = ev :: RemoteEvent
		end
		return (result :: any) :: Remotes
	end
	local folder = ReplicatedStorage:WaitForChild(ShopContract.REMOTES_FOLDER_NAME)
	for _, name in ShopContract.REMOTE_NAMES do result[name] = folder:WaitForChild(name) :: RemoteEvent end
	return (result :: any) :: Remotes
end
return ShopContract
