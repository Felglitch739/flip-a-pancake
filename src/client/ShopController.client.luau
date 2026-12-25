--!strict

local Players = game:GetService("Players")
local TextService = game:GetService("TextService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ShopContract = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ShopContract") :: any)

local P = require(ReplicatedStorage.Shared.ProgressionContract)
local Flip = require(ReplicatedStorage.Shared.FlipContract)
local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui") :: PlayerGui
local remotes = ShopContract.GetRemotes()

local function addCorner(target: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = target
end

local function makeLabel(name: string, order: number, height: number, textSize: number, color: Color3, text: string, parent: Instance): TextLabel
	local lbl = Instance.new("TextLabel")
	lbl.Name, lbl.LayoutOrder, lbl.Size = name, order, UDim2.new(1, 0, 0, height)
	lbl.BackgroundTransparency = 1
	lbl.Font, lbl.TextSize, lbl.TextColor3 = Enum.Font.GothamSemibold, textSize, color
	lbl.TextXAlignment, lbl.TextTruncate, lbl.Text = Enum.TextXAlignment.Left, Enum.TextTruncate.AtEnd, text
	lbl.Parent = parent
	return lbl
end

local function makeActionButton(name: string, order: number, bg: Color3, textColor: Color3, text: string, parent: Instance): TextButton
	local btn = Instance.new("TextButton")
	btn.Name, btn.LayoutOrder, btn.Size = name, order, UDim2.new(1, -8, 0, 44)
	btn.BackgroundColor3, btn.BorderSizePixel = bg, 0
	btn.Font, btn.TextSize, btn.TextColor3 = Enum.Font.GothamBold, 13, textColor
	btn.TextWrapped, btn.Text = true, text
	local constraint = Instance.new("UISizeConstraint")
	constraint.MinSize = Vector2.new(200, 44)
	constraint.Parent = btn
	addCorner(btn, 8)
	btn.Parent = parent
	return btn
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name, screenGui.ResetOnSpawn, screenGui.IgnoreGuiInset = "ShopGui", false, false

local toggleButton = Instance.new("TextButton")
toggleButton.Name, toggleButton.AnchorPoint = "ShopToggleButton", Vector2.new(1, 0)
toggleButton.Position, toggleButton.Size = UDim2.new(1, -12, 0, 12), UDim2.fromOffset(104, 46)
toggleButton.BackgroundColor3, toggleButton.BorderSizePixel = Color3.fromRGB(245, 158, 42), 0
toggleButton.Font, toggleButton.TextSize, toggleButton.TextColor3 = Enum.Font.GothamBold, 13, Color3.fromRGB(34, 20, 10)
toggleButton.Text = "Gear"
local toggleConstraint = Instance.new("UISizeConstraint")
toggleConstraint.MinSize = Vector2.new(100, 44)
toggleConstraint.Parent = toggleButton
addCorner(toggleButton, 10)

local panel = Instance.new("Frame")
panel.Name, panel.Visible, panel.AnchorPoint = "ShopPanel", false, Vector2.new(1, 0)
panel.Position, panel.Size = UDim2.new(1, -12, 0, 64), UDim2.new(0.92, 0, 1, -228)
panel.BackgroundColor3, panel.BackgroundTransparency, panel.BorderSizePixel = Color3.fromRGB(34, 24, 18), 0.08, 0
local panelConstraint = Instance.new("UISizeConstraint")
panelConstraint.MinSize, panelConstraint.MaxSize = Vector2.new(250, 80), Vector2.new(320, 340)
panelConstraint.Parent = panel
local panelPadding = Instance.new("UIPadding")
panelPadding.PaddingTop, panelPadding.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8)
panelPadding.PaddingLeft, panelPadding.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
panelPadding.Parent = panel
local panelLayout = Instance.new("UIListLayout")
panelLayout.FillDirection, panelLayout.SortOrder, panelLayout.Padding = Enum.FillDirection.Vertical, Enum.SortOrder.LayoutOrder, UDim.new(0, 6)
panelLayout.Parent = panel
addCorner(panel, 12)

local statsLabel = makeLabel("StatsLabel", 1, 18, 13, Color3.fromRGB(255, 244, 214), "Syrup: 0 | Force: 0", panel)
local statusLabel = makeLabel("StatusLabel", 2, 16, 12, Color3.fromRGB(235, 210, 160), "Ready", panel)

local list = Instance.new("ScrollingFrame")
list.Name, list.LayoutOrder, list.Size = "ActionsList", 3, UDim2.new(1, 0, 1, -46)
list.BackgroundTransparency, list.BorderSizePixel = 1, 0
list.CanvasSize, list.AutomaticCanvasSize = UDim2.new(0, 0, 0, 0), Enum.AutomaticSize.Y
list.ScrollBarThickness = 6
local listLayout = Instance.new("UIListLayout")
listLayout.FillDirection, listLayout.SortOrder, listLayout.Padding = Enum.FillDirection.Vertical, Enum.SortOrder.LayoutOrder, UDim.new(0, 6)
listLayout.Parent = list

