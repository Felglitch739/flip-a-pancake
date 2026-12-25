--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Art=require(script.Parent:WaitForChild("HudArt"))
local FlipContract = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FlipContract") :: any)

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui") :: PlayerGui
local remotes = FlipContract.GetRemotes()

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "FlipTimingGui"
screenGui.ResetOnSpawn = false
screenGui.DisplayOrder = 2
screenGui.IgnoreGuiInset = false

local container = Instance.new("Frame")
container.Name = "Container"
container.AnchorPoint = Vector2.new(0.5, 1)
container.Position = UDim2.new(0.5, 0, 1, -6)
container.Size = UDim2.new(0.59, 0, 0, 116)
container.BackgroundColor3 = Color3.fromRGB(34, 24, 18)
container.BackgroundTransparency = 0.02
container.BackgroundColor3 = Color3.fromHex("512e26")
Art.edge(container,3,Color3.fromHex("ffedb6"))
container.BorderSizePixel = 0

local containerConstraint = Instance.new("UISizeConstraint")
containerConstraint.MinSize = Vector2.new(174, 112)
containerConstraint.MaxSize = Vector2.new(360, 144)
containerConstraint.Parent = container

local containerCorner = Instance.new("UICorner")
containerCorner.CornerRadius = UDim.new(0, 20)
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
layout.Padding = UDim.new(0, 4)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = container

local statusLabel = Instance.new("TextLabel")
statusLabel.Name = "StatusLabel"
statusLabel.LayoutOrder = 1
statusLabel.Size = UDim2.new(1, 0, 0, 18)
statusLabel.BackgroundTransparency = 1
statusLabel.Font = Enum.Font.FredokaOne
statusLabel.TextSize = 16
statusLabel.TextScaled = true
local maxText=Instance.new("UITextSizeConstraint")
maxText.MaxTextSize,maxText.Parent=16,statusLabel
statusLabel.TextColor3 = Color3.fromRGB(255, 244, 214)
statusLabel.TextTruncate = Enum.TextTruncate.AtEnd
statusLabel.Text = "Hit green for a Perfect!"
statusLabel.Parent = container

local barTrack = Instance.new("Frame")
barTrack.Name = "BarTrack"
barTrack.LayoutOrder = 2
barTrack.Size = UDim2.new(1, 0, 0, 22)
barTrack.BackgroundColor3 = Color3.fromHex("ec6252")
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
perfectZone.BackgroundColor3 = Color3.fromHex("31eb9d")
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
Art.edge(cursor,2)
Art.edge(barTrack,2,Color3.fromHex("321713"))
local center=Instance.new("TextLabel")
center.BackgroundTransparency,center.TextColor3,center.Font=1,Color3.fromHex("105239"),Enum.Font.FredokaOne
center.Text,center.TextSize,center.Size,center.ZIndex="★",15,UDim2.fromScale(1,1),2
center.Parent=perfectZone
cursor.Parent = barTrack

barTrack.Parent = container

local flipButton = Instance.new("TextButton")
flipButton.Name = "FlipButton"
flipButton.LayoutOrder = 3
flipButton.Size = UDim2.new(0.65, 0, 0, 50)
flipButton.BackgroundColor3 = Color3.fromRGB(245, 158, 42)
flipButton.BorderSizePixel = 0
flipButton.Font = Enum.Font.FredokaOne
flipButton.TextSize = 23
flipButton.BackgroundColor3=Color3.fromHex("ffcf41")
Art.edge(flipButton,2)
Art.glaze(flipButton)
Art.press(flipButton)
flipButton.TextColor3 = Color3.fromRGB(34, 20, 10)
flipButton.Text = if UserInputService.TouchEnabled then "FLIP!" else "FLIP!   [ E ]"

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
local function fitBar()
	local size=screenGui.AbsoluteSize
	local short=size.Y<430 and size.X>=490
	local narrow=size.X<490
	flipButton.Text=if UserInputService.TouchEnabled or short or narrow then "FLIP!" else "FLIP!   [ E ]"
	container.Position=UDim2.new(.5,0,1,if narrow then -119 else -10)
	containerConstraint.MinSize=Vector2.new(174,if short then 68 else 112)
	container.Size=UDim2.new(if narrow then .82 else .59,0,0,if short then 68 else 116)
	layout.Parent=if short then nil else container
	statusLabel.Size=UDim2.new(1,if short then -102 else 0,0,18)
	statusLabel.Position=UDim2.fromOffset(0,0)
	barTrack.Size=UDim2.new(1,if short then -102 else 0,0,22)
	barTrack.Position=UDim2.fromOffset(0,23)
	buttonConstraint.MinSize=Vector2.new(if short then 88 else 140,48)
	flipButton.Size=if short then UDim2.fromOffset(90,48) else UDim2.new(.65,0,0,50)
	flipButton.Position=if short then UDim2.new(1,-90,0,0) else UDim2.fromOffset(0,0)
end
table.insert(connections,screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitBar))
fitBar()
local currentTiming = FlipContract.TimingAt(workspace:GetServerTimeNow())
local cleaned = false

local function updateForce(state: any)
	if state.Reason == "NoProfile" then return end
	perfectZone.Size = UDim2.fromScale(FlipContract.GetPerfectHalfWindow(state.Force) * 2, 1)
end
local events = ReplicatedStorage:WaitForChild("Remotes")
for _, name in {"TrainForceState", "ShopState"} do
	local event = events:WaitForChild(name) :: RemoteEvent
	table.insert(connections, event.OnClientEvent:Connect(updateForce))
end
local ready=0
local function sendFlipIntent()
	if os.clock()<ready then return end
	if not screenGui.Enabled or not container.Visible then return end
	remotes.FlipIntent:FireServer({ Timing = currentTiming })
end

local function cleanup()
	if cleaned then return end
	cleaned = true
	for _, conn in connections do conn:Disconnect() end
	table.clear(connections)
	layout:Destroy()
	if screenGui.Parent then screenGui:Destroy() end
end

table.insert(connections, RunService.RenderStepped:Connect(function()
	container.Visible=os.clock()>=ready
	currentTiming = FlipContract.TimingAt(workspace:GetServerTimeNow())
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
	statusLabel.TextColor3 = Color3.fromHex("ffefc3")
	if result.Accepted then
		ready=os.clock()+(result.Cooldown or 0)
		container.Visible=false
		statusLabel.TextColor3=Color3.fromHex(if result.Quality=="Perfect" then "73ffb4" elseif result.Quality=="Good" then "ffdd68" else "ff9a83")
		if result.Critter then
			local c = result.Critter
			statusLabel.Text = string.format("%s • %d studs",c.Id,result.Height or 0)
			if statusLabel.AbsoluteSize.X>=294 then
				statusLabel.Text=string.format("%s! %s • %s %s • %s",tostring(result.Quality),c.Id,c.Size,c.Skin,c.Rarity)
			end
		else
			statusLabel.Text = "Burnt! Try again"
		end
	else
		statusLabel.Text = if result.Reason == "TooFarFromGriddle" then "Move closer to a griddle"
			elseif result.Reason == "Cooldown" then "Let it land first!"
			elseif result.Reason == "TimingMismatch" then "Timing out of sync · try again"
			else "Rejected: " .. tostring(result.Reason)
	end
end))

table.insert(connections, script.Destroying:Connect(cleanup))
table.insert(connections, localPlayer.AncestryChanged:Connect(function(_, parent)
	if parent == nil then cleanup() end
end))
