--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local P = require(script.Parent.ProgressionContract)

export type UpgradeCategory = "Griddle" | "Pan" | "Batter" | "Slots" | "Training"
export type UpgradesSnapshot = P.Levels
export type ShopBuyIntentPayload = { Action: ("Buy" | "Equip" | "Sync")?, Model: string?, Category: UpgradeCategory?, TargetTier: number? }
export type ShopStatePayload = { Accepted: boolean?, Reason: string?, Category: UpgradeCategory?, NewTier: number?, PricePaid: number?, Syrup: number, Force: number, Upgrades: UpgradesSnapshot, NextPrices: { [UpgradeCategory]: number? }, Gear: P.Gear, Cap: number }
export type TrainForceIntentPayload = { Action: ("Train" | "Sync")? }
export type TrainForceStatePayload = { Accepted: boolean?, Reason: string?, Force: number, Gain: number?, TrainingTier: number, Cooldown: number, RemainingCooldown: number? }
export type Remotes = { ShopBuyIntent: RemoteEvent, ShopState: RemoteEvent, TrainForceIntent: RemoteEvent, TrainForceState: RemoteEvent }

local ShopContract = {}
ShopContract.REMOTES_FOLDER_NAME = "Remotes"
ShopContract.REMOTE_NAMES = { "ShopBuyIntent", "ShopState", "TrainForceIntent", "TrainForceState" }
ShopContract.CATEGORIES = { "Pan", "Griddle", "Batter", "Slots", "Training" } :: { UpgradeCategory }
ShopContract.MIN_SLOTS, ShopContract.MAX_SLOTS = 3, 8
ShopContract.MIN_TRAINING_TIER, ShopContract.MAX_TRAINING_TIER = 0, P.MaxLevel
ShopContract.TRAINING_COOLDOWN_SECONDS = 0.75
ShopContract.TRAINING_RANGE = 7
-- Trial curve anchored to the previous M04 placeholder costs, not final pricing.
local basePrices: {[string]: number} = {Pan = 25, Griddle = 25, Batter = 25, Training = 30}
local slotPrices: {[number]: number} = { [4] = 20, [5] = 40, [6] = 80, [7] = 160, [8] = 320 }
function ShopContract.IsValidCategory(category: unknown): boolean
	return typeof(category) == "string" and (category == "Slots" or basePrices[category] ~= nil)
end
function ShopContract.GetBounds(category: UpgradeCategory): (number, number)
	if category == "Slots" then return ShopContract.MIN_SLOTS, ShopContract.MAX_SLOTS end
	return 0, P.MaxLevel
end
function ShopContract.GetUpgradePrice(category: UpgradeCategory, targetTier: number): number?
	if category == "Slots" then return slotPrices[targetTier] end
	if targetTier < 1 or targetTier > P.MaxLevel or targetTier % 1 ~= 0 then return nil end
	return basePrices[category] * targetTier ^ 2
end
function ShopContract.GetForceGain(trainingTier: number): number
	return P.Factor(trainingTier)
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
