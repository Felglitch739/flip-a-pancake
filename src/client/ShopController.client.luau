--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ShopContract = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ShopContract") :: any)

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
toggleButton.Text = "Shop / Train"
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

local panBtn = makeActionButton("PanButton", 1, Color3.fromRGB(92, 66, 44), Color3.fromRGB(255, 246, 224), "Pan Lv.1", list)
local batterBtn = makeActionButton("BatterButton", 2, Color3.fromRGB(92, 66, 44), Color3.fromRGB(255, 246, 224), "Batter Lv.1", list)
local slotsBtn = makeActionButton("SlotsButton", 3, Color3.fromRGB(92, 66, 44), Color3.fromRGB(255, 246, 224), "Slots 3/8", list)
local trainingBtn = makeActionButton("TrainingButton", 4, Color3.fromRGB(92, 66, 44), Color3.fromRGB(255, 246, 224), "Training Lv.1", list)
local trainForceBtn = makeActionButton("TrainForceButton", 5, Color3.fromRGB(72, 182, 96), Color3.fromRGB(16, 36, 18), "Train Force (+1)", list)

list.Parent = panel
toggleButton.Parent = screenGui
panel.Parent = screenGui
screenGui.Parent = playerGui

local latestUpgrades: ShopContract.UpgradesSnapshot = { Pan = 1, Batter = 1, Slots = 3, Training = 1 }
local latestSyrup, latestForce = 0, 0
local connections: { RBXScriptConnection } = {}
local cleaned = false

local function refreshStats()
	statsLabel.Text = string.format("Syrup: %d | Force: %d", math.floor(latestSyrup), math.floor(latestForce))
end

local function updateUpgradeButton(btn: TextButton, label: string, tier: number, maxTier: number, price: number?, extra: string?)
	if tier >= maxTier then
		btn.Text = string.format("%s %d/%d (MAX)", label, tier, maxTier)
	else
		local priceText = if price then tostring(price) .. " Syrup" else "N/A"
		local suffix = if extra and extra ~= "" then " | " .. extra else ""
		btn.Text = string.format("%s %d->%d | %s%s", label, tier, tier + 1, priceText, suffix)
	end
end

local function updateShopUI(state: ShopContract.ShopStatePayload)
	latestSyrup, latestForce, latestUpgrades = state.Syrup, state.Force, state.Upgrades
	refreshStats()
	local panExtra = if state.NextPanRequiredForce then string.format("Req %d Force", state.NextPanRequiredForce) else nil
	updateUpgradeButton(panBtn, "Pan", state.Upgrades.Pan, ShopContract.MAX_PAN_TIER, state.NextPrices.Pan, panExtra)
	updateUpgradeButton(batterBtn, "Batter", state.Upgrades.Batter, ShopContract.MAX_BATTER_TIER, state.NextPrices.Batter, nil)
	updateUpgradeButton(slotsBtn, "Slots", state.Upgrades.Slots, ShopContract.MAX_SLOTS, state.NextPrices.Slots, nil)
	local station = ShopContract.TRAINING_STATION_NAMES[state.Upgrades.Training] or "Station"
	updateUpgradeButton(trainingBtn, "Train (" .. station .. ")", state.Upgrades.Training, ShopContract.MAX_TRAINING_TIER, state.NextPrices.Training, nil)
	trainForceBtn.Text = string.format("Train Force (+%d)", ShopContract.GetForceGain(state.Upgrades.Training))
	if state.Accepted == true and state.Category and state.NewTier then
		statusLabel.Text = string.format("Bought %s -> %d (-%s)", state.Category, state.NewTier, tostring(state.PricePaid or 0))
	elseif state.Accepted == false and state.Reason then
		statusLabel.Text = "Rejected: " .. state.Reason
	end
end

local function updateTrainUI(state: ShopContract.TrainForceStatePayload)
	latestForce = state.Force
	latestUpgrades.Training = state.TrainingTier
	refreshStats()
	trainForceBtn.Text = string.format("Train Force (+%d)", ShopContract.GetForceGain(state.TrainingTier))
	if state.Accepted == true and state.Gain and state.Gain > 0 then
		statusLabel.Text = string.format("Force +%d (total %d)", state.Gain, math.floor(state.Force))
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

table.insert(connections, toggleButton.Activated:Connect(function() panel.Visible = not panel.Visible end))
table.insert(connections, panBtn.Activated:Connect(function() buyCategory("Pan") end))
table.insert(connections, batterBtn.Activated:Connect(function() buyCategory("Batter") end))
table.insert(connections, slotsBtn.Activated:Connect(function() buyCategory("Slots") end))
table.insert(connections, trainingBtn.Activated:Connect(function() buyCategory("Training") end))
table.insert(connections, trainForceBtn.Activated:Connect(function() remotes.TrainForceIntent:FireServer({ Action = "Train" }) end))
table.insert(connections, remotes.ShopState.OnClientEvent:Connect(updateShopUI))
table.insert(connections, remotes.TrainForceState.OnClientEvent:Connect(updateTrainUI))
table.insert(connections, script.Destroying:Connect(cleanup))
table.insert(connections, localPlayer.AncestryChanged:Connect(function(_, parent) if parent == nil then cleanup() end end))

remotes.ShopBuyIntent:FireServer({ Action = "Sync" })
remotes.TrainForceIntent:FireServer({ Action = "Sync" })
