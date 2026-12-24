--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

export type PetEvolution = "Normal" | "Golden" | "Rainbow"
export type PetEntry = { Id: string, Evolution: string }
export type PetStats = { Luck: number, Force: number, SyrupIncome: number }
export type PetSpeciesConfig = { Id: string, Name: string, Rarity: string, BaseStats: PetStats }
export type FlourBagPoolEntry = { PetId: string, Weight: number }
export type FlourBagConfig = { Id: string, Name: string, Price: number, Pool: { FlourBagPoolEntry } }
export type BagOddsEntry = { PetId: string, Name: string, Rarity: string, Chance: number }
export type FlourBagBuyIntentPayload = { Action: ("Buy" | "Sync")?, BagId: string? }
export type PetEquipIntentPayload = { Action: ("Equip" | "Unequip" | "Sync")?, Uid: string? }
export type PetFuseIntentPayload = { Action: ("Fuse" | "Sync")?, Uids: { string }? }
export type PetStatePayload = { Action: string?, Accepted: boolean?, Reason: string?, RolledUid: string?, RolledPet: PetEntry?, FusedUid: string?, FusedPet: PetEntry?, PricePaid: number?, Syrup: number, Pets: { [string]: PetEntry }, EquippedPets: { string }, MaxPetSlots: number, AggregateStats: PetStats }
export type Remotes = { FlourBagBuyIntent: RemoteEvent, PetEquipIntent: RemoteEvent, PetFuseIntent: RemoteEvent, PetState: RemoteEvent }

local PetContract = {}
PetContract.REMOTES_FOLDER_NAME = "Remotes"
PetContract.REMOTE_NAMES = { "FlourBagBuyIntent", "PetEquipIntent", "PetFuseIntent", "PetState" }
PetContract.BASE_PET_SLOTS = 3
PetContract.MAX_EXTRA_PET_SLOTS = 5
PetContract.MAX_PET_SLOTS = 8
PetContract.FUSION_COUNT = 5
PetContract.EVOLUTION_ORDER = { "Normal", "Golden", "Rainbow" } :: { PetEvolution }

-- TODO: replace placeholder evolution multipliers, pet catalog/stats, and flour bag prices/odds during balance pass
PetContract.EVOLUTION_MULTIPLIERS = { Normal = 1, Golden = 2, Rainbow = 4 } :: { [string]: number } -- TODO: finalize evolution multipliers
PetContract.PET_CATALOG = {
	TodoPetCommon = { Id = "TodoPetCommon", Name = "Flour Puff (TODO)", Rarity = "Common", BaseStats = { Luck = 0.05, Force = 0.05, SyrupIncome = 0.05 } }, -- TODO: finalize pet species & stats
	TodoPetRare = { Id = "TodoPetRare", Name = "Whisk Chick (TODO)", Rarity = "Rare", BaseStats = { Luck = 0.12, Force = 0.10, SyrupIncome = 0.12 } }, -- TODO: finalize pet species & stats
	TodoPetEpic = { Id = "TodoPetEpic", Name = "Maple Fox (TODO)", Rarity = "Epic", BaseStats = { Luck = 0.25, Force = 0.20, SyrupIncome = 0.25 } }, -- TODO: finalize pet species & stats
} :: { [string]: PetSpeciesConfig }
PetContract.BAG_ORDER = { "BasicFlourBag" } :: { string }
PetContract.FLOUR_BAGS = {
	BasicFlourBag = {
		Id = "BasicFlourBag",
		Name = "Basic Flour Bag (TODO)",
		Price = 25, -- TODO: finalize flour bag Syrup price
		Pool = { -- TODO: finalize flour bag pools & odds (pet pity TODO separately)
			{ PetId = "TodoPetCommon", Weight = 70 },
			{ PetId = "TodoPetRare", Weight = 25 },
			{ PetId = "TodoPetEpic", Weight = 5 },
		},
	},
} :: { [string]: FlourBagConfig }

function PetContract.GetMaxPetSlots(extraPetSlots: number?): number
	local extra = if type(extraPetSlots) == "number" and extraPetSlots == extraPetSlots then math.floor(extraPetSlots) else 0
	return PetContract.BASE_PET_SLOTS + math.clamp(extra, 0, PetContract.MAX_EXTRA_PET_SLOTS)
end

function PetContract.GetNextEvolution(evolution: unknown): PetEvolution?
	if evolution == "Normal" then return "Golden" end
	if evolution == "Golden" then return "Rainbow" end
	return nil
end

function PetContract.GetEvolutionMultiplier(evolution: string): number
	return PetContract.EVOLUTION_MULTIPLIERS[evolution] or 1
end

function PetContract.GetBagConfig(bagId: unknown): FlourBagConfig?
	if type(bagId) ~= "string" then return nil end
	return PetContract.FLOUR_BAGS[bagId]
end

function PetContract.GetBagOdds(bagId: string): { BagOddsEntry }
	local bag = PetContract.FLOUR_BAGS[bagId]
	local odds: { BagOddsEntry } = {}
	if not bag then return odds end
	local totalWeight = 0
	for _, entry in bag.Pool do
		if entry.Weight > 0 then totalWeight += entry.Weight end
	end
	if totalWeight <= 0 then return odds end
	for _, entry in bag.Pool do
		local species = PetContract.PET_CATALOG[entry.PetId]
		table.insert(odds, {
			PetId = entry.PetId,
			Name = if species then species.Name else entry.PetId,
			Rarity = if species then species.Rarity else "Unknown",
			Chance = entry.Weight / totalWeight,
		})
	end
	return odds
end

function PetContract.GetPetStats(entry: PetEntry): PetStats
	local species = PetContract.PET_CATALOG[entry.Id]
	if not species then return { Luck = 0, Force = 0, SyrupIncome = 0 } end
	local mult = PetContract.GetEvolutionMultiplier(entry.Evolution)
	return { Luck = species.BaseStats.Luck * mult, Force = species.BaseStats.Force * mult, SyrupIncome = species.BaseStats.SyrupIncome * mult }
end

function PetContract.GetAggregateStats(pets: { [string]: PetEntry }, equippedUids: { string }): PetStats
	local total: PetStats = { Luck = 0, Force = 0, SyrupIncome = 0 }
	local seen: { [string]: boolean } = {}
	for _, uid in equippedUids do
		if not seen[uid] then
			seen[uid] = true
			local entry = pets[uid]
			if entry then
				local s = PetContract.GetPetStats(entry)
				total.Luck += s.Luck
				total.Force += s.Force
				total.SyrupIncome += s.SyrupIncome
			end
		end
	end
	return total
end

function PetContract.GetRemotes(): Remotes
	local result: { [string]: RemoteEvent } = {}
	if RunService:IsServer() then
		local folder = ReplicatedStorage:FindFirstChild(PetContract.REMOTES_FOLDER_NAME)
		if not folder then
			local created = Instance.new("Folder")
			created.Name = PetContract.REMOTES_FOLDER_NAME
			created.Parent = ReplicatedStorage
			folder = created
		end
		for _, name in PetContract.REMOTE_NAMES do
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
	local folder = ReplicatedStorage:WaitForChild(PetContract.REMOTES_FOLDER_NAME)
	for _, name in PetContract.REMOTE_NAMES do result[name] = folder:WaitForChild(name) :: RemoteEvent end
	return (result :: any) :: Remotes
end

return PetContract
