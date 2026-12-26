--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataService = require(script.Parent.DataService)
local ZoneService = require(script.Parent.ZoneService)
local TowerRenderer = require(script.Parent.TowerRenderer)
local TowerContract = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TowerContract") :: any)
local FORBIDDEN_KEYS: { string } = { "Syrup", "SyrupPerSec", "Slots", "MaxSlots", "OfflineAward", "Accepted", "Equipped" }
local Rebirth = require(ReplicatedStorage.Shared.RebirthContract)
local TowerService = {}
local lastSync: {[Player]: number} = {}
local sessionApplied: { [Player]: boolean } = {}
local connections: { RBXScriptConnection } = {}
local initialized = false
local clockFn: () -> number = os.time

local function sanitizeEquipped(data: DataService.ProfileData): number
	local maxSlots = TowerContract.ClampSlots(data.Upgrades.Slots)
	local clean: { string }, seen: { [string]: boolean } = {}, {}
	for _, uid in data.EquippedCritters do
		if #clean >= maxSlots then break end
		if typeof(uid) == "string" and not seen[uid] and data.Critters[uid] then
			seen[uid] = true
			table.insert(clean, uid)
		end
	end
	table.clear(data.EquippedCritters)
	for _, uid in clean do table.insert(data.EquippedCritters, uid) end
	return maxSlots
end
local function buildState(data: DataService.ProfileData, accepted: boolean?, reason: string?, offlineAward: number?): TowerContract.TowerStatePayload
	local maxSlots, layers, rate = sanitizeEquipped(data), {} :: { TowerContract.EquippedLayer }, 0
	for _, uid in data.EquippedCritters do
		local c = data.Critters[uid]
		local perSec = TowerContract.GetCritterSyrupPerSec(c) * Rebirth.IncomeFactor(data.Rebirth)
		rate += perSec
		table.insert(layers, { Uid = uid, Id = c.Id, Size = c.Size, Skin = c.Skin, SyrupPerSec = perSec })
	end
	return { Accepted = accepted, Reason = reason, Syrup = data.Syrup, SyrupPerSec = rate, MaxSlots = maxSlots, Equipped = layers, OfflineAward = offlineAward }
end
local function reject(profile: DataService.PlayerProfile?, reason: string): TowerContract.TowerStatePayload
	if profile then return buildState(profile.Data, false, reason, nil) end
	return { Accepted = false, Reason = reason, Syrup = 0, SyrupPerSec = 0, MaxSlots = TowerContract.MIN_SLOTS, Equipped = {} }
end
function TowerService.SetClock(fn: (() -> number)?): () clockFn = fn or os.time end
function TowerService.ApplyOfflineIncome(player: Player, profile: DataService.PlayerProfile, nowOverride: number?): number
	if sessionApplied[player] then return 0 end
	sessionApplied[player] = true
	local maxSlots = sanitizeEquipped(profile.Data)
	local rate = TowerContract.ComputeTowerSyrupPerSec(profile.Data.Critters, profile.Data.EquippedCritters, maxSlots) * Rebirth.IncomeFactor(profile.Data.Rebirth)
	local now = nowOverride or clockFn()
	local award = TowerContract.ComputeOfflineSyrup(rate, profile.Data.LastSeen, now)
	if award > 0 then profile.Data.Syrup += award end
	profile.Data.LastSeen = now
	return award
end
function TowerService.ProcessEquipIntent(player: Player, rawPayload: unknown, profileOverride: DataService.PlayerProfile?): TowerContract.TowerStatePayload
	local profile = profileOverride or DataService.GetProfile(player)
	if typeof(rawPayload) ~= "table" then return reject(profile, "InvalidPayload") end
	local payload = rawPayload :: { [string]: unknown }
	for _, key in FORBIDDEN_KEYS do
		if payload[key] ~= nil then return reject(profile, "InvalidPayload") end
	end
	if not profile then return reject(nil, "NoProfile") end
	if not sessionApplied[player] then TowerService.ApplyOfflineIncome(player, profile) end
	local action, uid = payload.Action, payload.Uid
	if action == "Sync" then
		local state = buildState(profile.Data, true, nil, nil)
		state.Inventory = profile.Data.Critters
		return state
	end
	if action ~= "Equip" and action ~= "Unequip" then return reject(profile, "InvalidAction") end
	if typeof(uid) ~= "string" or uid == "" then return reject(profile, "InvalidUid") end
	local maxSlots, equipped = sanitizeEquipped(profile.Data), profile.Data.EquippedCritters
	if action == "Equip" then
		if not profile.Data.Critters[uid] then return reject(profile, "UnknownCritter") end
		if table.find(equipped, uid) then return reject(profile, "AlreadyEquipped") end
		if #equipped >= maxSlots then return reject(profile, "SlotsFull") end
		table.insert(equipped, uid)
		return buildState(profile.Data, true, nil, nil)
	end
	local idx = table.find(equipped, uid)
	if not idx then return reject(profile, "NotEquipped") end
	table.remove(equipped, idx)
	return buildState(profile.Data, true, nil, nil)
