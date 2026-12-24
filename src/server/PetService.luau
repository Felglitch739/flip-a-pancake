--!strict

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataService = require(script.Parent.DataService)
local PetContract = require(ReplicatedStorage.Shared.PetContract)

type PlayerProfile = DataService.PlayerProfile
type ProfileData = DataService.ProfileData
type PetStatePayload = PetContract.PetStatePayload

local FORBIDDEN_KEYS: { [string]: boolean } = {
	Syrup = true, Price = true, PetId = true, Evolution = true, Rarity = true, Stats = true,
	ExtraPetSlots = true, MaxPetSlots = true, Pets = true, EquippedPets = true, Accepted = true, Result = true,
}

local PetService = {}
local connections: { RBXScriptConnection } = {}
local remotes: PetContract.Remotes? = nil
local initialized = false
local rngFn: () -> number = math.random

local function hasForbiddenKey(payload: { [any]: any }): boolean
	for key in payload do if type(key) == "string" and FORBIDDEN_KEYS[key] then return true end end
	return false
end
local function sanitizeEquipped(data: ProfileData): number
	local maxSlots = PetContract.GetMaxPetSlots(data.Purchases.ExtraPetSlots)
	local clean: { string }, seen: { [string]: boolean } = {}, {}
	for _, uid in data.EquippedPets do
		if #clean >= maxSlots then break end
		if type(uid) == "string" and not seen[uid] and data.Pets[uid] ~= nil then
			seen[uid] = true
			table.insert(clean, uid)
		end
	end
	data.EquippedPets = clean
	return maxSlots
end
local function buildState(data: ProfileData, action: string?, accepted: boolean?, reason: string?): PetStatePayload
	local maxSlots = sanitizeEquipped(data)
	local petsCopy: { [string]: PetContract.PetEntry } = {}
	for uid, entry in data.Pets do petsCopy[uid] = { Id = entry.Id, Evolution = entry.Evolution } end
	return {
		Action = action, Accepted = accepted, Reason = reason, Syrup = data.Syrup,
		Pets = petsCopy, EquippedPets = table.clone(data.EquippedPets),
		MaxPetSlots = maxSlots, AggregateStats = PetContract.GetAggregateStats(data.Pets, data.EquippedPets),
	}
