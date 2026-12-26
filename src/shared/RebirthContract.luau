--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FlipContract = require(script.Parent.FlipContract)

export type RebirthTierDef = {
	Tier: number,
	Cost: number,
	UnlockZone: FlipContract.ZoneId?,
	Label: string,
	IsPlaceholder: boolean,
}
export type RebirthIntentPayload = { Action: ("Rebirth" | "Sync")? }
export type RebirthStatePayload = {
	Accepted: boolean?,
	Reason: string?,
	Action: string?,
	Rebirth: number,
	Syrup: number,
	NextTier: number?,
	NextCost: number?,
	NextUnlockZone: string?,
	NextIsPlaceholder: boolean?,
	CanRebirth: boolean,
	UnlockedZones: { [string]: boolean },
}
export type Remotes = { RebirthIntent: RemoteEvent, RebirthState: RemoteEvent }

local RebirthContract = {}
RebirthContract.REMOTES_FOLDER_NAME = "Remotes"
RebirthContract.REMOTE_NAMES = { "RebirthIntent", "RebirthState" }
RebirthContract.REBIRTH_COOLDOWN_SECONDS = 1.0 -- TODO: finalize rebirth anti-spam cooldown if needed

-- Tier 1 cost (25,000 Syrup -> Brunch) is confirmed in GAME_CONTEXT.md.
-- TODO: confirm 2nd rebirth cost & Dessert Bar unlock rule in DECISIONS.md; rebirth bonus multipliers TODO.
RebirthContract.REBIRTH_TIERS = {
	[1] = { Tier = 1, Cost = 25000, UnlockZone = "Brunch", Label = "Brunch", IsPlaceholder = false },
	[2] = { Tier = 2, Cost = 100000, UnlockZone = "DessertBar", Label = "Dessert Bar (TODO)", IsPlaceholder = true },
} :: { [number]: RebirthTierDef }
-- Trial economy: retain both M05 anchors. Later costs grow linearly.
-- Each additional Rebirth adds less income, asymptotically approaching double.
RebirthContract.BONUS_SCALE = 4
function RebirthContract.IncomeFactor(count: number): number
	return 1 + count / (count + RebirthContract.BONUS_SCALE)
end
RebirthContract.RESET_SUMMARY = {
	"Pay cost only. Force resets. Pan & batter fall to last +5 milestone.",
}
RebirthContract.KEEP_SUMMARY = {
	"Keep gear, griddle, gym, pets, pen critters, slots and zones.",
}

function RebirthContract.GetTier(tier: number): RebirthTierDef?
	if typeof(tier) ~= "number" or tier ~= math.floor(tier) then return nil end
	if tier <= 0 or tier == math.huge then return nil end
	if tier <= 2 then return RebirthContract.REBIRTH_TIERS[tier] end
	local first, second = RebirthContract.REBIRTH_TIERS[1], RebirthContract.REBIRTH_TIERS[2]
	local cost = second.Cost + (tier - 2) * (second.Cost - first.Cost)
	if cost == math.huge then return nil end
	return {Tier = tier, Cost = cost, Label = "Income", IsPlaceholder = true, UnlockZone = nil}
end

function RebirthContract.GetNextTier(currentRebirth: number): RebirthTierDef?
	if typeof(currentRebirth) ~= "number" or currentRebirth ~= math.floor(currentRebirth) or currentRebirth < 0 then
		return nil
	end
	if currentRebirth + 1 == currentRebirth then return nil end
	return RebirthContract.GetTier(currentRebirth + 1)
end

function RebirthContract.CanAffordNextRebirth(currentRebirth: number, syrup: number): boolean
	if typeof(syrup) ~= "number" or syrup ~= syrup or syrup == math.huge then return false end
	local nextTier = RebirthContract.GetNextTier(currentRebirth)
	return nextTier ~= nil and syrup >= nextTier.Cost
end

function RebirthContract.GetRemotes(): Remotes
	local result: { [string]: RemoteEvent } = {}
	if RunService:IsServer() then
		local folder = ReplicatedStorage:FindFirstChild(RebirthContract.REMOTES_FOLDER_NAME)
		if not folder then
			local created = Instance.new("Folder")
			created.Name = RebirthContract.REMOTES_FOLDER_NAME
			created.Parent = ReplicatedStorage
			folder = created
		end
		for _, name in RebirthContract.REMOTE_NAMES do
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
	local folder = ReplicatedStorage:WaitForChild(RebirthContract.REMOTES_FOLDER_NAME)
	for _, name in RebirthContract.REMOTE_NAMES do
		result[name] = folder:WaitForChild(name) :: RemoteEvent
	end
	return (result :: any) :: Remotes
end

return RebirthContract