local plateBtn = makeActionButton("GriddleButton", 2, Color3.fromRGB(132, 64, 51), Color3.fromRGB(255, 246, 224), "Griddle", list)
local panBtn = makeActionButton("PanButton", 1, Color3.fromRGB(92, 66, 44), Color3.fromRGB(255, 246, 224), "Pan Lv.1", list)
local batterBtn = makeActionButton("BatterButton", 3, Color3.fromRGB(92, 66, 44), Color3.fromRGB(255, 246, 224), "Batter Lv.1", list)
local slotsBtn = makeActionButton("SlotsButton", 5, Color3.fromRGB(92, 66, 44), Color3.fromRGB(255, 246, 224), "Slots 3/8", list)
local trainingBtn = makeActionButton("TrainingButton", 4, Color3.fromRGB(92, 66, 44), Color3.fromRGB(255, 246, 224), "Training Lv.1", list)
local trainForceBtn = makeActionButton("TrainForceButton", 0, Color3.fromRGB(72, 182, 96), Color3.fromRGB(16, 36, 18), "Train Force (+1)", list)

list.Parent = panel
toggleButton.Parent = screenGui
panel.Parent = screenGui
screenGui.Parent = playerGui

local latestUpgrades: ShopContract.UpgradesSnapshot = {Pan = 0, Griddle = 0, Batter = 0, Slots = 3, Training = 0}
local latestSyrup, latestForce = 0, 0
local connections: { RBXScriptConnection } = {}
local cleaned = false

local function refreshStats()
	statsLabel.Text = string.format("%.0f Syrup   •   %.3f Force", math.floor(latestSyrup), latestForce)
end

local rows: {[string]: TextButton} = {}
for index, category in {"Pan", "Griddle"} do
	for i, item in P.Catalog[category] do
		local row = makeActionButton(item.Id, 6 + index * 4 + i, Color3.fromHex("573c32"), Color3.fromHex("fff0c7"), item.Id, list)
		rows[item.Id] = row
		table.insert(connections, row.Activated:Connect(function()
			remotes.ShopBuyIntent:FireServer({Action = "Equip", Category = category, Model = item.Id})
		end))
	end
end
local odds = makeLabel("Weights", 30, 0, 12, Color3.fromHex("fff0c7"), "", list)
odds.TextWrapped, odds.TextTruncate, odds.TextYAlignment = true, Enum.TextTruncate.None, Enum.TextYAlignment.Top
local function sizeOdds()
	local width = math.max(150, list.AbsoluteSize.X - 20)
	local bounds = TextService:GetTextSize(odds.Text, odds.TextSize, odds.Font, Vector2.new(width,10000))
	odds.Size = UDim2.new(1,-12,0,bounds.Y+14)
end
table.insert(connections,list:GetPropertyChangedSignal("AbsoluteSize"):Connect(sizeOdds))
local function describe(pool: {Flip.WeightedEntry}, mult: number): string
	local total, entries = 0, {}
	for i, item in pool do total += item.Weight * (if i == 1 then 1 else mult) end
	for i, item in pool do
		local weight = item.Weight * (if i == 1 then 1 else mult)
		table.insert(entries, string.format("%s %.2f%%", item.Id, 100 * weight / total))
	end
	return table.concat(entries, "  ")
