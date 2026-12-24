--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetContract = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PetContract"))

local localPlayer = Players.LocalPlayer
if not localPlayer then return end

local playerGui = localPlayer:WaitForChild("PlayerGui")
local remotes = PetContract.GetRemotes()
local connections: { RBXScriptConnection } = {}
local rowConnections: { RBXScriptConnection } = {}
local rowInstances: { Instance } = {}
local latestState: PetContract.PetStatePayload? = nil
local isOpen, cleanedUp = false, false

local function formatBagOdds(bagId: string): string
	local parts: { string } = {}
	for _, entry in PetContract.GetBagOdds(bagId) do
		table.insert(parts, string.format("%s %.0f%%", entry.Rarity, entry.Chance * 100))
	end
	return table.concat(parts, " / ")
end

local function findFusableUids(state: PetContract.PetStatePayload): ({ string }?, string?, string?)
	local eqSet: { [string]: boolean } = {}
	for _, uid in state.EquippedPets do eqSet[uid] = true end
	local buckets: { [string]: { string } } = {}
	local keys: { string } = {}
	for uid, entry in state.Pets do
		if not eqSet[uid] and PetContract.GetNextEvolution(entry.Evolution) ~= nil then
			local key = entry.Id .. "|" .. entry.Evolution
			if not buckets[key] then
				buckets[key] = {}
				table.insert(keys, key)
			end
			table.insert(buckets[key], uid)
		end
	end
	table.sort(keys)
	for _, key in keys do
		local list = buckets[key]
		if #list >= PetContract.FUSION_COUNT then
			table.sort(list)
			local sample = state.Pets[list[1]]
			return { list[1], list[2], list[3], list[4], list[5] }, sample.Id, sample.Evolution
		end
	end
	return nil, nil, nil
end

local function makeLabel(parent: Instance, name: string, y: number, h: number, size: number, bold: boolean, color: Color3, text: string): TextLabel
	local lbl = Instance.new("TextLabel")
	lbl.Name, lbl.Position, lbl.Size = name, UDim2.new(0, 10, 0, y), UDim2.new(1, -20, 0, h)
	lbl.BackgroundTransparency, lbl.TextColor3, lbl.TextSize = 1, color, size
	lbl.Font = if bold then Enum.Font.GothamBold else Enum.Font.Gotham
	lbl.TextXAlignment, lbl.Text = Enum.TextXAlignment.Left, text
	lbl.Parent = parent
	return lbl
end

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset = "PetGui", false, false

local toggleBtn = Instance.new("TextButton")
toggleBtn.Name, toggleBtn.AnchorPoint = "PetsToggleButton", Vector2.new(0, 0)
toggleBtn.Position, toggleBtn.Size = UDim2.new(0, 12, 0, 12), UDim2.fromOffset(104, 46)
toggleBtn.BackgroundColor3, toggleBtn.TextColor3 = Color3.fromRGB(72, 134, 214), Color3.fromRGB(255, 255, 255)
toggleBtn.Font, toggleBtn.TextSize, toggleBtn.Text = Enum.Font.GothamBold, 16, "Pets"
toggleBtn.Parent = gui

local panel = Instance.new("Frame")
panel.Name, panel.AnchorPoint = "PetsPanel", Vector2.new(0, 0)
panel.Position, panel.Size = UDim2.new(0, 12, 0, 64), UDim2.new(0.92, 0, 1, -228)
panel.BackgroundColor3, panel.BackgroundTransparency, panel.BorderSizePixel, panel.Visible = Color3.fromRGB(28, 30, 38), 0.08, 0, false

local sizeConstraint = Instance.new("UISizeConstraint")
sizeConstraint.MinSize, sizeConstraint.MaxSize = Vector2.new(250, 80), Vector2.new(320, 340)
sizeConstraint.Parent = panel

local header = makeLabel(panel, "HeaderLabel", 6, 20, 13, true, Color3.fromRGB(255, 255, 255), "Pets 0/3 | Syrup: 0")
local statsLabel = makeLabel(panel, "StatsLabel", 26, 18, 11, false, Color3.fromRGB(190, 230, 255), "Bonus: Luck +0% | Force +0% | Syrup +0%")
local statusLabel = makeLabel(panel, "StatusLabel", 44, 18, 11, false, Color3.fromRGB(240, 215, 130), "Syncing pets...")

local scroll = Instance.new("ScrollingFrame")
scroll.Name, scroll.Position, scroll.Size = "PetsList", UDim2.new(0, 8, 0, 64), UDim2.new(1, -16, 1, -72)
scroll.BackgroundTransparency, scroll.BorderSizePixel, scroll.ScrollBarThickness = 1, 0, 6
scroll.CanvasSize, scroll.AutomaticCanvasSize = UDim2.fromOffset(0, 0), Enum.AutomaticSize.Y
scroll.Parent = panel

local layout = Instance.new("UIListLayout")
layout.Padding, layout.SortOrder = UDim.new(0, 6), Enum.SortOrder.LayoutOrder
layout.Parent = scroll

