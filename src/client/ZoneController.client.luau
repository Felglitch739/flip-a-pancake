--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ZoneContract = require(ReplicatedStorage:WaitForChild("Shared").ZoneContract)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remotes = ZoneContract.GetRemotes()
local connections: { RBXScriptConnection } = {}
local state: ZoneContract.State?
local activePortal: string?
local sentAt = -math.huge
local feedback: string?
local feedbackUntil = 0
local goingHome = false

local gui = Instance.new("ScreenGui")
gui.Name = "ZoneGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false

local button = Instance.new("TextButton")
button.Name = "TravelButton"
button.AnchorPoint = Vector2.new(0.5, 1)
button.Position = UDim2.new(0.5, 0, 1, -166)
button.Size = UDim2.fromOffset(200, 48)
button.BackgroundColor3 = Color3.fromRGB(112, 67, 44)
button.TextColor3 = Color3.fromRGB(255, 245, 222)
button.Font = Enum.Font.GothamBold
button.TextSize = 15
button.TextWrapped = true
button.Visible = false
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = button
button.Parent = gui
gui.Parent = playerGui

local overlays = { ShopGui = "ShopPanel", PetGui = "PetsPanel", RebirthGui = "RebirthModal" }
local function menuOpen(): boolean
	for guiName, panelName in overlays do
		local screen = playerGui:FindFirstChild(guiName)
		local panel = if screen then screen:FindFirstChild(panelName) else nil
		if screen and screen:IsA("ScreenGui") and screen.Enabled and panel and panel:IsA("GuiObject") and panel.Visible then
			return true
		end
	end
	return false
end

local function refresh()
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local portalId, portal
	if root and root:IsA("BasePart") then
		portalId, portal = ZoneContract.GetNearbyPortal(root.Position)
	end
	if activePortal ~= portalId then feedback = nil end
	activePortal = portalId
	button.Visible = portal ~= nil and not menuOpen()
	if not portal then return end

	local caption = if portal.Destination == "Home" then "My Plot" elseif portal.Destination == "Plaza" then "Back to Plaza" else ""
	local ready = state ~= nil and state.Ready
	local available = ready
	if portal.TargetZone then
		local district = ZoneContract.DISTRICTS[portal.TargetZone]
		caption = "Visit " .. district.Name
		if state and state.Ready and not state.UnlockedZones[portal.TargetZone] then
			caption = district.Name .. " · Rebirth " .. district.RequiredRebirth
			available = false
		end
	elseif portal.Destination == "Home" and state and not state.PlotIndex then
		caption = "No plot available"
		available = false
	end
	button.Text = if feedback and os.clock() < feedbackUntil then feedback
		elseif not ready then "Loading your profile…" else caption
	button.AutoButtonColor = available
	button.Interactable = available
	button.BackgroundColor3 = if available then Color3.fromRGB(112, 67, 44) else Color3.fromRGB(84, 77, 70)
end

-- The server moves the character. Once it arrives, turn the camera behind it, toward the pen.
local function facePen(plotIndex: number)
	local pen = (ZoneContract.GetPlotFrame(plotIndex) * ZoneContract.PLOT_TOWER_OFFSET).Position
	local deadline = os.clock() + 1.5
	repeat
		local character = player.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		local camera = workspace.CurrentCamera
		if root and root:IsA("BasePart") and camera and (root.Position - pen).Magnitude < 20 then
			if camera.CameraType == Enum.CameraType.Custom then
				local ahead = (pen - root.Position) * Vector3.new(1, 0, 1)
				camera.CFrame = CFrame.lookAt(root.Position - ahead.Unit * 12 + Vector3.yAxis * 6, root.Position)
			end
			return
		end
		task.wait()
	until os.clock() > deadline
end

local reasons: { [string]: string } = {
	ZoneLocked = "Zone locked",
	TooFarFromPad = "Move closer to the pad",
	TeleportCooldown = "Wait a moment",
	NoPlot = "No plot available",
	NoProfile = "Loading your profile…",
}

table.insert(connections, remotes.ZoneState.OnClientEvent:Connect(function(update: ZoneContract.State)
	state = update
	if update.Accepted ~= nil then
		if update.Accepted and goingHome and update.PlotIndex then task.spawn(facePen, update.PlotIndex) end
		goingHome = false
	end
	if update.Accepted == false and update.Reason then
		feedback = reasons[update.Reason] or "Travel unavailable"
		feedbackUntil = os.clock() + 1.25
	end
	refresh()
end))
table.insert(connections, button.Activated:Connect(function()
	local portalId = activePortal
	local now = os.clock()
	if not portalId or now - sentAt < 0.25 then return end
	sentAt = now
	goingHome = ZoneContract.PORTALS[portalId].Destination == "Home"
	remotes.ZoneTeleportIntent:FireServer({ Action = "Teleport", PortalId = portalId })
end))
local elapsed = 0
table.insert(connections, RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed < 0.1 then return end
	elapsed = 0
	refresh()
end))

script.Destroying:Once(function()
	for _, connection in connections do connection:Disconnect() end
	gui:Destroy()
end)

remotes.ZoneTeleportIntent:FireServer({ Action = "Sync" })
