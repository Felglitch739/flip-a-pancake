--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

export type ZoneId = "Breakfast" | "Brunch" | "DessertBar"
export type GriddleContext = "Home" | "Public"
export type FlipQuality = "Perfect" | "Good" | "Burnt"
export type WeightedEntry = { Id: string, Weight: number, Rarity: string? }
export type FlipIntentPayload = { Timing: number }
export type CritterResult = { Uid: string, Id: string, Rarity: string, Size: string, Skin: string }
export type FlipResultPayload = {
	Accepted: boolean,
	Reason: string?,
	Quality: FlipQuality?,
	Zone: ZoneId?,
	Griddle: GriddleContext?,
	Critter: CritterResult?,
	Cooldown: number?,
	PerfectStreak: number?,
	Station: BasePart?,
	Pan: string?,
}
export type Remotes = { FlipIntent: RemoteEvent, FlipResult: RemoteEvent, FlipPresentation: RemoteEvent }

local FlipContract = {}

FlipContract.REMOTES_FOLDER_NAME = "Remotes"
FlipContract.FLIP_INTENT_NAME = "FlipIntent"
FlipContract.FLIP_RESULT_NAME = "FlipResult"

FlipContract.FLIP_COOLDOWN_SECONDS = 0.75 -- TODO: finalize flip cooldown
FlipContract.BAR_SWEEP_SPEED = 1.4 -- TODO: finalize timing bar sweep speed
FlipContract.PERFECT_HALF_WINDOW_BASE = 0.06 -- TODO: finalize Perfect window
FlipContract.PERFECT_HALF_WINDOW_MAX = 0.14 -- TODO: finalize max Perfect window with Force
FlipContract.PERFECT_WINDOW_FORCE_BONUS = 0.001 -- TODO: finalize Force -> Perfect window scaling
FlipContract.GOOD_HALF_WINDOW = 0.22 -- TODO: finalize Good window
FlipContract.HOME_RATE_MULTIPLIER = 0.5 -- TODO: finalize Home vs Public rate reduction
FlipContract.PERFECT_RARE_BOOST = 2.0 -- TODO: finalize Perfect rare boost multiplier
FlipContract.MAX_PAN_TIER = 3 -- GAME_CONTEXT.md: 3 pans
FlipContract.PAN_FORCE_REQUIREMENTS = { [1] = 0, [2] = 10, [3] = 25 } :: { [number]: number } -- TODO: finalize Force per pan
FlipContract.PITY_THRESHOLDS = {} :: { [string]: number } -- TODO: pity thresholds pending DECISIONS.md
FlipContract.ZONE_ORDER = { "Breakfast", "Brunch", "DessertBar" } :: { ZoneId }

-- TODO: replace placeholder weights and full 12-critter roster from PRD (+ Secret via Perfect Flip streak x5)
FlipContract.CRITTER_POOL = {
	{ Id = "ButterBlob", Rarity = "Common", Weight = 1 },
	{ Id = "BerryBear", Rarity = "Uncommon", Weight = 1 },
	{ Id = "BaconDragon", Rarity = "Rare", Weight = 1 },
	{ Id = "GoldenSyrupTitan", Rarity = "Mythic", Weight = 1 },
} :: { WeightedEntry }

-- TODO: replace placeholder size and skin odds from PRD
FlipContract.SIZE_TIERS = {
	{ Id = "Normal", Weight = 1 }, { Id = "Big", Weight = 1 }, { Id = "Large", Weight = 1 },
	{ Id = "Huge", Weight = 1 }, { Id = "Immense", Weight = 1 }, { Id = "Abyssal", Weight = 1 },
} :: { WeightedEntry }
FlipContract.SKIN_TIERS = {
	{ Id = "Normal", Weight = 1 }, { Id = "Gold", Weight = 1 }, { Id = "Emerald", Weight = 1 }, { Id = "Ruby", Weight = 1 },
	{ Id = "Diamond", Weight = 1 }, { Id = "Toxic", Weight = 1 }, { Id = "Rainbow", Weight = 1 }, { Id = "Secret", Weight = 1 },
} :: { WeightedEntry }

function FlipContract.IsValidZone(zone: unknown): boolean
	if typeof(zone) ~= "string" then return false end
	for _, id in FlipContract.ZONE_ORDER do
		if id == zone then return true end
	end
	return false
end

function FlipContract.GetHighestUnlockedZone(unlockedZones: { [string]: boolean }): ZoneId
	local highest: ZoneId = "Breakfast"
	for _, id in FlipContract.ZONE_ORDER do
		if unlockedZones[id] == true then highest = id end
	end
	return highest
end

function FlipContract.GetRequiredForceForPan(panTier: number): number
	return FlipContract.PAN_FORCE_REQUIREMENTS[panTier] or math.huge
end

function FlipContract.GetPerfectHalfWindow(force: number): number
	local bonus = math.max(0, force) * FlipContract.PERFECT_WINDOW_FORCE_BONUS
	return math.min(FlipContract.PERFECT_HALF_WINDOW_MAX, FlipContract.PERFECT_HALF_WINDOW_BASE + bonus)
end

function FlipContract.EvaluateTiming(timing: number, force: number): FlipQuality
	local dist = math.abs(timing - 0.5)
	if dist <= FlipContract.GetPerfectHalfWindow(force) then return "Perfect" end
	if dist <= FlipContract.GOOD_HALF_WINDOW then return "Good" end
	return "Burnt"
end

function FlipContract.GetRemotes(): Remotes
	if RunService:IsServer() then
		local folder = ReplicatedStorage:FindFirstChild(FlipContract.REMOTES_FOLDER_NAME)
		if not folder then
			local created = Instance.new("Folder")
			created.Name = FlipContract.REMOTES_FOLDER_NAME
			created.Parent = ReplicatedStorage
			folder = created
		end
		local function getOrCreate(name: string): RemoteEvent
			local existing = folder:FindFirstChild(name)
			if existing and existing:IsA("RemoteEvent") then return existing end
			local ev = Instance.new("RemoteEvent")
			ev.Name = name
			ev.Parent = folder
			return ev
		end
		return {
			FlipIntent = getOrCreate(FlipContract.FLIP_INTENT_NAME),
			FlipPresentation = getOrCreate("FlipPresentation"),
			FlipResult = getOrCreate(FlipContract.FLIP_RESULT_NAME),
		}
	end
	local folder = ReplicatedStorage:WaitForChild(FlipContract.REMOTES_FOLDER_NAME)
	return {
		FlipIntent = folder:WaitForChild(FlipContract.FLIP_INTENT_NAME) :: RemoteEvent,
		FlipPresentation = folder:WaitForChild("FlipPresentation") :: RemoteEvent,
		FlipResult = folder:WaitForChild(FlipContract.FLIP_RESULT_NAME) :: RemoteEvent,
	}
end

return FlipContract