end
local function updateShopUI(state: ShopContract.ShopStatePayload)
	if state.Reason == "NoProfile" then return end
	latestSyrup, latestForce, latestUpgrades = state.Syrup, state.Force, state.Upgrades
	refreshStats()
	local gear = state.Gear
	local function upgrade(btn: TextButton, category: ShopContract.UpgradeCategory, label: string)
		local level = (latestUpgrades :: any)[category]
		local cost = state.NextPrices[category]
		local limit = if category == "Slots" then ShopContract.MAX_SLOTS else P.MaxLevel
		local effect = if category == "Slots" then "" else string.format("   ×%.3f", P.Factor(level))
		local action = if cost then "+1 for " .. cost .. " Syrup" elseif level >= limit then "MASTERED" else "Rebirth to unlock"
		btn.Text = string.format("%s   %d/%d%s\n%s", label, level, limit, effect, action)
		btn.Interactable = cost ~= nil
	end
	upgrade(panBtn, "Pan", "Pan · Size")
	upgrade(plateBtn, "Griddle", "Griddle · Rarity")
	upgrade(batterBtn, "Batter", "Batter · Mutation")
	upgrade(trainingBtn, "Training", "Gym · Force")
	upgrade(slotsBtn, "Slots", "Tower slots")
	trainForceBtn.Text = string.format("Train at home   +%.3f Force", ShopContract.GetForceGain(latestUpgrades.Training))
	for category, items in P.Catalog do
		for _, item in items do
			local on = item.Id == gear.ActivePan or item.Id == gear.ActiveGriddle
			local owned = (gear :: any)[category][item.Id]
			local req = if category == "Pan" then Flip.GetRequiredForceForPan(item.Tier) else 0
			local tag = if not owned then "Unlock +" .. item.Level elseif on then "Equipped" elseif req > latestForce then "Need " .. req .. " Force" else "Equip"
			local row = rows[item.Id]
			row.Text = string.format("%s  /  %s   ×%.3f\n%s", category, item.Id, item.Base, tag)
			row.Interactable = owned == true and not on and req <= latestForce
			row.BackgroundColor3 = Color3.fromHex(if on then "187663" elseif owned then "965031" else "59473d")
		end
	end
	local lines = {"Flip chances per successful roll · trial"}
	for _, home in {true, false} do
		for _, perfect in {false, true} do
			local a,b,c = P.Multipliers(gear, latestUpgrades, home, perfect)
			table.insert(lines, (if home then "HOME" else "PUBLIC") .. (if perfect then "   PERFECT" else "   GOOD"))
			table.insert(lines, describe(Flip.CRITTER_POOL, a))
			table.insert(lines, describe(Flip.SIZE_TIERS, b))
			table.insert(lines, describe(Flip.SKIN_TIERS, c))
		end
	end
	odds.Text = table.concat(lines, "\n\n")
	sizeOdds()
	if state.Accepted == true and state.Category and state.NewTier then
		statusLabel.Text = string.format("Bought %s -> %d (-%s)", state.Category, state.NewTier, tostring(state.PricePaid or 0))
	elseif state.Accepted and state.Category then
		statusLabel.Text = gear.ActivePan .. "  +  " .. gear.ActiveGriddle
	elseif state.Accepted == false and state.Reason then
		statusLabel.Text = "Rejected: " .. state.Reason
	end
end

local function updateTrainUI(state: ShopContract.TrainForceStatePayload)
	latestForce = state.Force
	latestUpgrades.Training = state.TrainingTier
	refreshStats()
	if state.Accepted == true and state.Gain and state.Gain > 0 then
		statusLabel.Text = string.format("Force +%.3f", state.Gain)
		remotes.ShopBuyIntent:FireServer({Action = "Sync"})
	elseif state.Accepted == false and state.Reason then
		statusLabel.Text = if state.Reason == "TooFarFromTraining" then "Train at your plot's station" else "Train: " .. state.Reason
	end
end

local function buyCategory(category: ShopContract.UpgradeCategory)
	remotes.ShopBuyIntent:FireServer({ Action = "Buy", Category = category, TargetTier = (latestUpgrades :: any)[category] + 1 })
end

local function cleanup()
	if cleaned then return end
	cleaned = true
	for _, conn in connections do conn:Disconnect() end
	table.clear(connections)
	if screenGui.Parent then screenGui:Destroy() end
end

table.insert(connections, toggleButton.Activated:Connect(function() panel.Visible = not panel.Visible
	toggleButton.Text = if panel.Visible then "Close" else "Gear"
	if panel.Visible then remotes.ShopBuyIntent:FireServer({Action = "Sync"}) end
end))
table.insert(connections, plateBtn.Activated:Connect(function() buyCategory("Griddle") end))
table.insert(connections, panBtn.Activated:Connect(function() buyCategory("Pan") end))
table.insert(connections, batterBtn.Activated:Connect(function() buyCategory("Batter") end))
table.insert(connections, slotsBtn.Activated:Connect(function() buyCategory("Slots") end))
table.insert(connections, trainingBtn.Activated:Connect(function() buyCategory("Training") end))
table.insert(connections, trainForceBtn.Activated:Connect(function() remotes.TrainForceIntent:FireServer({ Action = "Train" }) end))
table.insert(connections, remotes.ShopState.OnClientEvent:Connect(updateShopUI))
table.insert(connections, remotes.TrainForceState.OnClientEvent:Connect(updateTrainUI))
table.insert(connections, ReplicatedStorage.Remotes.RebirthState.OnClientEvent:Connect(function(state)
	if state.Accepted then remotes.ShopBuyIntent:FireServer({Action = "Sync"}) end
end))
table.insert(connections, ReplicatedStorage.Remotes.TowerState.OnClientEvent:Connect(function(state)
	if state.Accepted ~= false then latestSyrup = state.Syrup; refreshStats() end
end))
table.insert(connections, script.Destroying:Connect(cleanup))
table.insert(connections, localPlayer.AncestryChanged:Connect(function(_, parent) if parent == nil then cleanup() end end))

remotes.ShopBuyIntent:FireServer({ Action = "Sync" })
remotes.TrainForceIntent:FireServer({ Action = "Sync" })