local function makeButton(name: string, order: number, color: Color3, text: string): TextButton
	local btn = Instance.new("TextButton")
	btn.Name, btn.LayoutOrder, btn.Size = name, order, UDim2.new(1, 0, 0, 46)
	btn.BackgroundColor3, btn.TextColor3 = color, Color3.fromRGB(255, 255, 255)
	btn.Font, btn.TextSize, btn.TextWrapped, btn.Text = Enum.Font.GothamBold, 12, true, text
	btn.Parent = scroll
	return btn
end

local defaultBagId = PetContract.BAG_ORDER[1]
local defaultBag = PetContract.FLOUR_BAGS[defaultBagId]
local bagBtn = makeButton("BuyFlourBagButton", 1, Color3.fromRGB(58, 128, 86), string.format("%s (%d Syrup)\n%s", defaultBag.Name, defaultBag.Price, formatBagOdds(defaultBagId)))
local fuseBtn = makeButton("FusePetsButton", 2, Color3.fromRGB(160, 96, 48), "Fuse 5->1 (Need 5 unequipped same)")
panel.Parent = gui
gui.Parent = playerGui

local function clearRows()
	for _, c in rowConnections do c:Disconnect() end
	table.clear(rowConnections)
	for _, inst in rowInstances do inst:Destroy() end
	table.clear(rowInstances)
end

local function renderState(state: PetContract.PetStatePayload)
	latestState = state
	header.Text = string.format("Pets %d/%d | Syrup: %d", #state.EquippedPets, state.MaxPetSlots, math.floor(state.Syrup))
	statsLabel.Text = string.format("Bonus: Luck +%.0f%% | Force +%.0f%% | Syrup +%.0f%%", state.AggregateStats.Luck * 100, state.AggregateStats.Force * 100, state.AggregateStats.SyrupIncome * 100)
	if state.Accepted == true then
		statusLabel.Text = if state.RolledPet then string.format("Got %s (%s)!", state.RolledPet.Id, state.RolledPet.Evolution)
			elseif state.FusedPet then string.format("Fused -> %s (%s)!", state.FusedPet.Id, state.FusedPet.Evolution)
			else string.format("%s OK", state.Action or "Pet")
	elseif state.Accepted == false then
		statusLabel.Text = string.format("Rejected: %s", state.Reason or "Error")
	else
		statusLabel.Text = "Ready"
	end
	local fusableUids, fuseId, fuseEvo = findFusableUids(state)
	if fusableUids and fuseId and fuseEvo then
		fuseBtn.Text = string.format("Fuse 5x %s (%s -> %s)", fuseId, fuseEvo, PetContract.GetNextEvolution(fuseEvo) or "?")
	else
		fuseBtn.Text = "Fuse 5->1 (Need 5 unequipped same)"
	end
	clearRows()
	local eqSet: { [string]: boolean } = {}
	for _, uid in state.EquippedPets do eqSet[uid] = true end
	local uids: { string } = {}
	for uid in state.Pets do table.insert(uids, uid) end
	table.sort(uids)
	for i, uid in uids do
		local entry = state.Pets[uid]
		local species = PetContract.PET_CATALOG[entry.Id]
		local equipped = eqSet[uid] == true
		local label = string.format("%s %s [%s]", if equipped then "[EQ]" else "[ ]", if species then species.Name else entry.Id, entry.Evolution)
		local row = makeButton("PetRow_" .. tostring(i), 10 + i, if equipped then Color3.fromRGB(54, 108, 168) else Color3.fromRGB(62, 66, 80), label)
		table.insert(rowInstances, row)
		table.insert(rowConnections, row.Activated:Connect(function()
			remotes.PetEquipIntent:FireServer({ Action = if equipped then "Unequip" else "Equip", Uid = uid })
		end))
	end
end

table.insert(connections, toggleBtn.Activated:Connect(function()
	isOpen = not isOpen
	panel.Visible = isOpen
	toggleBtn.Text = if isOpen then "Close" else "Pets"
end))
table.insert(connections, bagBtn.Activated:Connect(function()
	remotes.FlourBagBuyIntent:FireServer({ Action = "Buy", BagId = defaultBagId })
end))
table.insert(connections, fuseBtn.Activated:Connect(function()
	local uids = if latestState then findFusableUids(latestState) else nil
	if uids then remotes.PetFuseIntent:FireServer({ Action = "Fuse", Uids = uids })
	else statusLabel.Text = "Need 5 unequipped identical pets" end
end))
table.insert(connections, remotes.PetState.OnClientEvent:Connect(function(payload: unknown)
	if type(payload) == "table" then renderState(payload :: PetContract.PetStatePayload) end
end))

local function cleanup()
	if cleanedUp then return end
	cleanedUp = true
	clearRows()
	for _, c in connections do c:Disconnect() end
	table.clear(connections)
	gui:Destroy()
end

table.insert(connections, script.Destroying:Connect(cleanup))
table.insert(connections, localPlayer.AncestryChanged:Connect(function(_, parent) if parent == nil then cleanup() end end))
remotes.PetEquipIntent:FireServer({ Action = "Sync" })
