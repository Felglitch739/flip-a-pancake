--!strict

local Players = game:GetService("Players")

local ProfileStore = require(script.Parent.ProfileStore)

export type CritterEntry = { Id: string, Size: string, Skin: string }
export type PetEntry = { Id: string, Evolution: string }
export type UpgradesData = { Pan: number, Batter: number, Slots: number, Training: number }
export type PurchasesData = { ExtraPetSlots: number, ProcessedReceipts: { [string]: boolean } }
export type PityData = { Critters: { [string]: number }, Pets: { [string]: number } }
export type RewardsData = { GroupClaimed: boolean }
export type ObbyData = { LastClaimAt: number, LuckBoostUntil: number }

export type ProfileData = {
	Syrup: number,
	Critters: { [string]: CritterEntry },
	EquippedCritters: { string },
	Pets: { [string]: PetEntry },
	EquippedPets: { string },
	Force: number,
	Upgrades: UpgradesData,
	Rebirth: number,
	UnlockedZones: { [string]: boolean },
	Pity: PityData,
	Purchases: PurchasesData,
	Rewards: RewardsData,
	Obby: ObbyData,
	LastSeen: number,
}

export type PlayerProfile = ProfileStore.Profile<ProfileData>

local STORE_NAME = "FlipAPancake_PlayerData_v1"

local PROFILE_TEMPLATE: ProfileData = {
	Syrup = 0,
	Critters = {},
	EquippedCritters = {},
	Pets = {},
	EquippedPets = {},
	Force = 0,
	Upgrades = { Pan = 1, Batter = 1, Slots = 3, Training = 1 },
	Rebirth = 0,
	UnlockedZones = { Breakfast = true },
	Pity = { Critters = {}, Pets = {} },
	Purchases = { ExtraPetSlots = 0, ProcessedReceipts = {} },
	Rewards = { GroupClaimed = false },
	Obby = { LastClaimAt = 0, LuckBoostUntil = 0 },
	LastSeen = 0,
}

local PlayerStore: ProfileStore.ProfileStore<ProfileData> = ProfileStore.New(STORE_NAME, PROFILE_TEMPLATE)

local DataService = {}

local profiles: { [Player]: PlayerProfile } = {}
local profileConnections: { [Player]: { { Disconnect: (self: any) -> () } } } = {}
local serviceConnections: { RBXScriptConnection } = {}
local initialized = false

local function disconnectList(list: { { Disconnect: (self: any) -> () } }?)
	if not list then
		return
	end
	for _, connection in list do
		connection:Disconnect()
	end
end

local function reconcileData(data: ProfileData)
	data.UnlockedZones.Breakfast = true
	data.Upgrades.Slots = math.max(3, data.Upgrades.Slots)
	data.Upgrades.Training = math.max(1, data.Upgrades.Training)
	data.Purchases.ExtraPetSlots = math.clamp(data.Purchases.ExtraPetSlots, 0, 5)
end

local function loadProfile(player: Player)
	local key = "Player_" .. tostring(player.UserId)
	local params = {
		Cancel = function(): boolean
			return player.Parent ~= Players
		end,
	} :: any

	local profile = PlayerStore:StartSessionAsync(key, params)
	if not profile then
		if player.Parent == Players then
			player:Kick("No se pudieron cargar tus datos. Vuelve a entrar.")
		end
		return
	end

	profile:AddUserId(player.UserId)
	profile:Reconcile()
	reconcileData(profile.Data)

	local connections: { { Disconnect: (self: any) -> () } } = {}

	table.insert(
		connections,
		profile.OnSave:Connect(function()
			profile.Data.LastSeen = os.time()
		end)
	)

	table.insert(
		connections,
		profile.OnSessionEnd:Connect(function()
			disconnectList(profileConnections[player])
			profileConnections[player] = nil
			profiles[player] = nil
			if player.Parent == Players then
				player:Kick("Tu sesión de datos terminó. Vuelve a entrar.")
			end
		end)
	)

	if player.Parent ~= Players then
		disconnectList(connections)
		profile:EndSession()
		return
	end

	profileConnections[player] = connections
	profiles[player] = profile
end

local function releaseProfile(player: Player)
	local profile = profiles[player]
	if profile then
		profile.Data.LastSeen = os.time()
		profile:EndSession()
	end
end

function DataService.Init(): ()
	if initialized then
		return
	end
	initialized = true

	table.insert(
		serviceConnections,
		Players.PlayerAdded:Connect(function(player: Player)
			task.spawn(loadProfile, player)
		end)
	)

	table.insert(
		serviceConnections,
		Players.PlayerRemoving:Connect(function(player: Player)
			releaseProfile(player)
		end)
	)

	for _, player in Players:GetPlayers() do
		task.spawn(loadProfile, player)
	end
end

function DataService.GetProfile(player: Player): PlayerProfile?
	if typeof(player) ~= "Instance" or not player:IsA("Player") then
		return nil
	end
	return profiles[player]
end

function DataService.Destroy(): ()
	for _, connection in serviceConnections do
		connection:Disconnect()
	end
	table.clear(serviceConnections)

	for player in profiles do
		releaseProfile(player)
	end

	for player, connections in profileConnections do
		disconnectList(connections)
		profileConnections[player] = nil
	end

	initialized = false
end

return DataService