end
-- A newly earned critter takes a free bed. With a full pen it only stays in the collection.
function TowerService.WelcomeCritter(player: Player, uid: string): boolean
	local state = TowerService.ProcessEquipIntent(player, { Action = "Equip", Uid = uid })
	if not state.Accepted then return false end
	local profile = DataService.GetProfile(player)
	if profile then state.Inventory = profile.Data.Critters end
	TowerRenderer.Sync(player, ZoneService.GetPlot(player), state.Equipped, state.MaxSlots)
	TowerContract.GetRemotes().TowerState:FireClient(player, state)
	return true
end
local function onPlayerJoined(player: Player, remotes: TowerContract.Remotes)
	task.spawn(function()
		while initialized and player.Parent == Players do
			local profile = DataService.GetProfile(player)
			if profile then
				local award = TowerService.ApplyOfflineIncome(player, profile)
				local state = buildState(profile.Data, true, nil, award)
				TowerRenderer.Sync(player, ZoneService.GetPlot(player), state.Equipped, state.MaxSlots)
				remotes.TowerState:FireClient(player, state)
				return
			end
			task.wait(0.1)
		end
	end)
end
function TowerService.Init(): ()
	if initialized then return end
	initialized = true
	local remotes = TowerContract.GetRemotes()
	table.insert(connections, remotes.TowerEquipIntent.OnServerEvent:Connect(function(player: Player, rawPayload: unknown)
		if typeof(rawPayload) == "table" and (rawPayload :: any).Action == "Sync" then
			if os.clock() - (lastSync[player] or -math.huge) < 0.25 then return end
			lastSync[player] = os.clock()
		end
		local state = TowerService.ProcessEquipIntent(player, rawPayload)
		if state.Accepted then TowerRenderer.Sync(player, ZoneService.GetPlot(player), state.Equipped, state.MaxSlots) end
		remotes.TowerState:FireClient(player, state)
	end))
	table.insert(connections, Players.PlayerAdded:Connect(function(player: Player) onPlayerJoined(player, remotes) end))
	table.insert(connections, Players.PlayerRemoving:Connect(function(player: Player)
		lastSync[player] = nil
		sessionApplied[player] = nil
		TowerRenderer.Remove(player)
	end))
	for _, player in Players:GetPlayers() do onPlayerJoined(player, remotes) end
	task.spawn(function()
		while initialized do
			task.wait(TowerContract.INCOME_TICK_SECONDS)
			if not initialized then break end
			for _, player in Players:GetPlayers() do
				local profile = DataService.GetProfile(player)
				if not (sessionApplied[player] and profile) then continue end
				local state = buildState(profile.Data)
				TowerRenderer.Sync(player, ZoneService.GetPlot(player), state.Equipped, state.MaxSlots)
				player:SetAttribute("RebirthCount", profile.Data.Rebirth)
				player:SetAttribute("Strength", profile.Data.Force)
				if state.SyrupPerSec <= 0 and player:GetAttribute("Balance") == state.Syrup then continue end
				profile.Data.Syrup += state.SyrupPerSec * TowerContract.INCOME_TICK_SECONDS
				state.Syrup = profile.Data.Syrup
				player:SetAttribute("Balance", state.Syrup)
				remotes.TowerState:FireClient(player, state)
			end
		end
	end)
end
function TowerService.Destroy(): ()
	initialized = false
	for _, conn in connections do conn:Disconnect() end
	table.clear(connections)
	table.clear(lastSync)
	table.clear(sessionApplied)
	TowerRenderer.Clear()
	clockFn = os.time
end
return TowerService
