--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local FlipContract = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FlipContract") :: any)

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui") :: PlayerGui
local remotes = FlipContract.GetRemotes()

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "FlipTimingGui"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = false

local container = Instance.new("Frame")
container.Name = "Container"
container.AnchorPoint = Vector2.new(0.5, 1)
container.Position = UDim2.new(0.5, 0, 1, -20)
container.Size = UDim2.new(0.88, 0, 0, 136)
container.BackgroundColor3 = Color3.fromRGB(34, 24, 18)
container.BackgroundTransparency = 0.1
container.BorderSizePixel = 0

local containerConstraint = Instance.new("UISizeConstraint")
containerConstraint.MinSize = Vector2.new(250, 132)
containerConstraint.MaxSize = Vector2.new(360, 144)
containerConstraint.Parent = container

local containerCorner = Instance.new("UICorner")
containerCorner.CornerRadius = UDim.new(0, 12)
containerCorner.Parent = container

local containerPadding = Instance.new("UIPadding")
containerPadding.PaddingTop = UDim.new(0, 10)
containerPadding.PaddingBottom = UDim.new(0, 10)
containerPadding.PaddingLeft = UDim.new(0, 12)
containerPadding.PaddingRight = UDim.new(0, 12)
containerPadding.Parent = container

local layout = Instance.new("UIListLayout")
layout.FillDirection = Enum.FillDirection.Vertical
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.VerticalAlignment = Enum.VerticalAlignment.Center
layout.Padding = UDim.new(0, 8)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = container

local statusLabel = Instance.new("TextLabel")
statusLabel.Name = "StatusLabel"
statusLabel.LayoutOrder = 1
statusLabel.Size = UDim2.new(1, 0, 0, 22)
statusLabel.BackgroundTransparency = 1
statusLabel.Font = Enum.Font.GothamSemibold
statusLabel.TextSize = 14
statusLabel.TextColor3 = Color3.fromRGB(255, 244, 214)
statusLabel.TextTruncate = Enum.TextTruncate.AtEnd
statusLabel.Text = "Tap FLIP or press Space"
statusLabel.Parent = container

local barTrack = Instance.new("Frame")
barTrack.Name = "BarTrack"
barTrack.LayoutOrder = 2
barTrack.Size = UDim2.new(1, 0, 0, 22)
barTrack.BackgroundColor3 = Color3.fromRGB(165, 52, 42)
barTrack.BorderSizePixel = 0
barTrack.ClipsDescendants = true

local barCorner = Instance.new("UICorner")
barCorner.CornerRadius = UDim.new(0, 6)
barCorner.Parent = barTrack

local goodZone = Instance.new("Frame")
goodZone.Name = "GoodZone"
goodZone.AnchorPoint = Vector2.new(0.5, 0.5)
goodZone.Position = UDim2.fromScale(0.5, 0.5)
goodZone.Size = UDim2.fromScale(FlipContract.GOOD_HALF_WINDOW * 2, 1)
goodZone.BackgroundColor3 = Color3.fromRGB(235, 178, 56)
goodZone.BorderSizePixel = 0
goodZone.ZIndex = 1
goodZone.Parent = barTrack

local perfectZone = Instance.new("Frame")
perfectZone.Name = "PerfectZone"
perfectZone.AnchorPoint = Vector2.new(0.5, 0.5)
perfectZone.Position = UDim2.fromScale(0.5, 0.5)
perfectZone.Size = UDim2.fromScale(FlipContract.GetPerfectHalfWindow(0) * 2, 1)
perfectZone.BackgroundColor3 = Color3.fromRGB(72, 198, 96)
perfectZone.BorderSizePixel = 0
perfectZone.ZIndex = 2
perfectZone.Parent = barTrack

local cursor = Instance.new("Frame")
cursor.Name = "Cursor"
cursor.AnchorPoint = Vector2.new(0.5, 0.5)
cursor.Position = UDim2.fromScale(0.5, 0.5)
cursor.Size = UDim2.new(0, 6, 1, 0)
cursor.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
cursor.BorderSizePixel = 0
cursor.ZIndex = 3
cursor.Parent = barTrack

barTrack.Parent = container

local flipButton = Instance.new("TextButton")
flipButton.Name = "FlipButton"
flipButton.LayoutOrder = 3
flipButton.Size = UDim2.new(0.65, 0, 0, 50)
flipButton.BackgroundColor3 = Color3.fromRGB(245, 158, 42)
flipButton.BorderSizePixel = 0
flipButton.Font = Enum.Font.GothamBold
flipButton.TextSize = 16
flipButton.TextColor3 = Color3.fromRGB(34, 20, 10)
flipButton.Text = "FLIP (Space)"

local buttonConstraint = Instance.new("UISizeConstraint")
buttonConstraint.MinSize = Vector2.new(140, 48)
buttonConstraint.Parent = flipButton

local buttonCorner = Instance.new("UICorner")
buttonCorner.CornerRadius = UDim.new(0, 10)
buttonCorner.Parent = flipButton

flipButton.Parent = container
container.Parent = screenGui
screenGui.Parent = playerGui

local connections: { RBXScriptConnection } = {}
local phase = 0
local currentTiming = 0.5
local cleaned = false

local function sendFlipIntent()
	remotes.FlipIntent:FireServer({ Timing = currentTiming })
end

local function cleanup()
	if cleaned then return end
	cleaned = true
	for _, conn in connections do conn:Disconnect() end
	table.clear(connections)
	if screenGui.Parent then screenGui:Destroy() end
end

table.insert(connections, RunService.RenderStepped:Connect(function(dt: number)
	phase = (phase + dt * FlipContract.BAR_SWEEP_SPEED) % 2
	currentTiming = 1 - math.abs(phase - 1)
	cursor.Position = UDim2.fromScale(currentTiming, 0.5)
end))

table.insert(connections, flipButton.Activated:Connect(sendFlipIntent))

table.insert(connections, UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
	if gameProcessed then return end
	if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.E then
		sendFlipIntent()
	end
end))

table.insert(connections, remotes.FlipResult.OnClientEvent:Connect(function(result: FlipContract.FlipResultPayload)
	if result.Accepted then
		if result.Critter then
			local c = result.Critter
			statusLabel.Text = string.format("%s! %s | %s | %s (%s)", tostring(result.Quality), c.Id, c.Size, c.Skin, c.Rarity)
		else
			statusLabel.Text = "Burnt! Try again"
		end
	else
		statusLabel.Text = if result.Reason == "TooFarFromGriddle" then "Move closer to a griddle"
			else "Rejected: " .. tostring(result.Reason)
	end
end))

table.insert(connections, script.Destroying:Connect(cleanup))
table.insert(connections, localPlayer.AncestryChanged:Connect(function(_, parent)
	if parent == nil then cleanup() end
end))
