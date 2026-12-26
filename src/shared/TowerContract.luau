--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

export type ZoneId = "Breakfast" | "Brunch" | "DessertBar"
export type CritterEntry = { Id: string, Size: string, Skin: string }
export type EquippedLayer = { Uid: string, Id: string, Size: string, Skin: string, SyrupPerSec: number }
export type TowerEquipIntentPayload = { Action: "Equip" | "Unequip" | "Sync", Uid: string? }
export type TowerStatePayload = { Inventory: {[string]: CritterEntry}?, Accepted: boolean?, Reason: string?, Syrup: number, SyrupPerSec: number, MaxSlots: number, Equipped: { EquippedLayer }, OfflineAward: number? }
export type PuddleClaimIntentPayload = { PuddleId: string?, Action: ("Claim" | "Sync")? }
export type PuddleInfo = { Id: string, Zone: ZoneId, ExpiresAt: number, Reward: number }
export type PuddleStatePayload = { Accepted: boolean?, Reason: string?, ClaimedId: string?, Reward: number?, Syrup: number?, ActivePuddles: { PuddleInfo } }
export type Remotes = { TowerEquipIntent: RemoteEvent, TowerState: RemoteEvent, PuddleClaimIntent: RemoteEvent, PuddleState: RemoteEvent }

local TowerContract = {}
TowerContract.REMOTES_FOLDER_NAME = "Remotes"
TowerContract.REMOTE_NAMES = { "TowerEquipIntent", "TowerState", "PuddleClaimIntent", "PuddleState" }
TowerContract.MIN_SLOTS = 3
TowerContract.MAX_SLOTS = 8
TowerContract.PEN_BED_TAG = "CritterPenBed"
TowerContract.OFFLINE_CAP_SECONDS = 28800 -- 8 hours (GAME_CONTEXT.md)
TowerContract.INCOME_TICK_SECONDS = 1 -- TODO: finalize income tick cadence
TowerContract.PUDDLE_LIFETIME_SECONDS = 60
TowerContract.PUDDLE_SPAWN_INTERVAL_SECONDS = 20 -- TODO: finalize puddle spawn frequency
TowerContract.ZONE_ORDER = { "Breakfast", "Brunch", "DessertBar" } :: { ZoneId }

-- TODO: replace placeholder base Syrup/sec and Size/Skin multipliers from PRD
TowerContract.BASE_SYRUP_PER_SEC = { ButterBlob = 1, BerryBear = 1, BaconDragon = 1, GoldenSyrupTitan = 1 } :: { [string]: number }
TowerContract.SIZE_MULTIPLIERS = { Normal = 1, Big = 1, Large = 1, Huge = 1, Immense = 1, Abyssal = 1 } :: { [string]: number }
TowerContract.SKIN_MULTIPLIERS = { Normal = 1, Gold = 1, Emerald = 1, Ruby = 1, Diamond = 1, Toxic = 1, Rainbow = 1, Secret = 1 } :: { [string]: number }
-- TODO: replace placeholder puddle rewards; keep Breakfast < Brunch < DessertBar
TowerContract.PUDDLE_REWARDS_BY_ZONE = { Breakfast = 10, Brunch = 20, DessertBar = 30 } :: { [ZoneId]: number }

function TowerContract.ClampSlots(slots: number): number
	if typeof(slots) ~= "number" or slots ~= slots or math.abs(slots) == math.huge then return TowerContract.MIN_SLOTS end
	return math.clamp(math.floor(slots), TowerContract.MIN_SLOTS, TowerContract.MAX_SLOTS)
end
function TowerContract.GetCritterSyrupPerSec(critter: CritterEntry): number
	return (TowerContract.BASE_SYRUP_PER_SEC[critter.Id] or 1) * (TowerContract.SIZE_MULTIPLIERS[critter.Size] or 1) * (TowerContract.SKIN_MULTIPLIERS[critter.Skin] or 1)
end
function TowerContract.ComputeTowerSyrupPerSec(critters: { [string]: CritterEntry }, equipped: { string }, maxSlots: number): number
	local limit, seen, total, count = TowerContract.ClampSlots(maxSlots), {} :: { [string]: boolean }, 0, 0
	for _, uid in equipped do
		if count >= limit then break end
		if not seen[uid] and critters[uid] then
			seen[uid], count = true, count + 1
			total += TowerContract.GetCritterSyrupPerSec(critters[uid])
		end
	end
	return total
end
function TowerContract.ComputeOfflineSyrup(syrupPerSec: number, lastSeen: number, now: number): number
	if syrupPerSec <= 0 or lastSeen <= 0 or now <= lastSeen then return 0 end
	return syrupPerSec * math.min(now - lastSeen, TowerContract.OFFLINE_CAP_SECONDS)
end
function TowerContract.GetRemotes(): Remotes
	local result: { [string]: RemoteEvent } = {}
	if RunService:IsServer() then
		local folder = ReplicatedStorage:FindFirstChild(TowerContract.REMOTES_FOLDER_NAME)
		if not folder then
			folder = Instance.new("Folder")
			folder.Name = TowerContract.REMOTES_FOLDER_NAME
			folder.Parent = ReplicatedStorage
		end
		for _, name in TowerContract.REMOTE_NAMES do
			local ev = folder:FindFirstChild(name)
			if not (ev and ev:IsA("RemoteEvent")) then
				ev = Instance.new("RemoteEvent")
				ev.Name = name
				ev.Parent = folder
			end
			result[name] = ev :: RemoteEvent
		end
		return (result :: any) :: Remotes
	end
	local folder = ReplicatedStorage:WaitForChild(TowerContract.REMOTES_FOLDER_NAME)
	for _, name in TowerContract.REMOTE_NAMES do result[name] = folder:WaitForChild(name) :: RemoteEvent end
	return (result :: any) :: Remotes
end
return TowerContract