end
local function rollPetId(pool: { PetContract.FlourBagPoolEntry }): string?
	local totalWeight = 0
	for _, entry in pool do if entry.Weight > 0 then totalWeight += entry.Weight end end
	if totalWeight <= 0 then return nil end
	local roll, acc = math.clamp(rngFn(), 0, 0.999999) * totalWeight, 0
	for _, entry in pool do
		if entry.Weight > 0 then
			acc += entry.Weight
			if roll < acc then return entry.PetId end
		end
	end
	return pool[#pool].PetId
end
local function emit(player: Player, payload: PetStatePayload)
	if remotes and typeof(player) == "Instance" and player:IsA("Player") and player.Parent == Players then
		remotes.PetState:FireClient(player, payload)
	end
end
function PetService.SetRng(fn: (() -> number)?): () rngFn = fn or math.random end

function PetService.ProcessBuyBagIntent(player: Player, payload: unknown, profileOverride: PlayerProfile?): PetStatePayload?
	local profile = profileOverride or DataService.GetProfile(player)
	if not profile then return nil end
	local data = profile.Data
	if type(payload) ~= "table" or hasForbiddenKey(payload :: { [any]: any }) then return buildState(data, "Buy", false, "SpoofedPayload") end
	local req = payload :: { Action: unknown, BagId: unknown }
	if req.Action == "Sync" then return buildState(data, "Sync", nil, nil) end
	if req.Action ~= nil and req.Action ~= "Buy" then return buildState(data, "Buy", false, "InvalidAction") end
	local bag = PetContract.GetBagConfig(req.BagId)
	if not bag then return buildState(data, "Buy", false, "InvalidBag") end
	if data.Syrup < bag.Price then return buildState(data, "Buy", false, "InsufficientSyrup") end
	local rolledId = rollPetId(bag.Pool)
	if not rolledId then return buildState(data, "Buy", false, "EmptyPool") end
	-- Atomic deduction + grant (no yields). -- TODO: update data.Pity.Pets once pity design is finalized
	data.Syrup -= bag.Price
	local uid = HttpService:GenerateGUID(false)
	local entry: PetContract.PetEntry = { Id = rolledId, Evolution = "Normal" }
	data.Pets[uid] = entry
	local state = buildState(data, "Buy", true, nil)
	state.RolledUid, state.RolledPet, state.PricePaid = uid, { Id = entry.Id, Evolution = entry.Evolution }, bag.Price
	return state
end

function PetService.ProcessEquipIntent(player: Player, payload: unknown, profileOverride: PlayerProfile?): PetStatePayload?
	local profile = profileOverride or DataService.GetProfile(player)
	if not profile then return nil end
	local data = profile.Data
	if type(payload) ~= "table" or hasForbiddenKey(payload :: { [any]: any }) then return buildState(data, "Equip", false, "SpoofedPayload") end
	local req = payload :: { Action: unknown, Uid: unknown }
	if req.Action == "Sync" then return buildState(data, "Sync", nil, nil) end
	local maxSlots = sanitizeEquipped(data)
	if type(req.Uid) ~= "string" then return buildState(data, "Equip", false, "InvalidUid") end
	local uid = req.Uid
	if req.Action == "Equip" then
		if data.Pets[uid] == nil then return buildState(data, "Equip", false, "PetNotOwned") end
		if table.find(data.EquippedPets, uid) ~= nil then return buildState(data, "Equip", false, "AlreadyEquipped") end
		if #data.EquippedPets >= maxSlots then return buildState(data, "Equip", false, "PetSlotsFull") end
		table.insert(data.EquippedPets, uid)
		return buildState(data, "Equip", true, nil)
	elseif req.Action == "Unequip" then
		local idx = table.find(data.EquippedPets, uid)
		if not idx then return buildState(data, "Unequip", false, "PetNotEquipped") end
		table.remove(data.EquippedPets, idx)
		return buildState(data, "Unequip", true, nil)
	end
	return buildState(data, "Equip", false, "InvalidAction")
end

function PetService.ProcessFuseIntent(player: Player, payload: unknown, profileOverride: PlayerProfile?): PetStatePayload?
	local profile = profileOverride or DataService.GetProfile(player)
	if not profile then return nil end
	local data = profile.Data
	if type(payload) ~= "table" or hasForbiddenKey(payload :: { [any]: any }) then return buildState(data, "Fuse", false, "SpoofedPayload") end
	local req = payload :: { Action: unknown, Uids: unknown }
	if req.Action == "Sync" then return buildState(data, "Sync", nil, nil) end
	if req.Action ~= nil and req.Action ~= "Fuse" then return buildState(data, "Fuse", false, "InvalidAction") end
	if type(req.Uids) ~= "table" then return buildState(data, "Fuse", false, "InvalidUids") end
	local uids: { string } = {}
	local count = 0
	for k, v in (req.Uids :: { [any]: any }) do
		count += 1
		if type(k) ~= "number" or k < 1 or k > PetContract.FUSION_COUNT or k % 1 ~= 0 or type(v) ~= "string" then
			return buildState(data, "Fuse", false, "InvalidUids")
		end
		uids[k] = v
	end
	if count ~= PetContract.FUSION_COUNT or #uids ~= PetContract.FUSION_COUNT then return buildState(data, "Fuse", false, "InvalidFusionCount") end
	sanitizeEquipped(data)
	local eqSet: { [string]: boolean } = {}
	for _, eqUid in data.EquippedPets do eqSet[eqUid] = true end
	local seen: { [string]: boolean } = {}
	local baseId: string?, baseEvo: string? = nil, nil
	for _, uid in uids do
		if seen[uid] then return buildState(data, "Fuse", false, "DuplicateUid") end
		seen[uid] = true
		local entry = data.Pets[uid]
		if not entry then return buildState(data, "Fuse", false, "PetNotOwned") end
		if eqSet[uid] then return buildState(data, "Fuse", false, "EquippedPetCannotFuse") end
		if not baseId then baseId, baseEvo = entry.Id, entry.Evolution
		elseif entry.Id ~= baseId or entry.Evolution ~= baseEvo then return buildState(data, "Fuse", false, "MismatchedPets") end
	end
	local nextEvo = PetContract.GetNextEvolution(baseEvo)
	if not nextEvo or not baseId then return buildState(data, "Fuse", false, "MaxEvolutionReached") end
	-- Atomic consume 5 + grant 1 (no yields)
	for _, uid in uids do data.Pets[uid] = nil end
	local newUid = HttpService:GenerateGUID(false)
	local fused: PetContract.PetEntry = { Id = baseId, Evolution = nextEvo }
	data.Pets[newUid] = fused
	local state = buildState(data, "Fuse", true, nil)
	state.FusedUid, state.FusedPet = newUid, { Id = fused.Id, Evolution = fused.Evolution }
	return state
end

function PetService.Init(): ()
	if initialized then return end
	initialized = true
	local r = PetContract.GetRemotes()
	remotes = r
	local function bind(ev: RemoteEvent, handler: (Player, unknown, PlayerProfile?) -> PetStatePayload?)
		table.insert(connections, ev.OnServerEvent:Connect(function(player: Player, payload: unknown)
			local state = handler(player, payload, nil)
			if state then emit(player, state) end
		end))
	end
	bind(r.FlourBagBuyIntent, PetService.ProcessBuyBagIntent)
	bind(r.PetEquipIntent, PetService.ProcessEquipIntent)
	bind(r.PetFuseIntent, PetService.ProcessFuseIntent)
	local function syncPlayer(player: Player)
		task.spawn(function()
			for _ = 1, 50 do
				if player.Parent ~= Players then return end
				local profile = DataService.GetProfile(player)
				if profile then emit(player, buildState(profile.Data, "Sync", nil, nil)); return end
				task.wait(0.1)
			end
		end)
	end
	table.insert(connections, Players.PlayerAdded:Connect(syncPlayer))
	for _, p in Players:GetPlayers() do syncPlayer(p) end
end

function PetService.Destroy(): ()
	for _, c in connections do c:Disconnect() end
	table.clear(connections)
	remotes, rngFn, initialized = nil, math.random, false
end

return PetService
